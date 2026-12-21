extends "res://mods-unpacked/wushuangabao-BrotatoOnlineFriends/scripts/battle_replica_manager.gd"

const Companions = preload("res://mods-unpacked/wushuangabao-BrotatoOnlineFriends/scripts/capybara_snapshot.gd")
const SoulFlag = preload("res://mods-unpacked/wushuangabao-BrotatoOnlineFriends/scripts/capybara_soul_flag.gd")

func _allows_client_entity_death_report(category: String, entity: Node = null, net_id: String = "") -> bool:
	return _is_special_enemy(entity) or ._allows_client_entity_death_report(category, entity, net_id)

func _should_sync_remote_death_for_category(category: String, net_id: String = "") -> bool:
	return _is_special_enemy(_host_entities.get(net_id)) or ._should_sync_remote_death_for_category(category, net_id)

func _should_apply_host_removed_entity(net_id: String) -> bool:
	return _is_special_enemy(_host_entities.get(net_id)) or ._should_apply_host_removed_entity(net_id)

func _is_special_enemy(entity) -> bool:
	return is_instance_valid(entity) and (Companions.Events.is_tiger_ghost(entity) or entity.has_method("_capybara_eat_gold") or entity.has_method("_capybara_reset_evolution") or entity.has_method("_capybara_begin_eating") or Companions.TowerSummons.is_tower_enemy(entity))

func _apply_host_entity_state(node: Node, state: Dictionary) -> void:
	if node.has_method("_capybara_begin_eating"):
		Companions.Combat.ensure(get_tree().current_scene).remember_source(state.net_id, node)
	var flags = state.get("status_flags", {})
	if flags.has("cm") and node.has_method("_capybara_reset_mutation"):
		var boost = int(flags.cm)
		if boost == 0 and node.capybara_is_mutated:
			if node.is_boosted and node._boosted_args != null and node._boosted_args.hp_boost == node.capybara_mutation_hp_boost:
				node.boost_ended()
			node._capybara_reset_mutation()
			node.reset_speed_stat()
			node.reset_damage_stat()
		elif boost != 0 and (not node.capybara_is_mutated or node.capybara_mutation_hp_boost != abs(boost)):
			node._capybara_crystal_boost_enemy((abs(boost) - 300) / 10.0)
		if is_instance_valid(node.capybara_duplicated_timer):
			node.capybara_duplicated_timer.stop()
		node.capybara_is_duplicated_enemy = boost < 0
		if boost < 0:
			node.can_drop_loot = false
		var encounters = get_tree().current_scene.get_node_or_null("FriendsCapybaraEncounters")
		if encounters != null:
			encounters.retire_prey(state.net_id, node)
	._apply_host_entity_state(node, state)
	if state.get("lantern_lit", false) and node.has_method("friends_lantern_event") and not node.dead:
		node.friends_lantern_event("lantern_lit", [state.pos.x, state.pos.y])
	if state.has("tower_damaged") and node.has_method("_capybara_set_damaged"):
		_apply_tower_health(node, state.net_id, state.health, state.max_health, state.tower_damaged)
	elif state.has("tower_tint") and node is Enemy:
		var main = get_tree().current_scene
		var manager = Companions.TowerSummons.ensure_manager(main, main._entity_spawner)
		var tint = Color(state.tower_tint)
		if state.tower_summon:
			manager._capybara_configure_summon(node, state.max_health, tint, false)
		else:
			manager._capybara_set_enemy_color(node, tint)

func _apply_tower_health(node, id: String, hp: int, maximum: int, damaged: bool):
	var manager = node._capybara_get_summon_manager()
	if not is_instance_valid(manager) or not manager.has_method("reconcile_health") or node.dead:
		return
	node.current_stats.health = manager.reconcile_health(id, hp, maximum)
	node.max_stats.health = maximum
	node._can_move = false
	var broken = damaged or node.current_stats.health * 2 <= maximum
	if broken != node.capybara_has_been_damaged:
		if broken:
			node._capybara_set_damaged()
		else:
			node.capybara_has_been_damaged = false
			node.sprite.texture = node.capybara_intact_texture

func _apply_host_wave_timer_state(snapshot: Dictionary) -> void:
	._apply_host_wave_timer_state(snapshot)
	var main = get_tree().current_scene
	var state = snapshot.get("capybara")
	if not state is Dictionary or not is_instance_valid(main) or main._cleaning_up or _get_snapshot_wave(snapshot) != RunData.current_wave:
		return
	var encounters = Companions.Encounters.ensure(main)
	var events = Companions.Events.ensure(main)
	if state.has("cap_units"):
		events.apply_units(state.cap_units, _host_entities)
	if state.has("prisms") or state.has("toads"):
		Companions.Combat.ensure(main).apply_state(state, _host_entities)
	if state.has("encounters"):
		encounters.apply_rows(_host_entities, state.encounters)
	if state.has("cores"):
		encounters.apply_cores(state.cores)
	for id in state.get("tower_hp", {}):
		var tower = _host_entities.get(id)
		if is_instance_valid(tower) and tower.has_method("_capybara_set_damaged"):
			var row = state.tower_hp[id]
			_apply_tower_health(tower, id, int(row[0]), int(row[1]), bool(row[2]))
	if state.get("kills") is Array:
		var counts = state.kills
		if main.get_meta("friends_capybara_kills", []) != counts:
			get_tree().call_group_flags(SceneTree.GROUP_CALL_REALTIME, "friends_capybara_counters", "friends_display_kills", counts)
		main.set_meta("friends_capybara_kills", counts)
		for index in range(min(RunData.get_player_count(), counts.size())):
			RunData.capybara_killed_enemies[index] = int(counts[index])
	for index in state.get("flags", {}):
		SoulFlag.restore(int(index), state.flags[index])
	if state.has("souls"):
		_apply_souls(main, state.souls)
	if state.has("orbits"):
		_apply_orbits(main, state.orbits)
	for seat in state.get("fox_rewards", {}):
		var index = int(seat)
		var effect = RunData.get_player_effect(Keys.generate_hash("foxfire_block"), index)
		var key = Keys.generate_hash("character_Daji")
		var tracked = RunData.tracked_item_effects[index]
		if not effect.empty() and tracked.has(key):
			var delta = int(state.fox_rewards[seat]) - int(tracked[key])
			if delta != 0:
				RunData.add_stat(effect[0][0], delta, index)
				tracked[key] = int(state.fox_rewards[seat])
	for id in state.get("structures", {}):
		var turret = _host_entities.get(id)
		if is_instance_valid(turret) and not turret.dead:
			var pos = state.structures[id]
			turret.global_position = Vector2(pos[0], pos[1])
	for id in state.get("whales", {}):
		var whale = _host_entities.get(id)
		if is_instance_valid(whale) and not whale.dead and whale.has_method("_capybara_shoot"):
			var row = state.whales[id]
			whale.capybara_structures_spawned = int(row[0])
			if row[1] and not whale.capybara_absorbing:
				whale._capybara_start_absorbing()
			elif not row[1] and whale.capybara_absorbing:
				whale._capybara_stop_absorbing()
			var shots = int(row[2])
			var previous = int(whale.get_meta("friends_last_volley", max(0, shots - 1)))
			for volley in row[3]:
				if int(volley[0]) > previous:
					whale.friends_replay_volley(volley)
			whale.set_meta("friends_last_volley", shots)

func _configure_host_motion_pet(node: Node) -> void:
	if node.filename.begins_with(Companions.PETS):
		# Native dash, beam and weapon controllers enable their hitboxes only in
		# attack frames. Forcing every shape on also enables dormant attacks.
		node.set_process(true)
		node.set_physics_process(true)
		return
	._configure_host_motion_pet(node)

func _apply_souls(main, rows: Array) -> void:
	var controller = main._capybara_ensure_soul_flag_controller()
	if controller._stopped:
		return
	var remaining = {}
	for entry in controller._souls:
		var soul = entry[0].get_ref()
		if is_instance_valid(soul) and not soul.is_queued_for_deletion() and soul.has_meta("friends_soul_id"):
			remaining[int(soul.get_meta("friends_soul_id"))] = soul
	for row in rows:
		var id = int(row[0])
		var owner = int(row[2])
		if owner < 0 or owner >= main._players.size():
			continue
		var pos = Vector2(row[4], row[5])
		var soul = remaining.get(id)
		if not is_instance_valid(soul):
			var path = str(row[1])
			if not path.begins_with("res://") or not path.ends_with(".tscn") or not ResourceLoader.exists(path, "PackedScene"):
				continue
			var count = controller._souls.size()
			controller._spawn_soul(load(path), pos, owner, bool(row[3]))
			if controller._souls.size() == count:
				continue
			soul = controller._souls.back()[0].get_ref()
			soul.set_meta("friends_soul_id", id)
		soul.global_position = pos
		remaining.erase(id)
	for soul in remaining.values():
		var charm = controller._get_charm_behavior(soul)
		soul.cleaning_up = true
		if not soul.dead and is_instance_valid(charm) and charm.charmed:
			charm.uncharm()
			charm.charmed = false
		soul._hitbox.disable()
		soul.queue_free()
	for i in range(controller._souls.size() - 1, -1, -1):
		var soul = controller._souls[i][0].get_ref()
		if not is_instance_valid(soul) or soul.is_queued_for_deletion():
			controller._souls.remove(i)

func _apply_orbits(main, rows: Array) -> void:
	var local = {}
	for node in get_tree().get_nodes_in_group(Companions.ORBIT_GROUP):
		if node.dead or node.is_queued_for_deletion() or not is_instance_valid(node._owner_player) or (node.has_method("_capybara_die") and not node.holy_light.visible):
			continue
		var key = "%s/%s" % [Companions.ORBITS.find(node.filename), node.player_index]
		if not local.has(key):
			local[key] = []
		local[key].append(node)
	var counts = {}
	for row in rows:
		var key = "%s/%s" % [int(row[0]), int(row[1])]
		counts[key] = int(counts.get(key, 0)) + 1
	var used = {}
	for row in rows:
		var kind = int(row[0])
		var owner = int(row[1])
		if kind < 0 or kind >= Companions.ORBITS.size() or owner < 0 or owner >= main._players.size():
			continue
		var key = "%s/%s" % [kind, owner]
		var slot = int(used.get(key, 0))
		used[key] = slot + 1
		var existing = local.get(key, [])
		var orbit = existing[slot] if slot < existing.size() else _spawn_orbit(main, kind, owner, slot, counts[key])
		if is_instance_valid(orbit):
			orbit._phase = float(row[2])
			orbit._angle = float(row[3])
			if kind == 0:
				orbit.capybara_hit_time = int(row[4])
	for key in local:
		for slot in range(int(used.get(key, 0)), local[key].size()):
			local[key][slot].queue_free()

func _spawn_orbit(main, kind: int, owner: int, slot: int, count: int):
	var item_id = Keys.generate_hash("item_foxfire" if kind == 0 else "item_golden_wings")
	var items = []
	for item in RunData.get_player_items_ref(owner):
		if item.my_id_hash == item_id:
			items.append(item)
	if slot >= items.size() and kind == 1:
		# Reviving the angel awards a wing during combat on the host.
		var wing = ItemService.get_item_from_id(item_id)
		if wing != null:
			RunData.add_item(wing, owner)
			items.append(wing)
	var key = "foxfire_count" if kind == 0 else "capybara_holy_sword_of_judgement"
	var effects = RunData.get_player_effect(Keys.generate_hash(key), owner)
	if slot >= items.size() or slot >= effects.size():
		return null
	var player = main._players[owner]
	var args = EntitySpawner.SpawnEntityArgs.new(player.global_position, -1)
	args.player_index = owner
	var orbit = main._entity_spawner.spawn_entity(load(Companions.ORBITS[kind]), args)
	orbit.capybara_init_trajectory(slot, count, player, effects[slot], items[slot])
	return orbit
