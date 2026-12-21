extends "res://mods-unpacked/Dbear-Capybara/contents/zones/saint_world_zone/enemies/golden_toad/golden_toad.gd"

const Combat = preload("res://mods-unpacked/wushuangabao-BrotatoOnlineFriends/scripts/capybara_prism_toad.gd")

func hurt_area_entered_deferred(hitbox: Area2D) -> void:
	var combat = Combat.for_frog(self)
	if combat == null or not combat.intercept_projectile(self, hitbox):
		.hurt_area_entered_deferred(hitbox)

func _capybara_spit_one() -> void:
	var combat = Combat.for_frog(self)
	if combat == null:
		._capybara_spit_one()
	elif combat.api.is_host():
		var container = combat.get_parent()._enemy_projectiles
		var first = container.get_child_count()
		._capybara_spit_one()
		combat.publish_spit(self, container, first, false)
	else:
		# Both animation tracks and animation_finished can request the same
		# shot. Wait for the host's landing point and remaining count.
		_capybara_spit_shot_pending = false
