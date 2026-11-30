extends "res://mods-unpacked/wushuangabao-BrotatoOnlineFriends/scripts/movement_rewards.gd"

var rice = Keys.generate_hash("item_cp_free_rice")
var burger = Keys.generate_hash("item_cp_piggy_burger")
var gold_effect = Keys.generate_hash("capybara_gold_when_fruit_picked_up")
var stat_effect = Keys.generate_hash("capybara_stats_on_fruit")
var local_pickups = {}
var claimed_at_cleanup = {}
var spawn_counts = {}
var pickup_epoch = ""

func _ready():
	add_to_group("friends_capybara_pickup_rewards")

func ensure_epoch() -> void:
	.ensure_epoch()
	if pickup_epoch != epoch:
		pickup_epoch = epoch
		local_pickups.clear()
		claimed_at_cleanup.clear()
		spawn_counts.clear()

func ground_key(data, pos: Vector2, source: String) -> String:
	# Only a burger can roll again when the host attracts leftover consumables.
	# Authored drops without a networked enemy use their spawn point and ordinal.
	for index in RunData.get_player_count():
		if not RunData.get_player_effect(stat_effect, index).empty():
			if source != "":
				# A normal enemy has one pre-rolled consumable per network ID.
				return source
			ensure_epoch()
			var point = str(data.my_id_hash) + ":" + str(int(round(pos.x))) + ":" + str(int(round(pos.y)))
			var ordinal = int(spawn_counts.get(point, 0)) + 1
			spawn_counts[point] = ordinal
			return point + ":" + str(ordinal)
	return ""

func before_pickup(seat: int, key: String, cleanup: bool) -> Dictionary:
	ensure_epoch()
	var owned = owns(seat)
	if not cleanup and not sealed and owned and not key.empty() and not session()._is_game_host():
		if not local_pickups.has(seat):
			local_pickups[seat] = {}
		local_pickups[seat][key] = true
	var effects = RunData.get_player_effects(seat)
	if effects[gold_effect] == 0 and effects[stat_effect].empty():
		return {}
	if cleanup and session()._is_game_host() and not claimed_at_cleanup.has(key):
		# Native cleanup awards the burger roll on genuinely uncollected food.
		return {}
	if not cleanup and not sealed and owned:
		var tracked = RunData.tracked_item_effects[seat]
		return {"rice":tracked.get(rice, 0), "burger":tracked.get(burger, 0)}
	# Mask just these rewards during the synchronous native pickup. Healing,
	# the Gatling signal, and the rest of the consumable still run normally.
	var saved = {"effects":effects, "gold":effects[gold_effect], "stats":effects[stat_effect]}
	effects[gold_effect] = 0
	var remaining = []
	for row in saved.stats:
		if row[2] != burger:
			remaining.append(row)
	effects[stat_effect] = remaining
	return saved

func after_pickup(seat: int, before: Dictionary) -> void:
	if before.empty():
		return
	if before.has("effects"):
		before.effects[gold_effect] = before.gold
		before.effects[stat_effect] = before.stats
		return
	var tracked = RunData.tracked_item_effects[seat]
	var materials = int(tracked.get(rice, 0)) - int(before.rice)
	var luck = int(tracked.get(burger, 0)) - int(before.burger)
	if materials == 0 and luck == 0:
		return
	var total = totals.get(seat, empty_total())
	total.gold += materials
	if luck != 0:
		var key = str(Keys.stat_luck_hash)
		total.effects[key] = total.effects.get(key, 0) + luck
	total.revision += 1
	totals[seat] = total

func get_wire_total(index: int) -> Dictionary:
	var total = .get_wire_total(index)
	if sealed and local_pickups.has(index):
		total["cap_collected"] = local_pickups[index].keys()
	return total

func apply_total(index: int, incoming: Dictionary, apply_gold: bool) -> void:
	if apply_gold and session()._is_game_host() and incoming.has("cap_collected"):
		if _valid(incoming) and int(incoming.revision) >= int(get_total(index).revision) and incoming.cap_collected is Array:
			for key in incoming.cap_collected:
				if key is String:
					claimed_at_cleanup[key] = true
		incoming = incoming.duplicate(false)
		incoming.erase("cap_collected")
	.apply_total(index, incoming, apply_gold)
