extends "res://mods-unpacked/wushuangabao-BrotatoOnlineFriends/tests/meca_upgrade_lan.gd"
const ZONE = "res://mods-unpacked/Dbear-Capybara/contents/zones/saint_world_zone/"
const BASIN = ZONE + "000_all/treasure_basin/treasure_basin.tscn"
const LOOT = ZONE + "000_all/treasure_basin/treasure_basin_level_loot.tscn"
const TAO = ZONE + "elites/taotie/taotie.tscn"
const PREY = ZONE + "enemies/titmouse/titmouse.tscn"
const GUN = "res://mods-unpacked/Dbear-Capybara/contents/weapons/calorie_gatling/1/calorie_gatling_1_data.tres"
var scenario = OS.get_environment("CAPYBARA_DECISION")
var main
var spawner
var measurements = {}
var checkpoint = "start"
var finishing = false
var frame_times = []
var previous_frame = 0
var prism_credit = {}
var healed_samples = []

func _observe_neighbor(unit, _hp, _maximum):
	healed_samples.append([unit.current_stats.health,unit.current_stats.armor])
func _process(_delta):
	if previous_frame > 0:
		var now = OS.get_ticks_usec()
		frame_times.append(now - previous_frame)
		previous_frame = now
	if not finishing or not is_instance_valid(main) or not main._coop_upgrades_ui.visible:
		return
	var panel=main._coop_upgrades_ui._get_player_container(0 if role=="host" else 1)
	if panel._items_container.visible and not panel._take_button.disabled:
		panel._take_button.emit_signal("pressed")
	elif panel._upgrades_container.visible and not panel._upgrade_ui_1.button.disabled:
		panel._upgrade_ui_1.button.emit_signal("pressed")

func _next_wave():
	finishing=true
	if role=="host":
		spawner.set_physics_process(true)
		main._wave_timer.start(.02 if scenario == "audit-pickup-settlement" else 1)
	while get_tree().current_scene==null or not get_tree().current_scene.has_method("_get_shop_items_container"):
		yield(get_tree().create_timer(.1),"timeout")
	_record("shop",{"level":RunData.players_data[1].current_level})
	if scenario == "audit-pickup-settlement":
		_record("shop_rewards", _pickup_rewards())
	yield(_barrier("next_shop"),"completed")
	if role=="host":
		menu._request_synced_shop_game_start(get_tree().current_scene,0)
	while get_tree().current_scene==null or get_tree().current_scene.filename!="res://main.tscn" or RunData.current_wave!=13:
		yield(get_tree().create_timer(.1),"timeout")
	_record("next",{"wave":RunData.current_wave,"level":RunData.players_data[1].current_level})
func _timeout():
	printerr("CAP_AUDIT_TIMEOUT ", role, " ", checkpoint)
	get_tree().quit(2)
func _barrier(label):
	checkpoint = label
	_write(role+"-"+label+".json", {})
	yield(_wait_file(("host" if role == "client" else "client")+"-"+label+".json"),"completed")
func _record(key, value):
	measurements[key] = value
	_write(role+"-observations.json", measurements)
func _find(scene):
	for n in spawner.enemies + spawner.bosses + spawner.neutrals:
		if is_instance_valid(n) and n.filename == scene and not n.dead:
			return n
	return null
func _wait_born(path):
	yield(get_tree(),"idle_frame")
	var end = OS.get_ticks_msec()+5000
	while not is_instance_valid(_find(path)) and OS.get_ticks_msec()<end:
		yield(get_tree().create_timer(.05),"timeout")
func _spawn(path, kind, offset):
	return spawner.spawn_entity(load(path), EntitySpawner.SpawnEntityArgs.new(spawner._zone_max_pos-offset,kind))
func _alive(n):
	return is_instance_valid(n) and not n.dead and n.is_inside_tree()
func _summarize_boss(n):
	if not _alive(n):
		return {"alive": false}
	return {"state":n._current_state, "transition":n.capybara_phase_transition.capybara_active,"hp":n.current_stats.health,"max":n.max_stats.health,"hurtbox_disabled":n._hurtbox.is_disabled()}
func _run():
	ProgressData.apply_settings()
	ProgressData.settings.pause_on_focus_lost = false
	session = get_tree().root.find_node("BrotatoOnlineSessionManager", true, false)
	menu = get_tree().root.find_node("BrotatoOnlineMenuSyncManager", true, false)
	get_tree().change_scene(MenuData.character_selection_scene if role == "host" else MenuData.title_screen_scene)
	yield(get_tree().create_timer(1),"timeout")
	if role == "host":
		session.create_session(false)
		_write("listening.json",{})
	else:
		yield(_wait_file("listening.json"),"completed")
		session.join_lan("127.0.0.1",int(OS.get_environment("TOWER_TEST_PORT")))
	while session.get_session_member_count() != 2:
		yield(get_tree().create_timer(.1),"timeout")
	if role == "host":
		yield(get_tree().create_timer(1),"timeout")
		var layout = CoopService.connected_players.duplicate(true)
		RunData.reset()
		RunData.set_player_count(2,true)
		RunData.set_coop_run(true)
		CoopService.connected_players = layout
		RunData.capybara_null_crystal = true
		for i in 2:
			RunData.add_character(load("res://items/characters/well_rounded/well_rounded_data.tres"),i)
			var weapon = GUN if i == 1 else "res://weapons/ranged/pistol/1/pistol_data.tres"
			if scenario == "audit-blood" and i == 1:
				weapon = "res://mods-unpacked/Dbear-Capybara/contents/weapons/blood_sword/1/blood_sword_1_data.tres"
			RunData.add_weapon(load(weapon),i,true)
		RunData.current_wave = 11
		if scenario == "audit-pickup-settlement":
			for item in ["free_rice", "piggy_burger"]:
				RunData.add_item(load("res://mods-unpacked/Dbear-Capybara/contents/items/" + item + "/" + item + "_data.tres"), 1)
		if scenario in ["prism", "prism-xp"]:
			for path in ["crystal_turret/crystal_turret_data.tres", "crystal_turret_charge/crystal_turret_charge_data.tres"]:
				RunData.add_item(load("res://mods-unpacked/Dbear-Capybara/contents/items/" + path), 1)
		if scenario.begins_with("phase_") or scenario.begins_with("lantern-") or scenario in ["baxia", "audit-boss-map"]:
			RunData.current_zone = 10
		ZoneService.set_current_zone(ZoneService.get_zone_data(RunData.current_zone).duplicate())
		ItemService.init_unlocked_pool()
		get_tree().change_scene("res://ui/menus/shop/coop_shop.tscn")
	checkpoint = "shop"
	while get_tree().current_scene == null or not get_tree().current_scene.has_method("_get_item_popup") or (role=="client" and menu._client_shop_intercept_key==""):
		yield(get_tree().create_timer(.1),"timeout")
	yield(_barrier("shop_ready"),"completed")
	if role=="host":
		menu._request_synced_shop_game_start(get_tree().current_scene,0)
	checkpoint="battle"
	while get_tree().current_scene == null or get_tree().current_scene.filename != "res://main.tscn":
		yield(get_tree().create_timer(.05),"timeout")
	main=get_tree().current_scene
	spawner=main._entity_spawner
	for player in main._players:
		player._hurtbox.disable()
		for w in player.current_weapons:
			w._current_cooldown=60000
	yield(get_tree().create_timer(1),"timeout")
	yield(_barrier("battle_ready"),"completed")
	var battle_start=OS.get_ticks_msec()
	previous_frame=OS.get_ticks_usec()
	if role=="host":
		main._wave_timer.start(80)
		if not scenario in ["prism", "prism-xp"]:
			spawner.set_physics_process(false)
	if scenario.begins_with("lantern-"):
		yield(_lantern(), "completed")
	elif scenario in ["furnace","furnace-guest"]:
		yield(_economy(),"completed")
	elif scenario=="baxia":
		yield(_baxia(),"completed")
	elif scenario=="ecology":
		yield(_ecology(),"completed")
	elif scenario in ["prism", "prism-xp"]:
		yield(_prism(),"completed")
	elif scenario=="prism-charge":
		yield(_charge(),"completed")
	elif scenario.begins_with("audit-"):
		yield(_audit(),"completed")
	elif scenario.begins_with("golden_toad") or scenario.begins_with("toad"):
		yield(_toad(),"completed")
	elif scenario.begins_with("phase_"):
		yield(_phase(),"completed")
	yield(_barrier("done"),"completed")
	previous_frame=0
	frame_times.sort()
	if not frame_times.empty():
		_record("frames", {"count":frame_times.size(),"p50_ms":frame_times[frame_times.size()/2]/1000.0,"p95_ms":frame_times[int(frame_times.size()*0.95)]/1000.0})
	_record("traffic",{"extra_json_bytes":session.encounter_bytes,"snapshot_frames":session.encounter_frames,"reliable_messages":session.encounter_messages,"furnace_updates":session.furnace_updates,"birth_flags":session.mutation_births,"battle_ms":OS.get_ticks_msec()-battle_start})
	print("ENCOUNTERS_RESULT ",role," PASS")
	get_tree().quit()

func _prism_owner_state():
	var key = Keys.generate_hash("item_cp_crystal_turret_0")
	var cores = 0
	var spent = 0
	for item in RunData.get_player_items_ref(1):
		if item.my_id == "item_crystal_turret_charge":
			cores += 1
		elif item.my_id == "item_used_crystal_turret_charge":
			spent += 1
	return {"level": RunData.players_data[1].current_level, "xp": RunData.players_data[1].current_xp,
		"tracked": RunData.tracked_item_effects[1].get(key).duplicate(), "cores": cores, "spent": spent,
		"stat": RunData.get_stat(Keys.generate_hash("capybara_crystal_turret_energy"), 1)}

func _prism_state(tower):
	var state = _prism_owner_state()
	state["owner"] = tower.player_index
	state["energy"] = tower.energy_bar.capybara_current_energy
	state["empty"] = tower.energy_bar.capybara_energy_empty_triggered
	if state["empty"]:
		state["can_fire"] = tower.should_shoot()
		state["beam_count"] = tower.capybara_projectiles.size()
	return state

func _observe_prism_credit(current_xp, _next_level, seat):
	if seat == 1 and prism_credit.empty() and RunData.get_player_level(seat) == 1 and is_equal_approx(current_xp, 9):
		prism_credit = {"level": 1, "xp": current_xp}

func _prism():
	var tower=null
	for i in 180:
		for n in spawner.structures:
			if is_instance_valid(n) and n.has_method("capybara_disabled_crystal_turret"):
				tower=n
				break
		if is_instance_valid(tower):
			break
		yield(get_tree().create_timer(.05),"timeout")
	_record("found",is_instance_valid(tower))
	if not is_instance_valid(tower):
		return
	var bar=tower.energy_bar
	bar.capybara_update_timer.stop()
	bar.capybara_energy_change_timer.stop()
	tower.global_position=main._players[1].global_position
	if scenario == "prism-xp":
		# Isolate tower XP from material drops and beam kills in a live wave.
		spawner.set_physics_process(false)
		tower.set_physics_process(false)
		tower.capybara_disabled_crystal_turret()
		for enemy in spawner.enemies.duplicate():
			if _alive(enemy):
				var args = Entity.DieArgs.new()
				args.cleaning_up = true
				enemy.die(args)
		yield(get_tree().create_timer(2.0), "timeout")
	_record("before",_prism_state(tower))
	if scenario == "prism-xp":
		# The first 16 XP reach level 1. The remaining 9 complete the tower's 25 XP.
		RunData.connect("xp_added", self, "_observe_prism_credit")
	yield(_barrier("prism_ready"),"completed")
	if role == "host":
		for i in 70:
			bar.capybara_update_energy_bar()
		if scenario == "prism-xp":
			_record("native_grant", _prism_owner_state())
	yield(get_tree().create_timer(1.4),"timeout")
	_record("drained",_prism_state(tower))
	yield(get_tree().create_timer(4),"timeout")
	_record("settled",_prism_state(tower))
	if scenario == "prism-xp":
		_record("credit", prism_credit)
		RunData.disconnect("xp_added", self, "_observe_prism_credit")
	yield(_next_wave(),"completed")
	_record("owner_next", _prism_owner_state())

func _charge():
	yield(_barrier("charge_ready"), "completed")
	main.capybara_spawn_consumable(spawner._zone_max_pos - Vector2(200, 170), [Keys.generate_hash("item_crystal_turret_charge")])
	yield(get_tree().create_timer(2.0), "timeout")
	var drops = []
	for node in main._consumables_container.get_children():
		if node.has_meta("friends_charge_id") or node.has_meta("friends_charge_replica"):
			drops.append(node)
	_record("ground", drops.size())
	yield(_barrier("charge_ground"), "completed")
	if role == "client" and drops.size() == 1:
		drops[0].pickup(1)
		drops[0].pickup(1)
	yield(get_tree().create_timer(2.2), "timeout")
	_record("awarded", _prism_owner_state())
	yield(_next_wave(), "completed")
	_record("owner_next", _prism_owner_state())

const LANTERN = ZONE + "enemies/sky_lantern/sky_lantern.tscn"
const LANTERN_BLAST = ZONE + "enemies/sky_lantern/sky_lantern_explosion.tscn"
var lantern_hits = []
var lantern_player_hits = []
var lantern_deaths = []
var lantern_blasts = 0

func _lantern_node(node):
	if node.filename == LANTERN_BLAST:
		lantern_blasts += 1

func _lantern_death(unit, _args):
	lantern_deaths.append([unit.capybara_damage_received, unit.capybara_last_player_index, round(unit.global_position.x), round(unit.global_position.y)])

func _lantern_hit(_unit, damage, _dir, _crit, _dodge, _protected, _armor, args, _type, _one):
	lantern_hits.append([damage, args.from_player_index])

func _lantern_player_hit(_unit, damage, _dir, _crit, _dodge, _protected, _armor, args, _type, _one):
	if is_instance_valid(args.from) and args.from.filename == LANTERN:
		lantern_player_hits.append(damage)

func _lantern():
	var near = scenario == "lantern-near"
	var player = main._players[0 if role == "host" else 1]
	# Wave initialization can refresh weapon cooldowns after the initial setup.
	# Only the explicitly fired food projectile should enter this experiment.
	for participant in main._players:
		for weapon in participant.current_weapons:
			weapon.set_physics_process(false)
			weapon._current_cooldown = 60000
	player.connect("took_damage", self, "_lantern_player_hit")
	get_tree().connect("node_added", self, "_lantern_node")
	if role == "host":
		var pos = spawner._zone_max_pos - Vector2(250, 250)
		spawner.spawn_entity_birth(SpawnRequest.new(EntityType.ENEMY, load(LANTERN), pos))
	yield(_wait_born(LANTERN), "completed")
	var unit = _find(LANTERN)
	unit.connect("died", self, "_lantern_death")
	unit.connect("took_damage", self, "_lantern_hit")
	unit._can_move = false
	if near:
		player._hurtbox.enable()
	yield(_barrier("lantern_born"), "completed")
	var id = unit.get_meta("brotato_online_net_id", "")
	if role == "host":
		id = session.get_parent().get_node("BrotatoOnlineNetIdRegistry").get_existing_net_id(unit)
	_record("id", id)
	if near:
		player.global_position = unit.global_position + Vector2(65, 0)
	_record("distance", player.global_position.distance_to(unit.global_position))
	if scenario == "lantern-guest-approach" and role == "client":
		# Birth-only enemies can wander apart. Only this peer sees the approach.
		unit.global_position = player.global_position + Vector2(65, 0)
	if role == "client" and scenario == "lantern-shot":
		var shot = player.current_weapons[0]._shooting_behavior.shoot_projectile()
		shot._hitbox.damage = unit.max_stats.health * 5
		var target = unit.get_node("Hurtbox/Collision").global_position
		shot.global_position += target - Vector2(48, 0) - shot._hitbox.global_position
		shot.velocity = Vector2.RIGHT * 600
		_record("projectile", shot.filename)
	if scenario == "lantern-burst" or (scenario == "lantern-host" and role == "host"):
		var args = TakeDamageArgs.new(player.player_index)
		args.from = player
		for _i in (40 if role == "client" else 1):
			unit.take_damage(3, args)
	var warning_frames = 0
	var last_charge = 0
	var last_warning_pos = []
	for _frame in 300:
		if _alive(unit):
			last_charge = max(last_charge, unit.capybara_damage_received)
			var warning = unit.get_node("danger")
			if unit.capybara_state == 1 and warning.is_visible_in_tree() and warning.modulate.a > .1:
				warning_frames += 1
				last_warning_pos = [round(unit.global_position.x), round(unit.global_position.y)]
		yield(get_tree(), "physics_frame")
	_record("warning_frames", warning_frames)
	_record("last_warning_pos", last_warning_pos)
	_record("live_charge", last_charge)
	_record("hits", lantern_hits)
	_record("player_hits", lantern_player_hits)
	_record("deaths", lantern_deaths)
	_record("blasts", lantern_blasts)
	_record("input_packets", session.lantern_packets)
	_record("gone", not is_instance_valid(unit) or (not unit.is_inside_tree() and not unit in spawner.enemies))
	yield(_next_wave(), "completed")

func _audit():
	if scenario == "audit-pickup-settlement":
		yield(_audit_pickup_settlement(), "completed")
		return
	if scenario == "audit-boss-map":
		for species in ["yinglong", "hanba"]:
			yield(_audit_map_attack(species), "completed")
		return
	if scenario == "audit-mussel":
		var path = ZONE + "enemies/freshwater_mussel/freshwater_mussel.tscn"
		if role == "host":
			for pos in [main._players[0].global_position + Vector2(75, 0), spawner._zone_max_pos - Vector2(150, 150)]:
				spawner.spawn_entity(load(path), EntitySpawner.SpawnEntityArgs.new(pos, EntityType.ENEMY))
		yield(_wait_born(path), "completed")
		# Both peers have more than ten native one-second ticks to reach the cap.
		yield(get_tree().create_timer(12.0), "timeout")
		for shell in spawner.enemies:
			if _alive(shell) and shell.filename == path:
				var near = shell.global_position.distance_to(main._players[0].global_position) < shell.capybara_close_distance
				_record("near" if near else "far", [shell.capybara_shell_closed, shell.capybara_armor_stacks, shell.current_stats.armor, shell._hitbox.active])
		return
	if scenario == "audit-lion":
		var path = ZONE + "elites/stone_lion/stone_lion.tscn"
		if role == "host":
			_spawn(path, EntityType.BOSS, Vector2(280, 180))
		yield(_wait_born(path), "completed")
		var lion = _find(path)
		yield(_barrier("lion_ready"), "completed")
		if role == "host":
			lion.current_target = main._players[1]
			lion._animation_player.play(lion.CAPYBARA_ATTACK_ANIMATION)
		var airborne = 0
		var disabled_while_airborne = 0
		var completed = 0
		for _i in 205:
			yield(get_tree(), "physics_frame")
			if lion.capybara_airborne:
				airborne += 1
				if not lion._hitbox.active:
					disabled_while_airborne += 1
			completed = max(completed, lion.capybara_attacks_completed)
		_record("slam", [airborne, disabled_while_airborne, completed])
		return
	if scenario == "audit-gatling":
		var weapon = main._players[1].current_weapons[0]
		var fruit = ItemService.get_element(ItemService.consumables, Keys.consumable_fruit_hash)
		_record("before", [weapon.current_stats.damage, weapon.capybara_bonus_damage])
		for stage in ["both", "client_only"]:
			if stage == "both" or role == "client":
				for _i in 6:
					var pos = spawner._zone_max_pos - Vector2(150, 150)
					main.spawn_consumable(fruit, pos, pos)
					yield(get_tree(), "idle_frame")
					for box in main._consumables.duplicate():
						if is_instance_valid(box) and box.consumable_data == fruit and not box.already_picked_up:
							box.pickup(1)
							break
			yield(_barrier(stage), "completed")
			yield(get_tree().create_timer(1.3), "timeout")
			_record(stage, [weapon.current_stats.damage, weapon.capybara_bonus_damage])
		return
	if scenario == "audit-blood":
		var bearer = main._players[1]
		var sword = bearer.current_weapons[0]
		_record("before", [sword.stat_to_add, sword.current_stats.damage])
		yield(_barrier("blood_ready"), "completed")
		if role == "client":
			var healed = 0
			for _i in 2:
				bearer.current_stats.health = 1
				healed += bearer.on_healing_effect(min(8, bearer.max_stats.health - 1))
			_record("actual_healing", healed)
		yield(get_tree().create_timer(1.4), "timeout")
		_record("healed", [sword.stat_to_add, sword.current_stats.damage, sword.capybara_healed_health])
		return
	if scenario == "audit-scorpion":
		var path = ZONE + "elites/demon_scorpion/demon_scorpion.tscn"
		if role == "host":
			_spawn(path, EntityType.BOSS, Vector2(300, 180))
		yield(_wait_born(path), "completed")
		var scorpion = _find(path)
		yield(_barrier("scorpion_ready"), "completed")
		if role == "host":
			scorpion._capybara_start_tail_attack(main._players[1].global_position)
		var peak = [0, 0]
		var warned_before_damage = false
		var impact = []
		for _i in 240:
			yield(get_tree(), "physics_frame")
			peak[0] = max(peak[0], scorpion.capybara_tail_projectiles.size())
			if scorpion.capybara_tail_warning.visible:
				peak[1] += 1
			if scorpion.capybara_tail_state == scorpion.CapybaraTailState.HIT_HOLD and not scorpion.capybara_tail_projectiles.empty():
				var tip = scorpion.capybara_tail_projectiles.back()
				if tip._hitbox.active:
					warned_before_damage = peak[1] > 0
					impact = [round(scorpion.capybara_tail_target_position.x),round(scorpion.capybara_tail_target_position.y),tip.get_damage()]
		_record("tail", peak)
		_record("impact", impact)
		_record("warned_before_damage", warned_before_damage)
		return
	if scenario == "audit-special":
		var item = Keys.generate_hash("item_goldfish_used")
		if role == "host":
			main.capybara_spawn_consumable(spawner._zone_max_pos - Vector2(220, 180), [item])
		yield(get_tree().create_timer(1.5), "timeout")
		var drops = []
		for drop in main._consumables:
			if is_instance_valid(drop) and drop.get_meta("capybara_special_item_id", -1) == item:
				drops.append(drop)
		_record("ground", drops.size())
		yield(_barrier("special_ground"), "completed")
		if role == "host" and not drops.empty():
			drops[0].pickup(1)
		yield(get_tree().create_timer(2), "timeout")
		var awarded = 0
		for held in RunData.get_player_items_ref(1):
			if held.my_id_hash == item:
				awarded += 1
		_record("awarded", awarded)
		return
	var ghost = scenario == "audit-ghost"
	var name = "bone_armored_ghost_tiger" if ghost else "peach_blossom_spirit"
	var path = ZONE + "enemies/" + name + "/" + name + ".tscn"
	if role == "host":
		_spawn(path, EntityType.ENEMY, Vector2(200, 170))
	yield(_wait_born(path), "completed")
	var enemy = _find(path)
	yield(get_tree().create_timer(2.3), "timeout")
	if ghost:
		_record("bound", enemy.capybara_summoned_ghosts.size())
		yield(_barrier("bound"), "completed")
		if role == "host" and not enemy.capybara_summoned_ghosts.empty():
			var minion = enemy.capybara_summoned_ghosts.values()[0]
			minion.take_damage(minion.max_stats.health * 5, TakeDamageArgs.new(0))
		yield(get_tree().create_timer(1.5), "timeout")
		_record("growth", [enemy.capybara_dead_ghost_count, enemy.capybara_growth_scale_multiplier, enemy.max_stats.health])
		yield(_barrier("guest_ghost"), "completed")
		if role == "client" and not enemy.capybara_summoned_ghosts.empty():
			var victim = enemy.capybara_summoned_ghosts.values()[0]
			victim.take_damage(victim.max_stats.health * 5, TakeDamageArgs.new(1))
		yield(get_tree().create_timer(2.0), "timeout")
		_record("guest_growth", [enemy.capybara_dead_ghost_count, enemy.capybara_summoned_ghosts.size(),enemy.max_stats.health])
	else:
		enemy.capybara_boost_timer.stop()
		enemy.capybara_is_boost_mode = true
		yield(_barrier("aura"), "completed")
		enemy._on_BoostTimer_timeout()
		yield(get_tree().create_timer(0.9), "timeout")
		_record("buff", [enemy.is_boosted, enemy.max_stats.health, enemy.current_stats.speed, enemy.current_stats.damage])
		if role == "host":
			spawner.spawn_entity(load(PREY), EntitySpawner.SpawnEntityArgs.new(enemy.global_position, EntityType.ENEMY))
		yield(_wait_born(PREY), "completed")
		var neighbor = _find(PREY)
		neighbor._hurtbox.disable()
		neighbor.connect("health_updated", self, "_observe_neighbor")
		for player in main._players:
			for weapon in player.current_weapons:
				weapon.set_physics_process(false)
		neighbor.current_stats.health = 1
		_record("before_heal", [neighbor.current_stats.health,neighbor.current_stats.armor])
		yield(_barrier("aura_heal"), "completed")
		if role == "host":
			neighbor.global_position = enemy.global_position
			enemy._on_BoostZone_body_entered(neighbor)
			enemy.capybara_is_boost_mode = false
			enemy._on_BoostTimer_timeout()
		yield(get_tree().create_timer(1.0), "timeout")
		_record("healed_neighbor", [neighbor.current_stats.health,neighbor.current_stats.armor])
		_record("heal_events", healed_samples)

func _pickup_rewards():
	var tracked = RunData.tracked_item_effects[1]
	return {"gold": RunData.get_player_gold(1), "luck": RunData.get_stat(Keys.stat_luck_hash, 1),
		"rice": tracked[Keys.generate_hash("item_cp_free_rice")], "burger": tracked[Keys.generate_hash("item_cp_piggy_burger")]}

func _audit_pickup_settlement():
	var fruit = ItemService.get_element(ItemService.consumables, Keys.consumable_fruit_hash)
	# Eliminate lottery variance so missed or duplicated cleanup rolls are visible.
	RunData.get_player_effect(Keys.generate_hash("capybara_stats_on_fruit"), 1)[0][3] = 100
	_record("initial", _pickup_rewards())
	var pos = spawner._zone_max_pos - Vector2(220, 220)
	for _i in 12:
		main.spawn_consumable(fruit, pos, pos)
	yield(get_tree().create_timer(.6), "timeout")
	yield(_barrier("pickup_ready"), "completed")
	var count = 0
	if role == "client":
		for drop in main._consumables.duplicate():
			if drop.consumable_data == fruit and drop.global_position.distance_to(pos) < 48 and count < 4:
				drop.pickup(1)
				count += 1
	_record("picked", count)
	_record("before_cleanup", _pickup_rewards())
	yield(_next_wave(), "completed")
	_record("next_rewards", _pickup_rewards())

func _audit_map_attack(species):
	var path = ZONE + "bosses/" + species + "/" + species + ".tscn"
	if role == "host":
		spawner.spawn_entity_birth(SpawnRequest.new(EntityType.BOSS, load(path), spawner._zone_max_pos - Vector2(350, 240)))
	yield(_wait_born(path), "completed")
	var boss = _find(path)
	var target_stage = 0 if species == "yinglong" else 1
	for stage in range(target_stage + 1):
		yield(_barrier(species + "_threshold_" + str(stage)), "completed")
		if role == "host":
			boss.take_damage(boss.max_stats.health, TakeDamageArgs.new(0))
		for _i in 450:
			yield(get_tree(), "physics_frame")
			if boss._current_state == stage and not boss.capybara_phase_transition.capybara_active:
				break
	_record(species + "_stage", boss._current_state)
	yield(_barrier(species + "_map_ready"), "completed")
	var scene = "yinglong_lightning" if species == "yinglong" else "hanba_fire_bar"
	var bullet_path = ZONE + "projectiles/" + scene + "/" + scene + ".tscn"
	var seen = {}
	var positions = []
	for shot in main._enemy_projectiles.get_children():
		seen[shot.get_instance_id()] = true
	if role == "host":
		boss.current_target = main._players[1]
		boss.shoot()
	for _i in 75:
		for shot in main._enemy_projectiles.get_children():
			if shot.filename == bullet_path and not seen.has(shot.get_instance_id()):
				seen[shot.get_instance_id()] = true
				positions.append([round(shot.global_position.x), round(shot.global_position.y),shot.get_damage()])
		yield(get_tree(), "physics_frame")
	_record(species + "_positions", positions)
	yield(_barrier(species + "_map_done"), "completed")
	if role == "host":
		var cleanup = Entity.DieArgs.new()
		cleanup.cleaning_up = true
		boss.die(cleanup)

func _toad_projectiles(toad):
	var rows = []
	for proj in main._enemy_projectiles.get_children():
		if proj is EnemyProjectile and proj._hitbox.from==toad:
			rows.append([int(round(proj.velocity.x)), int(round(proj.velocity.y)), proj._hitbox.damage])
	return rows

func _toad():
	var species = scenario.get_slice("-", 0)
	var path=ZONE+"enemies/"+species+"/"+species+".tscn"
	if role=="host":
		_spawn(path,EntityType.ENEMY,Vector2(350,180))
	yield(_wait_born(path),"completed")
	var frog=_find(path)
	_record("found",_alive(frog))
	yield(_barrier("toad_ready"),"completed")
	var guest_weapon = not (scenario.ends_with("-host") or scenario.ends_with("-full"))
	if scenario.ends_with("-mixed"):
		guest_weapon = role == "client"
	var incoming = main._players[1 if guest_weapon else 0].current_weapons[0]
	if (role == "client") == guest_weapon or scenario.ends_with("-burst"):
		var hits = 8 if scenario.ends_with("-burst") else 1
		var total = int(ceil(frog.max_stats.health * frog.capybara_damage_percent_per_projectile * 0.021))
		if scenario.ends_with("-mixed"):
			total = int(ceil(total / 2.0))
		if scenario.ends_with("-full"):
			total = int(ceil(frog.max_stats.health * frog.capybara_damage_percent_per_projectile * frog.capybara_max_projectiles_eaten / 100.0))
		for index in hits:
			var shot = incoming._shooting_behavior.shoot_projectile()
			shot._hitbox.damage = total / hits + (1 if index < total % hits else 0)
			frog._move_locked = false
			frog.hurt_area_entered_deferred(shot._hitbox)
	yield(_barrier("toad_hit"),"completed")
	if scenario.ends_with("-mixed"):
		# The second player's hit travels upstream and the combined count comes back
		# in a periodic snapshot. Observe the count during the actual eating phase.
		var start = OS.get_ticks_msec()
		for _frame in 90:
			if frog.projectiles_eaten == 2 and frog.capybara_is_eating:
				break
			yield(get_tree(), "physics_frame")
		_record("combined_after_hit_barrier_ms", OS.get_ticks_msec() - start)
	else:
		yield(get_tree().create_timer(.55),"timeout")
	_record("swallowed",{"count":frog.projectiles_eaten,"eating":frog.capybara_is_eating,"damage":frog.capybara_eaten_projectile_damage})
	_record("capacity", frog.capybara_max_projectiles_eaten)
	yield(_barrier("swallowed"), "completed")
	if scenario.ends_with("-death") and role == "client":
		frog.take_damage(frog.max_stats.health * 5, TakeDamageArgs.new(1))
	var peak = []
	for _i in 300:
		yield(get_tree(),"physics_frame")
		var shots = _toad_projectiles(frog)
		if shots.size() > peak.size():
			peak = shots
	_record("spit",{"enemy_projectiles":peak.size(), "shots":peak,"remaining":frog.projectiles_eaten if _alive(frog) else 0, "dead":not _alive(frog)})

func _baxia():
	var path=ZONE+"elites/baxia/baxia.tscn"
	if role=="host":
		spawner.spawn_entity_birth(SpawnRequest.new(EntityType.BOSS,load(path),spawner._zone_max_pos-Vector2(450,360)))
	yield(_wait_born(path),"completed")
	var boss=_find(path)
	_record("spawned",_alive(boss))
	yield(_barrier("elite_born"),"completed")
	var timeline=[]
	var locked = {}
	for i in 40:
		yield(get_tree().create_timer(.2),"timeout")
		if not _alive(boss):
			break
		timeline.append([i,boss.capybara_dive_state,boss.capybara_submerged,boss.capybara_warning.visible,boss._hurtbox.is_disabled()])
		if boss.capybara_dive_state == boss.CapybaraDiveState.LOCKED:
			var landing = boss.capybara_warning_position
			locked = {"seat": boss.capybara_warning_player.player_index, "x": int(landing.x), "y": int(landing.y),
				"hurtbox_disabled": boss._hurtbox.is_disabled(), "contact_disabled": not boss._hitbox.active}
	_record("timeline",timeline)
	_record("locked", locked)

func _economy():
	if role=="host":
		main._wave_timer.start(80)
		spawner.set_physics_process(false)
		_spawn(BASIN,EntityType.ENEMY,Vector2(200,180))
	yield(_wait_born(BASIN),"completed")
	var basin=_find(BASIN)
	if role=="host":
		main.spawn_gold(100,basin.global_position,0)
	yield(get_tree().create_timer(3.0),"timeout")
	_record("basin_fed",{"evolution":basin.evolution,"consumed":basin.gold_count,"hp":basin.current_stats.health})
	yield(_barrier("basin_fed"),"completed")
	if scenario=="furnace-guest":
		var last_hp=basin.current_stats.health
		var rollbacks=0
		if role=="client":
			for _i in 60:
				basin.take_damage(5,TakeDamageArgs.new(1))
				yield(get_tree(),"physics_frame")
				if basin.current_stats.health>last_hp:
					rollbacks+=1
				last_hp=basin.current_stats.health
		yield(_barrier("furnace_hit"),"completed")
		yield(get_tree().create_timer(2.5),"timeout")
		_record("furnace_hits",{"hp":basin.current_stats.health,"rollbacks":rollbacks})
	if (role=="client") == (scenario=="furnace-guest"):
		basin.take_damage(basin.max_stats.health*4,TakeDamageArgs.new(1 if role=="client" else 0))
	yield(get_tree().create_timer(1.5),"timeout")
	var dropped=null
	for n in main._consumables:
		if is_instance_valid(n) and n.filename==LOOT:
			dropped=n
	_record("basin_drop",{"alive":_alive(basin),"upgrade_loot":is_instance_valid(dropped),"guest_level":RunData.players_data[1].current_level})
	yield(_barrier("before_reward"),"completed")
	if role=="client" and is_instance_valid(dropped):
		dropped.pickup(1)
		dropped.pickup(1)
	yield(get_tree().create_timer(4.0),"timeout")
	_record("basin_credit",{"guest_level":RunData.players_data[1].current_level})
	yield(_next_wave(),"completed")

func _phase():
	for boss_id in [scenario.trim_prefix("phase_").replace("_guest","")]:
		var path=ZONE+"bosses/"+boss_id+"/"+boss_id+".tscn"
		if role=="host":
			_write("starting-boss-birth.json",{"scene":path,"zone":RunData.current_zone})
			var packed=load(path)
			_write("loaded-boss.json", {})
			spawner.spawn_entity_birth(SpawnRequest.new(EntityType.BOSS,packed,spawner._zone_max_pos-Vector2(350,240)))
		yield(_wait_born(path),"completed")
		var boss=_find(path)
		_record(boss_id+"_before",_summarize_boss(boss))
		yield(_barrier(boss_id+"_born"),"completed")
		if (role=="client") == scenario.ends_with("_guest"):
			boss.take_damage(boss.max_stats.health,TakeDamageArgs.new(1 if role=="client" else 0))
		yield(_barrier(boss_id+"_hit"),"completed")
		yield(get_tree().create_timer(.3),"timeout")
		_record(boss_id+"_early",_summarize_boss(boss))
		yield(get_tree().create_timer(.9),"timeout")
		_record(boss_id+"_mid",_summarize_boss(boss))
		yield(get_tree().create_timer(2.5),"timeout")
		_record(boss_id+"_after",_summarize_boss(boss))
		yield(_barrier(boss_id+"_done"),"completed")
		if role=="host":
			var cleanup=Entity.DieArgs.new()
			cleanup.cleaning_up=true
			boss.die(cleanup)

func _ecology():
	if role=="host":
		_spawn(TAO,EntityType.BOSS,Vector2(260,180))
		_spawn(PREY,EntityType.ENEMY,Vector2(320,180))
	yield(_wait_born(TAO),"completed")
	yield(_wait_born(PREY),"completed")
	var tao=_find(TAO)
	var prey=_find(PREY)
	_record("devour_before",{"count":tao.capybara_devoured_enemy_count,"prey":_alive(prey),"hp":tao.max_stats.health,"damage":tao.current_stats.damage,"speed":tao.current_stats.speed})
	yield(_barrier("devour_ready"),"completed")
	if role=="host":
		# Set up a charge collision; actual capture, devour, death and growth run in the native scripts.
		tao.capybara_is_charging=true
		tao.capybara_devour_area.emit_signal("body_entered",prey)
	yield(get_tree().create_timer(1.8),"timeout")
	_record("devour_after",{"count":tao.capybara_devoured_enemy_count,"prey":_alive(prey),"hp":tao.max_stats.health,"damage":tao.current_stats.damage,"speed":tao.current_stats.speed,"growth":tao.capybara_devour_damage_percent})
	var stat=Keys.generate_hash("stat_capybara_crystal")
	RunData.add_stat(stat,1000,0)
	var chance=Utils.capybara_get_factor(Utils.get_stat(stat,0),50.0)/100.0
	var specimen="res://entities/units/enemies/crash_zone/basic/chaser/chaser.tscn"
	yield(_barrier("mutation_ready"),"completed")
	if role=="host":
		for i in 40:
			var n=_spawn(specimen,EntityType.ENEMY,Vector2(180+(i%10)*35,90+(i/10)*45))
			if i==0 and not n.capybara_is_mutated:
				n._capybara_crystal_boost_enemy(1000)
	yield(get_tree().create_timer(1.4),"timeout")
	var rows={}
	var registry=get_tree().root.find_node("BrotatoOnlineNetIdRegistry",true,false)
	for n in spawner.enemies:
		if is_instance_valid(n) and n.filename==specimen and not n.dead:
			var key=registry.get_existing_net_id(n) if role=="host" else str(n.get_meta("brotato_online_net_id",""))
			rows[key]=[n.capybara_is_mutated,n._hurtbox.scale.x,n.current_stats.damage,n.max_stats.health,n.can_drop_loot]
	_record("crystal_mutation",{"crystal":Utils.get_stat(stat,0),"chance":chance,"rows":rows})
	yield(get_tree().create_timer(3.0),"timeout")
	var clones={}
	for n in spawner.enemies:
		if is_instance_valid(n) and n.filename==specimen and not n.dead and n.capybara_is_duplicated_enemy:
			var id=registry.get_existing_net_id(n) if role=="host" else str(n.get_meta("brotato_online_net_id",""))
			clones[id]=[n.capybara_is_mutated,n._hurtbox.scale.x,n.can_drop_loot]
	_record("clones",clones)
