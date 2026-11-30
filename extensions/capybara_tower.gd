extends "res://mods-unpacked/Dbear-Capybara/contents/zones/saint_world_zone/enemies/demon_suppression_tower/demon_suppression_tower.gd"

const FriendsSummons = preload("res://mods-unpacked/wushuangabao-BrotatoOnlineFriends/scripts/capybara_tower_summons.gd")

func take_damage(value: int, args: TakeDamageArgs) -> Array:
	var before = current_stats.health
	var result = .take_damage(value, args)
	if current_stats.health > 0 and current_stats.health < before and has_meta("brotato_online_host_entity"):
		var manager = _capybara_get_summon_manager()
		if is_instance_valid(manager) and manager.has_method("record_guest_hit") and is_instance_valid(manager.capybara_api) and args.from_player_index in manager.capybara_api.get_local_player_indices():
			manager.record_guest_hit(self, before)
	return result

func _capybara_get_summon_manager():
	if not is_inside_tree() or not is_instance_valid(_entity_spawner_ref) or not get_tree().root.get_meta("brotato_online_session_active", false):
		return ._capybara_get_summon_manager()
	return FriendsSummons.ensure_manager(get_tree().current_scene, _entity_spawner_ref)
