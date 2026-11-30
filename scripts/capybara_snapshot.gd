extends "res://mods-unpacked/wushuangabao-BrotatoOnlineFriends/scripts/state_snapshot.gd"

const SoulFlag = preload("res://mods-unpacked/wushuangabao-BrotatoOnlineFriends/scripts/capybara_soul_flag.gd")
const TowerSummons = preload("res://mods-unpacked/wushuangabao-BrotatoOnlineFriends/scripts/capybara_tower_summons.gd")
const Encounters = preload("res://mods-unpacked/wushuangabao-BrotatoOnlineFriends/scripts/capybara_encounters.gd")
const Combat = preload("res://mods-unpacked/wushuangabao-BrotatoOnlineFriends/scripts/capybara_prism_toad.gd")
const PETS = "res://mods-unpacked/Dbear-Capybara/contents/pets/"
const Events = preload("res://mods-unpacked/wushuangabao-BrotatoOnlineFriends/scripts/capybara_battle_events.gd")
const ORBITS = [PETS + "fox_fire/fox_fire.tscn", PETS + "holy_sword_of_judgement/holy_sword.tscn"]
const ORBIT_GROUP = "friends_capybara_orbits"

func _ready() -> void:
	get_tree().connect("node_added", self, "_track_orbit")

func _track_orbit(node: Node) -> void:
	if node is Entity and node.filename in ORBITS:
		node.add_to_group(ORBIT_GROUP)

func _build_birth_state(birth: Node, registry: Node, now_msec: int) -> Dictionary:
	# A soul warning uses an enemy SpawnRequest, but its timeout creates an ally
	# outside EntitySpawner. Reserving an enemy ID would produce a hostile copy.
	var controller = get_tree().current_scene.get("_capybara_soul_flag_controller")
	if is_instance_valid(controller) and birth in controller._warnings:
		return {}
	return ._build_birth_state(birth, registry, now_msec)

func _find_runtime_spawn_data_for_entity(entity: Node, category: String, scene_path: String, player_index: int):
	if category == "pet" and entity.has_meta("friends_capybara_pet_effect"):
		var effect = entity.get_meta("friends_capybara_pet_effect")
		if effect is PetEffect and _get_spawn_data_scene_path(effect) == scene_path:
			return effect
	return ._find_runtime_spawn_data_for_entity(entity, category, scene_path, player_index)

func allows_mod_entity_kill_claim(net_id: String) -> bool:
	var target = _host_entity_by_net_id.get(net_id)
	return is_instance_valid(target) and (Events.is_tiger_ghost(target) or TowerSummons.is_tower_enemy(target) or target.has_method("_capybara_reset_evolution") or target.has_method("_capybara_eat_gold") or target.has_method("_capybara_begin_eating")) and _get_net_id_registry().get_existing_net_id(target) == net_id

func _handle_mod_protected_hit(target: Node, damage: int) -> bool:
	if target.has_method("friends_dive_state"):
		return target.capybara_submerged
	if not "capybara_phase_transition" in target:
		return false
	var transition = target.capybara_phase_transition
	if transition.capybara_active:
		return true
	var floor_hp = transition.capybara_next_health_floor()
	if floor_hp <= 0 or target.current_stats.health - damage > floor_hp:
		return false
	target.current_stats.health = floor_hp
	target.emit_signal("health_updated", target, floor_hp, target.max_stats.health)
	transition.capybara_check_health_phase()
	return true

func _build_dynamic_entity_state_from_net_id(entity: Node, net_id: String, category: String, entity_type: int) -> Dictionary:
	var state = ._build_dynamic_entity_state_from_net_id(entity, net_id, category, entity_type)
	if not state.empty() and entity.has_method("friends_lantern_event"):
		var events = Events.ensure(get_tree().current_scene)
		if entity.capybara_state == entity.CapybaraState.EXPLODING:
			events.special[net_id] = weakref(entity)
			state["lantern_lit"] = true
	if not state.empty() and (entity.has_method("friends_shell") or entity.has_method("_capybara_on_ghost_spawned") or "capybara_zone_scale" in entity):
		Events.ensure(get_tree().current_scene).special[net_id] = weakref(entity)
	if not state.empty() and (Events.is_tiger_ghost(entity) or entity.has_method("_capybara_eat_gold")) and not entity.is_connected("died", self, "_on_tower_enemy_died"):
		entity.connect("died", self, "_on_tower_enemy_died", [net_id], CONNECT_ONESHOT)
	if not state.empty() and entity.has_method("_capybara_begin_eating"):
		Combat.ensure(get_tree().current_scene)
		if not entity.is_connected("died", self, "_on_tower_enemy_died"):
			entity.connect("died", self, "_on_tower_enemy_died", [net_id], CONNECT_ONESHOT)
	if not state.empty() and entity.has_method("capybara_disabled_crystal_turret"):
		Combat.ensure(get_tree().current_scene).prisms[net_id] = weakref(entity)
	if not state.empty() and entity.has_method("_capybara_reset_mutation"):
		var boost = int(entity.capybara_mutation_hp_boost) if entity.capybara_is_mutated else 0
		state.status_flags["cm"] = -boost if entity.capybara_is_duplicated_enemy else boost
		if entity is Boss or entity.has_method("_capybara_reset_evolution"):
			Encounters.ensure(get_tree().current_scene).track(entity, net_id)
		if entity.has_method("_capybara_reset_evolution") and not entity.is_connected("died", self, "_on_tower_enemy_died"):
			entity.connect("died", self, "_on_tower_enemy_died", [net_id], CONNECT_ONESHOT)
	if state.empty() or not TowerSummons.is_tower_enemy(entity):
		return state
	if entity.has_method("_capybara_set_damaged"):
		state["tower_damaged"] = entity.capybara_has_been_damaged
		var manager = entity._capybara_get_summon_manager()
		if is_instance_valid(manager) and manager.has_method("host_health_rows"):
			manager.tracked_towers[net_id] = weakref(entity)
	else:
		state["tower_tint"] = entity.modulate.to_html()
		state["tower_summon"] = entity.has_meta("capybara_tower_summon")
	if category == "enemy" and not entity.is_connected("died", self, "_on_tower_enemy_died"):
		entity.connect("died", self, "_on_tower_enemy_died", [net_id], CONNECT_ONESHOT)
	return state

func _on_tower_enemy_died(_enemy, args, id: String):
	var manager = get_tree().current_scene.get_node_or_null("CapybaraTowerSummons")
	if is_instance_valid(manager) and manager.has_method("host_health_rows"):
		manager.tracked_towers.erase(id)
	if not args.cleaning_up:
		_queue_pending_reliable_removed(id)

func build_snapshot() -> Dictionary:
	var snapshot = .build_snapshot()
	var main = get_tree().current_scene
	if not is_instance_valid(main) or not main.has_method("_capybara_ensure_soul_flag_controller"):
		return snapshot
	var state = {"kills": RunData.capybara_killed_enemies.duplicate()}
	Encounters.ensure(main).write_state(state)
	var events = main.get_node_or_null("FriendsCapybaraBattleEvents")
	if events != null:
		events.write_state(state)
	var combat = main.get_node_or_null("FriendsCapybaraPrismToad")
	if combat != null:
		combat.write_state(state)
	var tower_manager = main.get_node_or_null("CapybaraTowerSummons")
	if is_instance_valid(tower_manager) and tower_manager.has_method("host_health_rows") and not tower_manager.tracked_towers.empty():
		var rows = tower_manager.host_health_rows()
		if not rows.empty():
			state["tower_hp"] = rows
	var controller = main._capybara_soul_flag_controller
	if is_instance_valid(controller):
		var souls = []
		for entry in controller._souls:
			var soul = entry[0].get_ref()
			if is_instance_valid(soul) and not soul.dead and not soul.is_queued_for_deletion():
				souls.append([soul.get_instance_id(), soul.filename, entry[1], entry[2], int(soul.global_position.x), int(soul.global_position.y)])
		state["souls"] = souls
		var flags = {}
		for index in RunData.get_player_count():
			var flag = SoulFlag.item(index)
			if flag != null:
				flags[str(index)] = SoulFlag.bindings(flag)
		state["flags"] = flags
	var orbits = []
	var fox_rewards = {}
	for node in get_tree().get_nodes_in_group(ORBIT_GROUP):
		if node.dead or node.is_queued_for_deletion() or not is_instance_valid(node._owner_player) or not node.is_visible_in_tree():
			continue
		if node.has_method("_capybara_die") and not node.holy_light.visible:
			continue
		orbits.append([ORBITS.find(node.filename), node.player_index, node._phase, node._angle, node.get("capybara_hit_time")])
		if node.filename == ORBITS[0] and not fox_rewards.has(str(node.player_index)):
			var effect = RunData.get_player_effect(Keys.generate_hash("foxfire_block"), node.player_index)
			var tracking = RunData.tracked_item_effects[node.player_index]
			var key = Keys.generate_hash("character_Daji")
			if not effect.empty() and tracking.has(key):
				fox_rewards[str(node.player_index)] = int(tracking[key])
	if not fox_rewards.empty():
		state["fox_rewards"] = fox_rewards
	if not orbits.empty():
		main.set_meta("friends_had_orbits", true)
	if main.has_meta("friends_had_orbits"):
		state["orbits"] = orbits
	var registry = _get_net_id_registry()
	var whales = {}
	var structures = {}
	for pet in main._entity_spawner.pets:
		if not is_instance_valid(pet) or not pet.has_method("_capybara_move_structure_in_orbit") or pet.dead:
			continue
		pet.friends_trim_volleys(OS.get_ticks_msec())
		whales[registry.get_existing_net_id(pet)] = [pet.capybara_structures_spawned, pet.capybara_absorbing, pet.friends_shots, pet.friends_recent_volleys.duplicate()]
		for turret in pet.capybara_orbit_structures:
			if is_instance_valid(turret) and not turret.dead:
				structures[registry.get_existing_net_id(turret)] = [int(turret.global_position.x), int(turret.global_position.y)]
	if not whales.empty():
		state["whales"] = whales
		state["structures"] = structures
	snapshot["capybara"] = state
	return snapshot
