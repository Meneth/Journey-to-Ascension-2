@tool
class_name Schedule

extends Node

var actions: Array[ScheduleEntry.Action] = []
var next_action: int = 0

signal action_added(action: ScheduleEntry.Action)

func _ready() -> void:
	pass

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

	if new_action >= 0:
		add_action(new_action)

func add_action(action: ScheduleEntry.Action) -> void:
	actions.append(action)
	action_added.emit(action)

func advance_and_return_action() -> ScheduleEntry.Action:
	if next_action < actions.size():
		next_action += 1
		return actions[next_action - 1]
	
	return ScheduleEntry.Action.NONE
