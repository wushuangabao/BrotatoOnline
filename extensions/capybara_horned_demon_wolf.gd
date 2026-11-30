extends "res://mods-unpacked/Dbear-Capybara/contents/zones/saint_world_zone/enemies/horned_demon_wolf/horned_demon_wolf.gd"

const Events = preload("res://mods-unpacked/wushuangabao-BrotatoOnlineFriends/scripts/capybara_battle_events.gd")

func _capybara_fire_charge_slashes(direction: Vector2) -> void:
	if not Events.active(self):
		._capybara_fire_charge_slashes(direction)
		return
	var events = Events.ensure(get_tree().current_scene)
	if events.api.is_host():
		var container = events.get_parent()._enemy_projectiles
		var first = container.get_child_count()
		._capybara_fire_charge_slashes(direction)
		events.capture_volley(self, capybara_charge_slash_attack, container, first)
