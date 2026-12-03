extends "res://main.gd"

var probe_boss = null
var probe_rewards = []

func spawn_gold(value: float, pos: Vector2, spread: int) -> void:
	if is_instance_valid(probe_boss) and probe_boss.dead and pos == probe_boss.global_position:
		probe_rewards.append(value)
	.spawn_gold(value, pos, spread)
