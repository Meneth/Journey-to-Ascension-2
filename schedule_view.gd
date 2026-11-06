@tool
class_name ScheduleView

extends HBoxContainer

const ENTRY_SCENE := preload("res://schedule_entry.tscn")
const SCHEDULE_SCENE := preload("res://schedule.tscn")
var schedule: Schedule = null
var entries: Array[ScheduleEntry] = []

func _ready() -> void:
	_clear()
	if Engine.is_editor_hint():
		# We want to show all the actions in the editor, for easy layout and such
		set_schedule(SCHEDULE_SCENE.instantiate())
		for a in ScheduleEntry.Action.values():
			schedule.add_action(a)

func set_schedule(new_schedule: Schedule) -> void:
	schedule = new_schedule
	schedule.action_added.connect(_on_schedule_action_added)
	schedule.action_removed.connect(_on_schedule_action_removed)

func _on_schedule_action_added(action: ScheduleEntry.Action) -> void:
	var entry := ENTRY_SCENE.instantiate()
	entry.action = action
	entries.push_back(entry)
	add_child(entry)

func _on_schedule_action_removed(index: int) -> void:
	var entry = entries.pop_at(index)
	remove_child(entry)
	entry.queue_free()

func _clear() -> void:
	for child in get_children():
		child.queue_free()
