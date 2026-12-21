extends Node

const MOD = "wushuangabao-BrotatoOnlineFriends"
const CORE = "item_crystal_turret_charge"
const SPENT = "item_used_crystal_turret_charge"
const CORE_PATH = "res://mods-unpacked/Dbear-Capybara/contents/items/crystal_turret_charge/"
const PRISM_INTERVAL = 450
const MEAL_INTERVAL = 140

var api
var registry
var prisms = {}
var next_prism = 0
var prism_seq = 0
var applied_prism = 0
var meals = {}
var next_meal = 0
var sequence = 0
var inputs = {}
var input_sequence = 0
var inputs_seen = {}
var volley_seen = {}
var sources = {}
var visual_meal = {}
var charges = {}
var charge_number = 0
var charge_seats = {}
var last_prism = []
var next_prism_refresh = 0
var meal_sample = 0
var last_meal_sample = 0

func remember_source(id, frog):
	# A death volley can arrive after the enemy has entered its pool.
	var old = frog.get_meta("friends_toad_source", "")
	if old != id:
		sources.erase(old)
		visual_meal.erase(old)
		frog.set_meta("friends_toad_source", id)
	sources[id] = weakref(frog)

static func ensure(main):
	var node = main.get_node_or_null("FriendsCapybaraPrismToad")
	if node == null:
		node = load("res://mods-unpacked/wushuangabao-BrotatoOnlineFriends/scripts/capybara_prism_toad.gd").new()
		node.name = "FriendsCapybaraPrismToad"
		main.add_child(node)
	return node

static func for_frog(frog):
	if not frog.is_inside_tree() or not frog.get_tree().root.get_meta("brotato_online_session_active", false):
		return null
	var main = frog.get_tree().current_scene
	if not is_instance_valid(main) or not main.has_method("_capybara_ensure_soul_flag_controller") or main._cleaning_up:
		return null
	return ensure(main)

func _ready():
	api = get_tree().get_nodes_in_group("brotato_online_api").front()
	registry = api.get_parent().get_node("BrotatoOnlineNetIdRegistry")
	api.connect("mod_message_received", self, "_message")

func _prism_state(seat: int) -> Array:
	var tracked = RunData.tracked_item_effects[seat]
	var tiers = []
	for tier in 4:
		tiers.append(tracked.get(Keys.generate_hash("item_cp_crystal_turret_" + str(tier)), null))
	return [RunData.get_nb_item(Keys.generate_hash(CORE), seat), RunData.get_nb_item(Keys.generate_hash(SPENT), seat), tiers]

func write_state(state):
	var now = OS.get_ticks_msec()
	if (not prisms.empty() or charge_number > 0) and now >= next_prism:
		next_prism = now + PRISM_INTERVAL
		var towers = {}
		var owners = {}
		for seat in charge_seats:
			owners[str(seat)] = _prism_state(seat)
		for id in prisms.keys():
			var tower = prisms[id].get_ref()
			if not is_instance_valid(tower) or tower.dead or not tower.is_inside_tree() or registry.get_existing_net_id(tower) != id:
				prisms.erase(id)
				continue
			var seat = tower.player_index
			if seat < 0 or seat >= RunData.get_player_count():
				continue
			towers[id] = [seat, tower.energy_bar.capybara_current_energy]
			if not owners.has(str(seat)):
				owners[str(seat)] = _prism_state(seat)
		var ground = {}
		for id in charges.keys():
			var drop = charges[id].get_ref()
			if not is_instance_valid(drop) or not drop.is_inside_tree() or drop.already_picked_up or drop.get_meta("friends_charge_id", "") != id:
				charges.erase(id)
			else:
				ground[id] = [int(drop.push_back_destination.x), int(drop.push_back_destination.y)]
		var result = [towers, owners, ground]
		if result != last_prism or now >= next_prism_refresh:
			last_prism = result.duplicate(true)
			next_prism_refresh = now + 2400
			prism_seq += 1
			state["prisms"] = [prism_seq, towers, owners, ground]
	if meals.empty() or now < next_meal:
		return
	next_meal = now + MEAL_INTERVAL
	var rows = {}
	for id in meals.keys():
		var frog = meals[id][0].get_ref()
		if not is_instance_valid(frog) or frog.dead or not frog.is_inside_tree() or registry.get_existing_net_id(frog) != id:
			meals.erase(id)
		elif frog.has_method("_capybara_spit_one"):
			var ready = frog._capybara_state in [frog.SPIT_PREP, frog.SPITTING]
			if frog._capybara_state == frog.EATING or (ready and frog.projectiles_eaten > 0):
				rows[id] = [meals[id][1], frog.projectiles_eaten, frog._capybara_swallowed_damage, frog._capybara_eating_time, ready]
			else:
				meals.erase(id)
		elif frog.capybara_is_eating or frog.capybara_has_finished_eating:
			rows[id] = [meals[id][1], frog.projectiles_eaten, frog.capybara_eaten_projectile_damage, frog.capybara_eating_time_left, frog.capybara_has_finished_eating]
		else:
			meals.erase(id)
	if not rows.empty():
		meal_sample += 1
		state["toads"] = [meal_sample, rows]

func retire_native_charge(drop):
	var main = get_parent()
	if is_instance_valid(drop) and drop.is_inside_tree() and not drop.already_picked_up:
		drop.already_picked_up = true
		main._consumables.erase(drop)
		main._capybara_stop_special_consumable_fog_light(drop)
		drop.reset()
		main.add_node_to_pool(drop, main.capybara_special_consumable_pool_id)

func register_charge(drop):
	charge_number += 1
	var id = str(charge_number)
	drop.set_meta("friends_charge_id", id)
	charges[id] = weakref(drop)
	if not drop.is_connected("picked_up", self, "_host_charge_picked"):
		drop.connect("picked_up", self, "_host_charge_picked")
	next_prism = 0

func _host_charge_picked(drop, seat):
	if drop.get_meta("capybara_special_item_id", -1) == Keys.generate_hash(CORE) and drop.has_meta("friends_charge_id"):
		charges.erase(drop.get_meta("friends_charge_id"))
		drop.remove_meta("friends_charge_id")
		if seat >= 0 and seat < RunData.get_player_count():
			charge_seats[seat] = true
		next_prism = 0

func _apply_charges(ground):
	var main = get_parent()
	for id in charges.keys():
		if not ground.has(id):
			var drop = charges[id].get_ref()
			if is_instance_valid(drop):
				main._capybara_stop_special_consumable_fog_light(drop)
				drop.queue_free()
			charges.erase(id)
	for id in ground:
		if charges.has(id):
			continue
		var drop = main.consumable_scene.instance()
		drop.consumable_data = ItemService.get_consumable_for_tier(Tier.UNCOMMON)
		drop.set_meta("friends_charge_replica", id)
		main._consumables_container.add_child(drop)
		drop.set_texture(load(CORE_PATH + "crystal_turret_charge_data.tres").icon)
		drop.sprite.add_child(RunData.capybara_get_colorful_flow_light().instance())
		main._capybara_update_special_consumable_fog_light(drop, Keys.generate_hash(CORE))
		var pos = Vector2(ground[id][0], ground[id][1])
		drop.drop(pos, 0.0, pos)
		charges[id] = weakref(drop)

func request_charge(drop, seat, id) -> bool:
	if not api.owns_player(seat) or drop.has_meta("friends_charge_requested") or get_parent()._cleaning_up:
		return false
	if api.send_to_host(MOD, "capybara_charge_pickup", {"id":id, "seat":seat, "wave":RunData.current_wave}, {"scope":"battle","reliable":true}):
		drop.set_meta("friends_charge_requested", true)
		drop.hide()
		return true
	return false

func _apply_prism_owner(seat: int, row):
	for kind in 2:
		var count = int(row[kind])
		var key = Keys.generate_hash(CORE if kind == 0 else SPENT)
		var local = RunData.get_nb_item(key, seat)
		if local == count:
			continue
		var data = load(CORE_PATH + ("crystal_turret_charge_data.tres" if kind == 0 else "used_crystal_turret_charge_data.tres"))
		# Both inventory counts are absolute. Native replacement would add the spent core twice.
		if local > count:
			for held in RunData.get_player_items_ref(seat).duplicate():
				if held.my_id_hash == key:
					RunData.remove_item(held, seat, false, false)
					local -= 1
					if local == count:
						break
		for _i in range(local, count):
			RunData.add_item(data, seat)
	for tier in 4:
		if row[2][tier] is Array:
			var key = Keys.generate_hash("item_cp_crystal_turret_" + str(tier))
			RunData.tracked_item_effects[seat][key] = row[2][tier].duplicate()

func apply_state(state, entities):
	var sample = state.get("prisms")
	if sample is Array and int(sample[0]) > applied_prism:
		applied_prism = int(sample[0])
		_apply_charges(sample[3])
		for seat in sample[2]:
			_apply_prism_owner(int(seat), sample[2][seat])
		for id in sample[1]:
			var tower = entities.get(id)
			if is_instance_valid(tower) and not tower.dead and tower.has_method("capybara_disabled_crystal_turret") and tower.player_index == int(sample[1][id][0]):
				var bar = tower.energy_bar
				var available = RunData.get_stat(Keys.generate_hash("capybara_crystal_turret_energy"), tower.player_index)
				if not is_equal_approx(bar.capybara_last_charged_energy, float(available)):
					bar.capybara_last_charged_energy = available
					bar.capybara_last_charge_item_energy = bar.capybara_sync_charge_items()
				var energy = float(sample[1][id][1])
				if not is_equal_approx(bar.capybara_current_energy, energy):
					bar.capybara_set_energy(energy)
				if energy <= 0:
					tower.capybara_has_shoot = false
	var batch = state.get("toads")
	if not batch is Array or int(batch[0]) <= last_meal_sample:
		return
	last_meal_sample = int(batch[0])
	for id in batch[1]:
		var frog = entities.get(id)
		var row = batch[1][id]
		if not is_instance_valid(frog) or frog.dead or not frog.has_method("_capybara_begin_eating") or int(row[0]) <= int(volley_seen.get(id, 0)):
			continue
		if frog.has_method("_capybara_spit_one"):
			_apply_arc_meal(frog, row)
			continue
		var first = visual_meal.get(id, 0) != int(row[0])
		visual_meal[id] = int(row[0])
		if not frog.capybara_is_eating:
			if frog.capybara_preparing_spit or frog.capybara_is_charging or frog.capybara_has_finished_eating:
				if not first:
					continue
				frog._capybara_reset_eating_state()
			frog._move_locked = false
			frog.capybara_eating_cooldown_left = 0.0
			frog._capybara_begin_eating()
		frog.projectiles_eaten = int(row[1])
		frog.capybara_eaten_projectile_damage = float(row[2])
		frog.capybara_eating_time_left = float(row[3])
		frog._capybara_update_eating_scale()
		if row[4]:
			frog._capybara_finish_eating()

# Capybara 2.1.5 locks movement even while swallowing, and starts preparing
# a spit as soon as one projectile has accumulated (not when at capacity).
func _can_swallow(frog) -> bool:
	if frog.has_method("_capybara_spit_one"):
		return frog._capybara_state == frog.EATING or (frog._capybara_state == frog.WALKING and frog.projectiles_eaten == 0 and frog._capybara_eating_cooldown_left <= 0.0)
	return not (frog.capybara_has_finished_eating or frog.capybara_preparing_spit or frog.capybara_eating_cooldown_left > 0 or frog._move_locked)

func _apply_arc_meal(frog, row):
	if frog._capybara_state in [frog.JUMP_PREP, frog.JUMPING]:
		frog._capybara_reset()
	var preparing = frog._capybara_state in [frog.SPIT_PREP, frog.SPITTING]
	if not row[4] and frog._capybara_state != frog.EATING:
		frog._capybara_begin_eating()
	frog.projectiles_eaten = int(row[1])
	frog._capybara_swallowed_damage = float(row[2])
	frog._capybara_eating_time = float(row[3])
	if row[4] and not preparing:
		frog._capybara_prepare_spit()
	else:
		frog._capybara_update_art()

func _meal_id(frog, id):
	if not meals.has(id):
		sequence += 1
		meals[id] = [weakref(frog), sequence]
	return meals[id][1]

func intercept_projectile(frog, hitbox) -> bool:
	if not is_instance_valid(hitbox) or not hitbox.active or not hitbox.deals_damage or hitbox.ignored_objects.has(frog) or frog.dead or frog._pending_die or frog.cleaning_up:
		return false
	if not _can_swallow(frog):
		return false
	var shot = hitbox.get_parent()
	# 2.1.5 identifies player projectiles by the script hierarchy, including
	# other mods' extensions. Match its test before accounting for a hit.
	var arc = frog.has_method("_capybara_is_player_projectile")
	while is_instance_valid(shot) and shot != frog:
		if (frog._capybara_is_player_projectile(shot) if arc else shot is PlayerProjectile):
			break
		shot = shot.get_parent()
	if not is_instance_valid(shot) or shot == frog or shot.is_queued_for_deletion() or shot._enable_stop_delay or not is_instance_valid(shot._hitbox) or not shot._hitbox.active:
		return false
	if shot.has_method("capybara_can_be_swallowed") and not shot.capybara_can_be_swallowed():
		return false
	var owner = hitbox.from
	if not is_instance_valid(owner) or not "player_index" in owner:
		return _consume_projectile(shot) if arc and api.is_client() else false
	var seat = owner.player_index
	if api.is_host() and (seat < 0 or api.owns_player(seat)):
		var id = registry.get_existing_net_id(frog)
		if id != "":
			_meal_id(frog, id)
		return false
	# Only the peer controlling the weapon reports a swallow. A mirrored copy
	# of the same projectile disappears without counting towards another volley.
	if api.is_client() and api.owns_player(seat):
		var id = str(frog.get_meta("brotato_online_net_id", ""))
		if id == "":
			return _consume_projectile(shot) if arc else false
		if inputs.empty():
			get_tree().create_timer(0.09, false).connect("timeout", self, "_flush_inputs")
		var key = str(seat)
		if not inputs.has(key):
			inputs[key] = {}
		inputs[key][id] = inputs[key].get(id, 0.0) + max(0.0, float(hitbox.damage))
		if not arc:
			return false
		# 2.1.5 enters spit preparation immediately. A hit rejected during
		# host cooldown would never receive a finishing shot, so wait for
		# the host's meal snapshot before changing the replica's state.
	return _consume_projectile(shot)

func _consume_projectile(shot) -> bool:
	shot._hitbox.active = false
	shot.stop()
	return true

func _flush_inputs():
	if not inputs.empty() and not get_parent()._cleaning_up:
		input_sequence += 1
		api.send_to_host(MOD, "capybara_toad_meal", {"seq":input_sequence, "hits":inputs, "wave":RunData.current_wave}, {"scope":"battle","reliable":true})
	inputs = {}

func _eat(frog, amount, id):
	if not _can_swallow(frog):
		return
	var unit = max(1.0, float(frog.max_stats.health)) * max(0.01, frog.capybara_damage_percent_per_projectile) / 100.0
	if frog.has_method("_capybara_spit_one"):
		if frog._capybara_state != frog.EATING:
			frog._capybara_begin_eating()
		_meal_id(frog, id)
		frog._capybara_swallowed_damage += max(0.0, amount)
		frog.projectiles_eaten = int(min(floor(frog._capybara_swallowed_damage / unit), max(1, frog.capybara_max_projectiles_eaten)))
		frog._capybara_update_art()
		frog._capybara_flash_when_eating()
		if frog.projectiles_eaten > 0:
			frog._capybara_finish_eating()
		return
	if not frog.capybara_is_eating:
		frog._capybara_begin_eating()
	if not frog.capybara_is_eating:
		return
	_meal_id(frog, id)
	frog.capybara_eaten_projectile_damage += max(0.0, amount)
	frog.projectiles_eaten = int(min(floor(frog.capybara_eaten_projectile_damage / unit), frog.capybara_max_projectiles_eaten))
	frog.capybara_has_finished_eating = frog.projectiles_eaten >= frog.capybara_max_projectiles_eaten
	frog._capybara_update_eating_scale()
	frog._capybara_flash_when_eating()
	if frog.capybara_has_finished_eating:
		frog._capybara_finish_eating()

func publish_spit(frog, container, first: int, on_death: bool):
	var id = registry.get_existing_net_id(frog)
	if id == "" or get_parent()._cleaning_up:
		return
	var shots = []
	for index in range(first, container.get_child_count()):
		var shot = container.get_child(index)
		if (shot is EnemyProjectile or shot.has_method("_capybara_launch")) and shot._hitbox.from == frog:
			shot.set_meta("friends_spit_source", id)
			var row = [shot.velocity.x, shot.velocity.y, shot._hitbox.damage]
			if shot.has_method("_capybara_launch"):
				row.append(shot._capybara_landing.x)
				row.append(shot._capybara_landing.y)
			shots.append(row)
	if shots.empty() and frog.has_method("_capybara_spit_one"):
		return
	var serial = _meal_id(frog, id)
	var payload = {"id":id, "seq":serial, "wave":RunData.current_wave, "origin":[frog.global_position.x, frog.global_position.y], "shots":shots, "death":on_death}
	meals.erase(id)
	if frog.has_method("_capybara_spit_one"):
		payload.remaining = frog.projectiles_eaten
		# Subsequent snapshots and shots need a fresh sequence. Otherwise
		# the receiver treats the second arc as a duplicate of the first.
		if frog.projectiles_eaten > 0:
			_meal_id(frog, id)
	api.broadcast(MOD, "capybara_toad_spit", payload, {"scope":"battle","reliable":true})

func _message(mod, route, payload, meta):
	if mod != MOD or meta.get("scope") != "battle" or int(payload.get("wave", -1)) != RunData.current_wave or get_parent()._cleaning_up:
		return
	if route == "capybara_toad_meal" and api.is_host() and meta.from_role == "client":
		var sender = int(meta.from_player_index)
		var serial = int(payload.get("seq", 0))
		if sender < 0 or serial <= int(inputs_seen.get(sender, 0)):
			return
		inputs_seen[sender] = serial
		var slots = api.get_parent().get_node("BrotatoOnlineOnlinePlayerSlotManager")
		var entities = api.get_parent().get_node("BrotatoOnlineStateSnapshot")._host_entity_by_net_id
		for key in payload.hits:
			var seat = int(key)
			if seat < 0 or seat >= RunData.get_player_count() or slots.resolve_owned_player_index(slots.get_remote_steam_id(sender), seat) != seat:
				continue
			for id in payload.hits[key]:
				var frog = entities.get(id)
				if is_instance_valid(frog) and not frog.dead and not frog._pending_die and frog.has_method("_capybara_begin_eating") and registry.get_existing_net_id(frog) == id:
					_eat(frog, float(payload.hits[key][id]), id)
	elif route == "capybara_toad_spit" and api.is_client() and meta.from_role == "host":
		var id = str(payload.id)
		var serial = int(payload.seq)
		if serial <= int(volley_seen.get(id, 0)):
			return
		volley_seen[id] = serial
		var frog = sources[id].get_ref() if sources.has(id) else null
		var arc = payload.has("remaining")
		if arc and (not is_instance_valid(frog) or not frog.is_inside_tree() or frog.dead or frog._pending_die or not frog.has_method("_capybara_spit_one")):
			return
		if not arc and is_instance_valid(frog) and frog.has_method("_capybara_spit_one"):
			return
		var attack = null
		if is_instance_valid(frog):
			attack = frog._capybara_spit_attack if arc else frog.capybara_shooting_attack
		var old_delete = false
		if attack != null:
			old_delete = attack.delete_projectile_on_death
			if payload.death:
				attack.delete_projectile_on_death = false
		var pos = Vector2(payload.origin[0], payload.origin[1])
		for row in payload.shots:
			if not row is Array or row.size() < (5 if arc else 3):
				continue
			var velocity = Vector2(row[0], row[1])
			var shot
			if attack != null:
				shot = attack.spawn_projectile(velocity.angle(), pos, 0)
			else:
				# A late death volley can outlive the pooled enemy's identity.
				var scene = preload("res://projectiles/bullet_enemy/enemy_projectile.tscn")
				var pool_id = Keys.generate_hash(scene.resource_path)
				var main = get_parent()
				shot = main.get_node_from_pool(pool_id, main._enemy_projectiles)
				if not is_instance_valid(shot):
					shot = scene.instance()
					main.add_enemy_projectile(shot)
					shot.set_meta("pool_id", pool_id)
				shot.set_from(null)
				shot.global_position = pos
				shot.rotation = velocity.angle()
				shot.shoot()
			shot.set_meta("friends_spit_source", id)
			shot.velocity = velocity
			shot.set_damage(row[2])
			# Native shoot() schedules _capybara_launch deferred. Set the
			# authoritative target before it calculates warning and trajectory.
			if arc:
				shot._capybara_landing = Vector2(row[3], row[4])
		if attack != null:
			attack.delete_projectile_on_death = old_delete
			if arc:
				frog._capybara_spit_shot_pending = false
				frog.projectiles_eaten = int(payload.remaining)
				if frog.projectiles_eaten <= 0:
					frog._capybara_empty_belly(false)
					frog._capybara_walk()
				else:
					frog._capybara_update_art()
			elif not frog.dead:
				frog.projectiles_eaten = 0
				frog.capybara_eaten_projectile_damage = 0.0
				frog._capybara_restore_eating_scale()
	elif route == "capybara_charge_pickup" and api.is_host() and meta.from_role == "client":
		var sender = int(meta.from_player_index)
		var seat = int(payload.get("seat", -1))
		var slots = api.get_parent().get_node("BrotatoOnlineOnlinePlayerSlotManager")
		if sender < 0 or seat < 0 or seat >= get_parent()._players.size() or get_parent()._players[seat].dead or slots.resolve_owned_player_index(slots.get_remote_steam_id(sender), seat) != seat:
			return
		var id = str(payload.get("id", ""))
		var drop = charges[id].get_ref() if charges.has(id) else null
		if is_instance_valid(drop) and drop.is_inside_tree() and not drop.already_picked_up and drop.get_meta("friends_charge_id", "") == id:
			drop.pickup(seat)
