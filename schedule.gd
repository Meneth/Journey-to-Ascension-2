@tool
class_name Schedule

extends Node

const ENTRY_SCENE := preload("res://schedule_entry.tscn")

var actions: Array[ScheduleEntry] = []
var next_action: int = 0
var progress_towards_next_action: int = 0
var pawn: Pawn = null

signal action_added(action: ScheduleEntry)
signal action_removed(index: int)
signal action_completed(action: ScheduleEntry)

func tick(energy_per_tick: int) -> void:
	if not is_active():
		return

	var action_entry = actions[next_action]
	while not pawn.is_action_legal(action_entry) and next_action < actions.size():
		next_action += 1
		action_entry = actions[next_action]
	
	progress_towards_next_action += energy_per_tick
	var cost: int = pawn.calc_action_cost(action_entry)
	if progress_towards_next_action >= cost:
		progress_towards_next_action -= cost
		action_completed.emit(action_entry)
		if !should_repeat_action(action_entry):
			next_action += 1
		elif should_keep_progress(action_entry):
			progress_towards_next_action += cost

func has_remaining_actions() -> bool:
	for i in range(next_action, actions.size()):
		if pawn.is_action_legal(actions[i]):
			return true

	return false

func should_repeat_action(entry: ScheduleEntry) -> bool:
	match entry.action:
		ScheduleEntry.Action.INTERACT:
			var target_tile = pawn.get_target_tile(entry)
			return target_tile.repeat_interaction
		ScheduleEntry.Action.PATHFIND:
			return pawn.get_target_tile(entry) != null
	
	return false

func should_keep_progress(entry: ScheduleEntry) -> bool:
	match entry.action:
		ScheduleEntry.Action.INTERACT:
			var target_tile = pawn.get_target_tile(entry)
			return target_tile.keep_progress_on_interaction_repeat
	
	return false

func _unhandled_input(event: InputEvent) -> void:
	var new_action = -1

	if event.is_action_pressed("ui_left"):
		new_action = ScheduleEntry.Action.LEFT
	if event.is_action_pressed("ui_right"):
		new_action = ScheduleEntry.Action.RIGHT
	if event.is_action_pressed("ui_up"):
		new_action = ScheduleEntry.Action.UP
	if event.is_action_pressed("ui_down"):
		new_action = ScheduleEntry.Action.DOWN
	if event.is_action_pressed("interact"):
		new_action = ScheduleEntry.Action.INTERACT
	if event.is_action_pressed("pathfind"):
		new_action = ScheduleEntry.Action.PATHFIND
	if event.is_action_pressed("ui_text_backspace") and not actions.is_empty():
		actions.pop_back()
		action_removed.emit(actions.size())
		next_action = min(next_action, actions.size())

	if new_action >= 0:
		add_action(new_action)

func add_action(action: ScheduleEntry.Action) -> void:
	var entry := ENTRY_SCENE.instantiate() as ScheduleEntry
	entry.action = action

	if action == ScheduleEntry.Action.PATHFIND:
		var tile = pawn.map.selected_tile
		if not tile:
			entry.queue_free()
			return
		entry.target_tile = tile.tile_pos

	actions.append(entry)
	action_added.emit(entry)

func is_active() -> bool:
	return has_remaining_actions() and pawn.play_area.is_active

func restart() -> void:
	next_action = 0
	progress_towards_next_action = 0
