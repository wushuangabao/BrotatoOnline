extends "res://mods-unpacked/wushuangabao-BrotatoOnlineFriends/tests/meca_upgrade_lan.gd"

const FAN = "character_wushuangabao_nwtl_fan_jue_yun"
const PAWS = "paws_n_claws"
var slots
var expected_seat = -1


func _check(ok: bool, label: String) -> void:
	print("CHARACTER_ITEM_SET_LAN_", "PASS" if ok else "FAIL", ": ", role, " ", label)
	if not ok:
		failures += 1


func _turn_paws(on: bool):
	var bar = get_tree().current_scene._item_set_bar
	for i in range(bar._updates.size()):
		if bar._updates[i] is UpdateData and bar._updates[i].id == PAWS:
			var button = bar._buttons[i]
			_check(not button.disabled, "host can change Paws & Claws")
			button.set_pressed_no_signal(on)
			button.emit_signal("toggled", on)
			return
	_check(false, "Paws & Claws button exists")


func _check_evolution_toggle(enabled: bool):
	var marker = "evolution-" + str(enabled)
	if role == "host":
		var bar = _character_scene()._item_set_bar
		var index = bar._updates.find("evolution")
		_check(index >= 0 and not bar._buttons[index].disabled, "host can toggle evolution without changing its item set")
		if index >= 0:
			bar._buttons[index].set_pressed_no_signal(enabled)
			bar._buttons[index].emit_signal("toggled", enabled)
		_write(marker + ".json", {})
	else:
		yield(_wait_file(marker + ".json"), "completed")
	var deadline = OS.get_ticks_msec() + 4500
	while OS.get_ticks_msec() < deadline:
		var droid = menu._find_element_by_item_id(_character_scene(), expected_seat, "character_droid")
		if ProgressData.is_evolution_active() == enabled and RunData.active_dlc_stats.has("evolution") == enabled and (droid != null) == enabled:
			break
		yield(get_tree().create_timer(0.04), "timeout")
	var available = menu._find_element_by_item_id(_character_scene(), expected_seat, "character_droid") != null
	_check(ProgressData.has_item_set("primal_dread") and ProgressData.is_evolution_active() == enabled and RunData.active_dlc_stats.has("evolution") == enabled and available == enabled, "host evolution setting and Droid selection agree: " + str(enabled))
	_write(role + "-" + marker + ".json", {})
	yield(_wait_file(("client" if role == "host" else "host") + "-" + marker + ".json"), "completed")


func _character_scene():
	var scene = get_tree().current_scene
	# Scene changes can leave the previous scene queued for deletion while the guest joins.
	if is_instance_valid(scene) and not scene.is_queued_for_deletion() and str(scene.filename) == MenuData.character_selection_scene:
		return scene
	return null


func _fan_element():
	var scene = _character_scene()
	if scene == null or expected_seat < 0:
		return null
	return menu._find_element_by_item_id(scene, expected_seat, FAN, true)


func _matches(enabled: bool) -> bool:
	var scene = _character_scene()
	if scene == null:
		return false
	var tile = _fan_element()
	if tile == null or not tile.is_visible_in_tree() or tile.is_special == enabled:
		return false
	var selectable = menu._find_element_by_item_id(scene, expected_seat, FAN) != null
	return selectable == enabled and ProgressData.has_item_set(PAWS) == enabled and RunData.active_update_data_ids.has(PAWS) == enabled


func _wait_set(label: String, enabled: bool, limit_seconds: float):
	var deadline = OS.get_ticks_msec() + int(limit_seconds * 1000)
	while not _matches(enabled) and OS.get_ticks_msec() < deadline:
		yield(get_tree().create_timer(0.03), "timeout")
	var tile = _fan_element()
	var item = tile.item.my_id if tile != null and tile.item != null else null
	_check(_matches(enabled), label + " tile and inventory state matches host setting")
	_write(role + "-" + label + ".json", {
		"paws_active": ProgressData.has_item_set(PAWS),
		"tile_item": item,
		"tile_special": tile.is_special if tile != null else null,
		"seat": expected_seat,
		"ticks": OS.get_ticks_msec()
	})
	yield(get_tree(), "idle_frame")


func _ready_with_fan(seat: int) -> bool:
	var scene = _character_scene()
	if scene == null or not scene._has_player_selected[seat]:
		return false
	var hero = scene._player_characters[seat]
	return hero != null and str(hero.my_id) == FAN


func _press_key():
	var e = InputEventJoypadButton.new()
	e.device = 0
	e.button_index = JOY_XBOX_A
	e.pressed = true
	Input.parse_input_event(e)
	yield(get_tree().create_timer(0.15), "timeout")
	e.pressed = false
	Input.parse_input_event(e)
	yield(get_tree().create_timer(0.1), "timeout")


func _press_fan() -> void:
	var tile = _fan_element()
	_check(tile != null, "Fan tile can be targeted")
	if tile != null:
		var emulator = Utils.get_focus_emulator(expected_seat)
		Utils.focus_player_control(tile, expected_seat, emulator)
		yield(get_tree().create_timer(0.13), "timeout")
		_check(emulator.focused_control == tile, "confirm targets Fan's tile")
		yield(_press_key(), "completed")
	else:
		yield(get_tree(), "idle_frame")


func _run():
	ProgressData.apply_settings()
	Input.joy_connection_changed(0, true, "ProbePad A", "030000005e0400008e02000014010000")
	ProgressData.settings.pause_on_focus_lost = false
	ProgressData.settings.on_lost_focus = 0
	var root = get_tree().root
	session = root.find_node("BrotatoOnlineSessionManager", true, false)
	menu = root.find_node("BrotatoOnlineMenuSyncManager", true, false)
	slots = root.find_node("BrotatoOnlineOnlinePlayerSlotManager", true, false)
	var port = int(OS.get_environment("BROTATO_TEST_PORT"))
	root.find_node("BrotatoOnlineModSettingsManager", true, false).set_lan_host_port(port)
	var test_stats = ProgressData.VERSION == "1.2.0.5"
	if test_stats:
		var droid = load("res://items/characters/droid/droid_data.tres")
		if not ProgressData.characters_unlocked.has(droid.my_id_hash):
			ProgressData.characters_unlocked.append(droid.my_id_hash)
		if not ProgressData.available_dlc_ids.has("primal_dread"):
			ProgressData.available_dlc_ids.append("primal_dread")
		ProgressData.set_item_set_selected("primal_dread", true)
		ProgressData.set_dlc_stat_selected("evolution", role == "host")
	if role == "host":
		ProgressData.set_item_set_selected(PAWS, true)
		RunData.reset()
	_write(role + "-booted.json", {})
	yield(_wait_file(("client" if role == "host" else "host") + "-booted.json"), "completed")
	if role == "host":
		get_tree().change_scene(MenuData.character_selection_scene)
		yield(get_tree().create_timer(0.6), "timeout")
		get_tree().current_scene._play_mode_init(RunData.PlayMode.COOP, false)
		yield(_press_key(), "completed")
		session.create_session(false)
		_write("listening.json", {})
	else:
		yield(_wait_file("listening.json"), "completed")
		session.join_lan("127.0.0.1", port)
	var deadline = OS.get_ticks_msec() + 14000
	var locals = slots.get_local_player_indices()
	while OS.get_ticks_msec() < deadline:
		if session.get_session_member_count() == 2 and RunData.get_player_count() == 2 and not locals.empty() and _character_scene() != null:
			break
		yield(get_tree().create_timer(0.05), "timeout")
		locals = slots.get_local_player_indices()
	expected_seat = 0 if role == "host" else 1
	_check(session.get_session_member_count() == 2 and RunData.get_player_count() == 2 and locals == [expected_seat] and _character_scene() != null, "two peers entered native character selection")
	yield(_wait_set("initial", true, 5.0), "completed")
	var other_role = "client" if role == "host" else "host"
	yield(_wait_file(other_role + "-initial.json"), "completed")
	if test_stats:
		yield(_check_evolution_toggle(false), "completed")
		yield(_check_evolution_toggle(true), "completed")
	if role == "host":
		_turn_paws(false)
		_write("host-toggled-off.json", {})
	else:
		yield(_wait_file("host-toggled-off.json"), "completed")
	yield(_wait_set("disabled", false, 2.0), "completed")
	if role == "client":
		yield(_press_fan(), "completed")
		_check(_character_scene() != null and not _character_scene()._has_player_selected[1], "guest confirm cannot select Fan while disabled")
		_write("client-pressed.json", {})
	else:
		yield(_wait_file("client-pressed.json"), "completed")
		_check(_character_scene() != null and not _character_scene()._has_player_selected[1], "host still sees the guest as unconfirmed")
		_turn_paws(true)
		_write("host-toggled-on.json", {})
	if role == "client":
		yield(_wait_file("host-toggled-on.json"), "completed")
	yield(_wait_set("reenabled", true, 2.0), "completed")
	yield(_wait_file(other_role + "-reenabled.json"), "completed")
	if role == "client":
		yield(_press_fan(), "completed")
	deadline = OS.get_ticks_msec() + 4 * 1000
	while not _ready_with_fan(1) and OS.get_ticks_msec() < deadline:
		yield(get_tree().create_timer(0.03), "timeout")
	_check(_ready_with_fan(1), "guest confirms Fan after re-enabling")
	_write(role + "-fan-ready.json", {})
	if role == "host":
		yield(_wait_file("client-fan-ready.json"), "completed")
		yield(_press_fan(), "completed")
	deadline = OS.get_ticks_msec() + 6 * 1000
	while OS.get_ticks_msec() < deadline:
		var scene = get_tree().current_scene
		if is_instance_valid(scene) and str(scene.filename).ends_with("/weapon_selection.tscn"):
			break
		yield(get_tree().create_timer(0.05), "timeout")
	var final_scene = get_tree().current_scene
	var final_screen = str(final_scene.filename) if is_instance_valid(final_scene) else ""
	var heroes = []
	for seat in range(RunData.get_player_count()):
		var hero = RunData.get_player_character(seat)
		heroes.append(str(hero.my_id) if hero != null else "")
	_check(final_screen.ends_with("/weapon_selection.tscn") and heroes == [FAN, FAN], "both Fan selections advance together to weapon selection")
	_write(role + "-result.json", {"screen": final_screen, "heroes": heroes})
	yield(_wait_file(other_role + "-result.json"), "completed")
	print("CHARACTER_ITEM_SET_LAN_RESULT: ", role, " ", "PASS" if failures == 0 else "FAIL")
	get_tree().quit(0 if failures == 0 else 1)
