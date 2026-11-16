@tool
class_name ScheduleView

extends HBoxContainer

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

func _on_schedule_action_added(entry: ScheduleEntry, index: int) -> void:
	entries.insert(index, entry)
	add_child(entry)
	move_child(entry, index)

func _on_schedule_action_removed(index: int) -> void:
	var entry = entries.pop_at(index)
	remove_child(entry)
	entry.queue_free()

func _clear() -> void:
	for child in get_children():
		child.queue_free()

func _on_schedule_clicked(event: InputEventMouseButton) -> void:
	var pos := event.position
	for i in get_children().size():
		var child := get_children()[i]
		var rect: Rect2 = child.get_rect()
		if rect.has_point(pos):
			schedule.selected_index = i

func _gui_input(event: InputEvent) -> void:
	if event.is_action_pressed("click_schedule"):
		_on_schedule_clicked(event as InputEventMouseButton)
	
