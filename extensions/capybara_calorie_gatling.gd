extends "res://mods-unpacked/Dbear-Capybara/contents/weapons/calorie_gatling/calorie_gatling.gd"

const Events = preload("res://mods-unpacked/wushuangabao-BrotatoOnlineFriends/scripts/capybara_battle_events.gd")

func _ready():
	if Events.active(self):
		call_deferred("friends_bind")

func friends_bind():
	if is_inside_tree():
		Events.ensure(get_tree().current_scene).bind_weapon(self, false)

func _capybara_on_consumable_picked_up(data: ConsumableData) -> void:
	if not Events.active(self):
		._capybara_on_consumable_picked_up(data)
