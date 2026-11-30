extends Node

const MOD = "wushuangabao-BrotatoOnlineFriends"
const CORE_DIR = "res://mods-unpacked/Dbear-Capybara/contents/zones/saint_world_zone/000_all/treasure_basin/"
const CORE_SCENE = CORE_DIR + "treasure_basin_level_loot.tscn"
const HEARTBEAT_MS = 800
var api
var registry
var tracked = {}
var last_rows = {}
var next_refresh = 0
var cores = {}
var next_core_id = 0
var last_cores = {}
var furnace_hits = {}
var removed_prey = {}
var pending_prey = []

static func ensure(main):
	var node = main.get_node_or_null("FriendsCapybaraEncounters")
	if node == null:
		node = load("res://mods-unpacked/wushuangabao-BrotatoOnlineFriends/scripts/capybara_encounters.gd").new()
		node.name = "FriendsCapybaraEncounters"
		main.add_child(node)
	return node

func _ready():
	api = get_tree().get_nodes_in_group("brotato_online_api").front()
	registry = api.get_parent().get_node("BrotatoOnlineNetIdRegistry")
	api.connect("mod_message_received", self, "_message")

func track(entity, id):
	if entity.has_method("friends_dive_state") or entity.has_method("_capybara_gain_devour_growth") or entity.has_method("_capybara_reset_evolution") or "capybara_phase_transition" in entity:
		tracked[id] = weakref(entity)

func write_state(state: Dictionary):
	var now = OS.get_ticks_msec()
	var refresh = now >= next_refresh
	if refresh:
		next_refresh = now + HEARTBEAT_MS
	var rows = {}
	for id in tracked.keys():
		var entity = tracked[id].get_ref()
		if not is_instance_valid(entity) or entity.dead or not entity.is_inside_tree() or registry.get_existing_net_id(entity) != id:
			tracked.erase(id)
			last_rows.erase(id)
			continue
		var row
		if entity.has_method("friends_dive_state"):
			row = entity.friends_dive_state()
		elif entity.has_method("_capybara_gain_devour_growth"):
			row = [entity.capybara_devoured_enemy_count]
		elif entity.has_method("_capybara_reset_evolution"):
			row = [entity.evolution]
		else:
			row = [entity._current_state, entity.capybara_phase_transition.capybara_active]
		if refresh or not last_rows.has(id) or last_rows[id] != row:
			last_rows[id] = row.duplicate()
			if entity.has_method("friends_dive_state"):
				row.append(int(entity.capybara_state_elapsed * 1000))
			elif entity.has_method("_capybara_reset_evolution"):
				row.append(entity.gold_count)
				row.append(entity.current_stats.health)
				row.append(entity.max_stats.health)
			elif "capybara_phase_transition" in entity:
				row.append(int(entity.capybara_phase_transition.capybara_timer.time_left * 1000))
			elif entity.has_method("_capybara_gain_devour_growth"):
				row.append(entity.current_stats.health)
				row.append(entity.max_stats.health)
			rows[id] = row
	if not rows.empty():
		state["encounters"] = rows
	if next_core_id == 0:
		return
	var ground = {}
	for id in cores.keys():
		var core = cores[id].get_ref()
		if not is_instance_valid(core) or core.already_picked_up or core.is_queued_for_deletion():
			cores.erase(id)
		else:
			ground[id] = [int(core.global_position.x), int(core.global_position.y)]
	if refresh or last_cores != ground:
		state["cores"] = ground
		last_cores = ground

func apply_rows(entities: Dictionary, rows: Dictionary):
	for id in rows:
		var entity = entities.get(id)
		if not is_instance_valid(entity) or entity.dead or entity.get_meta("brotato_online_net_id", "") != id:
			continue
		var row = rows[id]
		if entity.has_method("friends_apply_dive"):
			entity.friends_apply_dive(row)
		elif entity.has_method("_capybara_gain_devour_growth"):
			if entity.capybara_devoured_enemy_count != int(row[0]) and int(row[0]) > 0:
				entity.capybara_devoured_enemy_count = int(row[0]) - 1
				entity._capybara_gain_devour_growth()
				entity.current_stats.health = int(row[1])
				entity.max_stats.health = int(row[2])
		elif entity.has_method("_capybara_reset_evolution"):
			entity._can_move = false
			entity.gold_count = int(row[1])
			if int(row[0]) > entity.evolution:
				entity.evolve(int(row[0]))
			entity.max_stats.health = int(row[3])
			entity.current_stats.health = reconcile_furnace_health(id, entity, int(row[2]))
			entity.on_health_updated(entity, entity.current_stats.health, entity.max_stats.health)
		elif "capybara_phase_transition" in entity:
			var transition = entity.capybara_phase_transition
			var stage = int(row[0])
			if stage > entity._current_state and stage < entity._states.size():
				if transition.capybara_active:
					transition.capybara_finish()
				entity._current_state = stage
				entity._current_movement_behavior = entity._states[stage][2]
				entity._current_attack_behavior = entity._states[stage][3]
				entity.on_state_changed(stage)
			if transition.capybara_active:
				if not row[1]:
					transition.capybara_finish()
				elif abs(transition.capybara_timer.time_left - float(row[2])/1000.0) > 0.12:
					transition.capybara_timer.start(max(0.01, float(row[2])/1000.0))

func record_devoured(enemy):
	if not api.is_host():
		return
	var id = registry.get_existing_net_id(enemy)
	if id != "":
		if pending_prey.empty():
			call_deferred("_flush_prey")
		pending_prey.append(id)

func _flush_prey():
	if not get_parent()._cleaning_up:
		api.broadcast(MOD, "capybara_devoured", {"ids": pending_prey, "wave": RunData.current_wave}, {"scope":"battle","reliable":true})
	pending_prey = []

func retire_prey(id, node):
	if not removed_prey.has(id) or not is_instance_valid(node) or node.dead or node.get_meta("brotato_online_net_id", "") != id:
		return
	node.set_meta("brotato_online_remote_death_applying", true)
	var args = Entity.DieArgs.new()
	args.enemy_killed_by_player = false
	node.die(args)

func add_core(core):
	next_core_id += 1
	cores[str(next_core_id)] = weakref(core)

func remember_furnace_hit(furnace):
	var id = str(furnace.get_meta("brotato_online_net_id"))
	furnace_hits[id] = [furnace.evolution, furnace.max_stats.health, furnace.current_stats.health]

func reconcile_furnace_health(id, furnace, host_hp: int) -> int:
	var hit = furnace_hits.get(id)
	if hit == null:
		return host_hp
	if furnace.evolution != hit[0] or furnace.max_stats.health != hit[1] or host_hp <= hit[2]:
		furnace_hits.erase(id)
		return host_hp
	# The next periodic host sample is also the retry clock. Many local hits
	# collapse to one minimum per stage, and acknowledged damage costs no packets.
	api.send_to_host(MOD, "capybara_furnace_hp", {"id":id, "hit":hit, "wave":RunData.current_wave}, {"scope":"battle","reliable":false})
	return int(hit[2])

func apply_cores(ground: Dictionary):
	var main = get_parent()
	for id in cores.keys():
		if not ground.has(id):
			var core = cores[id].get_ref()
			if is_instance_valid(core):
				main._consumables.erase(core)
				core.queue_free()
			cores.erase(id)
	for id in ground:
		if cores.has(id) and is_instance_valid(cores[id].get_ref()):
			continue
		var data = ItemService.get_element(ItemService.consumables, Keys.consumable_fruit_hash).duplicate()
		data.my_id = "capybara_treasure_basin_level_loot"
		data.my_id_hash = Keys.generate_hash(data.my_id)
		data.effects = []
		data.to_be_processed_at_end_of_wave = false
		data.icon = load(CORE_DIR + "cp_golden_core.png")
		var core = load(CORE_SCENE).instance()
		core.set_meta("friends_core_replica", id)
		core.consumable_data = data
		main._consumables_container.add_child(core)
		core.set_texture(data.icon)
		var pos = Vector2(ground[id][0], ground[id][1])
		core.drop(pos, 0.0, pos)
		main._consumables.append(core)
		cores[id] = weakref(core)

func request_core(core, seat: int):
	if not api.owns_player(seat) or get_parent()._cleaning_up or core.has_meta("friends_core_requested"):
		return
	if api.send_to_host(MOD, "capybara_core_pickup", {"id":core.get_meta("friends_core_replica"), "seat":seat, "wave":RunData.current_wave}, {"scope":"battle","reliable":true}):
		core.set_meta("friends_core_requested", true)

func request_threshold(boss):
	var stage = boss._current_state
	var request = [boss.get_meta("brotato_online_net_id"), stage]
	var floor_hp = boss.capybara_phase_transition.capybara_next_health_floor()
	if boss.capybara_phase_transition.capybara_active or floor_hp <= 0 or boss.current_stats.health > floor_hp or boss.get_meta("friends_requested_stage", []) == request:
		return
	if api.send_to_host(MOD, "capybara_phase_floor", {"id":request[0], "stage":stage, "wave":RunData.current_wave}, {"scope":"battle","reliable":true}):
		boss.set_meta("friends_requested_stage", request)

func _message(mod_id, route, payload, meta):
	if mod_id != MOD or meta.get("scope") != "battle" or int(payload.get("wave", -1)) != RunData.current_wave or get_parent()._cleaning_up:
		return
	if route == "capybara_devoured" and api.is_client() and meta.from_role == "host":
		var entities = api.get_parent().get_node("BrotatoOnlineBattleReplicaManager")._host_entities
		for id in payload.get("ids", []):
			removed_prey[id] = true
			retire_prey(id, entities.get(id))
	elif route == "capybara_furnace_hp" and api.is_host() and meta.from_role == "client" and int(meta.from_player_index) >= 0:
		var id = str(payload.get("id", ""))
		var entity = tracked[id].get_ref() if tracked.has(id) else null
		var hit = payload.get("hit")
		if not is_instance_valid(entity) or entity.dead or registry.get_existing_net_id(entity) != id or not entity.has_method("_capybara_reset_evolution") or not hit is Array or hit.size() != 3:
			return
		var hp = int(hit[2])
		if int(hit[0]) == entity.evolution and int(hit[1]) == entity.max_stats.health and hp > 0 and hp < entity.current_stats.health:
			entity.current_stats.health = hp
			entity.emit_signal("health_updated", entity, hp, entity.max_stats.health)
	elif route == "capybara_phase_floor" and api.is_host() and meta.from_role == "client" and int(meta.from_player_index) >= 0:
		var id = str(payload.get("id", ""))
		var boss = tracked[id].get_ref() if tracked.has(id) else null
		if is_instance_valid(boss) and not boss.dead and registry.get_existing_net_id(boss) == id and "capybara_phase_transition" in boss and boss._current_state == int(payload.get("stage", -2)):
			api.get_parent().get_node("BrotatoOnlineStateSnapshot")._handle_mod_protected_hit(boss, boss.current_stats.health)
	elif route == "capybara_core_pickup" and api.is_host() and meta.from_role == "client":
		var seat = int(payload.get("seat", -1))
		var sender = int(meta.from_player_index)
		var slots = api.get_parent().get_node("BrotatoOnlineOnlinePlayerSlotManager")
		if sender < 0 or seat < 0 or seat >= get_parent()._players.size() or get_parent()._players[seat].dead:
			return
		if slots.resolve_owned_player_index(slots.get_remote_steam_id(sender), seat) != seat:
			return
		var id = str(payload.get("id", ""))
		if cores.has(id):
			var core = cores[id].get_ref()
			if is_instance_valid(core) and not core.already_picked_up and not core.is_queued_for_deletion():
				core.pickup(seat)
