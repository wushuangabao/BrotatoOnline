extends "res://mods-unpacked/Dbear-Capybara/contents/zones/saint_world_zone/elites/taotie/taotie.gd"

func _capybara_on_prey_died(enemy: Entity, args: Entity.DieArgs) -> void:
	if args.from == self or capybara_pending_prey.get(enemy.get_instance_id()) is Dictionary:
		var manager = get_tree().current_scene.get_node_or_null("FriendsCapybaraEncounters")
		if manager != null:
			manager.record_devoured(enemy)
	._capybara_on_prey_died(enemy, args)
