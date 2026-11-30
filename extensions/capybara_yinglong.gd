extends "res://mods-unpacked/Dbear-Capybara/contents/zones/saint_world_zone/bosses/yinglong/yinglong.gd"

func _on_CheckStateTimer_timeout() -> void:
	if not has_meta("brotato_online_host_entity"):
		._on_CheckStateTimer_timeout()
	elif not dead and not cleaning_up:
		var encounters = get_tree().current_scene.get_node_or_null("FriendsCapybaraEncounters")
		if encounters != null:
			encounters.request_threshold(self)

const Events = preload("res://mods-unpacked/wushuangabao-BrotatoOnlineFriends/scripts/capybara_battle_events.gd")

func capybara_shoot_while_waving_wings() -> void:
	if not Events.active(self):
		.capybara_shoot_while_waving_wings()
		return
	var events = Events.ensure(get_tree().current_scene)
	if not events.api.is_host() or cleaning_up or events.get_parent()._cleaning_up:
		return
	var behavior = capybara_wings_shooting_behaviors[0 if _current_state < 0 else 1]
	var container = events.get_parent()._enemy_projectiles
	var first = container.get_child_count()
	.capybara_shoot_while_waving_wings()
	events.capture_volley(self, behavior, container, first)

func shoot() -> void:
	if not Events.active(self) or not "capybara_is_appear_all_over_the_map" in _current_attack_behavior or _current_attack_behavior.capybara_is_appear_all_over_the_map <= 0:
		.shoot()
		return
	if has_meta("brotato_online_host_entity"):
		return
	var events = Events.ensure(get_tree().current_scene)
	var container = events.get_parent()._enemy_projectiles
	var first = container.get_child_count()
	.shoot()
	events.capture_volley(self, _current_attack_behavior, container, first)
