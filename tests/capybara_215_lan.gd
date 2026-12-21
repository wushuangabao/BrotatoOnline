extends "res://mods-unpacked/wushuangabao-BrotatoOnlineFriends/tests/meca_upgrade_lan.gd"

# Run in two retail processes with the LAN-only session fixture. Each side
# observes its own game objects; the runner compares the final JSON files.
const ZONE = "res://mods-unpacked/Dbear-Capybara/contents/zones/saint_world_zone/enemies/"
var main
var spawner
var checkpoint = "connect"
var report = {}

func _check(ok: bool, label: String):
	print("CAPYBARA_215_LAN_", "PASS" if ok else "FAIL", ": ", role, " ", label)
	if not ok:
		failures += 1

func _timeout():
	printerr("CAPYBARA_215_LAN_FAIL: ", role, " watchdog ", checkpoint)
	get_tree().quit(2)

func _barrier(label):
	checkpoint = label
	_write(role + "-" + label + ".json", {})
	yield(_wait_file(("host" if role == "client" else "client") + "-" + label + ".json"), "completed")

func _run():
	ProgressData.apply_settings()
	ProgressData.settings.pause_on_focus_lost = false
	ProgressData.settings.on_lost_focus = 0
	var root = get_tree().root
	session = root.find_node("BrotatoOnlineSessionManager", true, false)
	menu = root.find_node("BrotatoOnlineMenuSyncManager", true, false)
	var port = int(OS.get_environment("BROTATO_TEST_PORT"))
	root.find_node("BrotatoOnlineModSettingsManager", true, false).set_lan_host_port(port)
	get_tree().change_scene(MenuData.character_selection_scene if role == "host" else MenuData.title_screen_scene)
	yield(get_tree().create_timer(1), "timeout")
	if role == "host":
		session.create_session(false)
		_write("listening.json", {})
	else:
		yield(_wait_file("listening.json"), "completed")
		session.join_lan("127.0.0.1", port)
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
		for i in 2:
			RunData.add_character(load("res://items/characters/well_rounded/well_rounded_data.tres"), i)
			RunData.add_weapon(load("res://weapons/ranged/pistol/1/pistol_data.tres"), i, true)
		RunData.current_wave = 11
		ZoneService.set_current_zone(ZoneService.get_zone_data(RunData.current_zone).duplicate())
		ItemService.init_unlocked_pool()
		get_tree().change_scene("res://ui/menus/shop/coop_shop.tscn")
	checkpoint = "shop"
	while get_tree().current_scene == null or not get_tree().current_scene.has_method("_get_item_popup") or (role == "client" and menu._client_shop_intercept_key == ""):
		yield(get_tree().create_timer(0.1), "timeout")
	yield(_barrier("shop_ready"), "completed")
	if role == "host":
		menu._request_synced_shop_game_start(get_tree().current_scene, 0)
	checkpoint = "battle"
	while get_tree().current_scene == null or get_tree().current_scene.filename != "res://main.tscn":
		yield(get_tree().create_timer(0.05), "timeout")
	main = get_tree().current_scene
	spawner = main._entity_spawner
	for player in main._players:
		player._hurtbox.disable()
		for weapon in player.current_weapons:
			weapon._current_cooldown = 60000
	if role == "host":
		main._wave_timer.start(80)
		spawner.set_physics_process(false)
	yield(get_tree().create_timer(1), "timeout")
	yield(_barrier("battle_ready"), "completed")
	yield(_counter(), "completed")
	yield(_toad("toad", 1), "completed")
	yield(_toad("golden_toad", 0), "completed")
	_write(role + "-result.json", report)
	yield(_barrier("done"), "completed")
	print("CAPYBARA_215_LAN_RESULT: ", role, " ", "PASS" if failures == 0 else "FAIL")
	get_tree().quit(0 if failures == 0 else 1)

func _counter():
	var counter
	for node in main._entities_container.get_children():
		if node.has_method("capybara_update_value") and node._owner.player_index == 1:
			counter = node
	_check(is_instance_valid(counter) and counter.has_method("friends_display_kills"), "actual kill counter uses Friends extension")
	if not is_instance_valid(counter):
		yield(_barrier("counter"), "completed")
		return
	counter._capybara_enable_pixel_counter()
	_check(counter.sprite.texture.resource_path.ends_with("cp_enemies_counter_pixel_icon.png"), "relative pixel icon resolved")
	if role == "host":
		RunData.capybara_killed_enemies[1] = 40
	else:
		var deadline = OS.get_ticks_msec() + 4000
		while RunData.capybara_killed_enemies[1] != 40 and OS.get_ticks_msec() < deadline:
			yield(get_tree(), "idle_frame")
		# Simulate a deferred UI refresh while the host count differs.
		counter.capybara_enemies_killed = 3
		counter._capybara_pending_counter_refresh = true
		counter.call_deferred("_capybara_flush_counter_refresh")
		counter.capybara_update_value(null, null)
		yield(get_tree(), "idle_frame")
		yield(get_tree(), "idle_frame")
		_check(counter.capybara_label.text == "x40" and counter._capybara_pixel_source.text == "x40", "native and pixel labels retain host count")
	report["kills"] = RunData.capybara_killed_enemies[1]
	_check(report.kills == 40, "host kill count for pet scaling")
	yield(_barrier("counter"), "completed")

func _feed(frog, species, seat):
	var incoming = main._players[seat].current_weapons[0]._shooting_behavior.shoot_projectile()
	var unit = max(1.0, float(frog.max_stats.health)) * frog.capybara_damage_percent_per_projectile / 100.0
	incoming._hitbox.damage = int(ceil(unit * 2.05))
	frog.hurt_area_entered_deferred(incoming._hitbox)
	if role == "client":
		_check(not is_instance_valid(incoming) or not incoming._hitbox.active, species + " client consumes projectile")
		_check(frog.projectiles_eaten == 0 and frog._capybara_state == frog.WALKING, species + " client waits for host before spit preparation")
	else:
		_check(frog.projectiles_eaten == 2, species + " host swallows two projectiles")

func _toad(species, seat):
	checkpoint = species
	var path = ZONE + species + "/" + species + ".tscn"
	if role == "host":
		var pos = main._players[0].global_position + Vector2(275, 50)
		spawner.spawn_entity(load(path), EntitySpawner.SpawnEntityArgs.new(pos, EntityType.ENEMY))
	var frog
	var deadline = OS.get_ticks_msec() + 6000
	while not is_instance_valid(frog) and OS.get_ticks_msec() < deadline:
		yield(get_tree(), "idle_frame")
		for candidate in spawner.enemies:
			if is_instance_valid(candidate) and not candidate.dead and candidate.filename == path:
				frog = candidate
				break
	_check(is_instance_valid(frog) and frog.has_method("_capybara_spit_one"), species + " 2.1.5 enemy spawned")
	if not is_instance_valid(frog):
		yield(_barrier(species + "_ready"), "completed")
		if seat == 1:
			yield(_barrier(species + "_rejected"), "completed")
		yield(_barrier(species + "_done"), "completed")
		return
	frog._capybara_reset()
	frog._attack_behavior._current_cd = 60000
	frog._capybara_spit_attack.min_range = 0
	frog._capybara_spit_attack.max_range = 10000
	# Simulate a stale client view: the host is still on cooldown.
	if seat == 1 and role == "host":
		frog._capybara_eating_cooldown_left = 60.0
	yield(_barrier(species + "_ready"), "completed")
	# Give the host registry a snapshot interval to assign a source ID.
	yield(get_tree().create_timer(0.3), "timeout")
	if seat == 1:
		if role == "client":
			_feed(frog, species, seat)
		else:
			var combat = main.get_node("FriendsCapybaraPrismToad")
			deadline = OS.get_ticks_msec() + 3000
			while combat.inputs_seen.empty() and OS.get_ticks_msec() < deadline:
				yield(get_tree(), "physics_frame")
			_check(not combat.inputs_seen.empty(), species + " host received first client hit during cooldown")
			_check(frog.projectiles_eaten == 0 and frog._capybara_state == frog.WALKING, species + " host rejected hit during cooldown")
			frog._capybara_eating_cooldown_left = 0.0
		yield(_barrier(species + "_rejected"), "completed")
		if role == "client":
			_check(frog.projectiles_eaten == 0 and frog._capybara_state == frog.WALKING, species + " rejected hit leaves no pending spit")
	if (seat == 1) == (role == "client"):
		_feed(frog, species, seat)
	var arcs = []
	var previous = {}
	deadline = OS.get_ticks_msec() + 5500
	while OS.get_ticks_msec() < deadline:
		yield(get_tree(), "physics_frame")
		var live = {}
		for shot in main._enemy_projectiles.get_children():
			if not shot.has_method("_capybara_launch") or shot._hitbox.from != frog or not shot._capybara_launched:
				continue
			var landing = shot._capybara_landing
			live[shot.get_instance_id()] = landing
			if previous.get(shot.get_instance_id()) == landing:
				continue
			_check(is_instance_valid(shot._capybara_warning), species + " arc has warning")
			arcs.append([int(round(landing.x)), int(round(landing.y)), int(shot._hitbox.damage)])
		previous = live
	print("CAPYBARA_215_DIAG: ", role, " ", species, " arcs=", arcs, " remaining=", frog.projectiles_eaten)
	_check(arcs.size() == 2 and frog.projectiles_eaten == 0, species + " two sequential shots with no duplicate")
	report[species] = arcs
	yield(_barrier(species + "_done"), "completed")
