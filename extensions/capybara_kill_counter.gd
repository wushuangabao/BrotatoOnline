extends "res://mods-unpacked/Dbear-Capybara/contents/killed_enemies_counter/enemies_killed_counter.gd"

func _ready() -> void:
	add_to_group("friends_capybara_counters")

func capybara_update_value(thing_killed, args):
	.capybara_update_value(thing_killed, args)
	# Preserve Capybara's own local on-kill effects, but keep pet damage
	# scaling and the label on the host's authoritative count.
	var main = get_tree().current_scene
	if not is_instance_valid(main) or not main.has_meta("friends_capybara_kills") or not is_instance_valid(_owner):
		return
	var counts = main.get_meta("friends_capybara_kills")
	if _owner.player_index < 0 or _owner.player_index >= counts.size():
		return
	RunData.capybara_killed_enemies[_owner.player_index] = int(counts[_owner.player_index])
	if has_method("_capybara_flush_counter_refresh"):
		# 2.1.5 writes the local label at the end of the frame.
		if not has_meta("friends_pending_count"):
			set_meta("friends_pending_count", true)
			call_deferred("_friends_after_local_refresh")
	else:
		friends_display_kills(counts)

func _friends_after_local_refresh():
	remove_meta("friends_pending_count")
	if is_inside_tree():
		var main = get_tree().current_scene
		if is_instance_valid(main) and main.has_meta("friends_capybara_kills"):
			friends_display_kills(main.get_meta("friends_capybara_kills"))

func friends_display_kills(counts):
	if not capybara_show_kill_counter or not is_instance_valid(_owner) or _owner.player_index < 0 or _owner.player_index >= counts.size():
		return
	var value = "x" + str(int(counts[_owner.player_index]))
	if capybara_label.text != value:
		capybara_label.text = value
		if has_method("_capybara_refresh_pixel_text"):
			call("_capybara_refresh_pixel_text")
