@tool
extends HBoxContainer

const ENTRY_SCENE := preload("res://schedule_entry.tscn")
const ALL_ACTIONS := [ScheduleEntry.Action.UP, ScheduleEntry.Action.DOWN,
	ScheduleEntry.Action.LEFT, ScheduleEntry.Action.RIGHT]

func _ready() -> void:
	_clear()
	if Engine.is_editor_hint():
		for a in ALL_ACTIONS:
			var entry := ENTRY_SCENE.instantiate()
			entry.action = a
			add_child(entry)  # note: no owner set → not saved to the .tscn

func _clear() -> void:
	for child in get_children():
		child.queue_free()
