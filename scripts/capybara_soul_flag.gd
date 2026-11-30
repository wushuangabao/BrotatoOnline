extends Reference

const Soul = preload("res://mods-unpacked/Dbear-Capybara/effects/capybara_soul_flag_effect.gd")

static func item(index: int):
	if index < 0 or index >= RunData.get_player_count():
		return null
	return RunData.get_player_item(Keys.generate_hash("item_cp_soul_flag"), index)

static func bindings(flag) -> Array:
	var result = []
	for effect in flag.effects:
		if effect is Soul and effect.soul_mode == Soul.Mode.SUMMON_BOUND:
			result.append([effect.soul_scene_path, effect.soul_name_key])
	return result

static func restore(index: int, rows) -> void:
	var flag = item(index)
	if flag == null or not rows is Array or var2str(bindings(flag)) == var2str(rows):
		return
	var effects = []
	var template = null
	for effect in flag.effects:
		if effect is Soul:
			if effect.soul_mode == Soul.Mode.SUMMON_BOUND:
				continue
			if effect.soul_mode == Soul.Mode.CAPTURE_BOSS:
				template = effect
		effects.append(effect)
	if template == null:
		return
	for row in rows:
		if not row is Array or row.size() != 2 or not str(row[0]).begins_with("res://") or not str(row[0]).ends_with(".tscn"):
			return
		var bound = template.duplicate()
		bound.soul_mode = Soul.Mode.SUMMON_BOUND
		bound.text_key = "EFFECT_CP_SOUL_FLAG_SUMMON_BOUND"
		bound.effect_sign = 2
		bound.soul_scene_path = row[0]
		bound.soul_name_key = row[1]
		effects.append(bound)
	var owned = RunData.get_player_items_ref(index)
	var slot = owned.find(flag)
	if slot >= 0:
		var copy = flag.duplicate()
		copy.effects = effects
		owned[slot] = copy
