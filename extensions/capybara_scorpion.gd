extends "res://mods-unpacked/Dbear-Capybara/contents/zones/saint_world_zone/elites/demon_scorpion/demon_scorpion.gd"

const Events = preload("res://mods-unpacked/wushuangabao-BrotatoOnlineFriends/scripts/capybara_battle_events.gd")
var friends_locks = {}

func _capybara_start_tail_attack(target: Vector2) -> void:
	._capybara_start_tail_attack(target)
	if Events.active(self) and not has_meta("brotato_online_host_entity") and capybara_tail_state == CapybaraTailState.WARNING:
		var points = []
		for p in capybara_tail_combo_targets:
			points.append([p.x,p.y])
		var seat = current_target.player_index if current_target is Player else -1
		Events.ensure(get_tree().current_scene).attack(self, "tail", [points, seat])

func _capybara_prepare_tail_tip_path(from_tip: bool = false) -> void:
	if from_tip and Events.active(self):
		if has_meta("brotato_online_host_entity"):
			if friends_locks.has(capybara_tail_combo_index):
				capybara_tail_target_position = friends_locks[capybara_tail_combo_index]
		else:
			Events.ensure(get_tree().current_scene).attack(self, "lock", [capybara_tail_combo_index, capybara_tail_target_position.x, capybara_tail_target_position.y])
	._capybara_prepare_tail_tip_path(from_tip)

func friends_tail_event(kind, row):
	if kind == "lock":
		friends_locks[int(row[0])] = Vector2(row[1],row[2])
		if capybara_tail_combo_index == int(row[0]) and capybara_tail_targets_locked:
			capybara_tail_target_position = friends_locks[int(row[0])]
			._capybara_prepare_tail_tip_path(true)
	elif kind == "tail" and not row[0].empty():
		friends_locks.clear()
		var pts = row[0]
		var start = Vector2(pts[0][0],pts[0][1])
		if int(row[1]) >= 0 and int(row[1]) < players_ref.size():
			current_target = players_ref[int(row[1])]
		capybara_tail_combo_remaining = pts.size()
		_capybara_start_tail_attack(start)
		for i in min(pts.size(), capybara_tail_combo_targets.size()):
			var pos = Vector2(pts[i][0],pts[i][1])
			capybara_tail_combo_targets[i] = pos
			capybara_tail_combo_offsets[i] = pos - start
			capybara_tail_combo_warnings[i].global_position = pos

func _physics_process(delta):
	if not has_meta("brotato_online_host_entity") or dead or _pending_die or cleaning_up or capybara_tail_state == CapybaraTailState.COOLDOWN:
		return
	_capybara_track_tail_warnings()
	_capybara_update_tail_attack(delta)
	if capybara_tail_state == CapybaraTailState.WARNING:
		_capybara_update_tail_growth_spring(delta)
		_capybara_prepare_tail_tip_path()
	if not capybara_tail_projectiles.empty():
		_capybara_update_tail_curve()
		_capybara_place_tail_projectiles()
		_capybara_refresh_tail_trajectory()
	_capybara_update_tail_ink_trail(delta)
