extends "res://mods-unpacked/wushuangabao-BrotatoOnlineFriends/tests/meca_upgrade_lan.gd"

const ZONE = "res://mods-unpacked/Dbear-Capybara/contents/zones/saint_world_zone/zone_1_data.tres"
var mixed = OS.get_environment("CAPYBARA_DECISION") == "saint-mixed"
var checkpoint = "boot"
var slots
var indices
var confirmed = {}


func _timeout():
	var scene = get_tree().current_scene
	printerr("SAINT_TIMEOUT ", role, " ", checkpoint, " ", scene.filename if scene else "", " ", CoopService.connected_players, " confirmed=", confirmed)
	get_tree().quit(2)

func _press(device, hold = 0.1):
	var event
	if device == 7:
		event = InputEventKey.new()
		event.scancode = KEY_ENTER
	else:
		event = InputEventJoypadButton.new()
		event.device = 0 if device == 6 else device
		event.button_index = JOY_XBOX_A
	event.pressed = true
	Input.parse_input_event(event)
	yield(get_tree().create_timer(hold), "timeout")
	event.pressed = false
	Input.parse_input_event(event)
	yield(get_tree().create_timer(0.18), "timeout")

func _at(path):
	var scene = get_tree().current_scene
	return is_instance_valid(scene) and scene.filename == path

func _barrier(label):
	_write(role + "-" + label, {})
	yield(_wait_file(("client" if role == "host" else "host") + "-" + label), "completed")

func _pick(screen):
	var scene = get_tree().current_scene
	for idx in indices:
		var target = null
		if screen == "character":
			target = menu._find_element_by_item_id(scene, idx, "character_well_rounded", true)
		else:
			for tile in scene._get_inventories()[idx].get_children():
				if tile.item != null and not tile.item.is_locked and not tile.is_special:
					target = tile
					break
		_check(is_instance_valid(target), screen + " option " + str(idx))
		Utils.focus_player_control(target, idx)
	yield(_barrier(screen), "completed")
	yield(get_tree().create_timer(0.4), "timeout")
	for idx in indices:
		yield(_press(CoopService.get_remapped_player_device(idx)), "completed")

func _move_right(device, active):
	var event
	if device == 7:
		event = InputEventKey.new()
		event.scancode = KEY_D
		event.physical_scancode = KEY_D
		event.pressed = active
	else:
		event = InputEventJoypadMotion.new()
		event.device = 0 if device == 6 else device
		event.axis = JOY_AXIS_0
		event.axis_value = 1.0 if active else 0.0
	Input.parse_input_event(event)

func _verify_movement():
	var players = get_tree().current_scene._players
	yield(get_tree().create_timer(2.0), "timeout")
	for idx in range(4):
		var start_x = players[idx].global_position.x
		yield(_barrier("move-start-" + str(idx)), "completed")
		if indices.has(idx):
			var device = CoopService.get_remapped_player_device(idx)
			_move_right(device, true)
			yield(get_tree().create_timer(0.75), "timeout")
			_move_right(device, false)
		yield(_barrier("move-end-" + str(idx)), "completed")
		yield(get_tree().create_timer(0.3), "timeout")
		var offset = players[idx].global_position.x - start_x
		_check(offset > 10, "P" + str(idx + 1) + " moved right on " + role + " delta=" + str(offset))

func _run():
	ProgressData.apply_settings()
	ProgressData.settings.pause_on_focus_lost = false
	ProgressData.settings.on_lost_focus = 0
	var root = get_tree().root
	session = root.find_node("BrotatoOnlineSessionManager", true, false)
	menu = root.find_node("BrotatoOnlineMenuSyncManager", true, false)
	slots = root.find_node("BrotatoOnlineOnlinePlayerSlotManager", true, false)
	var port = 59145 if mixed else 59144
	root.find_node("BrotatoOnlineModSettingsManager", true, false).set_lan_host_port(port)
	for device in range(1 if mixed else 2):
		Input.joy_connection_changed(device, true, "Test Pad", "030000005e0400008e02000014010000")
	var extra = 7 if mixed else 1
	indices = [0, 1] if role == "host" else [2, 3]
	checkpoint = "join"
	if role == "host":
		get_tree().change_scene(MenuData.character_selection_scene)
		yield(get_tree().create_timer(1), "timeout")
		get_tree().current_scene._play_mode_init(RunData.PlayMode.COOP, false)
		yield(_press(6, 0.9), "completed")
		yield(_press(extra, 0.9), "completed")
		session.create_session(false)
		_write("listening.json", {})
	else:
		yield(_wait_file("listening.json"), "completed")
		session.join_lan("127.0.0.1", port)
		while not _at(MenuData.character_selection_scene) or slots.get_local_player_indices() != [2]:
			yield(get_tree().create_timer(0.1), "timeout")
		yield(get_tree().create_timer(0.7), "timeout")
		yield(_press(extra, 0.9), "completed")
	while RunData.get_player_count() != 4:
		yield(get_tree().create_timer(0.1), "timeout")
	yield(get_tree().create_timer(1), "timeout")
	_check(slots.get_local_player_indices() == indices, "four seats")
	for i in range(2):
		_check(CoopService.get_remapped_player_device(indices[i]) == ([6,extra][i]), "local device " + str(i))
	var zone = load(ZONE)
	if role == "host":
		get_tree().current_scene._setup_zone(zone.my_id)
	checkpoint = "characters"
	yield(_pick("character"), "completed")
	while not _at(MenuData.weapon_selection_scene):
		yield(get_tree(), "idle_frame")
	yield(get_tree().create_timer(1), "timeout")
	checkpoint = "weapons"
	yield(_pick("weapon"), "completed")
	while not _at(MenuData.difficulty_selection_scene):
		yield(get_tree(), "idle_frame")
	yield(_barrier("difficulty"), "completed")
	if role == "host":
		yield(get_tree().create_timer(1), "timeout")
		var tile = get_tree().current_scene._get_inventories()[0].get_child(0)
		Utils.focus_player_control(tile, 0)
		yield(_press(6), "completed")
	checkpoint = "first wave"
	while not _in_battle():
		yield(get_tree(), "idle_frame")
	yield(get_tree().create_timer(1), "timeout")
	var main = get_tree().current_scene
	_check(main._players.size() == 4 and ZoneService.current_zone.my_id == zone.my_id and RunData.current_zone == zone.my_id, "four players in saint world")
	yield(_barrier("battle"), "completed")
	if role == "host":
		main._wave_timer.start(4.0)
	checkpoint = "settlement"
	while _in_battle():
		var ui = main._coop_upgrades_ui
		for idx in indices:
			var panel = ui._get_player_container(idx)
			if panel._upgrades_container.is_visible_in_tree() and panel.capybara_is_crystal_choice and not confirmed.has(idx):
				Utils.focus_player_control(panel.capybara_reject_crystal, idx, panel.focus_emulator)
				yield(get_tree().create_timer(0.15), "timeout")
				yield(_press(CoopService.get_remapped_player_device(idx)), "completed")
				confirmed[idx] = true
			elif panel._upgrades_container.is_visible_in_tree() and not panel.capybara_is_crystal_choice:
				Utils.focus_player_control(panel._get_upgrade_uis()[0].button, idx, panel.focus_emulator)
				yield(_press(CoopService.get_remapped_player_device(idx)), "completed")
		yield(get_tree().create_timer(0.12), "timeout")
	while not _at(RunData.get_shop_scene_path()):
		yield(get_tree(), "idle_frame")
	checkpoint = "ready"
	yield(get_tree().create_timer(1), "timeout")
	_check(confirmed.size() == 2, "both local crystal choices")
	for idx in indices:
		Utils.focus_player_control(get_tree().current_scene._get_go_button(idx), idx)
		yield(get_tree().create_timer(0.15), "timeout")
		yield(_press(CoopService.get_remapped_player_device(idx)), "completed")
	while not _in_battle() or RunData.current_wave != 2:
		yield(get_tree(), "idle_frame")
	_check(get_tree().current_scene._players.size() == 4 and slots.get_local_player_indices() == indices and ZoneService.current_zone.my_id == zone.my_id, "wave two roster and zone")
	checkpoint = "battle movement"
	yield(_verify_movement(), "completed")
	_write(role + "-next.json", [RunData.current_wave, RunData.current_zone, get_tree().current_scene._players.size()])
	yield(_barrier("done"), "completed")
	print("SAINT_FOUR_RESULT ", role, " ", "PASS" if failures == 0 else "FAIL")
	get_tree().quit(0 if failures == 0 else 1)

func _in_battle() -> bool:
	return _at("res://main.tscn")
