extends Node

# One instance per Main. The host rolls once and keeps the exact order until
# the wave ends. A client may receive this state before its own NCL hook runs.
signal offers_received

const HOOK = "before_wave_rewards"
const PENDING = -2
const SKIP = -1

var main
var session
var slots
var host = false
var offers = []
var answers = []
var panels = {}
var jobs = {}
var selection
var received = false
var pending = {}
var next_request = 0
var resume_pending = false

func install(scene, transport) -> void:
	main = scene
	session = transport
	slots = session._get_slot_manager()
	host = session.is_game_host()
	set_process(false)
	main.ncl_unregister_end_wave_hook(HOOK, main, "_fantasy_process_job_options")
	main.ncl_register_end_wave_hook(HOOK, self, "choose_jobs", 100)

func choose_jobs():
	var service = main.FANTASY_JOBS
	var stage = service.get_stage_for_wave(RunData.current_wave)
	if stage == -1:
		return
	var icons = main._fantasy_job_icons
	if host:
		for index in RunData.get_player_count():
			var ids = []
			if icons.has(index) and not _removed(index) and service.get_next_slot(stage, index) != -1:
				for job in service.get_candidates(stage, index):
					ids.append(job.my_id)
			offers.append(ids)
			answers.append(SKIP if ids.empty() else PENDING)
		_publish()
	for icon in icons.values():
		if is_instance_valid(icon):
			icon.hide()
			icon.queue_free()
	icons.clear()

	set_process(true)
	if not host and not received:
		yield(self, "offers_received")
	for index in offers.size():
		if offers[index].empty():
			continue
		var options = []
		for id in offers[index]:
			var job = ItemService.get_element_safe(ItemService.jobs, id)
			if is_instance_valid(job):
				options.append(job)
		if options.size() == offers[index].size():
			jobs[index] = options
		elif not host and slots.is_local_player_index(index) and answers[index] == PENDING:
			# A content mismatch must never select another job by position.
			push_warning("Friends: missing Fantasy job definition for player " + str(index))
			_request(index, SKIP)
	if jobs.empty():
		set_process(false)
		return

	selection = load(main.FANTASY_JOB_SELECTION_PATH).instance()
	var layer = main._pause_menu.get_parent()
	layer.add_child(selection)
	layer.move_child(selection, main._pause_menu.get_index())
	var hud_visible = main._hud.visible
	main._hud.hide()
	main._pause_menu.connect("unpaused", self, "_restore_focus")
	selection.open(jobs)
	for panel in selection._players.get_children():
		var index = panel._player_index
		panels[index] = panel
		panel.disconnect("decided", selection, "_on_decided")
		if slots.is_local_player_index(index):
			panel.connect("decided", self, "_on_local_choice", [index])
		else:
			panel.focus_emulator.set_process_input(false)
			panel.focus_emulator.focused_control = null
			for button in panel._options.get_children() + [panel._skip]:
				button.disabled = true
				button.focus_mode = Control.FOCUS_NONE
	_apply_answers()
	yield(selection, "finished")
	set_process(false)
	main._pause_menu.disconnect("unpaused", self, "_restore_focus")
	selection.hide()
	selection.queue_free()
	main._hud.visible = hud_visible

func _restore_focus() -> void:
	for index in panels:
		if slots.is_local_player_index(index):
			panels[index].restore_focus()

func _removed(index: int) -> bool:
	var removal = session._get_player_removal_manager()
	return removal != null and removal.is_player_removed(index)

func _process(_delta: float) -> void:
	if host:
		for index in answers.size():
			if answers[index] == PENDING and _removed(index):
				_accept(index, SKIP)
	elif OS.get_ticks_msec() >= next_request:
		if not received:
			for index in slots.get_local_player_indices():
				_request(index, PENDING)
				break
		for index in pending.keys():
			_request(index, pending[index])
	if resume_pending and not get_tree().paused:
		_apply_answers()

func _packet() -> Dictionary:
	return {"msg_type": "run_page_action_sync", "action_type": "fantasy_jobs",
		"wave": RunData.current_wave, "battle_id": session.bo_api_get_battle_id()}

func _publish() -> void:
	var message = _packet()
	message["offers"] = offers
	message["answers"] = answers.duplicate()
	session._broadcast_run_page_action_sync(message)

func _request(index: int, choice: int) -> void:
	var message = _packet()
	message["player_index"] = index
	message["choice"] = choice
	if choice != PENDING:
		pending[index] = choice
		message["job"] = "" if choice == SKIP else offers[index][choice]
	session.send_menu_message_to_host(message)
	next_request = OS.get_ticks_msec() + 1000

func receive(message: Dictionary, owned_index: int) -> void:
	if host:
		if owned_index < 0 or owned_index >= answers.size():
			return
		var choice = int(message.get("choice", PENDING))
		var row = offers[owned_index]
		var valid = choice >= 0 and choice < row.size() and row[choice] == message.get("job")
		if answers[owned_index] == PENDING and not _removed(owned_index) and (choice == SKIP or valid):
			_accept(owned_index, choice)
		else:
			_publish()
		return
	var ids = message.get("offers")
	var results = message.get("answers")
	if not (ids is Array and results is Array) or ids.size() != RunData.get_player_count() or results.size() != ids.size():
		return
	for index in ids.size():
		if not ids[index] is Array or int(results[index]) < PENDING or int(results[index]) >= ids[index].size():
			return
	if not received:
		offers = ids
		answers = results
		received = true
		emit_signal("offers_received")
		return
	# An older snapshot must never undo a confirmed seat.
	for index in results.size():
		if int(answers[index]) == PENDING:
			answers[index] = int(results[index])
		if int(answers[index]) != PENDING:
			pending.erase(index)
	_apply_answers()

func _on_local_choice(job, index: int) -> void:
	if answers[index] != PENDING or not slots.is_local_player_index(index):
		return
	var choice = SKIP if job == null else jobs[index].find(job)
	if host:
		_accept(index, choice)
	else:
		_request(index, choice)

func _accept(index: int, choice: int) -> void:
	answers[index] = choice
	_publish()
	_apply_answers()

func _apply_answers() -> void:
	# The modal emits finished once every native decision has been applied.
	# Remove the panel first so repeated snapshots and local signals are harmless.
	resume_pending = get_tree().paused
	if resume_pending:
		return
	for index in panels.keys():
		var choice = int(answers[index])
		if choice == PENDING:
			continue
		var panel = panels[index]
		panels.erase(index)
		var job = null if choice == SKIP else jobs[index][choice]
		if not panel._decided:
			panel._decide(job)
		selection._on_decided(job, index)
