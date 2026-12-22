extends "res://mods-unpacked/wushuangabao-BrotatoOnlineFriends/tests/wave_choices_lan.gd"

# Enter the actual Sylvan Fantasy zone through the two local Ready buttons.
# Keep the original stage, spawn logic, shop and NCL settlement intact.
const FOREST = 1002
var boss = scenario == "lan-fantasy-boss"
var cost = 0
var retry = scenario == "lan-fantasy-retry"
var pause_jobs = scenario == "lan-fantasy-pause"
var mixed = scenario == "lan-fantasy-mixed"
var shop_case = scenario in ["lan-fantasy-shop", "lan-fantasy-mixed"]
var effects_case = scenario == "lan-fantasy-effects"

func _run():
	set_process(not pause_jobs)
	ProgressData.settings.retry_wave = retry
	yield(_connect_peers(), "completed")
	var selection = get_tree().current_scene
	var button = selection._zone_selection_button
	var forest_slot = button.get_item_index(FOREST)
	_check(forest_slot >= 0 and forest_slot != FOREST, "non-contiguous forest map ID")
	if role == "host":
		selection._on_ZoneSelectionButton_item_selected(forest_slot)
	yield(_barrier("map"), "completed")
	yield(get_tree().create_timer(1), "timeout")
	_check(RunData.current_zone == FOREST and ProgressData.settings.zone_selected == FOREST and button.selected == forest_slot, "host map chosen on character screen")
	if role == "host":
		ZoneService.set_current_zone(ZoneService.get_zone_data(FOREST).duplicate())
		ItemService.init_unlocked_pool()
		RunData.current_wave = 19 if boss else 14
		if boss:
			RunData.bosses_spawn = ["boss_fantasy_elder_shadow", "boss_fantasy_great_demon_lord"]
		elif retry:
			RunData.elites_spawn = [[15, EliteType.ELITE, Keys.generate_hash("elite_fantasy_twin_blaze")]]
		elif pause_jobs:
			RunData.elites_spawn = [[15, EliteType.ELITE, Keys.generate_hash("elite_fantasy_world_tree")]]
		for i in player_count:
			RunData.add_character(load("res://items/characters/well_rounded/well_rounded_data.tres"), i)
			RunData.add_weapon(load("res://weapons/ranged/pistol/1/pistol_data.tres"), i, true)
			if mixed:
				# A player who accepted both earlier offers now needs the second S2 slot.
				var jobs = load("res://mods-unpacked/YokoAndCave-Fantasy/extensions/services/job_service.gd")
				for id in ["job_fantasy_tank", "job_fantasy_economist"]:
					jobs.select_job(ItemService.get_element_safe(ItemService.jobs, id), i)
			if shop_case:
				for _copy in 2:
					RunData.add_item(load("res://items/all/00_base_game/alien_baby/alien_baby_data.tres"), i)
			RunData.add_stat(Utils.stat_fantasy_soul_hash, 40, i)
			RunData.add_gold(500, i)
		get_tree().change_scene("res://ui/menus/shop/coop_shop.tscn")
	yield(_shop("initial"), "completed")
	main = get_tree().current_scene
	_check(ZoneService.current_zone.my_id == FOREST, "forest on both peers")
	_check(RunData.current_wave == (20 if boss else 15), "correct forest wave")
	if retry:
		yield(_fail_and_retry(), "completed")
	for player in main._players:
		player._hurtbox.disable()
		for weapon in player.current_weapons:
			weapon._current_cooldown = 60000
	yield(_barrier("active"), "completed")
	if role == "host":
		main._wave_timer.start(12 if retry else 7)
	if boss or retry or pause_jobs:
		yield(get_tree().create_timer(3.5), "timeout")
		_check_bosses()
	if retry:
		yield(_defeat_twin(), "completed")
	if pause_jobs:
		yield(_pause_during_choice(), "completed")
	checkpoint = "forest settlement"
	if boss:
		while not is_instance_valid(get_tree().current_scene) or get_tree().current_scene.filename != RunData.get_end_run_scene_path():
			yield(get_tree().create_timer(0.1), "timeout")
		_check(RunData.run_won, "final wave advances to victory")
	else:
		yield(_shop("after-jobs"), "completed")
		_check(RunData.current_wave == 16, "next wave started")
		_check(picked_job != "" and _state()[str(seat)].jobs.has(picked_job), "job persisted")
	if mixed:
		for i in player_count:
			var row = choices["jobs" + str(i)]
			var owned = _state()[str(i)]
			_check(not row.has("job_fantasy_economist") and owned.count == 3 and owned.jobs.has("job_fantasy_tank") and owned.jobs.has("job_fantasy_economist"), "third job preserved the two previous choices")
	_check(session.get_session_member_count() == player_count, "both seats still connected")
	var result = {"jobs": _state(), "offers": choices, "zone": RunData.current_zone, "wave": RunData.current_wave, "forest_done": RunData.run_won}
	print("FOREST_STATE ", role, " ", result)
	_write(role + "-result.json", result)
	yield(_barrier("done"), "completed")
	print("FANTASY_PROGRESSION_LAN_RESULT: ", role, " ", "PASS" if failures == 0 else "FAIL")
	get_tree().quit(0 if failures == 0 else 1)

func _shop(label: String):
	checkpoint = "waiting for shop " + label
	while not _in_shop():
		yield(get_tree().create_timer(0.1), "timeout")
	main = null
	var shop = get_tree().current_scene
	yield(_barrier(label + "-shop"), "completed")
	yield(get_tree().create_timer(0.5), "timeout")
	_check(RunData.current_zone == FOREST, "shop in forest")
	if mixed:
		var cards = shop._get_shop_items_container(seat)._shop_items
		_check(cards.size() == 5 and cards[4].active and is_instance_valid(cards[4].item_data), "fifth shop card has an offer")
	if effects_case:
		if label == "initial":
			yield(_reroll_reward(shop), "completed")
		else:
			_check(_count_item(0, "item_goldfish") == 1 and _count_item(1, "item_goldfish") == 1, "reroll rewards across waves")
	if shop_case:
		yield(_browse(shop), "completed")
		if label == "initial":
			yield(_bless(shop), "completed")
		else:
			_check(_blessed(0) and _blessed(1), "blessings persisted into next shop")
	yield(_barrier(label + "-ready"), "completed")
	var go = shop._get_go_button(seat)
	Utils.focus_player_control(go, seat)
	yield(get_tree().create_timer(0.3 if role == "client" else 0.7), "timeout")
	checkpoint = "waiting for " + label + " start"
	_press("ready-" + label, go)
	while not is_instance_valid(get_tree().current_scene) or get_tree().current_scene.filename != "res://main.tscn":
		yield(get_tree().create_timer(0.1), "timeout")

func _browse(shop):
	checkpoint = "job browser"
	var inv = shop._get_gear_container(seat).items_container
	var button = inv.get_node("HBoxContainer/button_show_job_scene")
	_check(button.is_visible_in_tree(), "job browser button available")
	Utils.focus_player_control(button, seat)
	button.emit_signal("pressed")
	yield(get_tree().create_timer(0.35), "timeout")
	var browser = shop.get_node_or_null("JobMenu")
	_check(is_instance_valid(browser) and browser.visible and browser.menu_player_index == seat, "opened local job browser")
	if is_instance_valid(browser):
		browser.cross_button.emit_signal("pressed")
		yield(get_tree().create_timer(0.3), "timeout")
		_check(not browser.visible and shop.get_node("Content").visible, "shop available after browser")

func _blessed(index: int) -> bool:
	var count = 0
	var blessed = 0
	for item in RunData.get_player_items(index):
		if item.my_id == "item_alien_baby":
			count += 1
			if Utils.fa_is_item_blessed(item):
				blessed += 1
	return count == 2 and blessed == 1

func _bless(shop):
	checkpoint = "blessing"
	for element in menu._get_shop_inventory_elements_for_custom_popup(shop, seat, false):
		if element.item.my_id != "item_alien_baby":
			continue
		var info = Utils.fa_get_bless_info(element.item, seat)
		cost = info.cost
		_check(info.can_bless, "enough souls")
		Utils.focus_player_control(element, seat)
		shop._popup_manager.emit_signal("element_pressed", element, seat, false)
		yield(get_tree().create_timer(0.5), "timeout")
		var popup = shop._get_item_popup(seat)
		var button = popup.find_node("FantasyBlessButton", true, false)
		_check(is_instance_valid(button) and button.is_visible_in_tree() and not button.disabled, "blessing button available")
		if is_instance_valid(button):
			if role == "host":
				button.emit_signal("button_down")
			_press("bless", button)
		yield(_barrier("bless"), "completed")
		var until = OS.get_ticks_msec() + 4500
		while (not _blessed(0) or not _blessed(1)) and OS.get_ticks_msec() < until:
			yield(get_tree().create_timer(0.1), "timeout")
		_check(not popup.is_visible_in_tree() or not popup._focused, "blessing released popup")
		break
	for i in player_count:
		var souls = Utils.get_stat(Utils.stat_fantasy_soul_hash, i)
		print("FOREST_BLESS ", role, " ", i, " ", souls, " ", _blessed(i), " cost ", cost)
		_check(clicked.has("bless") and _blessed(i) and int(souls) == 40 - cost, "one blessing per seat " + str(i))

func _check_bosses():
	var ids = []
	for enemy in main._entity_spawner.get_all_enemies(false):
		if enemy is Boss:
			ids.append(enemy.enemy_id)
	print("FOREST_BOSSES ", role, " ", ids)
	if boss:
		_check(ids.count("fantasy_elder_shadow") == 1 and ids.count("fantasy_great_demon_lord") == 1, "both forest bosses active")
	elif retry:
		_check(ids.count("fantasy_twin_blaze") == 1 and ids.count("fantasy_twin_frost") == 1, "one pair of twin elites")
		var twins = main._entity_spawner.bosses
		if twins.size() == 2:
			for i in 2:
				_check(twins[i].is_connected("state_changed", twins[1 - i], "fa_change_state") and twins[i].is_connected("died", twins[1 - i], "fa_died_change_state"), "twin state and death linked")
	else:
		_check(ids.count("fantasy_world_tree") == 1, "world tree active")

func _defeat_twin():
	checkpoint = "twin death"
	yield(_barrier("twins"), "completed")
	var fire
	var frost
	for enemy in main._entity_spawner.bosses:
		if enemy.enemy_id == "fantasy_twin_blaze":
			fire = enemy
		if enemy.enemy_id == "fantasy_twin_frost":
			frost = enemy
	if not is_instance_valid(fire) or not is_instance_valid(frost):
		_check(false, "missing twin before death")
		return
	var next_state = min(fire._current_state + 1, frost._states.size() - 1)
	if role == "host":
		var args = Entity.DieArgs.new()
		args.enemy_killed_by_player = false
		fire.die(args)
	var until = OS.get_ticks_msec() + 4000
	while is_instance_valid(fire) and not fire.dead and OS.get_ticks_msec() < until:
		yield(get_tree().create_timer(0.05), "timeout")
	_check((not is_instance_valid(fire) or fire.dead) and is_instance_valid(frost) and not frost.dead and frost._current_state >= next_state, "one twin died and the survivor changed phase")


func _fail_and_retry():
	checkpoint = "forest party wipe"
	yield(_barrier("before-wipe"), "completed")
	yield(get_tree().create_timer(2.6), "timeout")
	main._players[seat].die(Entity.DieArgs.new())
	while not main._retry_wave.visible:
		yield(get_tree().create_timer(0.1), "timeout")
	yield(_barrier("failed"), "completed")
	var previous = main.get_instance_id()
	yield(get_tree().create_timer(0.6), "timeout")
	checkpoint = "forest retry vote"
	_press("retry", main._retry_wave._confirm_button)
	while not is_instance_valid(get_tree().current_scene) or get_tree().current_scene.get_instance_id() == previous or get_tree().current_scene.filename != MenuData.game_scene:
		yield(get_tree().create_timer(0.1), "timeout")
	main = get_tree().current_scene
	_check(RunData.current_wave == 15 and RunData.retries == 1, "retry with one reset")
	_check(main._fantasy_job_icons.size() == 2, "job choices available after retry")

func _pause_during_choice():
	checkpoint = "pause during job choice"
	while not is_instance_valid(main._bo_fantasy_jobs) or main._bo_fantasy_jobs.panels.empty():
		yield(get_tree().create_timer(0.1), "timeout")
	yield(_barrier("choosing"), "completed")
	if role == "client":
		var pause = main._pause_menu
		pause.pause(seat)
		yield(get_tree().create_timer(0.5), "timeout")
		_check(get_tree().paused and pause.visible, "guest paused job selection")
		var button = pause._main_menu.find_node("button_show_job_scene", true, false)
		_press("pause browser", button)
		yield(get_tree().create_timer(0.5), "timeout")
		var browser = pause._main_menu.get_node_or_null("JobMenu")
		_check(is_instance_valid(browser) and browser.visible, "pause job browser")
		if is_instance_valid(browser):
			browser.cross_button.emit_signal("pressed")
		yield(get_tree().create_timer(0.3), "timeout")
		_press("resume", pause._main_menu._resume_button)
		yield(get_tree().create_timer(0.5), "timeout")
		_check(not get_tree().paused, "resume to job selection")
		var panel = main._bo_fantasy_jobs.panels[seat]
		_check(is_instance_valid(panel.focus_emulator.focused_control), "restored local job focus")
	else:
		yield(get_tree().create_timer(0.5), "timeout")
	set_process(true)

func _count_item(index: int, id: String) -> int:
	var count = 0
	for item in RunData.get_player_items(index):
		if item.my_id == id:
			count += 1
	return count

func _reroll_reward(shop):
	checkpoint = "forest reroll"
	# Inject only Fantasy's shared on-reroll effect, independently of the
	# character or job that granted it. Force opposite RNG outcomes per peer.
	for i in player_count:
		var rolls = RunData.get_player_effect(Utils.fantasy_gain_item_on_reroll_hash, i)
		rolls.append([100 if i == seat else 0, Keys.generate_hash("item_goldfish"), ""])
		_check(_count_item(i, "item_goldfish") == 0, "no reroll reward yet")
	yield(_barrier("reroll"), "completed")
	_press("reroll", shop._get_reroll_button(seat))
	var until = OS.get_ticks_msec() + 4500
	while _count_item(1 - seat, "item_goldfish") != 1 and OS.get_ticks_msec() < until:
		yield(get_tree().create_timer(0.1), "timeout")
	for i in player_count:
		print("FOREST_ROLL ", role, " ", i, " ", _count_item(i, "item_goldfish"), " ", shop._reroll_count[i])
		_check(_count_item(i, "item_goldfish") == 1 and shop._reroll_count[i] == 1, "one reroll reward per seat")
