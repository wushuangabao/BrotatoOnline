extends "res://mods-unpacked/Dbear-Capybara/contents/pets/blue_whale/blue_whale.gd"

var friends_shots = 0
var friends_recent_volleys = []

func _capybara_shoot(target: Enemy) -> void:
	friends_shots += 1
	var now = OS.get_ticks_msec()
	friends_recent_volleys.append([friends_shots, now, int(target.global_position.x), int(target.global_position.y), capybara_structures_spawned])
	friends_trim_volleys(now)
	._capybara_shoot(target)

func friends_trim_volleys(now: int) -> void:
	while not friends_recent_volleys.empty() and now - friends_recent_volleys.front()[1] > 1500:
		friends_recent_volleys.pop_front()

func friends_replay_volley(row: Array) -> void:
	# The native volley reads only the aim position. The target may have already
	# died locally. This unparented aim point never enters the enemy spawner.
	var aim = Enemy.new()
	aim.position = Vector2(row[2], row[3])
	var current = capybara_structures_spawned
	capybara_structures_spawned = int(row[4])
	._capybara_shoot(aim)
	capybara_structures_spawned = current
	aim.free()

func respawn() -> void:
	friends_shots = 0
	friends_recent_volleys.clear()
	if has_meta("friends_last_volley"):
		remove_meta("friends_last_volley")
	.respawn()
