extends "res://mods-unpacked/Dbear-Capybara/contents/zones/saint_world_zone/enemies/freshwater_mussel/freshwater_mussel.gd"

var friends_shell_id = ""

func _capybara_update_shell(force: bool = false) -> void:
	if friends_shell_id == "" or friends_shell_id != get_meta("brotato_online_net_id", ""):
		._capybara_update_shell(force)

func friends_shell(row):
	friends_shell_id = str(get_meta("brotato_online_net_id",""))
	capybara_armor_timer.stop()
	if capybara_shell_closed != row[0]:
		capybara_shell_closed = row[0]
		_hitbox.active = not capybara_shell_closed
		if capybara_shell_closed:
			_current_attack_behavior = capybara_closed_attack_behavior
			sprite.texture = capybara_closed_texture
			if is_playing_shoot_animation():
				_animation_player.play("idle")
				_animation_player.playback_speed = _idle_playback_speed
				_animation.position = capybara_base_animation_position
				_animation.scale = capybara_base_animation_scale
				sprite.self_modulate = capybara_base_sprite_color
		else:
			sprite.texture = capybara_open_texture
			_current_attack_behavior = _attack_behavior
			_attack_behavior.animation_finished(shoot_animation_name)
	capybara_armor_stacks = int(row[1])
	_capybara_update_armor()
	current_stats.armor = int(row[2])
	max_stats.armor = int(row[3])

func _capybara_reset_shell() -> void:
	friends_shell_id = ""
	._capybara_reset_shell()
