@tool
class_name Schedule

extends HBoxContainer

const ENTRY_SCENE := preload("res://schedule_entry.tscn")

var actions: Array[ScheduleEntry.Action] = []
var next_action: int = 0

func _ready() -> void:
	_clear()
	if Engine.is_editor_hint():
		for a in ScheduleEntry.Action.values():
			var entry := ENTRY_SCENE.instantiate()
			entry.action = a
			add_child(entry)  # note: no owner set → not saved to the .tscn

func _clear() -> void:
	for child in get_children():
		child.queue_free()
	actions.clear()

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
		actions.append(new_action)
		var entry := ENTRY_SCENE.instantiate()
		entry.action = new_action
		add_child(entry)

func advance_and_return_action() -> ScheduleEntry.Action:
	if next_action < actions.size():
		next_action += 1
		return actions[next_action - 1]
	
	return ScheduleEntry.Action.NONE
