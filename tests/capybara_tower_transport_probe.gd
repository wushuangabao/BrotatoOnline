extends "res://mods-unpacked/wushuangabao-BrotatoOnlineFriends/scripts/session_manager.gd"

var measure_tower = false
var traffic = {"unreliable_hits": 0, "reliable_hits": 0, "hit_json_bytes": 0, "snapshot_rows": 0, "row_json_bytes": 0, "reliable_tower_states": 0}

func _start_steam_room(_open_overlay: bool) -> bool:
	_lobby_toggle_pending_create = false
	_open_invite_overlay_after_create = false
	return false

func _send_p2p_json(peer: String, message: Dictionary, reliable: bool = true) -> bool:
	if measure_tower:
		if message.get("route") == "capybara_tower_health":
			traffic["reliable_hits" if reliable else "unreliable_hits"] += 1
			traffic.hit_json_bytes += JSON.print(message).to_utf8().size()
		if message.get("capybara", {}).has("tower_hp"):
			traffic.snapshot_rows += 1
			traffic.row_json_bytes += JSON.print({"tower_hp": message.capybara.tower_hp}).to_utf8().size()
		if message.get("msg_type") == "battle_reliable_events" and "tower_damaged" in JSON.print(message):
			traffic.reliable_tower_states += 1
	return ._send_p2p_json(peer, message, reliable)
