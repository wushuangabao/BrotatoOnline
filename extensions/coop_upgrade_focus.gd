extends "res://ui/menus/shop/coop_item_popup.gd"

func _focus_online_upgrade_control(control: Control) -> void:
	var tree = get_tree()
	if not _focused or not is_visible_in_tree() or not is_instance_valid(control) or not control.is_visible_in_tree():
		return
	if tree.current_scene == null or not tree.root.get_meta("brotato_online_session_active", false):
		return
	var emulator = Utils.get_focus_emulator(player_index, tree.current_scene)
	if emulator != null:
		emulator.focused_control = control

func _on_UpgradeButton_pressed() -> void:
	._on_UpgradeButton_pressed()
	if _pending_upgrade != null:
		_focus_online_upgrade_control(_effect_button_0)

func _leave_upgrade_choice() -> void:
	._leave_upgrade_choice()
	_focus_online_upgrade_control(_upgrade_button)

# A guest can use the host's native ban tokens without unlocking the local
# challenge. Keep weapon dismantling, Fisherman's bait and mod shortcuts intact.
func show_shop_hints(p_shop_item: ShopItem) -> void:
	.show_shop_hints(p_shop_item)
	if not get_tree().root.get_meta("brotato_online_session_active", false) or p_shop_item.has_method("_five_start_ban_hold"):
		return
	if not p_shop_item.active or not p_shop_item.item_data is ItemData or ChallengeService.is_challenge_completed(ChallengeService.chal_banned_items_hash):
		return
	var menu = get_node_or_null("/root/ModLoader/wushuangabao-BrotatoOnlineFriends/BrotatoOnlineMenuSyncManager")
	if not is_instance_valid(menu) or not menu._host_ban_mode:
		return
	var data = RunData.players_data[player_index]
	if data.remaining_ban_token <= 0 or data.banned_items.has(p_shop_item.item_data.my_id_hash):
		return
	if p_shop_item.item_data.my_id_hash == Keys.item_bait_hash and data.current_character.my_id_hash == Keys.character_fisherman_hash:
		return
	p_shop_item._ban_button.activate()
	_coop_ban_hint.visible = true
