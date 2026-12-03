extends "res://mods-unpacked/wushuangabao-BrotatoOnlineFriends/tests/meca_upgrade_lan.gd"

const TOWER = "res://mods-unpacked/Dbear-Capybara/contents/zones/saint_world_zone/enemies/demon_suppression_tower/demon_suppression_tower.tscn"
const GOLDEN_CROW = "res://mods-unpacked/Dbear-Capybara/contents/zones/saint_world_zone/elites/golden_crow/golden_crow.tscn"
const CHASER = "res://entities/units/enemies/crash_zone/basic/chaser/chaser.tscn"
const TITMOUSE = "res://mods-unpacked/Dbear-Capybara/contents/zones/saint_world_zone/enemies/titmouse/titmouse.tscn"
var guest_hits = OS.get_environment("CAPYBARA_DECISION") == "tower-guest"
var stress = OS.get_environment("TOWER_STRESS") == "1"
var main
var spawner
var checkpoint = "startup"
var warnings = {}
var measuring_frames = false
var frame_times_us = []
var last_frame_us = 0

func _timeout():
	printerr("TOWER_TIMEOUT ", role, " ", checkpoint, " warnings=", warnings.size())
	get_tree().quit(2)

func _process(_delta):
	if measuring_frames:
		var now = OS.get_ticks_usec()
		if last_frame_us > 0:
			frame_times_us.append(now - last_frame_us)
		last_frame_us = now
	if not is_instance_valid(main):
		return
	if checkpoint == "shop" and main._coop_upgrades_ui.visible:
		var panel = main._coop_upgrades_ui._get_player_container(0 if role == "host" else 1)
		if panel._items_container.visible and not panel._take_button.disabled:
			panel._take_button.emit_signal("pressed")
		elif panel._upgrades_container.visible and not panel._upgrade_ui_1.button.disabled:
			panel._upgrade_ui_1.button.emit_signal("pressed")
	var manager = main.get_node_or_null("CapybaraTowerSummons")
	if not is_instance_valid(manager):
		return
	for id in manager.capybara_birth_warnings:
		var marker = manager.capybara_birth_warnings[id]
		if guest_hits and role == "host":
			# Exercise the golden crow's death effect deterministically; the host
			# scenario leaves the native random elite pool intact.
			if marker.request.type == EntityType.BOSS:
				marker.request.scene = load(GOLDEN_CROW)
			else:
				marker.request.scene = load(TITMOUSE if str(id).ends_with(":1") else CHASER)
		warnings[id] = [int(round(marker.global_position.x)), int(round(marker.global_position.y)), marker._color.to_html()]

func _tower():
	for enemy in spawner.enemies:
		if enemy.filename == TOWER and not enemy.dead:
			return enemy
	return null

func _summons(boss: bool):
	var result = {}
	for enemy in (spawner.bosses if boss else spawner.enemies):
		if not enemy.dead and enemy.has_meta("capybara_tower_kill_source"):
			var id = str(enemy.get_meta("brotato_online_net_id", ""))
			if role == "host":
				id = get_tree().root.find_node("BrotatoOnlineNetIdRegistry", true, false).get_existing_net_id(enemy)
			result[id] = [enemy.filename, enemy.modulate.to_html()]
	return result

func _minion_with_id(target_id):
	for enemy in spawner.enemies:
		var id = str(enemy.get_meta("brotato_online_net_id", ""))
		if role == "host":
			id = get_tree().root.find_node("BrotatoOnlineNetIdRegistry", true, false).get_existing_net_id(enemy)
		if id == target_id:
			return enemy
	return null

func _barrier(point: String, data):
	_write(role + "-" + point + ".json", data)
	yield(_wait_file(("client" if role == "host" else "host") + "-" + point + ".json"), "completed")

func _start_frame_sample():
	frame_times_us.clear()
	last_frame_us = 0
	measuring_frames = true

func _end_frame_sample():
	measuring_frames = false
	frame_times_us.sort()
	var count = frame_times_us.size()
	return {"frames": count, "p50_ms": frame_times_us[count / 2] / 1000.0, "p95_ms": frame_times_us[int(count * 0.95)] / 1000.0}

func _stress_hits(tower):
	checkpoint = "rapid guest hits"
	var initial = tower.max_stats.health
	var measurements = {}
	_start_frame_sample()
	yield(get_tree().create_timer(2), "timeout")
	var idle_frames = _end_frame_sample()
	yield(_barrier("stress-ready", {}), "completed")
	session.measure_tower = true
	_start_frame_sample()
	if role == "client":
		var start = OS.get_ticks_msec()
		var previous = tower.current_stats.health
		var hit_count = 0
		var rollbacks = 0
		for _i in 120:
			if tower.current_stats.health > previous:
				rollbacks += 1
			var before = tower.current_stats.health
			tower.take_damage(1, TakeDamageArgs.new(1))
			if tower.current_stats.health < before:
				hit_count += 1
			previous = tower.current_stats.health
			yield(get_tree(), "physics_frame")
		var last_hit = OS.get_ticks_msec()
		var manager = tower._capybara_get_summon_manager()
		while not manager.pending_hits.empty():
			yield(get_tree(), "idle_frame")
		measurements = {"hits": hit_count, "hit_duration_ms": last_hit - start, "final_ack_ms": OS.get_ticks_msec() - last_hit, "hp_rollbacks": rollbacks}
		_check(hit_count == 120 and rollbacks == 0, "120 local hits without HP rollback")
		_check(session.traffic.reliable_hits == 0 and session.traffic.unreliable_hits > 0 and session.traffic.unreliable_hits <= int(ceil((OS.get_ticks_msec() - start) / 200.0)) + 1, "health reports bounded at five per second")
	else:
		while tower.current_stats.health != initial - 120:
			yield(get_tree(), "idle_frame")
		_check(session.traffic.snapshot_rows > 0 and session.traffic.reliable_tower_states == 0, "host sends health in existing snapshots")
	measurements["health"] = tower.current_stats.health
	measurements["traffic"] = session.traffic.duplicate()
	measurements["idle_frame_times"] = idle_frames
	measurements["attack_frame_times"] = _end_frame_sample()
	_check(tower.current_stats.health == initial - 120, "converged actual tower health")
	yield(_barrier("stress", measurements), "completed")
	session.measure_tower = false

func _run():
	ProgressData.apply_settings()
	ProgressData.settings.pause_on_focus_lost = false
	session = get_tree().root.find_node("BrotatoOnlineSessionManager", true, false)
	menu = get_tree().root.find_node("BrotatoOnlineMenuSyncManager", true, false)
	get_tree().change_scene(MenuData.character_selection_scene if role == "host" else MenuData.title_screen_scene)
	yield(get_tree().create_timer(1), "timeout")
	if role == "host":
		session.create_session(false)
		_write("listening.json", {})
	else:
		yield(_wait_file("listening.json"), "completed")
		session.join_lan("127.0.0.1", int(OS.get_environment("TOWER_TEST_PORT")))
	while session.get_session_member_count() != 2:
		yield(get_tree().create_timer(0.1), "timeout")
	if role == "host":
		yield(get_tree().create_timer(1), "timeout")
		var layout = CoopService.connected_players.duplicate(true)
		RunData.reset()
		RunData.set_player_count(2, true)
		RunData.set_coop_run(true)
		CoopService.connected_players = layout
		RunData.capybara_null_crystal = true
		for idx in 2:
			RunData.add_character(load("res://items/characters/well_rounded/well_rounded_data.tres"), idx)
			RunData.add_weapon(load("res://weapons/ranged/pistol/1/pistol_data.tres"), idx, true)
		ZoneService.set_current_zone(ZoneService.get_zone_data(RunData.current_zone).duplicate())
		ItemService.init_unlocked_pool()
		get_tree().change_scene(MenuData.difficulty_selection_scene)
		yield(get_tree().create_timer(1), "timeout")
		var inventory = get_tree().current_scene._get_inventories()[0]
		inventory.emit_signal("element_pressed", inventory.get_child(0))
	checkpoint = "battle"
	while get_tree().current_scene == null or get_tree().current_scene.filename != "res://main.tscn":
		yield(get_tree().create_timer(0.05), "timeout")
	main = get_tree().current_scene
	spawner = main._entity_spawner
	for player in main._players:
		# This probe leaves both seats stationary with their weapons paused.
		# Keep unrelated enemies from ending the run during the pool-reuse check.
		player._hurtbox.disable()
		for weapon in player.current_weapons:
			weapon._current_cooldown = 60000
	yield(get_tree().create_timer(1), "timeout")
	yield(_barrier("ready", {}), "completed")
	if role == "host":
		main._wave_timer.start(80)
		spawner.set_physics_process(false)
		var pos = spawner._zone_max_pos - Vector2(90, 90)
		var spawned = spawner.spawn_entity(load(TOWER), EntitySpawner.SpawnEntityArgs.new(pos, EntityType.ENEMY))
		if stress:
			spawned.max_stats.health = 2000
			spawned.current_stats.health = 2000
	checkpoint = "tower birth"
	while not is_instance_valid(_tower()):
		yield(get_tree().create_timer(0.05), "timeout")
	var tower = _tower()
	var max_hp = tower.max_stats.health
	yield(_barrier("born", {}), "completed")
	if stress:
		yield(_stress_hits(tower), "completed")
	if role == ("client" if guest_hits else "host"):
		tower.take_damage(int(ceil(max_hp * 0.55)), TakeDamageArgs.new(1 if guest_hits else 0))
	checkpoint = "half health"
	yield(get_tree().create_timer(2.5), "timeout")
	var enemies = _summons(false)
	var half = {"warnings": warnings.duplicate(true), "enemies": enemies, "hp": tower.current_stats.health,
		"max_hp": max_hp, "damaged": tower.sprite.texture == tower.capybara_damaged_texture}
	var count = tower.capybara_half_health_enemy_count
	var minion
	if guest_hits and not enemies.empty():
		for id in enemies:
			if enemies[id][0] == TITMOUSE:
				minion = _minion_with_id(id)
	_check(count > 0 and warnings.size() == count and enemies.size() == count and half.damaged and half.hp > 0 and half.hp <= max_hp / 2, "half-health enemies, warnings, texture and HP")
	yield(_barrier("half", half), "completed")
	if role == ("client" if guest_hits else "host"):
		tower.take_damage(max_hp * 2, TakeDamageArgs.new(1 if guest_hits else 0))
	checkpoint = "death summon"
	while spawner.bosses.empty():
		yield(get_tree().create_timer(0.05), "timeout")
	yield(get_tree().create_timer(0.4), "timeout")
	var boss = spawner.bosses[0]
	var summon = {"bosses": _summons(true), "hp": boss.current_stats.health, "max_hp": boss.max_stats.health,
		"native_loot": boss.can_drop_loot, "native_consumables": boss.stats.can_drop_consumables,
		"value": boss.stats.value, "warnings": warnings.duplicate(true), "tower_alive": is_instance_valid(_tower())}
	_check(spawner.bosses.size() == 1 and summon.bosses.size() == 1 and warnings.size() == count + 1 and not summon.tower_alive, "one death summon and no surviving tower")
	_check(summon.hp == int(round(max_hp * 0.5)) and summon.max_hp == summon.hp and not summon.native_loot and not summon.native_consumables and summon.value == 8, "summon HP and fixed reward rules")
	if guest_hits:
		_check(boss.filename == GOLDEN_CROW and boss.get("capybara_is_summoned") == true, "summoned golden crow")
	main.probe_boss = boss
	var boxes = main._consumables.size()
	yield(_barrier("summon", summon), "completed")
	if role == ("client" if guest_hits else "host"):
		boss.take_damage(boss.max_stats.health * 10, TakeDamageArgs.new(1 if guest_hits else 0))
	checkpoint = "summon rewards"
	yield(get_tree().create_timer(2), "timeout")
	var drops = {"material_payouts": main.probe_rewards, "boxes": [], "live_bosses": spawner.bosses.size()}
	for box in main._consumables.slice(boxes, main._consumables.size() - 1) if main._consumables.size() > boxes else []:
		drops.boxes.append(box.consumable_data.my_id)
	_check(drops.material_payouts.size() == 1 and drops.material_payouts[0] == 8 and drops.boxes == ["consumable_item_box"] and drops.live_bosses == 0, "one fixed material and normal box payout")
	yield(_barrier("drops", drops), "completed")
	if guest_hits:
		checkpoint = "reuse an ordinary minion"
		_check(not main._is_fog_wave, "summoned crow death does not start fog")
		_check(is_instance_valid(minion), "tagged minion available")
		if role == "host" and is_instance_valid(minion) and not minion.dead:
			minion.take_damage(minion.max_stats.health * 4, TakeDamageArgs.new(0))
		while not main.is_in_pool(minion):
			yield(get_tree().create_timer(0.05), "timeout")
		yield(_barrier("pooled", {}), "completed")
		checkpoint = "ordinary crow and minion birth"
		if role == "host":
			var respawned = spawner.spawn_entity(load(TITMOUSE), EntitySpawner.SpawnEntityArgs.new(spawner._zone_max_pos - Vector2(180, 120), EntityType.ENEMY))
			var crow = spawner.spawn_entity(load(GOLDEN_CROW), EntitySpawner.SpawnEntityArgs.new(spawner._zone_max_pos - Vector2(120, 120), EntityType.BOSS))
			_write("host-respawned.json", {"same_instance": respawned == minion, "alive": not respawned.dead, "boss": crow.filename, "bosses": spawner.bosses.size()})
		while spawner.bosses.empty() or not minion in spawner.enemies:
			yield(get_tree().create_timer(0.05), "timeout")
		var ordinary = spawner.bosses[0]
		var reused = {"minion_tint": minion.modulate.to_html(), "minion_marked": minion.has_meta("capybara_tower_kill_source"), "loot": ordinary.can_drop_loot,
			"summoned": ordinary.get("capybara_is_summoned"), "tower_reward": ordinary.has_meta("capybara_tower_summon"),
			"stats": ordinary.stats.resource_path, "hp": ordinary.max_stats.health}
		_check(not reused.minion_marked and minion.modulate == Color.white, "pooled minion recovered its normal color and kill attribution")
		_check(reused.loot and reused.summoned == false and not reused.tower_reward and reused.stats != "", "ordinary elite has its own stats and rewards")
		yield(_barrier("reused", reused), "completed")
		if role == "host":
			ordinary.take_damage(ordinary.max_stats.health * 10, TakeDamageArgs.new(0))
		checkpoint = "ordinary golden crow fog"
		yield(get_tree().create_timer(2), "timeout")
		_check(main._is_fog_wave, "ordinary golden crow death starts fog")
		yield(_barrier("fog", {"active": main._is_fog_wave}), "completed")
	if role == "host":
		spawner.set_physics_process(true)
		main._wave_timer.start(1)
	checkpoint = "shop"
	while get_tree().current_scene == null or not get_tree().current_scene.has_method("_get_shop_items_container"):
		yield(get_tree().create_timer(0.1), "timeout")
	yield(_barrier("shop", {}), "completed")
	if role == "host":
		menu._request_synced_shop_game_start(get_tree().current_scene, 0)
	checkpoint = "next wave"
	while get_tree().current_scene == null or get_tree().current_scene.filename != "res://main.tscn" or RunData.current_wave != 2:
		yield(get_tree().create_timer(0.05), "timeout")
	var next = get_tree().current_scene
	var manager = next.get_node_or_null("CapybaraTowerSummons")
	var pending = manager.capybara_birth_warnings.size() if is_instance_valid(manager) else 0
	_check(pending == 0 and next._entity_spawner.bosses.empty(), "no old summons or warnings in next wave")
	_check(not next._is_fog_wave, "golden crow fog clears on wave change")
	yield(_barrier("next", {"wave": RunData.current_wave, "warnings": pending, "bosses": next._entity_spawner.bosses.size(), "fog": next._is_fog_wave}), "completed")
	print("TOWER_RESULT ", role, " ", "PASS" if failures == 0 else "FAIL")
	get_tree().quit(0 if failures == 0 else 1)
