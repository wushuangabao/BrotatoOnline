extends "res://mods-unpacked/wushuangabao-BrotatoOnlineFriends/tests/meca_upgrade_lan.gd"

# Two independent retail peers. Enter via the normal shop transition, shorten
# the combat timer and use only the local seat's actual Mod UI buttons.
var fantasy = OS.get_environment("BROTATO_TEST_JOBS") == "1"
var capy = OS.get_environment("BROTATO_TEST_REALMS") == "1"
var scenario = OS.get_environment("BROTATO_TEST_REWARD_CASE")
var recovery = scenario == "lan-capy-recovery"
var skip_job = scenario == "lan-fantasy-skip"
var sage = scenario == "lan-fantasy-sage"
var lost_join = scenario == "lan-mixed-four-rejoin"
var four = scenario == "lan-mixed-four" or lost_join
var crystals = scenario == "lan-all-rewards"
var player_count = 4 if four else 2
var local_seats = []
var hid_realm = false
var stale = {}
var main
var checkpoint = "connect"
var picked_job = ""
var picked_stats = []
var clicked = {}
var next_click = 0
var initial_wave = 1 if sage else (10 if skip_job else 5)
var seat = 0
var choices = {}
var log_state = ""

func _check(ok: bool, label: String):
	print("WAVE_CHOICES_LAN_", "PASS" if ok else "FAIL", ": ", role, " ", label)
	if not ok:
		failures += 1

func _timeout():
	printerr("WAVE_CHOICES_LAN_FAIL: ", role, " timeout ", checkpoint, " ", log_state, " inputs=", clicked)
	get_tree().quit(2)

func _barrier(label):
	checkpoint = label
	_write(role + "-" + label + ".json", {})
	yield(_wait_file(("host" if role == "client" else "client") + "-" + label + ".json"), "completed")

func _connect_peers():
	ProgressData.apply_settings()
	ProgressData.settings.pause_on_focus_lost = false
	ProgressData.settings.on_lost_focus = 0
	seat = 0 if role == "host" else player_count - 1
	local_seats = [seat]
	if four:
		local_seats = [0, 1] if role == "host" else [2, 3]
	for device in range(2 if four else (1 if role == "client" and (recovery or skip_job) else 0)):
		Input.joy_connection_changed(device, true, "Wave Pad", "030000005e0400008e02000014010000")
	if capy:
		ProgressData.set_dlc_stat_selected("capybara_cultivation", true)
		ProgressData.set_dlc_stat_selected("capybara_crystal", crystals)
	var root = get_tree().root
	session = root.find_node("BrotatoOnlineSessionManager", true, false)
	menu = root.find_node("BrotatoOnlineMenuSyncManager", true, false)
	var port = int(OS.get_environment("BROTATO_TEST_PORT"))
	root.find_node("BrotatoOnlineModSettingsManager", true, false).set_lan_host_port(port)
	get_tree().change_scene(MenuData.character_selection_scene if role == "host" else MenuData.title_screen_scene)
	yield(get_tree().create_timer(1), "timeout")
	var slots = root.find_node("BrotatoOnlineOnlinePlayerSlotManager", true, false)
	if role == "host":
		if four:
			get_tree().current_scene._play_mode_init(RunData.PlayMode.COOP, false)
			yield(_pad(0, 0.9), "completed")
			yield(_pad(1, 0.9), "completed")
		session.create_session(false)
		_write("listening.json", {})
	else:
		yield(_wait_file("listening.json"), "completed")
		session.join_lan("127.0.0.1", port)
		if four:
			while get_tree().current_scene == null or get_tree().current_scene.filename != MenuData.character_selection_scene or slots.get_local_player_indices() != [2]:
				yield(get_tree().create_timer(0.1), "timeout")
			yield(get_tree().create_timer(0.7), "timeout")
			yield(_pad(1, 0.9), "completed")
	if four:
		checkpoint = "fourth seat"
		while RunData.get_player_count() != 4:
			yield(get_tree().create_timer(0.1), "timeout")
		_check(slots.get_local_player_indices() == local_seats, "two local seats per peer")
		if lost_join:
			var attempts = session.probe_join_attempts
			if role == "client":
				_check(attempts >= 2, "recovered lost fourth seat request")
			yield(get_tree().create_timer(1.4), "timeout")
			_check(session.probe_join_attempts == attempts, "confirmed seat stopped retrying")
			yield(_barrier("seat-confirmed"), "completed")
	while session.get_session_member_count() != player_count:
		yield(get_tree().create_timer(0.1), "timeout")
	if role == "host":
		yield(get_tree().create_timer(1), "timeout")
		var layout = CoopService.connected_players.duplicate(true)
		RunData.reset()
		RunData.set_player_count(player_count, true)
		RunData.set_coop_run(true)
		CoopService.connected_players = layout

func _run():
	yield(_connect_peers(), "completed")
	if role == "host":
		for i in player_count:
			var character = "res://items/characters/well_rounded/well_rounded_data.tres"
			if sage and i == 1:
				character = "res://mods-unpacked/YokoAndCave-Fantasy/content/characters/sage/sage_data.tres"
			RunData.add_character(load(character), i)
			RunData.add_weapon(load("res://weapons/ranged/pistol/1/pistol_data.tres"), i, true)
			if capy and _rank(i) > 0:
				RunData.add_stat(Keys.generate_hash("stat_capybara_cultivation"), _rank(i) * (-5 if four and i == 3 else 5), i)
		if not sage:
			RunData.current_wave = initial_wave - 1
		ZoneService.set_current_zone(ZoneService.get_zone_data(RunData.current_zone).duplicate())
		ItemService.init_unlocked_pool()
		if sage:
			get_tree().change_scene(MenuData.difficulty_selection_scene)
			yield(get_tree().create_timer(1.0), "timeout")
			var inventory = get_tree().current_scene._get_inventories()[0]
			inventory.emit_signal("element_pressed", inventory.get_child(0))
		else:
			get_tree().change_scene("res://ui/menus/shop/coop_shop.tscn")
	yield(_enter_battle("first"), "completed")
	main = get_tree().current_scene
	print("WAVE_START ", role, " ", RunData.current_wave, " ", _state())
	_check(RunData.current_wave == initial_wave, "native wave for job selection")
	if fantasy:
		_check(main._fantasy_job_icons.size() == (1 if sage else player_count), "correct number of job offers")
	if capy:
		_check(not RunData.capybara_is_cultivation_disabled(), "cultivation enabled")
	for player in main._players:
		player._hurtbox.disable()
		for weapon in player.current_weapons:
			weapon._current_cooldown = 60000
	if role == "host":
		main._entity_spawner.set_physics_process(false)
		main._wave_timer.start(60)
	yield(_barrier("battle_ready"), "completed")
	if role == "host":
		if not recovery and not sage:
			main.on_levelled_up(player_count - 1)
		if crystals:
			for i in player_count:
				main.capybara_queue_crystal_upgrade(i, true)
		main._wave_timer.start(3)
	checkpoint = "end of wave"
	while not _in_shop():
		yield(get_tree().create_timer(0.1), "timeout")
	main = null
	var state = _state()
	print("WAVE_SHOP ", role, " ", state)
	_check(session.get_session_member_count() == player_count, "all seats connected")
	if fantasy:
		if sage and role == "host":
			_check(not clicked.has("job") and state["0"].jobs.empty(), "no host job on the guest Sage's wave")
		elif skip_job and role == "client":
			_check(clicked.has("job") and state["1"].jobs.empty(), "skipped job did not grant effects")
		else:
			_check(picked_job != "" and state[str(seat)].jobs.has(picked_job), "chosen job applied")
		for i in player_count:
			var skipped = (skip_job and i == 1) or (four and i in [1, 2]) or (sage and i == 0)
			_check(state[str(i)].count == (0 if skipped else 1), "correct number of jobs for P" + str(i + 1))
	if capy:
		_check(picked_stats.size() == _rank(seat), "one stat per breakthrough")
		for i in player_count:
			_check(state[str(i)].claimed == _rank(i), "realm claims persisted for P" + str(i + 1))
			_check(state[str(i)].strengthened == (_rank(i) > 0), "correct character for P" + str(i + 1))
		for picked in picked_stats:
			var stat = ItemService.get_stat(int(picked.get_slice("_stat_", 1)))
			_check(is_instance_valid(stat) and state[str(seat)].gains.has(stat.stat_name), "selected stat applied to the right character")
		if recovery and role == "client":
			_check(hid_realm and clicked.has("stale"), "guest-only offer recovered and stale click ignored")
	if crystals:
		_check(clicked.has("crystal") and state["0"].rejected and state["1"].path == 1, "crystal decisions after breakthroughs")
	if role == "client" and not recovery and not sage:
		_check(clicked.has("ordinary"), "ordinary upgrade completed")
	_write(role + "-shop.json", state)
	yield(_enter_battle("second"), "completed")
	_check(RunData.current_wave == initial_wave + 1, "next combat started")
	var again = _state()
	_check(JSON.print(state) == JSON.print(again), "rewards persisted across shop")
	_write(role + "-result.json", {"shop": state, "battle": again, "offers": choices})
	yield(_barrier("done"), "completed")
	print("WAVE_CHOICES_LAN_RESULT: ", role, " ", "PASS" if failures == 0 else "FAIL")
	get_tree().quit(0 if failures == 0 else 1)

func _rank(index: int) -> int:
	if four:
		return 1 if index in [0, 3] else 0
	return index if recovery else index + 1

func _in_shop() -> bool:
	var scene = get_tree().current_scene
	return is_instance_valid(scene) and scene.has_method("_get_item_popup") and (role == "host" or menu._client_shop_intercept_key != "")

func _enter_battle(label: String):
	if not sage or label != "first":
		checkpoint = label + " shop"
		while not _in_shop():
			yield(get_tree().create_timer(0.1), "timeout")
		yield(_barrier(label + "-ready"), "completed")
		if role == "host":
			_check(menu._request_synced_shop_game_start(get_tree().current_scene, 0), label + " start requested")
	checkpoint = label + " battle"
	while not is_instance_valid(get_tree().current_scene) or get_tree().current_scene.filename != "res://main.tscn":
		yield(get_tree().create_timer(0.05), "timeout")

func _state() -> Dictionary:
	var result = {}
	for index in RunData.get_player_count():
		var data = RunData.players_data[index]
		var entry = {}
		if fantasy:
			entry["jobs"] = []
			for job in data.jobs.values():
				entry.jobs.append(job.my_id)
			entry.jobs.sort()
			entry["count"] = data.effects.get(Keys.generate_hash("fantasy_job_count"), 0)
		if capy:
			entry["claimed"] = int(RunData.tracked_item_effects[index].get(Keys.generate_hash("capybara_realm_claimed"), 0))
			entry["strengthened"] = is_instance_valid(data.capybara_realm_base_character)
			entry["cultivation"] = RunData.get_stat(Keys.generate_hash("stat_capybara_cultivation"), index)
			entry["character"] = []
			entry["gains"] = {}
			for effect in RunData.get_player_character(index).effects:
				entry.character.append([effect.key, effect.value])
				if effect.get_id() == "stat_gains_modifications":
					for stat_name in effect.stats_modified:
						entry.gains[stat_name] = data.effects[Keys.generate_hash("gain_" + stat_name)]
		if crystals:
			entry["rejected"] = not RunData.get_player_effect(Keys.generate_hash("capybara_crystal_null"), index).empty()
			entry["path"] = ItemService.capybara_crystal_path(index)
		result[str(index)] = entry
	return result

func _press(key: String, button, emulator = null):
	if clicked.has(key) or not button.is_visible_in_tree() or button.disabled:
		return
	clicked[key] = true
	print("WAVE_CLICK ", role, " ", key)
	next_click = OS.get_ticks_msec() + 550
	if emulator == null:
		button.emit_signal("pressed")
		return
	Utils.focus_player_control(button, seat, emulator)
	yield(get_tree().create_timer(0.12), "timeout")
	_check(emulator.focused_control == button, "controller focus on " + key)
	_pad(0, 0.08)

func _pad(device: int, hold: float):
	var event = InputEventJoypadButton.new()
	event.device = device
	event.button_index = JOY_XBOX_A
	event.pressed = true
	Input.parse_input_event(event)
	yield(get_tree().create_timer(hold), "timeout")
	event.pressed = false
	Input.parse_input_event(event)
	yield(get_tree().create_timer(0.18), "timeout")

func _jobs() -> bool:
	for selection in main._pause_menu.get_parent().get_children():
		if not selection.has_method("_on_decided") or not selection.visible:
			continue
		for panel in selection._players.get_children():
			var index = panel._player_index
			var offers = []
			for button in panel._options.get_children():
				for handler in button.get_signal_connection_list("pressed"):
					if handler.method == "_decide":
						offers.append(handler.binds[0].my_id)
			choices["jobs" + str(index)] = offers
			if not local_seats.has(index) and not panel._decided:
				if not panel._skip.disabled or not panel._options.get_child(0).disabled:
					_check(false, "remote job controls must stay disabled")
			elif four and index != seat and not panel._decided:
				_press("skip secondary", panel._skip)
			elif index == seat and not panel._decided and not clicked.has("job"):
				if skip_job and role == "client":
					_press("job", panel._skip, panel.focus_emulator)
				else:
					picked_job = offers[0]
					_press("job", panel._options.get_child(0))
		_trace("jobs " + str(choices) + " waiting " + str(selection._remaining))
		return true
	return false

func _trace(state: String):
	if state != log_state:
		log_state = state
		print("WAVE_UI ", role, " ", state)

func _process(_delta):
	if not is_instance_valid(main) or main != get_tree().current_scene or OS.get_ticks_msec() < next_click:
		return
	if fantasy and _jobs():
		return
	var ui = main._coop_upgrades_ui
	if not ui.visible:
		return
	var pane = ui._get_player_container(seat)
	var cards = pane._get_upgrade_uis()
	var ids = []
	for card in cards:
		if card.visible and is_instance_valid(card.upgrade_data):
			ids.append(card.upgrade_data.my_id)
	_trace("upgrade " + str([ui._player_is_choosing, pane._level, ids, pane._button_pressed, pane.get_meta("bo_confirmed_reward_mode", "")]))
	if not ui._player_is_choosing[seat] or not pane._upgrades_container.is_visible_in_tree() or ids.empty() or pane._button_pressed:
		return
	if role == "client" and pane.get_meta("bo_confirmed_reward_mode", "") != "upgrade":
		return
	if crystals and pane.capybara_is_crystal_choice:
		if role == "host" and pane.get("_capybara_online_reject_active"):
			_press("crystal", pane._reroll_button)
		elif role == "client" and pane.has_meta("capybara_crystal_offer"):
			for card in cards:
				if card.visible and card.upgrade_data.upgrade_id == "upgrade_cp_crystal_turret":
					_press("crystal", card.button)
	elif capy and ids[0].begins_with("upgrade_capybara_realm_"):
		if ids[0].ends_with("_character"):
			if recovery and not hid_realm:
				hid_realm = true
				ui.hide()
				return
			if recovery:
				stale = {"msg_type": "run_page_action_sync", "action_type": "upgrade_select",
					"screen": "progression_upgrade", "player_index": seat, "target": "upgrade_0",
					"upgrade_index": 0, "upgrade_id_hash": cards[0].upgrade_data.upgrade_id_hash,
					"capybara_realm_offer": pane.get_meta("capybara_realm_offer", "")}
			_press(ids[0], cards[0].button, pane.focus_emulator if recovery else null)
		else:
			var picker = pane._capybara_realm_stat_picker
			if not is_instance_valid(picker) or not picker.is_visible_in_tree():
				_trace("missing realm picker " + str(ids))
				return
			if recovery and not clicked.has("stale"):
				clicked["stale"] = true
				_check(stale.get("capybara_realm_offer", "") != pane.get_meta("capybara_realm_offer", ""), "stat picker has a new offer")
				session.send_menu_message_to_host(stale)
				next_click = OS.get_ticks_msec() + 650
				return
			var key = "stat" + str(pane._level)
			if clicked.has(key):
				return
			_check(ids.size() == 4 and not pane._reroll_button.visible, "native stat picker with four options and no reroll")
			picked_stats.append(ids[seat])
			_press(key, picker._choices[seat], pane.focus_emulator if recovery else null)
	else:
		_press("ordinary", cards[0].button)
