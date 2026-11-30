extends "res://mods-unpacked/Dbear-Capybara/contents/zones/saint_world_zone/enemies/bamboo_hat_folk/bamboo_hat_folk.gd"

const Events = preload("res://mods-unpacked/wushuangabao-BrotatoOnlineFriends/scripts/capybara_battle_events.gd")
var friends_playing = false
var friends_landing = null

func _capybara_set_streak_direction(direction: Vector2) -> void:
	._capybara_set_streak_direction(direction)
	if capybara_teleport_state == CapybaraTeleportState.IDLE and Events.active(self) and not has_meta("brotato_online_host_entity"):
		Events.ensure(get_tree().current_scene).attack(self, "hat_start", [global_position.x, global_position.y, direction.angle()])

func _capybara_get_teleport_player():
	# Replay uses the host destination even if the local target has just died.
	if friends_playing:
		return self
	return ._capybara_get_teleport_player()

func _capybara_get_teleport_position(player: Node2D) -> Vector2:
	if friends_playing and friends_landing != null:
		return friends_landing
	var pos = ._capybara_get_teleport_position(player)
	if Events.active(self) and not has_meta("brotato_online_host_entity"):
		Events.ensure(get_tree().current_scene).attack(self, "hat_land", [pos.x, pos.y])
	return pos

func friends_hat_event(kind, row):
	if dead or cleaning_up:
		return
	if kind == "hat_cancel":
		_capybara_reset_teleport_state()
		return
	if kind == "hat_land":
		var pos = Vector2(row[0], row[1])
		if not friends_playing:
			friends_hat_event("hat_start", [global_position.x, global_position.y, global_position.direction_to(pos).angle()])
		friends_landing = pos
		return
	_capybara_reset_teleport_state()
	global_position = Vector2(row[0], row[1])
	capybara_normal_modulate = sprite.modulate
	capybara_normal_scale = sprite.scale
	capybara_normal_rotation = sprite.rotation
	capybara_streak_rotation = sprite.rotation
	capybara_streak_active = true
	._capybara_set_streak_direction(Vector2.RIGHT.rotated(row[2]))
	friends_playing = true
	capybara_teleport_state = CapybaraTeleportState.FADING_OUT

func _physics_process(delta):
	if not friends_playing or dead or cleaning_up:
		return
	# Hold the last fade-out frame until the authoritative destination arrives.
	if capybara_teleport_state == CapybaraTeleportState.FADING_OUT and friends_landing == null:
		delta = min(delta, max(0.0, capybara_fade_out_duration - capybara_teleport_elapsed - 0.001))
	if capybara_teleport_state == CapybaraTeleportState.FADING_IN and capybara_teleport_elapsed + delta >= capybara_fade_in_duration:
		friends_playing = false
	._capybara_update_teleport_visual(delta)

func _capybara_finish_teleport() -> void:
	# Capybara normally cancels its local teleport on a client physics tick.
	if not friends_playing:
		if capybara_teleport_state == CapybaraTeleportState.FADING_OUT and Events.active(self) and not has_meta("brotato_online_host_entity"):
			Events.ensure(get_tree().current_scene).attack(self, "hat_cancel", [])
		._capybara_finish_teleport()

func _capybara_reset_teleport_state() -> void:
	friends_playing = false
	friends_landing = null
	._capybara_reset_teleport_state()
