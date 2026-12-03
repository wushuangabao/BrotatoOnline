extends "res://mods-unpacked/wushuangabao-BrotatoOnlineFriends/tests/meca_upgrade_lan.gd"

const CAP = "res://mods-unpacked/Dbear-Capybara/"
const Refine = preload("res://mods-unpacked/Dbear-Capybara/effects/capybara_dragon_refine_effect.gd")
const CHASER = "res://entities/units/enemies/crash_zone/basic/chaser/chaser.tscn"
const BABY = "res://entities/units/enemies/crash_zone/basic/baby_alien/baby_alien.tscn"
const TURRET = "res://items/all/00_base_game/turret/turret_effect_1.tres"
var checkpoint = "join"
var whale_damage = 0

func _timeout():
	printerr("COMPANIONS_TIMEOUT ", role, " ", checkpoint)
	get_tree().quit(2)

func _inventory():
	var result = []
	for index in 2:
		var weapons = []
		for weapon in RunData.get_player_weapons_ref(index):
			weapons.append([weapon.my_id, weapon.tier])
		result.append({"weapons": weapons, "points": Refine.total_count(index), "engineering": RunData.get_stat(Keys.stat_engineering_hash, index), "speed": RunData.get_stat(Keys.structure_attack_speed_hash, index), "branch": Refine.count(index, Refine.Branch.ENGINEERING)})
	return result

func _setup():
	var layout = CoopService.connected_players.duplicate(true)
	RunData.reset()
	RunData.set_player_count(2, true)
	RunData.set_coop_run(true)
	CoopService.connected_players = layout
	RunData.capybara_null_crystal = true
	RunData.add_character(load(CAP + "contents/characters/daji_the_celestial_fox/Daji_data.tres"), 0)
	RunData.add_character(load(CAP + "contents/characters/zhao_zilong/zhao_zilong_data.tres"), 1)
	for index in 2:
		RunData.add_weapon(load("res://weapons/ranged/pistol/1/pistol_data.tres"), index, true)
	RunData.add_weapon(load("res://weapons/melee/wrench/2/wrench_2_data.tres"), 1, true)
	for _i in range(RunData.get_nb_item(Keys.generate_hash("item_foxfire"), 0), 2):
		RunData.add_item(load(CAP + "contents/items/fox_fire/fox_fire_data.tres"), 0)
	RunData.add_item(load(CAP + "contents/items/holy_sword_of_judge_ment/holy_sword_of_judgement_data.tres"), 1)
	RunData.add_item(load(CAP + "contents/items/blue_whale/blue_whale_data.tres"), 0)
	var flag = load(CAP + "contents/items/soul_flag/soul_flag_data.tres").duplicate()
	flag.effects = flag.effects.duplicate()
	for i in flag.effects.size():
		if flag.effects[i].get("soul_mode") == 0:
			flag.effects[i] = flag.effects[i].duplicate()
			flag.effects[i].value = 0
	RunData.add_item(flag, 1)
	ZoneService.set_current_zone(ZoneService.get_zone_data(RunData.current_zone).duplicate())
	ItemService.init_unlocked_pool()
	get_tree().change_scene("res://ui/menus/shop/coop_shop.tscn")

func _battle():
	var scene = get_tree().current_scene
	return is_instance_valid(scene) and scene.filename == "res://main.tscn"

func _actors(main):
	var actors = []
	for node in main._entities_container.get_children():
		if node.get("dead") == true or node.is_queued_for_deletion():
			continue
		if node.has_meta("capybara_bound_soul_owner"):
			var charm = main._capybara_soul_flag_controller._get_charm_behavior(node)
			actors.append("soul:%s:%s:%s:%s" % [node.filename.get_file(), node.get_meta("capybara_bound_soul_owner"), charm.charmed_by_player_index, node._hitbox.collision_layer])
		elif node.has_method("capybara_get_beam_muzzle"):
			actors.append("dragon:%s:%s:%s" % [node.player_index, node._owner_player.player_index, node._engineering])
		elif node.filename.ends_with("/fox_fire.tscn"):
			actors.append("fox:%s:%s:%s" % [node.player_index, node._hitbox.from.player_index, node._hitbox.burning_data.damage])
		elif node.filename.ends_with("/holy_sword.tscn"):
			actors.append("sword:%s:%s" % [node.player_index, node._hitbox.from.player_index])
		elif node.filename.ends_with("/blue_whale.tscn"):
			actors.append("whale:%s:%s" % [node.player_index, node.capybara_structures_spawned])
		elif node is Turret:
			actors.append("turret:%s" % node.player_index)
		elif node.filename.ends_with("/god_of_death.tscn"):
			actors.append("reaper:%s:%s:%s" % [node.player_index, node._owner.player_index, node.weapons.size()])
	actors.sort()
	return actors

func _combat(main):
	var result = {"whale": whale_damage}
	for node in main._entities_container.get_children():
		if not is_instance_valid(node) or node.get("dead") == true:
			continue
		var box = null
		var key = ""
		# Drive real contact on a fresh, identical target on each peer.
		var target = load(BABY).instance()
		if node.filename.ends_with("/fox_fire.tscn"):
			key = "fox"
			box = node._hitbox
		elif node.filename.ends_with("/holy_sword.tscn"):
			key = "sword"
			box = node._hitbox
		elif node is Turret:
			key = "turret"
			var bullet = node._spawn_projectile(node._muzzle.global_position)
			if is_instance_valid(bullet) and bullet._hitbox.from == node:
				box = bullet._hitbox
		elif node.filename.ends_with("/god_of_death.tscn") and not node.weapons.empty():
			key = "reaper"
			var weapon = node.weapons[0]
			node.capybara_refresh_scythe_before_attack(weapon)
			box = weapon._hitbox
			box.enable()
		elif node.has_meta("capybara_bound_soul_owner"):
			key = node.filename.get_file()
			box = node._hitbox
		elif node.has_method("capybara_get_beam_muzzle") and node._engineering:
			key = "dragon"
		else:
			target.free()
			continue
		main.add_entity(target)
		target.init(main._entity_spawner._zone_min_pos, main._entity_spawner._zone_max_pos, main._players, main._entity_spawner)
		target.global_position = node.global_position + Vector2(100, 0)
		target.current_stats.health = 1000
		target.max_stats.health = 1000
		if key == "dragon":
			node._shoot_engineering_bolt(target)
			for projectile in main._player_projectiles.get_children():
				if projectile.filename.ends_with("/zhao_zilong_dragon_soul_beam.tscn") and projectile._hitbox.from == node:
					box = projectile._hitbox
		if is_instance_valid(box):
			box.crit_chance = 0
			target.hurt_area_entered_deferred(box)
			result[key] = 1000 - target.current_stats.health
		target.queue_free()
	return result

func _on_projectile(node):
	if node is PlayerProjectile and node.filename.ends_with("/blue_whale_accelerator_projectile.tscn"):
		call_deferred("_measure_whale_hit", weakref(node))

func _measure_whale_hit(ref):
	var shot = ref.get_ref()
	if not is_instance_valid(shot) or not _battle() or not is_instance_valid(shot._hitbox.from) or shot._hitbox.from.player_index != 0:
		return
	var main = get_tree().current_scene
	var target = load(BABY).instance()
	main.add_entity(target)
	target.init(main._entity_spawner._zone_min_pos, main._entity_spawner._zone_max_pos, main._players, main._entity_spawner)
	target.current_stats.health = 1000
	target.max_stats.health = 1000
	shot._hitbox.crit_chance = 0
	target.hurt_area_entered_deferred(shot._hitbox)
	whale_damage = max(whale_damage, 1000 - target.current_stats.health)
	target.queue_free()

func _run():
	get_tree().connect("node_added", self, "_on_projectile")
	ProgressData.apply_settings()
	ProgressData.settings.pause_on_focus_lost = false
	get_tree().root.set_meta("brotato_online_local_input_device_mode", "keyboard")
	session = get_tree().root.find_node("BrotatoOnlineSessionManager", true, false)
	menu = get_tree().root.find_node("BrotatoOnlineMenuSyncManager", true, false)
	get_tree().change_scene(MenuData.character_selection_scene if role == "host" else MenuData.title_screen_scene)
	yield(get_tree().create_timer(1), "timeout")
	if role == "host":
		session.create_session(false)
		_write("listening.json", {})
	else:
		yield(_wait_file("listening.json"), "completed")
		session.join_lan("127.0.0.1", 27462)
	while session.get_session_member_count() < 2:
		yield(get_tree().create_timer(0.1), "timeout")
	if role == "host":
		yield(get_tree().create_timer(1), "timeout")
		_setup()
	checkpoint = "shop setup"
	while not is_instance_valid(get_tree().current_scene) or not get_tree().current_scene.has_method("_get_item_popup") or (role == "client" and (menu._client_shop_intercept_key == "" or not menu._get_trusted_shop_sync().owns(1) or RunData.get_player_weapons_ref(1).size() < 2)):
		yield(get_tree().create_timer(0.1), "timeout")
	var shop = get_tree().current_scene
	if role == "client":
		yield(get_tree().create_timer(0.5), "timeout")
		var before = _inventory()
		var element = null
		for candidate in menu._get_shop_inventory_elements(shop, 1, true):
			if candidate.item.my_id.begins_with("weapon_wrench"):
				element = candidate
		_check(is_instance_valid(element), "guest owns tier II wrench")
		Utils.focus_player_control(element, 1, Utils.get_focus_emulator(1))
		yield(get_tree(), "idle_frame")
		FocusEmulatorSignal.set_expected_control(element, 1)
		shop._popup_manager._on_element_pressed(element)
		var button = shop._get_item_popup(1).find_node("CapybaraDragonRefineButton", true, false)
		checkpoint = "refinement button"
		while not is_instance_valid(button) or not button.is_visible_in_tree():
			yield(get_tree().create_timer(0.05), "timeout")
			button = shop._get_item_popup(1).find_node("CapybaraDragonRefineButton", true, false)
		button.emit_signal("button_down")
		button.emit_signal("pressed")
		var after = _inventory()
		_check(var2str(after[0]) == var2str(before[0]) and after[1].points == 2 and after[1].branch == 2 and after[1].weapons.size() == before[1].weapons.size()-1 and after[1].engineering > before[1].engineering and after[1].speed > before[1].speed, "only guest consumes the wrench and gains both permanent stats")
		_write("pressed.json", after)
	else:
		yield(_wait_file("pressed.json"), "completed")
	yield(get_tree().create_timer(2), "timeout")
	var inventory = _inventory()
	_write(role + "-shop.json", inventory)
	if role == "host":
		yield(_wait_file("client-shop.json"), "completed")
		menu._request_synced_shop_game_start(shop, 0)
	for visit in 2:
		whale_damage = 0
		checkpoint = "battle " + str(visit)
		while not _battle():
			yield(get_tree().create_timer(0.1), "timeout")
		var main = get_tree().current_scene
		yield(get_tree().create_timer(1.0), "timeout")
		if role == "client" and visit == 0:
			for node in main._entities_container.get_children():
				if node.filename.ends_with("/holy_sword.tscn"):
					node.queue_free()
					print("COMPANIONS_RESYNC removed guest sword")
					break
		if role == "host" and visit == 0:
			var controller = main._capybara_ensure_soul_flag_controller()
			var effect = load(CAP + "contents/items/soul_wheat/soul_wheat_effect_0.tres")
			main._players[1]._capybara_spawn_pets(main._players[1].global_position, 1, effect.scene, effect)
			var source = load(CHASER).instance()
			# Invoke the native permanent capture path without waiting for a random elite.
			controller._capture_boss(RunData.get_player_item(Keys.generate_hash("item_cp_soul_flag"), 1), source, 1)
			source.free()
			controller._show_soul_warning(BABY, main._players[0].global_position, 0, true)
			for node in main._entities_container.get_children():
				if node.filename.ends_with("/fox_fire.tscn"):
					var hit = Hitbox.new()
					for _i in 3:
						node._on_Hurtbox_area_entered(hit)
					hit.free()
					break
		if role == "host":
			checkpoint = "blue whale"
			var whale = null
			while not is_instance_valid(whale):
				for pet in main._entity_spawner.pets:
					if pet.has_method("_capybara_spawn_turrets_from_materials"):
						whale = pet
				yield(get_tree().create_timer(0.05), "timeout")
			whale.capybara_turret_effects = [load(TURRET)]
			whale.capybara_max_structures = 1
			whale.capybara_absorbed_materials = whale.capybara_materials_needed
			whale._capybara_spawn_turrets_from_materials()
			var args = EntitySpawner.SpawnEntityArgs.new(whale.global_position + Vector2(300,0), EntityType.ENEMY)
			var target = main._entity_spawner.spawn_entity(load(CHASER), args)
			target.current_stats.health = 1000
			target.max_stats.health = 1000
			yield(get_tree().create_timer(1.5), "timeout")
			whale._capybara_shoot(target)
			_write("volley-" + str(visit) + ".json", {})
		else:
			yield(_wait_file("volley-" + str(visit) + ".json"), "completed")
		yield(get_tree().create_timer(3), "timeout")
		# Sample the scythe at exactly 40 owner kills. Freeze the host counter
		# through this checkpoint so game speed and enemy RNG cannot move the
		# reference between the two damage measurements.
		var counter = null
		for node in main._entities_container.get_children():
			if node.has_method("capybara_update_value") and node._owner.player_index == 1:
				counter = node
		if role == "host":
			counter._owner.disconnect("capybara_player_killed_enemy", counter, "capybara_update_value")
			RunData.capybara_killed_enemies[1] = 40
			_write("kills-" + str(visit) + ".json", {})
		else:
			yield(_wait_file("kills-" + str(visit) + ".json"), "completed")
			checkpoint = "host kill count"
			while RunData.capybara_killed_enemies[1] != 40:
				yield(get_tree().create_timer(0.05), "timeout")
		var actors = _actors(main)
		var damage = _combat(main)
		_check(var2str(_inventory()) == var2str(inventory), "shop weapon, permanent stats and branch counts persist into battle")
		var bound = []
		for effect in RunData.get_player_item(Keys.generate_hash("item_cp_soul_flag"), 1).effects:
			if effect.get("soul_mode") == 2:
				bound.append(effect.soul_scene_path)
		_check(bound.size() == 1 and bound[0] == CHASER, "guest flag carries exactly one persistent soul")
		print("COMPANIONS_BATTLE ", role, " ", visit, " ", actors, " ", damage)
		var foxes = 0
		for actor in actors:
			if actor.begins_with("fox:0:0:"):
				foxes += 1
		_check(actors.size() == (9 if visit == 0 else 7) and actors.count("dragon:1:1:True") == 1 and foxes == 2 and actors.has("sword:1:1") and actors.has("turret:0") and actors.has("whale:0:1"), "companion owners and counts")
		for key in ["fox", "sword", "whale", "turret", "dragon", "chaser.tscn"]:
			_check(damage.get(key, 0) > 0, "contact damage " + key)
		if visit == 0:
			_check(damage.get("reaper", 0) >= 120, "reaper scythe scales from its owner's 40 kills")
			_check(damage.get("baby_alien.tscn", 0) > 0, "temporary summon deals damage")
		var fox_key = Keys.generate_hash("character_Daji")
		var fox_stat = RunData.get_player_effect(Keys.generate_hash("foxfire_block"), 0)[0][0]
		var blocks = RunData.tracked_item_effects[0][fox_key]
		_check(blocks >= 1, "three host blocks award the fox stat on both peers")
		var point = "battle" if visit == 0 else "next"
		_write(role + "-" + point + ".json", {"inventory": _inventory(), "actors": actors, "damage": damage, "bound": bound, "kills": RunData.capybara_killed_enemies[1], "fox_rewards": blocks, "fox_stat": RunData.get_stat(fox_stat, 0), "wave": RunData.current_wave})
		if role == "host":
			yield(_wait_file("client-" + point + ".json"), "completed")
			counter._owner.connect("capybara_player_killed_enemy", counter, "capybara_update_value")
		if visit == 1:
			break
		if role == "host":
			main._wave_timer.start(1.5)
		checkpoint = "shop between battles"
		while not is_instance_valid(get_tree().current_scene) or not get_tree().current_scene.has_method("_get_shop_items_container"):
			yield(get_tree().create_timer(0.1), "timeout")
		_write(role + "-returned.json", {})
		if role == "host":
			yield(_wait_file("client-returned.json"), "completed")
			menu._request_synced_shop_game_start(get_tree().current_scene, 0)
	print("COMPANIONS_RESULT ", role, " ", "PASS" if failures == 0 else "FAIL")
	get_tree().quit(0 if failures == 0 else 1)
