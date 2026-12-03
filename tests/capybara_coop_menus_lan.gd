extends "res://mods-unpacked/wushuangabao-BrotatoOnlineFriends/tests/meca_upgrade_lan.gd"

var checkpoint = "join"

func _timeout():
	printerr("COOP_MENUS_TIMEOUT ", role, " ", checkpoint, " roster=", CoopService.connected_players)
	get_tree().quit(2)

func _press(device: int, button: int = JOY_XBOX_A, hold: float = 0.1):
	var event = InputEventJoypadButton.new()
	event.device = device
	event.button_index = button
	event.pressed = true
	Input.parse_input_event(event)
	yield(get_tree().create_timer(hold), "timeout")
	event.pressed = false
	Input.parse_input_event(event)
	yield(get_tree().create_timer(0.15), "timeout")

func _in_scene(path: String) -> bool:
	var scene = get_tree().current_scene
	return is_instance_valid(scene) and scene.filename == path

func _pick(index: int, device: int, id: String):
	var tile = menu._find_element_by_item_id(get_tree().current_scene, index, id, true)
	Utils.focus_player_control(tile, index)
	yield(get_tree().create_timer(0.2), "timeout")
	yield(_press(device), "completed")

func _run():
	ProgressData.apply_settings()
	ProgressData.settings.pause_on_focus_lost = false
	ProgressData.settings.on_lost_focus = 0
	Input.joy_connection_changed(0, true, "Pad A", "030000005e0400008e02000014010000")
	if role == "client":
		Input.joy_connection_changed(1, true, "Pad B", "030000005e0400008e02000014010000")
	var root = get_tree().root
	session = root.find_node("BrotatoOnlineSessionManager", true, false)
	menu = root.find_node("BrotatoOnlineMenuSyncManager", true, false)
	var slots = root.find_node("BrotatoOnlineOnlinePlayerSlotManager", true, false)
	root.find_node("BrotatoOnlineModSettingsManager", true, false).set_lan_host_port(59129)
	if role == "host":
		get_tree().change_scene(MenuData.character_selection_scene)
		yield(get_tree().create_timer(1), "timeout")
		session.create_session(false)
		_write("listening.json", {})
	else:
		yield(_wait_file("listening.json"), "completed")
		session.join_lan("127.0.0.1", 59129)
		while not _in_scene(MenuData.character_selection_scene) or slots.get_local_player_indices() != [1]:
			yield(get_tree().create_timer(0.1), "timeout")
		yield(get_tree().create_timer(0.5), "timeout")
		yield(_press(1, JOY_XBOX_A, 0.9), "completed")
	while RunData.get_player_count() != 3:
		yield(get_tree().create_timer(0.1), "timeout")
	yield(get_tree().create_timer(0.5), "timeout")
	var scene = get_tree().current_scene
	_check(slots.get_local_player_indices() == ([0] if role == "host" else [1, 2]), "host P1, client P2 and P3")
	checkpoint = "client picks first"
	if role == "client":
		# Replay the late outer notification with the two local device entries.
		scene._on_connected_players_updated([CoopService.connected_players[1], CoopService.connected_players[2]], false)
		_check(RunData.get_player_count() == 3, "late local roster update preserves the host seat")
		yield(_pick(1, 0, "character_well_rounded"), "completed")
		yield(_pick(2, 1, "character_brawler"), "completed")
	while not (scene._has_player_selected[1] and scene._has_player_selected[2]):
		yield(get_tree().create_timer(0.1), "timeout")
	if role == "client":
		scene._selections_completed_timer.start(0.1)
	yield(get_tree().create_timer(0.7), "timeout")
	_check(_in_scene(MenuData.character_selection_scene) and not scene._has_player_selected[0], "both client picks wait for host")
	var panels = scene._get_panels()
	_check(panels[0].is_visible_in_tree() and panels[1].is_visible_in_tree() and panels[2].is_visible_in_tree(), "three occupied character panels")
	_write(role + "-characters.json", [scene._player_characters[1].my_id, scene._player_characters[2].my_id])
	checkpoint = "weapon selection"
	if role == "host":
		yield(_wait_file("client-characters.json"), "completed")
		yield(_pick(0, 0, "character_well_rounded"), "completed")
	while not _in_scene(MenuData.weapon_selection_scene):
		yield(get_tree().create_timer(0.1), "timeout")
	_write(role + "-weapons.json", {})
	if role == "host":
		yield(_wait_file("client-weapons.json"), "completed")
		var pistol = load("res://weapons/ranged/pistol/1/pistol_data.tres")
		for idx in range(3):
			RunData.add_weapon(pistol, idx, true)
		RunData.add_weapon(pistol, 2, true)
		ItemService.init_unlocked_pool()
		get_tree().change_scene(RunData.get_shop_scene_path())
	checkpoint = "shop"
	while not _in_scene(RunData.get_shop_scene_path()):
		yield(get_tree().create_timer(0.1), "timeout")
	var shop = get_tree().current_scene
	if role == "client":
		while not menu._get_trusted_shop_sync().owns(2):
			yield(get_tree().create_timer(0.1), "timeout")
		var gear = shop._get_gear_container(2)
		Utils.focus_player_control(gear.weapons_container.get_element(0), 2)
		yield(get_tree().create_timer(0.2), "timeout")
		yield(_press(1), "completed")
		var popup = shop._get_item_popup(2)
		_check(popup._focused and popup._combine_button.is_visible_in_tree(), "client opened weapon popup")
		Utils.focus_player_control(popup._combine_button, 2)
		yield(get_tree().create_timer(0.1), "timeout")
		yield(_press(1), "completed")
		yield(get_tree().create_timer(0.4), "timeout")
		var emulator = Utils.get_focus_emulator(2)
		var control = emulator.focused_control
		print("COOP_MENUS_COMBINE focus=", control, " visible=", control.is_visible_in_tree() if is_instance_valid(control) else false, " modal=", popup._focused, " weapons=", gear.weapons_container.get_element_count())
		_check(is_instance_valid(control) and control.is_visible_in_tree() and not popup._focused, "live focus after combine")
		yield(_press(1, JOY_DPAD_UP), "completed")
		_check(is_instance_valid(emulator.focused_control) and emulator.focused_control != control, "controller navigation after combine")
		Utils.focus_player_control(shop._get_go_button(2), 2)
		yield(get_tree().create_timer(0.1), "timeout")
		yield(_press(1), "completed")
	checkpoint = "combine and ready"
	while not shop._player_pressed_go_button[2]:
		yield(get_tree().create_timer(0.1), "timeout")
	var weapons = RunData.get_player_weapons(2)
	_check(weapons.size() == 1 and weapons[0].my_id == "weapon_pistol_2", "P3 combined once")
	_write(role + "-combined.json", [weapons[0].my_id, shop._player_pressed_go_button[2]])
	yield(_wait_file(("host" if role == "client" else "client") + "-combined.json"), "completed")
	print("COOP_MENUS_RESULT ", role, " ", "PASS" if failures == 0 else "FAIL")
	get_tree().quit(0 if failures == 0 else 1)
