extends "res://mods-unpacked/Dbear-Capybara/contents/zones/saint_world_zone/000_all/treasure_basin/treasure_basin_level_loot.gd"

const Encounters = preload("res://mods-unpacked/wushuangabao-BrotatoOnlineFriends/scripts/capybara_encounters.gd")

func _ready():
	if not get_tree().root.get_meta("brotato_online_session_active", false):
		return
	var manager = Encounters.ensure(get_tree().current_scene)
	if manager.api.is_host():
		manager.add_core(self)

func pickup(player_index: int) -> void:
	if has_meta("friends_core_replica"):
		var manager = get_tree().current_scene.get_node_or_null("FriendsCapybaraEncounters")
		if manager != null:
			manager.request_core(self, player_index)
		return
	.pickup(player_index)
