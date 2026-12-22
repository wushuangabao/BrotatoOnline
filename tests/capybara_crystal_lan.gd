extends "res://mods-unpacked/wushuangabao-BrotatoOnlineFriends/tests/meca_upgrade_lan.gd"

var decision = OS.get_environment("CAPYBARA_DECISION")
var pressed = false
var main = null
var checkpoint = "startup"
var recorded_offer = false
var picked_normal_upgrade = false
var hid_crystal_panel = false

# In 2.1.5 the online rejection is rendered by the native reroll button.
# Earlier builds create a dedicated button instead.
func _reject_button(pane: Node):
	if pane.get("_capybara_online_reject_active"):
		return pane._reroll_button
	return pane.get("capybara_reject_crystal")

func _confirm_crystal(button: Control, container: Node) -> void:
	if role == "host":
		button.emit_signal("pressed")
		return
	Utils.focus_player_control(button, 1, container.focus_emulator)
	yield(get_tree().create_timer(0.15), "timeout")
	_check(container.focus_emulator.focused_control == button, "client can focus its crystal decision")
	var event = InputEventJoypadButton.new()
	event.device = 0
	event.button_index = JOY_XBOX_A
	event.pressed = true
	Input.parse_input_event(event)
	yield(get_tree().create_timer(0.1), "timeout")
	event.pressed = false
	Input.parse_input_event(event)

func _timeout():
	var scene = get_tree().current_scene
	printerr("CRYSTAL_TIMEOUT ", role, " ", checkpoint, " scene=", scene.filename if is_instance_valid(scene) else "", " wave=", RunData.current_wave)
	get_tree().quit(2)

func _state() -> Dictionary:
	var result = {}
	for index in range(2):
		var items = []
		for item in RunData.get_player_items(index):
			items.append(item.my_id)
		items.sort()
		result[str(index)] = {"items": items, "path": ItemService.capybara_crystal_path(index),
			"null_effect": RunData.get_player_effect(Keys.generate_hash("capybara_crystal_null"), index),
			"turret_level": RunData.get_player_effect(Keys.generate_hash("capybara_crystal_turret_level"), index),
			"crystal": RunData.get_stat(Keys.generate_hash("stat_capybara_crystal"), index)}
	return result

func _process(_delta):
	if not is_instance_valid(main) or not is_instance_valid(main._coop_upgrades_ui):
		return
	var ui = main._coop_upgrades_ui
	var guest = ui._get_player_container(1)
	if decision == "reject" and role == "client" and not picked_normal_upgrade and guest._upgrades_container.is_visible_in_tree() and guest.get_meta("bo_confirmed_reward_mode", "") == "upgrade" and not guest.capybara_is_crystal_choice:
		picked_normal_upgrade = true
		guest._get_upgrade_uis()[0].button.emit_signal("pressed")
		return
	if ui.visible and guest.capybara_is_crystal_choice and not recorded_offer and (role == "host" or guest.has_meta("capybara_crystal_offer")):
		recorded_offer = true
		var cards = []
		for card in guest._get_upgrade_uis():
			if card.visible:
				cards.append([card.upgrade_data.upgrade_id, card.upgrade_data.name])
		var reject_button = _reject_button(guest)
		if not is_instance_valid(reject_button):
			recorded_offer = false
			return
		_write(role + "-offer.json", {"cards": cards, "reject": reject_button.is_visible_in_tree()})
	if pressed or (role == "client" and not _exists("host-offer.json")):
		return
	var idx = 0 if role == "host" else 1
	var container = ui._get_player_container(idx)
	if not ui.visible or not container.capybara_is_crystal_choice or not container._upgrades_container.visible:
		return
	if role == "client" and not container.has_meta("capybara_crystal_offer"):
		return
	if role == "client" and decision == "reject" and not hid_crystal_panel:
		# A late native end-wave callback hides the same UI that the reliable
		# crystal packet opened. The next host heartbeat must recover that offer.
		hid_crystal_panel = true
		ui.hide()
		return
	if role == "host" or decision == "reject":
		var button = _reject_button(container)
		if is_instance_valid(button) and button.is_visible_in_tree() and not button.disabled:
			pressed = true
			print("CRYSTAL_INPUT ", role, " reject")
			_confirm_crystal(button, container)
	else:
		for card in container._get_upgrade_uis():
			if card.visible and card.upgrade_data != null and card.upgrade_data.upgrade_id == "upgrade_cp_crystal_turret":
				pressed = true
				print("CRYSTAL_INPUT ", role, " ", card.upgrade_data.upgrade_id)
				_confirm_crystal(card.button, container)
				break

func _run():
	ProgressData.apply_settings()
	ProgressData.settings.pause_on_focus_lost = false
	if role == "client":
		Input.joy_connection_changed(0, true, "Crystal Pad", "030000005e0400008e02000014010000")
	ProgressData.settings.on_lost_focus = 0
	session = get_tree().root.find_node("BrotatoOnlineSessionManager", true, false)
	menu = get_tree().root.find_node("BrotatoOnlineMenuSyncManager", true, false)
	var port = int(OS.get_environment("BROTATO_TEST_PORT")) if OS.has_environment("BROTATO_TEST_PORT") else 59130
	get_tree().root.find_node("BrotatoOnlineModSettingsManager", true, false).set_lan_host_port(port)
	get_tree().change_scene(MenuData.character_selection_scene if role == "host" else MenuData.title_screen_scene)
	yield(get_tree().create_timer(1.0), "timeout")
	checkpoint = "join"
	if role == "host":
		session.create_session(false)
		_write("listening.json", {})
	else:
		yield(_wait_file("listening.json"), "completed")
		session.join_lan("127.0.0.1", port)
	while session.get_session_member_count() != 2:
		yield(get_tree().create_timer(0.1), "timeout")
	if role == "client":
		RunData.capybara_null_crystal = true
	if role == "host":
		yield(get_tree().create_timer(1.0), "timeout")
		var layout = CoopService.connected_players.duplicate(true)
		RunData.reset()
		RunData.set_player_count(2, true)
		RunData.set_coop_run(true)
		CoopService.connected_players = layout
		for idx in range(2):
			RunData.add_character(load("res://items/characters/well_rounded/well_rounded_data.tres"), idx)
			RunData.add_weapon(load("res://weapons/ranged/pistol/1/pistol_data.tres"), idx, true)
		ZoneService.set_current_zone(ZoneService.get_zone_data(RunData.current_zone).duplicate())
		ItemService.init_unlocked_pool()
		get_tree().change_scene(MenuData.difficulty_selection_scene)
		yield(get_tree().create_timer(1.0), "timeout")
		var inventory = get_tree().current_scene._get_inventories()[0]
		inventory.emit_signal("element_pressed", inventory.get_child(0))
	checkpoint = "first battle"
	while not _in_battle():
		yield(get_tree().create_timer(0.1), "timeout")
	main = get_tree().current_scene
	_check(RunData.current_wave == 1, "first wave")
	_check(not RunData.capybara_null_crystal, "host crystal setting applied to this run")
	var evolution = load("res://effect_behaviors/scenes/evolution_scene_effect_behavior.tscn").instance()
	_check(str(evolution.get_script().get_meta("extension_script_path", "")).ends_with("enemy_evolution.gd"), "live evolution scene uses the Friends extension")
	evolution.free()
	checkpoint = "initial crystal queue"
	while main.capybara_crystal_upgrades_pending[1] != 1:
		yield(get_tree().create_timer(0.1), "timeout")
	if role == "client":
		# Lose the guest's local copy, then require an actual host snapshot to restore it.
		main.capybara_crystal_upgrades_pending[1] = 0
		main.capybara_remove_crystal_upgrade_icon(1)
		while main.capybara_crystal_upgrades_pending[1] != 1:
			yield(get_tree().create_timer(0.1), "timeout")
		_check(true, "host restored a missing crystal on the guest")
	_write(role + "-queued.json", main.capybara_crystal_upgrades_pending)
	if role == "host":
		yield(_wait_file("client-queued.json"), "completed")
		if decision == "reject":
			# Only the guest has a crystal after the ordinary upgrade queue.
			main.capybara_crystal_upgrades_pending[0] = 0
			main.capybara_remove_crystal_upgrade_icon(0)
			main.on_levelled_up(1)
		main._wave_timer.start(5.0)
	checkpoint = "wave settlement"
	while not is_instance_valid(get_tree().current_scene) or not get_tree().current_scene.has_method("_get_shop_items_container"):
		yield(get_tree().create_timer(0.1), "timeout")
	main = null
	checkpoint = "shop"
	_check(pressed or (role == "host" and decision == "reject"), "all offered crystal choices completed in battle")
	if decision == "reject" and role == "client":
		_check(picked_normal_upgrade and hid_crystal_panel, "ordinary upgrade followed by recovered crystal offer")
	var state = _state()
	print("CRYSTAL_SHOP ", role, " ", JSON.print(state))
	_check(int(state["1"].path) == (1 if decision == "accept" else 0), "guest crystal path")
	_check(state["1"].items.count("item_cp_crystal_turret_0") == (1 if decision == "accept" else 0), "guest tower count")
	_check(state["1"].null_effect.size() == (0 if decision == "accept" else 1), "guest rejection effect")
	_check(state["0"].null_effect.size() == (1 if decision == "accept" else 0) and state["0"].path == 0, "host seat settled independently")
	_write(role + "-shop.json", state)
	if role == "host":
		yield(_wait_file("client-shop.json"), "completed")
		_check(menu._request_synced_shop_game_start(get_tree().current_scene, 0), "start second wave")
	checkpoint = "second battle"
	while not _in_battle() or RunData.current_wave != 2:
		yield(get_tree().create_timer(0.1), "timeout")
	_check(JSON.print(state) == JSON.print(_state()), "rewards persist into next wave")
	_write(role + "-next.json", _state())
	if role == "host":
		yield(_wait_file("client-next.json"), "completed")
	print("CRYSTAL_RESULT ", role, " ", "PASS" if failures == 0 else "FAIL")
	get_tree().quit(0 if failures == 0 else 1)

func _in_battle() -> bool:
	var scene = get_tree().current_scene
	return is_instance_valid(scene) and scene.filename == "res://main.tscn"
