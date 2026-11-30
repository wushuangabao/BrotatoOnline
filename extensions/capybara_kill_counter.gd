extends "res://mods-unpacked/Dbear-Capybara/contents/killed_enemies_counter/enemies_killed_counter.gd"

func capybara_update_value(thing_killed, args):
	.capybara_update_value(thing_killed, args)
	# Local enemy combat still drives local hit effects. Keep the value used
	# by pet weapon scaling at the host's last confirmed kill count.
	var main = get_tree().current_scene
	if is_instance_valid(main) and main.has_meta("friends_capybara_kills") and is_instance_valid(_owner):
		var counts = main.get_meta("friends_capybara_kills")
		if _owner.player_index >= 0 and _owner.player_index < counts.size():
			RunData.capybara_killed_enemies[_owner.player_index] = counts[_owner.player_index]
			if capybara_show_kill_counter:
				capybara_label.text = "x" + str(counts[_owner.player_index])
