extends "res://mods-unpacked/Dbear-Capybara/contents/zones/saint_world_zone/enemies/sky_lantern/sky_lantern.gd"

const Events = preload("res://mods-unpacked/wushuangabao-BrotatoOnlineFriends/scripts/capybara_battle_events.gd")
# Per spawn and seat. The client submits its total and the host applies only the delta.
var friends_damage_by_seat = {}
var friends_warning_confirmed = false

func _capybara_reset_lantern() -> void:
	friends_damage_by_seat.clear()
	friends_warning_confirmed = false
	._capybara_reset_lantern()

func _capybara_start_explode_animation() -> void:
	if not Events.active(self) or dead or cleaning_up or capybara_state == CapybaraState.EXPLODING:
		._capybara_start_explode_animation()
		return
	var events = Events.ensure(get_tree().current_scene)
	if events.api.is_client():
		# Predict a local approach immediately. A remote player's approach is
		# confirmed by the host, whose copy can be in a different position.
		var id = get_meta("brotato_online_net_id", "")
		for player in players_ref:
			if id != "" and is_instance_valid(player) and not player.dead and events.api.owns_player(player.player_index) and global_position.distance_to(player.global_position) <= capybara_trigger_distance:
				events.queue_lantern_input(id, player.player_index, friends_damage_by_seat.get(player.player_index, 0), Vector2.ZERO)
				._capybara_start_explode_animation()
				break
		return
	._capybara_start_explode_animation()
	if capybara_state == CapybaraState.EXPLODING:
		var id = events.registry.get_existing_net_id(self)
		if id != "":
			events.special[id] = weakref(self)
		events.attack(self, "lantern_lit", [global_position.x, global_position.y])

func _capybara_on_took_damage(unit, value: int, direction: Vector2, crit: bool, dodge: bool, shield: bool, armor: bool, args, hit_type: int, one_shot: bool) -> void:
	if not Events.active(self):
		._capybara_on_took_damage(unit, value, direction, crit, dodge, shield, armor, args, hit_type, one_shot)
		return
	if dead or cleaning_up or capybara_detonated or value <= 0 or dodge or shield or not is_instance_valid(args):
		return
	var events = Events.ensure(get_tree().current_scene)
	var seat = args.from_player_index
	if seat < 0 or seat >= players_ref.size():
		return
	# A chain reaction originates on the host even when the guest lit the first lantern.
	var chain = is_instance_valid(args.from) and args.from is PlayerExplosion and args.from.filename == CAPYBARA_EXPLOSION_SCENE.resource_path
	if events.api.is_host():
		if chain or events.api.owns_player(seat):
			._capybara_on_took_damage(unit, value, direction, crit, dodge, shield, armor, args, hit_type, one_shot)
		return
	var id = get_meta("brotato_online_net_id", "")
	if id == "" or chain or not events.api.owns_player(seat):
		return
	var push = Vector2.ZERO
	if is_instance_valid(args.hitbox):
		if direction.length_squared() <= 0.0001:
			direction = players_ref[seat].global_position.direction_to(global_position)
		push = direction.normalized() if direction.length_squared() > 0.0001 else Vector2.RIGHT
		var source = args.hitbox.get_parent()
		while is_instance_valid(source):
			if source is PlayerProjectile:
				push *= 0.5
				break
			source = source.get_parent()
	friends_damage_by_seat[seat] = friends_damage_by_seat.get(seat, 0) + value
	events.queue_lantern_input(id, seat, friends_damage_by_seat[seat], push)
	._capybara_start_explode_animation()
	_friends_push(seat, push)

func _friends_push(seat, push):
	if push != Vector2.ZERO:
		var bonus = max(0.0, RunData.get_player_effect(Keys.knockback_hash, seat))
		var distance = max(0.0, capybara_base_knockback_distance) + bonus * max(0.0, capybara_knockback_distance_per_stat)
		capybara_knockback_time_left = max(0.01, capybara_knockback_duration)
		capybara_knockback_velocity = push * distance / capybara_knockback_time_left
		knockback_vector = Vector2.ZERO

func friends_lantern_input(seat, total, push):
	if cleaning_up or capybara_detonated or capybara_explosion_queued:
		return
	var previous = friends_damage_by_seat.get(seat, 0)
	if total > previous:
		capybara_damage_received += total - previous
		friends_damage_by_seat[seat] = total
		capybara_last_player_index = seat
		_friends_push(seat, push)
	if capybara_state == CapybaraState.MOVING:
		_capybara_start_explode_animation()

func capybara_damage_nearby_players() -> void:
	# On the client the blast event runs this once at the actual impact position.
	if not has_meta("brotato_online_host_entity"):
		.capybara_damage_nearby_players()

func die(args = Entity.DieArgs.new()) -> void:
	if not dead and not args.cleaning_up and Events.active(self):
		if has_meta("brotato_online_host_entity") and not capybara_detonated:
			current_stats.health = max(1, max_stats.health)
			_pending_die = false
			return
		if capybara_detonated and not has_meta("brotato_online_host_entity"):
			Events.ensure(get_tree().current_scene).attack(self, "lantern_blast", [global_position.x, global_position.y, capybara_damage_received, capybara_last_player_index])
	.die(args)

func friends_lantern_event(kind, row):
	if dead or cleaning_up or capybara_detonated:
		return
	if kind == "lantern_lit":
		if not friends_warning_confirmed:
			friends_warning_confirmed = true
			var origin = Vector2(row[0], row[1])
			# Keep small predicted movement smooth. Correct a divergent local
			# approach while there is still time to react to the host's blast.
			if capybara_state == CapybaraState.MOVING or global_position.distance_to(origin) > capybara_player_damage_radius * 0.25:
				global_position = origin
			._capybara_start_explode_animation()
		return
	global_position = Vector2(row[0], row[1])
	capybara_damage_received = int(row[2])
	capybara_last_player_index = int(row[3])
	.capybara_damage_nearby_players()
	capybara_detonated = true
	_friends_explode()
	set_meta("brotato_online_remote_death_applying", true)
	var args = Entity.DieArgs.new()
	args.enemy_killed_by_player = false
	.die(args)

func _friends_explode():
	var effect = ExplodingEffect.new()
	effect.explosion_scene = CAPYBARA_EXPLOSION_SCENE
	effect.scale = max(1.0, capybara_explosion_radius) / CAPYBARA_BASE_EXPLOSION_RADIUS
	effect.base_smoke_amount = max(1, capybara_explosion_particle_count)
	var args = WeaponServiceExplodeArgs.new()
	args.pos = global_position
	args.damage = capybara_damage_received
	args.from_player_index = max(0, capybara_last_player_index)
	args.crit_chance = 0.0
	args.crit_damage = 1.0
	args.accuracy = 1.0
	args.ignored_objects = [self]
	if args.damage > 0:
		# Ordinary enemies fight on each peer. Only the host hits shared targets.
		var spawner = get_tree().current_scene._entity_spawner
		var replicas = Events.ensure(get_tree().current_scene).api.get_parent().get_node("BrotatoOnlineBattleReplicaManager")
		args.ignored_objects += spawner.bosses
		for enemy in spawner.enemies:
			if is_instance_valid(enemy) and (enemy.has_method("friends_lantern_event") or replicas._is_special_enemy(enemy)):
				args.ignored_objects.append(enemy)
	var explosion = WeaponService.explode(effect, args)
	explosion.scale = Vector2.ONE * effect.scale
	explosion.set_smoke_amount(effect.base_smoke_amount)
	explosion._hitbox.deals_damage = args.damage > 0
