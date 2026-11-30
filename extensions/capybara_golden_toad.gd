extends "res://mods-unpacked/Dbear-Capybara/contents/zones/saint_world_zone/enemies/golden_toad/golden_toad.gd"

const Combat = preload("res://mods-unpacked/wushuangabao-BrotatoOnlineFriends/scripts/capybara_prism_toad.gd")

func hurt_area_entered_deferred(hitbox: Area2D) -> void:
	var combat = Combat.for_frog(self)
	if combat == null or not combat.intercept_projectile(self, hitbox):
		.hurt_area_entered_deferred(hitbox)

func _capybara_fire_spit_projectiles(on_death: bool = false) -> void:
	var combat = Combat.for_frog(self)
	if combat == null or projectiles_eaten <= 0:
		._capybara_fire_spit_projectiles(on_death)
		return
	if combat.api.is_host():
		var container = combat.get_parent()._enemy_projectiles
		var first = container.get_child_count()
		._capybara_fire_spit_projectiles(on_death)
		combat.publish_spit(self, container, first, on_death)
	else:
		# Run native cooldown and appearance cleanup. The host supplies the volley.
		if on_death:
			combat._flush_inputs()
		self.projectiles_eaten = 0
		capybara_has_finished_eating = true
		._capybara_fire_spit_projectiles(on_death)
