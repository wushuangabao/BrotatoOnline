extends "res://mods-unpacked/wushuangabao-BrotatoOnlineFriends/scripts/session_manager.gd"

var probe_join_attempts = 0

func _send_p2p_json(target_steam_id: String, message: Dictionary, reliable: bool = true) -> bool:
	if message.get("msg_type") == "client_local_join" and OS.get_environment("BROTATO_TEST_REWARD_CASE") == "lan-mixed-four-rejoin":
		probe_join_attempts += 1
		if probe_join_attempts == 1:
			print("PROBE_DROP_LOCAL_JOIN ", message.local_slot)
			return true
	return ._send_p2p_json(target_steam_id, message, reliable)

func _start_steam_room(_open_overlay: bool) -> bool:
	_lobby_toggle_pending_create = false
	_open_invite_overlay_after_create = false
	return false
