extends Node

const PAWS = "paws_n_claws"
const FAN = "character_wushuangabao_nwtl_fan_jue_yun"
const SCREEN = "character_selection"
const GUEST = "test-guest"

var checks = 0
var failures = 0

func _ready() -> void:
	DebugService.disable_saving = true
	call_deferred("_run")

func _check(ok: bool, label: String) -> void:
	checks += 1
	if not ok:
		failures += 1
	print("NWTL_", "PASS" if ok else "FAIL", ": ", label)

func _fan_tile(selection, index: int):
	for tile in selection._get_inventories()[index].get_children():
		if tile is InventoryElement and tile.item != null and tile.item.my_id == FAN:
			return tile
	return null

func _set_item_set(selection, enabled: bool) -> void:
	var bar = selection._item_set_bar
	for index in range(bar._updates.size()):
		if bar._updates[index] is UpdateData and bar._updates[index].id == PAWS:
			bar._buttons[index].set_pressed_no_signal(enabled)
			bar._buttons[index].emit_signal("toggled", enabled)
			return
	_check(false, "character selection exposes the Paws & Claws toggle")

func _run() -> void:
	var root = get_tree().root
	var session = root.find_node("BrotatoOnlineSessionManager", true, false)
	var menu = root.find_node("BrotatoOnlineMenuSyncManager", true, false)
	var slots = root.find_node("BrotatoOnlineOnlinePlayerSlotManager", true, false)
	session.set_process(false)
	slots.set_process(false)
	menu.set_process(false)
	ProgressData.set_item_set_selected(PAWS, true)
	RunData.reset()
	get_tree().change_scene(MenuData.character_selection_scene)
	for _frame in range(10):
		yield(get_tree(), "idle_frame")
	var selection = get_tree().current_scene
	session._online_role = "host"
	session._session_active = true
	slots._remote_steam_id_by_device = {CoopService.connected_players[0][0]: GUEST}
	var lookup = {FAN: true}
	var normal = ItemService.get_element(ItemService.characters, Keys.generate_hash("character_well_rounded"))
	menu._add_item_ids_to_lookup(lookup, normal)
	menu._host_client_character_lookup_by_steam_id[GUEST] = lookup
	menu._host_client_character_access_lookup_by_steam_id[GUEST] = lookup
	var enabled = menu.build_host_character_setup_state(GUEST)
	_check(_fan_tile(selection, 0) != null and not _fan_tile(selection, 0).is_special, "Fan is initially selectable on the host")
	var request = {"msg_type": "select_character", "player_index": 0, "item_id": FAN}
	var selected_fan = _fan_tile(selection, 0)
	selection._player_characters[0] = selected_fan.item
	selection._has_player_selected[0] = true

	_set_item_set(selection, false)
	var disabled = menu.build_host_character_setup_state(GUEST)
	_check(not disabled.run_config.active_update_data_ids.has(PAWS), "host advertises the updated disabled item set")
	_check(_fan_tile(selection, 0).is_special, "host locks Fan immediately")
	_check(not selection._has_player_selected[0], "host cancels an existing Fan selection")
	_check(selection._find_inventory_element_by_id(normal.my_id_hash, 0) != null, "an unrelated character remains selectable")
	menu.receive_menu_message(GUEST, request)
	_check(not selection._has_player_selected[0], "host rejects a stale guest confirmation")
	_set_item_set(selection, true)
	var reenabled = menu.build_host_character_setup_state(GUEST)
	_check(reenabled.run_config.active_update_data_ids.has(PAWS), "host advertises the re-enabled item set")
	_check(not _fan_tile(selection, 0).is_special, "host unlocks Fan")

	# Exercise the receiver and the guest's native inventory signal separately
	# from seat allocation and transport; the packets above are production data.
	session._online_role = "client"
	menu._local_client_steam_id = GUEST
	slots._local_mirrored_player_index = 0
	slots._remote_steam_id_by_device.clear()
	var inventory = selection._get_inventories()[0]
	menu._install_client_press_intercept(selection, SCREEN, 0)
	for setup in [enabled, disabled, reenabled]:
		var available = setup.run_config.active_update_data_ids.has(PAWS)
		menu._store_host_catalog(SCREEN, setup.character_catalog)
		menu._apply_host_content_configuration(setup.run_config)
		menu._try_apply_online_catalog_to_current_selection()
		var tile = _fan_tile(selection, 0)
		_check(tile != null and tile.is_special == (not available), "guest tile follows host item set: " + str(available))
		var state = menu._element_to_state(tile)
		_check(menu._is_host_catalog_item_selectable(SCREEN, 0, state) == available, "guest confirmation eligibility follows host item set: " + str(available))
		if not available:
			menu._queued_local_client_menu_messages.clear()
			inventory.emit_signal("element_pressed", tile)
			_check(menu._queued_local_client_menu_messages.empty(), "guest pressing confirm on disabled Fan sends no selection request")

	print("NWTL_RESULT: %d checks, %d failures" % [checks, failures])
	get_tree().quit(0 if failures == 0 else 1)
