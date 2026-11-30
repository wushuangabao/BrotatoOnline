extends "res://mods-unpacked/Dbear-Capybara/contents/zones/saint_world_zone/000_all/treasure_basin/treasure_basin.gd"

func take_damage(value: int, args: TakeDamageArgs) -> Array:
	var before = current_stats.health
	var result = .take_damage(value, args)
	if has_meta("brotato_online_host_entity") and current_stats.health > 0 and current_stats.health < before:
		var manager = get_tree().current_scene.get_node_or_null("FriendsCapybaraEncounters")
		if manager != null and manager.api.owns_player(args.from_player_index):
			manager.remember_furnace_hit(self)
	return result

func _on_ItemPickUpArea_area_entered(area: Area2D) -> void:
	if has_meta("brotato_online_host_entity"):
		if area is Gold and not area.already_picked_up and not dead and not cleaning_up and evolution < CAPYBARA_EVOLUTION_COUNT - 1:
			area.pickup(-1)
		return
	._on_ItemPickUpArea_area_entered(area)

func _capybara_update_material_attraction(release: bool = false) -> void:
	if has_meta("brotato_online_host_entity"):
		var main = get_tree().current_scene if is_inside_tree() else null
		if release and is_instance_valid(main) and "_active_golds" in main:
			for gold in main._active_golds:
				if is_instance_valid(gold) and gold.attracted_by == self:
					gold.attracted_by = null
					gold.set_physics_process(true)
		return
	._capybara_update_material_attraction(release)
