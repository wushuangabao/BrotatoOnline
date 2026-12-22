extends "res://mods-unpacked/wushuangabao-BrotatoOnlineFriends/scripts/menu_sync_manager.gd"

# Crystal rewards have their own queue and are offered after vanilla upgrades.
# Only the host runs Capybara's choice callback. Clients render its actual rolls.
const REJECT = "capybara_reject"
const OFFER = "capybara_crystal_offer"
const REALM = "capybara_realm_offer"
const OFFER_CHECK = "upgrade_capybara_check"
var next_offer_check_msec = 0
const SoulFlag = preload("res://mods-unpacked/wushuangabao-BrotatoOnlineFriends/scripts/capybara_soul_flag.gd")

func _ready() -> void:
	get_tree().connect("node_added", self, "_watch_refine_button")

func _watch_refine_button(node: Node) -> void:
	if node is BaseButton and node.name == "CapybaraDragonRefineButton":
		call_deferred("_connect_refine_button", weakref(node))

func _connect_refine_button(ref: WeakRef) -> void:
	var button = ref.get_ref()
	if not is_instance_valid(button):
		return
	# Capybara creates and connects the native callback in the same frame.
	# Connect afterwards so both mouse and controller publish the finished result.
	for connection in button.get_signal_connection_list("pressed"):
		if connection.method == "_on_pressed" and is_instance_valid(connection.target.get("popup")):
			button.connect("pressed", self, "_on_refined", [connection.target.popup.player_index])
			return

func _is_shop_inventory_custom_popup_button(item_popup: Node, button: Node) -> bool:
	if is_instance_valid(button) and button.name == "CapybaraDragonRefineButton":
		return false
	return ._is_shop_inventory_custom_popup_button(item_popup, button)

func _on_refined(index: int) -> void:
	if not _is_online_session_active():
		return
	if _get_trusted_shop_sync().owns(index):
		_trusted_shop_sync.changed(index)
	elif _is_game_host():
		_mark_host_shop_run_data_dirty(index)

func _compact_player_run_data_for_shop_sync(index: int, state, mode: String = SHOP_HELD_ITEMS_SYNC_COMPACT, force_full: bool = false) -> Dictionary:
	var compact = ._compact_player_run_data_for_shop_sync(index, state, mode, force_full)
	var flag = SoulFlag.item(index)
	if flag != null and not compact.empty():
		compact["capybara_bound"] = SoulFlag.bindings(flag)
	return compact

func _apply_one_serialized_player_run_data(index: int, state, preserve: bool = true) -> bool:
	var applied = ._apply_one_serialized_player_run_data(index, state, preserve)
	if applied and state is Dictionary and state.has("capybara_bound"):
		SoulFlag.restore(index, state.capybara_bound)
	# Local movement counters survive the shop transition. A breakthrough is
	# settled on the host, so its counters must survive that merge as well.
	if applied and state is Dictionary and state.has("capybara_realm_character_slot"):
		var tracking = state.get("tracked_item_effects", {})
		for field in ["highest", "claimed", "negative_mask", "trial_progress"]:
			var key = Keys.generate_hash("capybara_realm_" + field)
			if tracking.has(str(key)):
				RunData.tracked_item_effects[index][key] = int(tracking[str(key)])
	return applied

func _build_run_config_for_scene_sync(include_player_run_data: bool = true, held_items_mode: String = SHOP_HELD_ITEMS_SYNC_COMPACT, force_full_held_items: bool = false) -> Dictionary:
	var config = ._build_run_config_for_scene_sync(include_player_run_data, held_items_mode, force_full_held_items)
	config["capybara_null_crystal"] = RunData.capybara_null_crystal
	return config

func _apply_run_config_before_client_scene_change(config: Dictionary, target_screen: String) -> void:
	if config.has("capybara_null_crystal"):
		RunData.capybara_null_crystal = bool(config.capybara_null_crystal)
	._apply_run_config_before_client_scene_change(config, target_screen)
	if target_screen == SCREEN_SHOP:
		# The owner sealed its battle counters before the host collected leftover
		# fruit. The existing shop snapshot includes those final native rolls.
		var burger = Keys.generate_hash("item_cp_piggy_burger")
		for entry in config.get("players", []):
			var seat = int(entry.get("player_index", -1))
			var tracking = entry.get("run_data", {}).get("tracked_item_effects", {})
			if seat >= 0 and seat < RunData.tracked_item_effects.size() and tracking.has(str(burger)):
				RunData.tracked_item_effects[seat][burger] = int(tracking[str(burger)])

func _crystal_offer(ui, container, index: int) -> String:
	if not is_instance_valid(ui) or not is_instance_valid(container) or not container.get("capybara_is_crystal_choice"):
		return ""
	if not ui.get("capybara_processing_crystal") or not ui._player_is_choosing[index]:
		return ""
	var option = ui._showing_option[index]
	if not is_instance_valid(option):
		return ""
	return "%s/%s/%s" % [RunData.current_wave, option.get_instance_id(), container._reroll_count]

# Capybara reuses the same UpgradeToProcess for the character confirmation
# and the subsequent random stat picker. Identify the actual roll, not just
# its negative level or card slot.
func _realm_offer(ui, container, index: int) -> String:
	if not is_instance_valid(ui) or not is_instance_valid(container) or not ui._player_is_choosing[index]:
		return ""
	var choices = container.get("capybara_realm_choices")
	if not choices is Array or choices.empty() or not is_instance_valid(choices[0]):
		return ""
	return "%s/%s/%s" % [RunData.current_wave, container._level, choices[0].get_instance_id()]

func _queue_changed_progression_states(ui: Node) -> void:
	._queue_changed_progression_states(ui)
	# Battle snapshots stop during cleanup. While the host is waiting, send
	# just the outstanding offer IDs over the still-active menu channel.
	if OS.get_ticks_msec() < next_offer_check_msec:
		return
	next_offer_check_msec = OS.get_ticks_msec() + 1000
	var slots = _get_slot_manager()
	for index in RunData.get_player_count():
		if not slots.is_remote_player_index(index):
			continue
		var pane = ui._get_player_container(index)
		var crystal = _crystal_offer(ui, pane, index)
		var realm = _realm_offer(ui, pane, index)
		if crystal != "" or realm != "":
			_queue_local_run_page_action({"msg_type": "run_page_action_sync", "action_type": OFFER_CHECK,
				"screen": "progression", "player_index": index, "wave": RunData.current_wave,
				OFFER: crystal, REALM: realm})

func receive_run_page_action_sync(from_steam_id: String, message: Dictionary, self_steam_id: String) -> Dictionary:
	if message.get("action_type") != OFFER_CHECK:
		return .receive_run_page_action_sync(from_steam_id, message, self_steam_id)
	var index = int(message.get("player_index", -1))
	if not _is_game_host() and _is_local_client_player_index(index) and int(message.get("wave", -1)) == RunData.current_wave:
		var ui = _find_progression_ui(false)
		var container = _get_progression_player_container(ui, index)
		if is_instance_valid(container):
			var key = REALM if message.get(REALM, "") != "" else OFFER
			request_missing_reward_state(ui, container, "upgrade", container.get_meta(key, "") == message.get(key))
	return {}

func _build_progression_visible_option(player_index: int, ui: Node = null) -> Dictionary:
	var state = ._build_progression_visible_option(player_index, ui)
	if state.get("mode") != "upgrade" or not _is_game_host():
		return state
	if not is_instance_valid(ui):
		ui = _find_progression_ui()
	var container = _get_progression_player_container(ui, player_index)
	var realm = _realm_offer(ui, container, player_index)
	if realm != "":
		state[REALM] = realm
		state["realm_wave"] = RunData.current_wave
		# Claim replaces the character in-place without emitting the vanilla
		# upgrade_selected signal. The usual inventory hash alone misses it.
		RunData.players_data[player_index].set_meta("bo_wave_inventory_changed", RunData.current_wave)
		return state
	var offer = _crystal_offer(ui, container, player_index)
	if offer != "":
		state[OFFER] = offer
		state["crystal_wave"] = int(RunData.current_wave)
		state["crystal_count"] = 1 + int(ui.capybara_crystal_remaining[player_index])
		state["crystal_reject"] = _is_canvas_visible(container.capybara_reject_crystal)
		state["crystal_reroll"] = _is_canvas_visible(container._reroll_button)
	return state

func _apply_progression_visible_option_to_ui(index: int, state: Dictionary) -> bool:
	if state.has(OFFER) and int(state.get("crystal_wave", -1)) != RunData.current_wave:
		return false
	if state.has(REALM) and int(state.get("realm_wave", -1)) != RunData.current_wave:
		return false
	var applied = ._apply_progression_visible_option_to_ui(index, state)
	if not applied:
		return false
	var container = _get_progression_player_container(_find_progression_ui(), index)
	if not is_instance_valid(container) or not container.has_method("_capybara_set_reject_crystal_visible"):
		return applied
	if state.has(REALM):
		container.set_meta(REALM, state[REALM])
		container._reroll_button.hide()
		if container.has_method("capybara_refresh_online_realm_header"):
			container.capybara_refresh_online_realm_header()
	elif container.has_meta(REALM):
		container.remove_meta(REALM)
		if container.has_method("capybara_close_realm_stat_picker"):
			container.capybara_close_realm_stat_picker()
	var offer = str(state.get(OFFER, ""))
	if offer == "" and not container.has_meta(OFFER):
		return applied
	_sync_choice_markers(container, int(state.get("crystal_count", 0)))
	container.capybara_is_crystal_choice = offer != ""
	container._capybara_set_reject_crystal_visible(bool(state.get("crystal_reject", false)))
	if offer == "":
		container.remove_meta(OFFER)
		if state.get("mode") == "upgrade":
			var label = container.get_node_or_null("UpgradesContainer/Title")
			if label is Label:
				label.text = "LEVEL_UP"
		return applied
	container.set_meta(OFFER, offer)
	container._reroll_button.visible = bool(state.get("crystal_reroll", false))
	var title = container.get_node_or_null("UpgradesContainer/Title")
	if title is Label:
		title.text = "CAPYBARA_CHOOSE_CRYSTAL" if state.crystal_reject else "CAPYBARA_CRYSTAL_STATE_UP"
	var reject = container.capybara_reject_crystal
	if is_instance_valid(reject):
		# Capybara creates this control by duplicating the reroll button.
		for handler in ["_capybara_on_crystal_rejected", "_on_RerollButton_pressed"]:
			if reject.is_connected("pressed", container, handler):
				reject.disconnect("pressed", container, handler)
		if reject.is_connected("pressed", self, "_on_client_upgrade_reroll_pressed"):
			reject.disconnect("pressed", self, "_on_client_upgrade_reroll_pressed")
		if not reject.is_connected("pressed", self, "_send_crystal_rejection"):
			reject.connect("pressed", self, "_send_crystal_rejection", [index])
	return applied

func _sync_choice_markers(container: Node, count: int) -> void:
	var holder = container._things_to_process_container
	if not is_instance_valid(holder) or not is_instance_valid(holder.upgrades):
		return
	var list = holder.upgrades
	var displayed = 0
	for child in list.get_children():
		if child.has_meta("capybara_crystal_upgrade_visual"):
			displayed += 1
	for _i in range(count, displayed):
		list.capybara_remove_crystal_element()
	for _i in range(displayed, count):
		list.capybara_add_crystal_element(_find_progression_ui().CAPYBARA_CRYSTAL_UPGRADE_ICON)

func _send_crystal_rejection(index: int) -> void:
	if _is_game_host() or not _is_local_client_player_index(index):
		return
	var container = _get_progression_player_container(_find_progression_ui(), index)
	if is_instance_valid(container) and container.has_meta(OFFER) and _is_canvas_visible(container.capybara_reject_crystal):
		_queue_local_run_page_action({"msg_type": "run_page_action_sync", "action_type": "upgrade_select",
			"screen": "progression_upgrade", "player_index": index, "target": REJECT})

func _client_reduce_local_progression_marker(index: int, marker_type: String, level_hint: int = 0) -> void:
	var container = _get_progression_player_container(_find_progression_ui(), index)
	if marker_type == "upgrade" and is_instance_valid(container) and (container.has_meta(OFFER) or container.has_meta(REALM)):
		return
	._client_reduce_local_progression_marker(index, marker_type, level_hint)

func _get_current_progression_focus_target(container: Node, index: int) -> String:
	var reject = container.get("capybara_reject_crystal")
	if _is_canvas_visible(reject) and is_instance_valid(container.focus_emulator) and container.focus_emulator.focused_control == reject:
		return REJECT
	return ._get_current_progression_focus_target(container, index)

func _get_control_for_progression_target(container: Node, target: String):
	if target == REJECT:
		var reject = container.get("capybara_reject_crystal")
		return reject if _is_canvas_visible(reject) else null
	return ._get_control_for_progression_target(container, target)

func _queue_local_run_page_action(message: Dictionary) -> void:
	if not _is_game_host() and message.get("action_type") in ["upgrade_select", "upgrade_reroll"]:
		var container = _get_progression_player_container(_find_progression_ui(), int(message.player_index))
		if is_instance_valid(container):
			for key in [OFFER, REALM]:
				if container.has_meta(key):
					message[key] = container.get_meta(key)
	._queue_local_run_page_action(message)

func _apply_progression_select_action(index: int, message: Dictionary) -> bool:
	var ui = _find_progression_ui()
	var container = _get_progression_player_container(ui, index)
	var offer = _crystal_offer(ui, container, index)
	if str(message.get(OFFER, "")) != offer:
		return false
	var realm = _realm_offer(ui, container, index)
	if str(message.get(REALM, "")) != realm:
		return false
	if offer == "" and realm == "":
		if message.get("target") == REJECT:
			return false
		return ._apply_progression_select_action(index, message)
	if container._button_pressed:
		return false
	if message.get("target") == REJECT:
		if offer == "" or not _is_canvas_visible(container.capybara_reject_crystal):
			return false
		container._capybara_on_crystal_rejected()
	else:
		var slot = int(message.get("upgrade_index", -1))
		var cards = container._get_upgrade_uis()
		if slot < 0 or slot >= cards.size() or not cards[slot].visible:
			return false
		# Realm stat buttons live in a separate picker. Its original card row
		# is intentionally hidden, while crystal buttons stay inside the row.
		if not _is_canvas_visible(cards[slot].button if realm != "" else cards[slot]):
			return false
		var data = cards[slot].upgrade_data
		if not is_instance_valid(data) or int(message.get("upgrade_id_hash", 0)) != data.upgrade_id_hash:
			return false
		container._on_choose_button_pressed(data)
	return true

func _apply_progression_reroll_action(index: int, message: Dictionary) -> bool:
	var ui = _find_progression_ui()
	var container = _get_progression_player_container(ui, index)
	var offer = _crystal_offer(ui, container, index)
	if message.has(REALM) or _realm_offer(ui, container, index) != "":
		return false
	if str(message.get(OFFER, "")) != offer or (offer != "" and not _is_canvas_visible(container._reroll_button)):
		return false
	return ._apply_progression_reroll_action(index, message)
