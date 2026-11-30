extends "res://ui/menus/run/character_selection.gd"

func _online_client_menu():
	if not get_tree().root.get_meta("brotato_online_session_active", false):
		return null
	var menu = get_node_or_null("/root/ModLoader/wushuangabao-BrotatoOnlineFriends/BrotatoOnlineMenuSyncManager")
	return menu if is_instance_valid(menu) and not menu._is_game_host() else null

func _on_connected_players_updated(players: Array, initialize: bool) -> void:
	# The slot manager may already have restored the host roster inside this
	# signal. The outer vanilla notification still carries the old local array.
	if _online_client_menu() != null:
		players = CoopService.connected_players
	._on_connected_players_updated(players, initialize)

func _on_element_pressed(element: InventoryElement, inventory_player_index: int) -> void:
	var menu = _online_client_menu()
	if menu != null:
		# Covers presses before the first menu poll has rewired the inventory.
		menu._on_client_inventory_element_pressed(element, self, menu.SCREEN_CHARACTER_SELECTION, inventory_player_index)
		return
	._on_element_pressed(element, inventory_player_index)

func _on_selections_completed() -> void:
	# A timer started by local co-op before joining can expire after LobbyEnter.
	# Only the host's weapon setup may move a connected client to that scene.
	if _online_client_menu() == null:
		._on_selections_completed()
