@tool
class_name ScheduleView

extends Control

const SCHEDULE_SCENE := preload("res://schedule/schedule.tscn")

signal schedule_clicked(schedule: Schedule)

@export var pawn_sprite: PawnSprite
@export var schedule_hbox: HBoxContainer
@export var input_indicator: Control

var schedule: Schedule = null
var entries: Array[ScheduleEntry] = []
var pawn_index: int = 0

func _ready() -> void:
	pawn_sprite.set_color_index(pawn_index)

	if Engine.is_editor_hint():
		# We want to show all the actions in the editor, for easy layout and such
		set_schedule(SCHEDULE_SCENE.instantiate())
		for a in ScheduleEntry.Action.values():
			schedule.add_action(a)

func set_schedule(new_schedule: Schedule) -> void:
	schedule = new_schedule
	schedule.action_added.connect(_on_schedule_action_added)
	schedule.action_removed.connect(_on_schedule_action_removed)
	call_deferred("_update_input_indicator")

func _on_schedule_action_added(entry: ScheduleEntry, index: int) -> void:
	entries.insert(index, entry)
	schedule_hbox.add_child(entry)
	schedule_hbox.move_child(entry, index)
	_update_entry_combining()
	# Deferred as the hbox doesn't instantly update its positioning of children
	call_deferred("_update_input_indicator")

func _on_schedule_action_removed(index: int) -> void:
	var entry = entries.pop_at(index)
	schedule_hbox.remove_child(entry)
	entry.queue_free()
	_update_entry_combining()
	# Deferred as the hbox doesn't instantly update its positioning of children
	call_deferred("_update_input_indicator")

func _on_schedule_clicked(event: InputEventMouseButton) -> void:
	if event.position.x > schedule_hbox.position.x:
		schedule.selected_index = entries.size()

	var pos := event.position - schedule_hbox.position
	for i in entries.size():
		var child := entries[i]
		var rect: Rect2 = child.get_rect()
		if rect.has_point(pos):
			if rect.get_center().x < pos.x:
				i += child.amount
			schedule.selected_index = i
			break
	
	
	_update_input_indicator()
	schedule_clicked.emit(self)

func _update_input_indicator() -> void:
	if schedule.selected_index < 0:
		input_indicator.visible = false
		return
	
	input_indicator.visible = true

	if schedule.selected_index == entries.size():
		input_indicator.position = schedule_hbox.position
		if not entries.is_empty():
			for i in range(entries.size() - 1, -1, -1):
				if entries[i].visible:
					input_indicator.position += entries[i].position
					input_indicator.position.x += entries[i].get_rect().size.x
					break
			input_indicator.position.x += schedule_hbox.get("theme_override_constants/separation")
	else:
		input_indicator.position = entries[schedule.selected_index].position + schedule_hbox.position

func _update_entry_combining() -> void:
	for entry in entries:
		entry.visible = true
		entry.set_amount(1)

	for i in range(entries.size() -1 , 0, -1):
		var entry := entries[i]
		var previous_entry := entries[i - 1]
		if entry.action == previous_entry.action and entry.action != ScheduleEntry.Action.PATHFIND:
			entry.visible = false
			previous_entry.set_amount(entry.amount + 1)

func restart() -> void:
	pawn_sprite.set_alive(true)

func _on_pawn_died(_pawn: Pawn) -> void:
	pawn_sprite.set_alive(false)

func _gui_input(event: InputEvent) -> void:
	if event.is_action_pressed("click_schedule"):
		_on_schedule_clicked(event as InputEventMouseButton)
	

func deselect_schedule() -> void:
	schedule.selected_index = -1
	_update_input_indicator()
