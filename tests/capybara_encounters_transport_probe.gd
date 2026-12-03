extends "res://mods-unpacked/wushuangabao-BrotatoOnlineFriends/scripts/session_manager.gd"

var encounter_bytes = 0
var encounter_frames = 0
var encounter_messages = 0
var furnace_updates = 0
var mutation_births = 0
var lantern_packets = 0

func _start_steam_room(_open_overlay: bool) -> bool:
	_lobby_toggle_pending_create = false
	_open_invite_overlay_after_create = false
	return false

func _send_p2p_json(peer: String, message: Dictionary, reliable: bool = true) -> bool:
	if message.get("route", "") == "capybara_lantern_input":
		lantern_packets += 1
		._send_p2p_json(peer, message, reliable)
	var cap = message.get("capybara", {})
	if cap.has("encounters") or cap.has("cores") or cap.has("prisms") or cap.has("toads") or cap.has("cap_units"):
		var extra = {}
		for key in ["encounters", "cores", "prisms", "toads", "cap_units"]:
			if cap.has(key):
				extra[key] = cap[key]
		encounter_bytes += JSON.print(extra).to_utf8().size()
		encounter_frames += 1
	if message.get("route","") in ["capybara_devoured", "capybara_core_pickup", "capybara_phase_floor", "capybara_toad_meal", "capybara_toad_spit", "capybara_charge_pickup", "capybara_growth", "capybara_attack", "capybara_aura"]:
		encounter_bytes += JSON.print(message).to_utf8().size()
		encounter_messages += 1
		if OS.get_environment("CAPYBARA_DECISION").ends_with("-burst") or message.get("route","") in ["capybara_growth","capybara_attack","capybara_aura"]:
			._send_p2p_json(peer, message, reliable)
	if message.get("route","") == "capybara_furnace_hp":
		furnace_updates += 1
		encounter_bytes += JSON.print(message).to_utf8().size()
	if message.get("msg_type") == "battle_reliable_events":
		for e in message.get("entities", []):
			var flags = e.get("status_flags", {})
			if flags.has("cm"):
				mutation_births += 1
				encounter_bytes += 6 + str(flags.cm).length()
	return ._send_p2p_json(peer, message, reliable)
