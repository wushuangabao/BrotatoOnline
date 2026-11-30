extends "res://mods-unpacked/Dbear-Capybara/contents/zones/saint_world_zone/enemies/peach_blossom_spirit/peach_blossom_spirit.gd"

const Events = preload("res://mods-unpacked/wushuangabao-BrotatoOnlineFriends/scripts/capybara_battle_events.gd")

func _on_BoostTimer_timeout() -> void:
	if not Events.active(self) or has_meta("brotato_online_host_entity"):
		._on_BoostTimer_timeout()
		return
	var targets = capybara_enemies_in_zone.keys()
	targets.append(self)
	var before = {}
	for n in targets:
		if is_instance_valid(n) and not n.dead:
			before[n] = [n.is_boosted, n.current_stats.health]
	._on_BoostTimer_timeout()
	var events = Events.ensure(get_tree().current_scene)
	for n in before:
		if is_instance_valid(n) and not n.dead and (n.is_boosted != before[n][0] or n.current_stats.health != before[n][1]):
			events.aura_changed(n, [n.is_boosted != before[n][0], capybara_hp_boost, capybara_damage_boost, capybara_speed_boost, n.current_stats.health, n.max_stats.health, n.current_stats.armor,n.max_stats.armor])
