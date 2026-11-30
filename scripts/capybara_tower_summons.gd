extends "res://mods-unpacked/Dbear-Capybara/contents/zones/saint_world_zone/enemies/demon_suppression_tower/demon_suppression_tower.gd".CapybaraTowerSummons

const HIT_INTERVAL = 0.2
var tracked_towers = {}
var pending_hits = {}
var hit_timer: Timer

static func ensure_manager(main, spawner):
	var manager = main.get_node_or_null("CapybaraTowerSummons")
	if not is_instance_valid(manager):
		manager = load("res://mods-unpacked/wushuangabao-BrotatoOnlineFriends/scripts/capybara_tower_summons.gd").new()
		manager.name = "CapybaraTowerSummons"
		manager.capybara_spawner = spawner
		main.add_child(manager)
	return manager

static func is_tower_enemy(enemy) -> bool:
	return is_instance_valid(enemy) and (enemy.has_method("_capybara_set_damaged") or enemy.has_meta("capybara_tower_kill_source"))

func host_health_rows() -> Dictionary:
	var rows = {}
	for id in tracked_towers.keys():
		var tower = tracked_towers[id].get_ref()
		if not is_instance_valid(tower) or tower.dead or not tower.is_inside_tree():
			tracked_towers.erase(id)
		else:
			rows[id] = [tower.current_stats.health, tower.max_stats.health, tower.capybara_has_been_damaged]
	return rows

func record_guest_hit(tower, before: int):
	var id = str(tower.get_meta("brotato_online_net_id"))
	var hp = tower.current_stats.health
	var maximum = tower.max_stats.health
	pending_hits[id] = [min(hp, pending_hits[id][0]) if pending_hits.has(id) else hp, maximum, weakref(tower)]
	if before * 2 > maximum and hp * 2 <= maximum:
		_send_health_rows({id: [hp, maximum]}, true)
	if not is_instance_valid(hit_timer):
		hit_timer = Timer.new()
		hit_timer.wait_time = HIT_INTERVAL
		hit_timer.connect("timeout", self, "_flush_guest_hits")
		add_child(hit_timer)
	if hit_timer.is_stopped():
		hit_timer.start()

func _flush_guest_hits():
	var rows = {}
	for id in pending_hits.keys():
		var entry = pending_hits[id]
		var tower = entry[2].get_ref()
		if not is_instance_valid(tower) or tower.dead or not tower.is_inside_tree() or tower.get_meta("brotato_online_net_id", "") != id:
			pending_hits.erase(id)
		else:
			rows[id] = [entry[0], entry[1]]
	if rows.empty():
		hit_timer.stop()
	else:
		_send_health_rows(rows, false)

func _send_health_rows(rows: Dictionary, reliable: bool):
	capybara_api.send_to_host("wushuangabao-BrotatoOnlineFriends", "capybara_tower_health", {"rows": rows, "wave": RunData.current_wave}, {"scope": "battle", "reliable": reliable})

func reconcile_health(id: String, host_hp: int, maximum: int) -> int:
	if pending_hits.has(id):
		var entry = pending_hits[id]
		if entry[1] == maximum and host_hp > entry[0]:
			return entry[0]
		pending_hits.erase(id)
	return host_hp

func _capybara_on_online_message(mod_id: String, route: String, payload: Dictionary, meta: Dictionary) -> void:
	if mod_id != "wushuangabao-BrotatoOnlineFriends" or route != "capybara_tower_health":
		._capybara_on_online_message(mod_id, route, payload, meta)
		return
	if not capybara_api.is_host() or meta.get("from_role") != "client" or int(meta.get("from_player_index", -1)) < 0 or not capybara_can_spawn(int(payload.get("wave", -1))):
		return
	var snapshot = capybara_api.get_parent().get_node("BrotatoOnlineStateSnapshot")
	var rows = payload.get("rows")
	if not rows is Dictionary:
		return
	for id in rows:
		var tower = snapshot._host_entity_by_net_id.get(id)
		var row = rows[id]
		if not row is Array or row.size() != 2 or not is_instance_valid(tower) or not tower.has_method("_capybara_set_damaged") or tower.dead or tower._pending_die or snapshot._get_net_id_registry().get_existing_net_id(tower) != id:
			continue
		var hp = int(row[0])
		if hp > 0 and hp < tower.current_stats.health and tower.max_stats.health == int(row[1]):
			# The host may have simulated the same hit already.
			tower.current_stats.health = hp
			tower.emit_signal("health_updated", tower, hp, tower.max_stats.health)

func capybara_broadcast_state(_enemy: Enemy, _state: Dictionary) -> void:
	# Friends includes summon flags in reliable birth/resync and tower HP in
	# the battle snapshot. Native purple warnings have their own reliable route.
	pass

func _capybara_configure_summon(enemy: Enemy, health: int, tint: Color, reset_health: bool) -> void:
	if not enemy is Boss and not enemy.has_meta("capybara_tower_summon"):
		# Restore the scene's own stats and reward handler before the object pool
		# hands this instance to an unrelated elite or a second tower.
		enemy.connect("tree_exiting", self, "_restore_summon", [enemy, enemy.stats, enemy.modulate, enemy.get("capybara_is_summoned")], CONNECT_ONESHOT)
	._capybara_configure_summon(enemy, health, tint, reset_health)

func _restore_summon(enemy, stats, tint, summoned):
	enemy.stats = stats
	enemy.modulate = tint
	if summoned != null:
		enemy.capybara_is_summoned = summoned
	if enemy.is_connected("died", self, "_capybara_on_summon_died"):
		enemy.disconnect("died", self, "_capybara_on_summon_died")
	for key in ["capybara_tower_summon", "capybara_tower_kill_source", "capybara_tower_materials_dropped"]:
		if enemy.has_meta(key):
			enemy.remove_meta(key)
