extends "res://mods-unpacked/wushuangabao-BrotatoOnlineFriends/tests/meca_upgrade_lan.gd"

# Native shop only. The host resumes a run with bans active. The guest
# has neither the local setting nor the challenge required to unlock it.
func _check(ok: bool, label: String):
	print("NATIVE_BAN_LAN_", "PASS" if ok else "FAIL", ": ", role, " ", label)
	if not ok:
		failures += 1

func _run():
	ProgressData.apply_settings()
	ProgressData.settings.pause_on_focus_lost = false
	ProgressData.settings.on_lost_focus = 0
	ProgressData.settings.holding_button = false
	ProgressData.settings.ban_mode_toggled = role == "host"
	var challenge = ChallengeService.chal_banned_items_hash
	ProgressData.challenges_completed.erase(challenge)
	if role == "host":
		ProgressData.challenges_completed.append(challenge)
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
		for index in 2:
			RunData.add_character(load("res://items/characters/well_rounded/well_rounded_data.tres"), index)
			RunData.add_weapon(load("res://weapons/ranged/pistol/1/pistol_data.tres"), index, true)
			RunData.players_data[index].uses_ban = true
			RunData.players_data[index].remaining_ban_token = 1
		RunData.current_wave = 6
		RunData.locked_shop_items[1] = [[load("res://items/all/00_base_game/coffee/coffee_data.tres"), 5]]
		ZoneService.set_current_zone(ZoneService.get_zone_data(RunData.current_zone).duplicate())
		ItemService.init_unlocked_pool()
		get_tree().change_scene("res://ui/menus/shop/coop_shop.tscn")
		yield(_wait_file("banned.json"), "completed")
	else:
		while not menu._get_trusted_shop_sync().owns(1) or menu._client_shop_intercept_key == "":
			yield(get_tree().create_timer(0.1), "timeout")
		var shop = get_tree().current_scene
		var card = shop._get_shop_items_container(1)._shop_items[0]
		_check(card.item_data.my_id == "item_coffee", "locked native test item available")
		var popup = shop._get_item_popup(1)
		popup.show_shop_hints(card)
		_check(popup._coop_ban_hint.visible and not card._ban_button.disabled, "guest has native ban hint and active action")
		_check(not ChallengeService.is_challenge_completed(challenge) and not ProgressData.settings.ban_mode_toggled, "guest profile unchanged")
		shop._on_ban_shortcut_released(card, 1)
		_write("banned.json", {})
	var coffee = Keys.generate_hash("item_coffee")
	var deadline = OS.get_ticks_msec() + 5000
	while not RunData.players_data[1].banned_items.has(coffee) and OS.get_ticks_msec() < deadline:
		yield(get_tree(), "idle_frame")
	var player = RunData.players_data[1]
	_check(RunData.is_ban_active_in_current_run() and player.uses_ban, "host rule survives a guest shop action")
	print("NATIVE_BAN_LAN_DIAG: ", role, " bans=", player.banned_items, " expected=", coffee, " type=", typeof(player.banned_items.front()) if not player.banned_items.empty() else -1)
	_check(player.banned_items.size() == 1 and typeof(player.banned_items[0]) == TYPE_INT, "native ban hash retains integer type")
	_check(player.banned_items.has(coffee) and player.remaining_ban_token == 0, "one guest token spent on the locked item")
	_write(role + "-result.json", [player.uses_ban, player.banned_items, player.remaining_ban_token])
	yield(_wait_file(("client" if role == "host" else "host") + "-result.json"), "completed")
	print("NATIVE_BAN_LAN_RESULT: ", role, " ", "PASS" if failures == 0 else "FAIL")
	get_tree().quit(0 if failures == 0 else 1)
