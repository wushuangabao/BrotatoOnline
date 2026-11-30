extends "res://mods-unpacked/Dbear-Capybara/contents/zones/saint_world_zone/elites/baxia/baxia.gd"

var friends_dive_number = 0

func _capybara_begin_dive():
	friends_dive_number += 1
	._capybara_begin_dive()

func friends_dive_state() -> Array:
	var target = capybara_warning_player
	var locked = capybara_dive_state >= CapybaraDiveState.LOCKED
	return [friends_dive_number, capybara_dive_state, target.player_index if is_instance_valid(target) else -1, int(capybara_warning_position.x) if locked else 0, int(capybara_warning_position.y) if locked else 0]

func friends_apply_dive(row: Array):
	var stage = int(row[1])
	if int(row[0]) != friends_dive_number and capybara_dive_state != CapybaraDiveState.NORMAL:
		_capybara_cancel_dive(true)
	if stage == CapybaraDiveState.NORMAL:
		if capybara_dive_state != CapybaraDiveState.NORMAL:
			_capybara_finish_emerging()
		friends_dive_number = int(row[0])
		return
	if capybara_dive_state == CapybaraDiveState.NORMAL:
		_capybara_begin_dive()
	friends_dive_number = int(row[0])
	var seat = int(row[2])
	if seat >= 0 and seat < players_ref.size():
		capybara_warning_player = players_ref[seat]
	while capybara_dive_state < stage:
		_capybara_update_dive_visual(1.0)
		_capybara_enter_dive_state(capybara_dive_state + 1)
		if capybara_dive_state == CapybaraDiveState.LOCKED:
			capybara_warning_position = Vector2(row[3], row[4])
	capybara_state_elapsed = float(row[5]) / 1000.0

func _physics_process(delta: float) -> void:
	if capybara_dive_state == CapybaraDiveState.NORMAL or not has_meta("brotato_online_host_entity") or dead or cleaning_up:
		return
	capybara_state_elapsed = min(capybara_state_elapsed + delta, capybara_state_duration)
	_capybara_update_dive_visual(capybara_state_elapsed / capybara_state_duration)
	if capybara_ripple.visible:
		_capybara_update_ripple_motion(delta)
		capybara_ripple.global_position = capybara_ripple_position
	if capybara_warning.visible:
		capybara_warning.global_position = capybara_warning_position + global_transform.basis_xform(Vector2(capybara_warning_base_offset.x, capybara_waterline_y + capybara_warning_base_offset.y))
