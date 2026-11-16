@tool
class_name ScheduleView

extends Control

const SCHEDULE_SCENE := preload("res://schedule.tscn")
var schedule: Schedule = null
var entries: Array[ScheduleEntry] = []
var schedule_hbox: HBoxContainer = null
var input_indicator: Control = null

func _ready() -> void:
	schedule_hbox = $Schedule
	input_indicator = $InputIndicator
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
	_update_input_indicator()

func _on_schedule_action_added(entry: ScheduleEntry, index: int) -> void:
	entries.insert(index, entry)
	schedule_hbox.add_child(entry)
	schedule_hbox.move_child(entry, index)
	# Deferred as the hbox doesn't instantly update its positioning of children
	call_deferred("_update_input_indicator")

func _on_schedule_action_removed(index: int) -> void:
	var entry = entries.pop_at(index)
	schedule_hbox.remove_child(entry)
	entry.queue_free()
	# Deferred as the hbox doesn't instantly update its positioning of children
	call_deferred("_update_input_indicator")

func _clear() -> void:
	for child in schedule_hbox.get_children():
		child.queue_free()

func _on_schedule_clicked(event: InputEventMouseButton) -> void:
	var pos := event.position - schedule_hbox.position
	for i in entries.size():
		var child := entries[i]
		var rect: Rect2 = child.get_rect()
		if rect.has_point(pos):
			if rect.get_center().x < pos.x:
				i += 1
			schedule.selected_index = i
			_update_input_indicator()
			return
	
	if event.position.x > schedule_hbox.position.x:
		schedule.selected_index = entries.size()
		_update_input_indicator()

func _update_input_indicator() -> void:
	if schedule.selected_index == entries.size():
		input_indicator.visible = false
		return
	
	input_indicator.visible = true
	input_indicator.position = entries[schedule.selected_index].position + schedule_hbox.position


func _gui_input(event: InputEvent) -> void:
	if event.is_action_pressed("click_schedule"):
		_on_schedule_clicked(event as InputEventMouseButton)
	
