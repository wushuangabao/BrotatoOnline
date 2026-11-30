extends "res://mods-unpacked/Dbear-Capybara/contents/weapons/blood_sword/blood_sword.gd"

const Events = preload("res://mods-unpacked/wushuangabao-BrotatoOnlineFriends/scripts/capybara_battle_events.gd")

func _ready():
	if Events.active(self):
		call_deferred("friends_bind")

func friends_bind():
	if is_inside_tree():
		Events.ensure(get_tree().current_scene).bind_weapon(self, true)

func _capybara_player_healed(value, seat) -> void:
	if not Events.active(self):
		._capybara_player_healed(value, seat)
