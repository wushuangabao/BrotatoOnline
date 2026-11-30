extends "res://mods-unpacked/Dbear-Capybara/contents/zones/saint_world_zone/enemies/bone_armored_ghost_tiger/bone_armored_ghost_tiger.gd"

const Events = preload("res://mods-unpacked/wushuangabao-BrotatoOnlineFriends/scripts/capybara_battle_events.gd")

func _capybara_on_charge_finished() -> void:
	if not capybara_is_charging or capybara_dead_ghost_count <= 0 or not Events.active(self) or not _capybara_can_act():
		._capybara_on_charge_finished()
		return
	var events = Events.ensure(get_tree().current_scene)
	var container = events.get_parent()._enemy_projectiles
	var first = container.get_child_count()
	._capybara_on_charge_finished()
	if events.api.is_host():
		events.capture_volley(self, capybara_shooting_attack, container, first)
