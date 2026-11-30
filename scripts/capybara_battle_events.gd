extends Node

const MOD = "wushuangabao-BrotatoOnlineFriends"
const OPTIONS = {"scope":"battle", "reliable":true}
var api
var registry
var serial = 0
var seen = {}
var pending = []
var totals = {}
var submitted = {}
var dirty = {}
var flush_scheduled = false
var special = {}
var last_rows = {}
var next_sample = 0
var next_refresh = 0
var unit_seq = 0
var last_unit_seq = 0
var aura_batch = {}
var lantern_inputs = {}

# One cumulative sample per lantern and local seat per interval, even for rapid fire.
func queue_lantern_input(id, seat, total, push):
	if lantern_inputs.empty():
		get_tree().create_timer(0.07, false).connect("timeout", self, "_flush_lanterns")
	var key = id + "_" + str(seat)
	if push == Vector2.ZERO and lantern_inputs.has(key):
		var previous = lantern_inputs[key]
		push = Vector2(previous[3], previous[4])
	lantern_inputs.erase(key)
	lantern_inputs[key] = [id, seat, total, push.x, push.y]

func _flush_lanterns():
	if not get_parent()._cleaning_up:
		api.send_to_host(MOD, "capybara_lantern_input", {"wave":RunData.current_wave, "rows":lantern_inputs.values()}, OPTIONS)
	lantern_inputs.clear()

func _receive_lantern_inputs(rows, sender):
	if not rows is Array:
		return
	var slots = api.get_parent().get_node("BrotatoOnlineOnlinePlayerSlotManager")
	var peer = slots.get_remote_steam_id(sender)
	var entities = api.get_parent().get_node("BrotatoOnlineStateSnapshot")._host_entity_by_net_id
	for row in rows:
		if not row is Array or row.size() != 5:
			continue
		var seat = int(row[1])
		if seat < 0 or seat >= RunData.get_player_count() or slots.resolve_owned_player_index(peer, seat) != seat:
			continue
		var unit = entities.get(row[0])
		if is_instance_valid(unit) and unit.is_inside_tree() and not unit.dead and unit.has_method("friends_lantern_input") and registry.get_existing_net_id(unit) == row[0]:
			unit.friends_lantern_input(seat, int(row[2]), Vector2(row[3], row[4]).clamped(1.0))

static func active(node):
	return node.is_inside_tree() and node.get_tree().root.get_meta("brotato_online_session_active", false)

static func ensure(main):
	var service = main.get_node_or_null("FriendsCapybaraBattleEvents")
	if service == null:
		service = load("res://mods-unpacked/wushuangabao-BrotatoOnlineFriends/scripts/capybara_battle_events.gd").new()
		service.name = "FriendsCapybaraBattleEvents"
		main.add_child(service)
	return service

func _ready():
	api = get_tree().get_nodes_in_group("brotato_online_api").front()
	registry = api.get_parent().get_node("BrotatoOnlineNetIdRegistry")
	api.connect("mod_message_received", self, "_receive")
	set_process(false)

func attack(unit, kind, data):
	var id = registry.get_existing_net_id(unit)
	if id == "" or get_parent()._cleaning_up:
		return
	serial += 1
	api.broadcast(MOD, "capybara_attack", {"wave":RunData.current_wave,"id":id,"seq":serial,"kind":kind,"data":data}, OPTIONS)

func capture_volley(unit, behavior, container, first):
	var shots = []
	for i in range(first, container.get_child_count()):
		var shot = container.get_child(i)
		if shot is EnemyProjectile and shot._hitbox.from == unit:
			shots.append([shot.global_position.x, shot.global_position.y, shot.velocity.x, shot.velocity.y, shot._hitbox.damage])
	if not shots.empty():
		attack(unit, "volley", [str(unit.get_path_to(behavior)), shots])

func aura_changed(unit, row):
	var id = registry.get_existing_net_id(unit)
	if id != "":
		if aura_batch.empty():
			call_deferred("_send_aura")
		if aura_batch.has(id) and aura_batch[id][0]:
			row[0] = true
		aura_batch[id] = row

func _send_aura():
	serial += 1
	api.broadcast(MOD, "capybara_aura", {"wave":RunData.current_wave,"seq":serial,"rows":aura_batch}, OPTIONS)
	aura_batch = {}

static func is_tiger_ghost(unit):
	if not unit is Enemy:
		return false
	if unit.has_meta("friends_ghost_id") and unit.get_meta("friends_ghost_id") == unit.get_meta("brotato_online_net_id", ""):
		return true
	return is_instance_valid(unit.source_spawner) and unit.source_spawner.has_method("_capybara_on_ghost_spawned")

func write_state(state):
	var now = OS.get_ticks_msec()
	if special.empty() or now < next_sample:
		return
	next_sample = now + 240
	var refresh = now >= next_refresh
	if refresh:
		next_refresh = now + 1200
	var rows = {}
	for id in special.keys():
		var n = special[id].get_ref()
		if not is_instance_valid(n) or n.dead or not n.is_inside_tree() or registry.get_existing_net_id(n) != id:
			special.erase(id)
			last_rows.erase(id)
			continue
		var row
		var angles = []
		if n.has_method("friends_lantern_event"):
			# Only lit lanterns are tracked. Use the existing low-rate snapshot
			# to correct drift even if collisions only moved the client's copy.
			rows[id] = [round(n.global_position.x), round(n.global_position.y)]
			continue
		elif n.has_method("_capybara_reset_shell"):
			row = [n.capybara_shell_closed,n.capybara_armor_stacks,n.current_stats.armor,n.max_stats.armor]
		elif n.has_method("_capybara_on_ghost_spawned"):
			var ghosts = []
			for key in n.capybara_summoned_ghosts:
				var ghost = n.capybara_summoned_ghosts[key]
				if is_instance_valid(ghost) and not ghost.dead:
					var gid = registry.get_existing_net_id(ghost)
					if gid != "":
						var snapshot = api.get_parent().get_node("BrotatoOnlineStateSnapshot")
						if not ghost.is_connected("died", snapshot, "_on_tower_enemy_died"):
							ghost.connect("died", snapshot, "_on_tower_enemy_died", [gid], CONNECT_ONESHOT)
						ghosts.append(gid)
						angles.append(n.capybara_orbit_states[key].angle)
			row = [n.capybara_dead_ghost_count,ghosts,n.max_stats.health]
		elif "capybara_zone_scale" in n:
			row = [n.capybara_zone_scale,n.capybara_is_boost_mode]
		else:
			continue
		if refresh or row != last_rows.get(id):
			last_rows[id] = row
			rows[id] = row + [angles] if n.has_method("_capybara_on_ghost_spawned") else row
	if not rows.empty():
		unit_seq += 1
		state["cap_units"] = [unit_seq, rows]

func apply_units(batch, entities):
	if int(batch[0]) <= last_unit_seq:
		return
	last_unit_seq = int(batch[0])
	for id in batch[1]:
		var n = entities.get(id)
		if not is_instance_valid(n) or n.dead:
			continue
		var row = batch[1][id]
		if n.has_method("friends_lantern_event"):
			if n.capybara_state == n.CapybaraState.EXPLODING:
				var pos = Vector2(row[0], row[1])
				if n.global_position.distance_to(pos) > 24:
					n.global_position = pos
		elif n.has_method("friends_shell"):
			n.friends_shell(row)
		elif n.has_method("_capybara_on_ghost_spawned"):
			if n.capybara_dead_ghost_count != int(row[0]):
				n.capybara_dead_ghost_count = int(row[0])
				n._capybara_apply_growth(n.capybara_spawn_generation)
			n.max_stats.health = int(row[2])
			var live = {}
			for i in row[1].size():
				var g = entities.get(row[1][i])
				if not is_instance_valid(g) or g.dead:
					continue
				var key = g.get_instance_id()
				live[key] = g
				g.source_spawner = n
				g.set_meta("friends_ghost_id",row[1][i])
				if not n.capybara_orbit_states.has(key):
					n.capybara_orbit_states[key] = {"mode":g.mode,"can_move":g._can_move,"angle":0.0}
					g.set_deferred("mode", RigidBody2D.MODE_STATIC)
				n.capybara_orbit_states[key].angle = row[3][i]
			for key in n.capybara_summoned_ghosts.keys():
				if not live.has(key):
					n._capybara_release_ghost(key,n.capybara_summoned_ghosts[key])
			n.capybara_summoned_ghosts = live
			n.capybara_orbit_authoritative = true
		elif "capybara_zone_scale" in n:
			n.capybara_is_boost_mode = row[1]
			if n.capybara_zone_scale != row[0]:
				n.capybara_zone_scale = row[0]
				n.capybara_boost_collision.shape.set_deferred("radius",n.capybara_base_zone_radius * row[0])
				n.capybara_aura.scale = n.capybara_base_aura_scale * row[0]
				n._capybara_update_attack_state()

func bind_weapon(weapon, healer):
	if not is_instance_valid(weapon) or not weapon.is_inside_tree():
		return
	var main = get_parent()
	if healer:
		weapon.add_to_group("friends_blood_swords")
		if not main.is_connected("capybara_healed", self, "_heal"):
			main.connect("capybara_healed", self, "_heal")
	else:
		weapon.add_to_group("friends_calorie_guns")
		var owner = weapon.get_parent().get_parent()
		if owner is Pet:
			if owner.player_index < 0 or owner.player_index >= owner.players_ref.size():
				return
			owner = owner.players_ref[owner.player_index]
		if owner.has_signal("capybara_consumable_picked_up") and not owner.is_connected("capybara_consumable_picked_up", self, "_pickup"):
			owner.connect("capybara_consumable_picked_up", self, "_pickup", [owner.player_index])

func _heal(amount, seat):
	_credit(seat, 0, amount)

func _pickup(_item, seat):
	_credit(seat, 1, 1)

func _credit(seat, kind, amount):
	if not api.owns_player(seat) or amount <= 0:
		return
	var key = str(seat)
	var row = submitted.get(key, [0, 0]).duplicate()
	row[kind] += int(amount)
	submitted[key] = row
	_apply_credit(key, row)
	dirty[key] = row
	if not flush_scheduled:
		flush_scheduled = true
		get_tree().create_timer(0.09, true).connect("timeout", self, "_flush")

func _flush():
	flush_scheduled = false
	var payload = {"wave":RunData.current_wave, "rows":dirty}
	dirty = {}
	if api.is_host():
		api.broadcast(MOD, "capybara_growth", payload, OPTIONS)
	else:
		api.send_to_host(MOD, "capybara_growth", payload, OPTIONS)

func _apply_credit(key, row):
	var old = totals.get(key, [0,0])
	var heal = int(row[0]) - int(old[0])
	var fruits = int(row[1]) - int(old[1])
	if heal < 0 or fruits < 0 or (heal == 0 and fruits == 0):
		return false
	totals[key] = row.duplicate()
	if heal > 0:
		for weapon in get_tree().get_nodes_in_group("friends_blood_swords"):
			weapon.capybara_healed_health += heal
	if fruits > 0:
		for weapon in get_tree().get_nodes_in_group("friends_calorie_guns"):
			if weapon.player_index == int(key) and weapon.consumables_needed > 0:
				var count = weapon.consumable_picked + fruits
				weapon.capybara_bonus_damage += int(count / weapon.consumables_needed) * weapon.capybara_damage_to_add
				weapon.consumable_picked = count % weapon.consumables_needed
				weapon.init_stats(false)
	return true

func _receive(mod, route, payload, meta):
	if mod != MOD or not route in ["capybara_attack","capybara_growth","capybara_aura","capybara_lantern_input"] or meta.get("scope") != "battle" or int(payload.get("wave",-1)) != RunData.current_wave:
		return
	if get_parent()._cleaning_up and route != "capybara_growth":
		return
	if route == "capybara_lantern_input":
		if api.is_host() and meta.from_role == "client":
			_receive_lantern_inputs(payload.get("rows"), int(meta.from_player_index))
		return
	if route == "capybara_aura":
		if api.is_client() and meta.from_role == "host":
			for id in payload.rows:
				pending.append([OS.get_ticks_msec()+2500, {"id":id,"seq":payload.seq,"kind":"aura","data":payload.rows[id]}])
			_process(0)
		return
	if route == "capybara_attack":
		if api.is_client() and meta.from_role == "host":
			pending.append([OS.get_ticks_msec() + 2500, payload])
			_process(0)
		return
	var from_client = api.is_host() and meta.from_role == "client"
	if not from_client and not (api.is_client() and meta.from_role == "host"):
		return
	var relay = {}
	for key in payload.rows:
		var seat = int(key)
		var row = payload.rows[key]
		if seat < 0 or seat >= RunData.get_player_count() or not row is Array or row.size() != 2:
			continue
		if from_client:
			var slots = api.get_parent().get_node("BrotatoOnlineOnlinePlayerSlotManager")
			if slots.resolve_owned_player_index(slots.get_remote_steam_id(int(meta.from_player_index)), seat) != seat:
				continue
		if _apply_credit(key, row):
			relay[key] = row
	if from_client and not relay.empty():
		api.broadcast(MOD, route, {"wave":RunData.current_wave,"rows":relay}, OPTIONS)

func _process(_delta):
	var entities = api.get_parent().get_node("BrotatoOnlineBattleReplicaManager")._host_entities
	for entry in pending.duplicate():
		var p = entry[1]
		var unit = entities.get(p.id)
		if not is_instance_valid(unit) and OS.get_ticks_msec() < entry[0]:
			continue
		pending.erase(entry)
		var key = str(p.id) + ("_aura" if p.kind == "aura" else "_attack")
		if not is_instance_valid(unit) or unit.dead or get_parent()._cleaning_up or int(p.seq) <= int(seen.get(key,0)):
			continue
		seen[key] = int(p.seq)
		if p.kind == "aura":
			var row = p.data
			if row[0] and not unit.is_boosted:
				var args = BoostArgs.new()
				args.hp_boost = int(row[1])
				args.damage_boost = int(row[2])
				args.speed_boost = int(row[3])
				unit.boost(args)
			unit.current_stats.health = int(row[4])
			unit.max_stats.health = int(row[5])
			unit.current_stats.armor = int(row[6])
			unit.max_stats.armor = int(row[7])
			unit.emit_signal("health_updated",unit,unit.current_stats.health,unit.max_stats.health)
		elif p.kind == "volley":
			var behavior = unit.get_node_or_null(p.data[0])
			if behavior == null or not behavior is ShootingAttackBehavior:
				continue
			for row in p.data[1]:
				var v = Vector2(row[2],row[3])
				var shot = behavior.spawn_projectile(v.angle(),Vector2(row[0],row[1]),0)
				if is_instance_valid(shot):
					shot.velocity = v
					shot.set_damage(row[4])
		elif p.kind in ["hat_start", "hat_land", "hat_cancel"] and unit.has_method("friends_hat_event"):
			unit.friends_hat_event(p.kind, p.data)
		elif p.kind in ["lantern_lit", "lantern_blast"] and unit.has_method("friends_lantern_event"):
			if unit.get_meta("brotato_online_net_id", "") == p.id:
				unit.friends_lantern_event(p.kind, p.data)
		elif unit.has_method("friends_tail_event"):
			unit.friends_tail_event(p.kind, p.data)
	set_process(not pending.empty())
