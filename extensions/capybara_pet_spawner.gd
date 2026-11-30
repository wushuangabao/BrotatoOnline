extends "res://global/entity_spawner.gd"

func spawn_entity(scene: PackedScene, args: SpawnEntityArgs, data: Resource = null, source = null, charmed_by: int = -1) -> KinematicBody2D:
	var entity = .spawn_entity(scene, args, data, source, charmed_by)
	if is_instance_valid(entity) and data is PetEffect and scene.resource_path.begins_with("res://mods-unpacked/Dbear-Capybara/"):
		# Kill-triggered pets can use an effect outside the owner's stat_pets array.
		entity.set_meta("friends_capybara_pet_effect", data)
	return entity
