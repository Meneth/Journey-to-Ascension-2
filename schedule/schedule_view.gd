class_name ScheduleView

extends Control

const SCHEDULE_SCENE := preload("res://schedule/schedule.tscn")
const ScheduleEntryData = Schedule.ScheduleEntryData

signal schedule_clicked(schedule: Schedule)

const Action = Schedule.Action

@export var SCHEDULE_ENTRY_SCENE: PackedScene
@export var pawn_sprite: PawnSprite
@export var schedule_hbox: HBoxContainer
@export var input_indicator: Control
@export var progress_bar: ProgressBar

var schedule: Schedule = null
var entries: Array[ScheduleEntry] = []
var pawn_index: int = 0

func _ready() -> void:
	pawn_sprite.set_color_index(pawn_index)

	if Engine.is_editor_hint():
		# We want to show all the actions in the editor, for easy layout and such
		set_schedule(SCHEDULE_SCENE.instantiate())
		for a in Schedule.Action.values():
			schedule.add_action(a)

func set_schedule(new_schedule: Schedule) -> void:
	schedule = new_schedule
	schedule.action_added.connect(_on_schedule_action_added)
	schedule.action_removed.connect(_on_schedule_action_removed)
	schedule.actions_replaced.connect(_recreate_entries)
	if not Engine.is_editor_hint():
		schedule.main.loop_restarted.connect(_recreate_entries)
	call_deferred("_update_input_indicator")

func _on_schedule_action_added(_entry: ScheduleEntryData, _index: int) -> void:
	_recreate_entries()

func _on_schedule_action_removed(_index: int) -> void:
	_recreate_entries()

func _should_combine_entries(entry_a: ScheduleEntryData, entry_b: ScheduleEntryData) -> bool:
	if entry_a.action != entry_b.action:
		return false

	match entry_a.action:
		Action.PATHFIND, Action.INTERACT_REPEATEDLY:
			return false
	
	return true

func _recreate_entries() -> void:
	for child in schedule_hbox.get_children():
		child.queue_free()
		schedule_hbox.remove_child(child)
	entries.clear()

	var run_length: int = 0
	var data := schedule.get_viewed_actions()
	for i in range(data.size()):
		var entry := data[i]
		run_length += 1
		if i < data.size() - 1:
			var next_entry = data[i+1]
			if _should_combine_entries(entry, next_entry):
				continue
		
		var scene: ScheduleEntry = SCHEDULE_ENTRY_SCENE.instantiate() as ScheduleEntry
		scene.setup(entry, self, run_length)
		schedule_hbox.add_child(scene)
		run_length = 0
		entries.push_back(scene)

	# Deferred as the hbox doesn't instantly update its positioning of children
	call_deferred("_update_input_indicator")

func on_schedule_clicked(event: InputEventMouseButton) -> void:
	var pos := event.global_position - schedule_hbox.global_position
	var index = 0
	for i in entries.size():
		var child := entries[i]
		var rect: Rect2 = child.get_rect()
		if rect.get_center().x < pos.x:
			index += child.amount
		if rect.end.x >= pos.x:
			break
	
	schedule.selected_index = index

	_update_input_indicator()
	schedule_clicked.emit(self)

func _update_input_indicator() -> void:
	if schedule.selected_index < 0:
		input_indicator.visible = false
		return
	
	input_indicator.visible = true
	input_indicator.top_level = true

	if entries.is_empty():
		input_indicator.global_position = schedule_hbox.global_position
		return

	if schedule.selected_index == schedule.get_viewed_actions().size():
		input_indicator.global_position = entries[-1].global_position
		input_indicator.global_position.x += entries[-1].get_rect().size.x
		input_indicator.global_position.x += schedule_hbox.get("theme_override_constants/separation")
		return

	var index = 0
	for i in entries.size():
		var child := entries[i]
		if index >= schedule.selected_index:
			input_indicator.global_position = child.global_position
			break
		index += child.amount

func restart() -> void:
	pawn_sprite.set_alive(true)

func _on_pawn_died(_pawn: Pawn) -> void:
	pawn_sprite.set_alive(false)

func _gui_input(event: InputEvent) -> void:
	if event.is_action_pressed("click_schedule"):
		on_schedule_clicked(event as InputEventMouseButton)

func deselect_schedule() -> void:
	schedule.selected_index = -1
	_update_input_indicator()

func _update_progress_bar() -> void:
	if entries.is_empty():
		progress_bar.value = 0
		return

	if schedule.map.viewed_map > schedule.map.active_map:
		progress_bar.value = 0
		return
	
	if schedule.map.viewed_map < schedule.map.active_map:
		progress_bar.value = 100
		return

	var next_action := schedule.next_action
	var entry_real_index = 0
	var relevant_entry: ScheduleEntry = null
	for i in entries.size():
		var child := entries[i]
		if (entry_real_index + child.amount - 1) >= next_action:
			relevant_entry = child
			break
		entry_real_index += child.amount
	
	if not relevant_entry:
		assert(next_action == schedule.get_viewed_actions().size())
		progress_bar.value = 100
		return

	var target = relevant_entry.position.x
	var separation: float = schedule_hbox.get("theme_override_constants/separation")
	target -= separation / 2
	var width := schedule_hbox.size.x + (separation / 2)

	var partial_progress: float = 0.0

	if next_action > entry_real_index:
		var diff: int = next_action - entry_real_index
		var fraction: float = float(diff) / relevant_entry.amount
		partial_progress += fraction

	partial_progress += (schedule.get_progress_as_percent() / relevant_entry.amount)
	target += (relevant_entry.size.x + separation) * partial_progress

	var progress: float = target / width
	progress_bar.value = progress * 100
	assert(progress <= 1)

func _process(_delta: float) -> void:
	_update_input_indicator()
	_update_progress_bar()
