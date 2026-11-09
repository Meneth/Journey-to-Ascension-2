@tool
class_name Schedule

extends Node

var actions: Array[ScheduleEntry.Action] = []
var next_action: int = 0
var progress_towards_next_action: int = 0
var pawn: Pawn = null

signal action_added(action: ScheduleEntry.Action)
signal action_removed(index: int)
signal action_completed(action: ScheduleEntry.Action)

func tick(energy_per_tick: int) -> void:
	if not is_active():
		return

	var action = actions[next_action]
	while not pawn.is_action_legal(action) and next_action < actions.size():
		next_action += 1
		action = actions[next_action]
	
	progress_towards_next_action += energy_per_tick
	var cost: int = pawn.calc_action_cost(action)
	if progress_towards_next_action >= cost:
		progress_towards_next_action -= cost
		action_completed.emit(action)
		if !should_repeat_action(action):
			next_action += 1
		elif should_keep_progress(action):
			progress_towards_next_action += cost

func has_remaining_actions() -> bool:
	for i in range(next_action, actions.size()):
		if pawn.is_action_legal(actions[i]):
			return true

	return false

func should_repeat_action(action: ScheduleEntry.Action) -> bool:
	match action:
		ScheduleEntry.Action.INTERACT:
			var target_tile = pawn.get_target_tile(action)
			return target_tile.repeat_interaction
	
	return false

func should_keep_progress(action: ScheduleEntry.Action) -> bool:
	match action:
		ScheduleEntry.Action.INTERACT:
			var target_tile = pawn.get_target_tile(action)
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
	if event.is_action_pressed("ui_text_backspace") and not actions.is_empty():
		actions.pop_back()
		action_removed.emit(actions.size())
		next_action = min(next_action, actions.size())

	if new_action >= 0:
		add_action(new_action)

func add_action(action: ScheduleEntry.Action) -> void:
	actions.append(action)
	action_added.emit(action)

func is_active() -> bool:
	return has_remaining_actions() and pawn.play_area.is_active

func restart() -> void:
	next_action = 0
	progress_towards_next_action = 0
