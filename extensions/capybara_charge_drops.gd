extends "res://items/consumables/consumable.gd"

const Combat = preload("res://mods-unpacked/wushuangabao-BrotatoOnlineFriends/scripts/capybara_prism_toad.gd")

var friends_ground_key = ""
var friends_next_drop_source = ""

func friends_set_drop_source(net_id: String) -> void:
	friends_next_drop_source = net_id

func drop(pos: Vector2, angle: float, destination: Vector2) -> void:
	friends_ground_key = ""
	if consumable_data != null and should_be_picked_up_at_end_of_wave() and is_inside_tree() and get_tree().root.get_meta("brotato_online_session_active", false):
		var rewards = get_tree().get_nodes_in_group("friends_capybara_pickup_rewards")
		if not rewards.empty():
			friends_ground_key = rewards.front().ground_key(consumable_data, pos, friends_next_drop_source)
	friends_next_drop_source = ""
	if has_meta("capybara_special_item_id") and get_meta("capybara_special_item_id") == Keys.generate_hash(Combat.CORE) and get_tree().root.get_meta("brotato_online_session_active", false):
		var combat = Combat.ensure(get_tree().current_scene)
		if combat.api.is_client():
			# Capybara appends to its live list immediately after drop() returns.
			# Only the host chooses where the core lands and who receives it.
			combat.call_deferred("retire_native_charge", self)
			return
		combat.register_charge(self)
	.drop(pos, angle, destination)

func pickup(seat: int) -> void:
	if has_meta("friends_charge_replica"):
		var combat = get_tree().current_scene.get_node_or_null("FriendsCapybaraPrismToad")
		if combat != null and combat.request_charge(self, seat, get_meta("friends_charge_replica")):
			reset()
			SoundManager.play(Utils.get_rand_element(consumable_data.pickup_sounds))
		return
	if seat >= 0 and seat < RunData.get_player_count() and not already_picked_up and is_inside_tree() and get_tree().root.get_meta("brotato_online_session_active", false):
		var services = get_tree().get_nodes_in_group("friends_capybara_pickup_rewards")
		if not services.empty():
			var rewards = services.front()
			var before = rewards.before_pickup(seat, friends_ground_key, get_tree().current_scene._cleaning_up)
			.pickup(seat)
			rewards.after_pickup(seat, before)
			return
	.pickup(seat)
