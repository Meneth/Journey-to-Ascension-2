class_name ScheduleView

extends Control

const SCHEDULE_SCENE := preload("res://schedule/schedule.tscn")
const ScheduleEntryData = Schedule.ScheduleEntryData
const UiAction = ActionButton.UiAction

signal schedule_clicked(schedule: Schedule)
signal updated()

const Action = Schedule.Action

@export var SCHEDULE_ENTRY_SCENE: PackedScene
@export var pawn_sprite: PawnSprite
@export var schedule_hbox: HBoxContainer
@export var input_indicator: Control
@export var progress_bar: ProgressBar

var schedule: Schedule = null
var main: Main = null

var entries: Array[ScheduleEntry] = []
var pawn_index: int = 0
var selected_index: int = -1

func _ready() -> void:
	assert(schedule and main)
	pawn_sprite.set_color_index(pawn_index)
	main.ui_action_triggered.connect(_on_ui_action_triggered)
	main.save_loaded.connect(_actions_replaced)
	main.play_area.map.viewed_map_set.connect(_on_viewed_map_set)

	if Engine.is_editor_hint():
		# We want to show all the actions in the editor, for easy layout and such
		set_schedule(SCHEDULE_SCENE.instantiate())
		for a in Schedule.Action.values():
			_add_action(a)
	
	_actions_replaced()

func set_schedule(new_schedule: Schedule) -> void:
	schedule = new_schedule
	schedule.schedule_loaded.connect(_actions_replaced)
	if not Engine.is_editor_hint():
		schedule.main.loop_restarted.connect(_recreate_entries)
	call_deferred("_update_input_indicator")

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
		scene.setup(entry, self, run_length, i + 1)
		schedule_hbox.add_child(scene)
		run_length = 0
		entries.push_back(scene)

	updated.emit()
	# Deferred as the hbox doesn't instantly update its positioning of children
	call_deferred("_update_input_indicator")

func on_schedule_clicked(event: InputEventMouseButton) -> void:
	var pos := event.global_position - schedule_hbox.global_position
	var index = 0
	for i in entries.size():
		var child := entries[i]
		var rect: Rect2 = child.get_rect()
		if rect.get_center().x < pos.x:
			index += 1
		if rect.end.x >= pos.x:
			break
	
	selected_index = index

	_update_input_indicator()
	schedule_clicked.emit(self)

func _update_input_indicator() -> void:
	if not is_selected():
		input_indicator.visible = false
		return
	
	input_indicator.visible = true
	input_indicator.top_level = true

	if entries.is_empty():
		input_indicator.global_position = schedule_hbox.global_position
		return

	if selected_index == entries.size():
		input_indicator.global_position = entries[-1].global_position
		input_indicator.global_position.x += entries[-1].get_rect().size.x
		input_indicator.global_position.x += schedule_hbox.get("theme_override_constants/separation")
		return

	input_indicator.global_position = entries[selected_index].global_position

func restart() -> void:
	pawn_sprite.set_alive(true)

func _on_pawn_died(_pawn: Pawn) -> void:
	pawn_sprite.set_alive(false)

func _gui_input(event: InputEvent) -> void:
	if event.is_action_pressed("click_schedule"):
		on_schedule_clicked(event as InputEventMouseButton)

func deselect_schedule() -> void:
	selected_index = -1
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

func _get_schedule_selected_index() -> int:
	if not is_selected():
		return -1

	if entries.is_empty():
		return 0
	
	if selected_index == entries.size():
		var entry := entries[-1]
		return entry.schedule_entry_index + entry.amount
	
	return entries[selected_index].schedule_entry_index

func _add_action(action: Schedule.Action) -> void:
	if not is_selected():
		return

	var target_tile = Vector2i.MIN

	if action == Action.PATHFIND and not Engine.is_editor_hint():
		var tile = main.play_area.selected_tile
		if not tile:
			return
		target_tile = tile.tile_pos

	schedule.add_action(action, target_tile, _get_schedule_selected_index())
	var old_size := entries.size()
	_recreate_entries()
	assert(old_size == entries.size() or (old_size + 1) == entries.size())
	if entries.size() > old_size:
		selected_index += 1
		updated.emit()

func _on_ui_action_triggered(action: UiAction) -> void:
	match action:
		UiAction.LEFT:
			_add_action(Action.LEFT)
		UiAction.RIGHT:
			_add_action(Action.RIGHT)
		UiAction.UP:
			_add_action(Action.UP)
		UiAction.DOWN:
			_add_action(Action.DOWN)
		UiAction.INTERACT:
			var interaction := Action.INTERACT_REPEATEDLY if Input.is_action_pressed("action_modifier") else Action.INTERACT
			_add_action(interaction)
		UiAction.PATHFIND:
			_add_action(Action.PATHFIND)
		UiAction.SYNC:
			_add_action(Action.SYNC)
		UiAction.TRIGGER_PAUSE:
			_add_action(Action.TRIGGER_PAUSE)
		UiAction.ERASE:
			_erase_at_selection(Input.is_action_pressed("action_modifier"), true)
		UiAction.ERASE_NEXT:
			_erase_at_selection(Input.is_action_pressed("action_modifier"), false)
		UiAction.CLEAR_SCHEDULE:
			if selected_index >= 0:
				schedule.clear_active_schedule()
				selected_index = 0
				_recreate_entries()

func _erase_single(index: int, erase_leftwards: bool) -> void:
	var entry := entries[index]
	var schedule_index := entry.schedule_entry_index
	if erase_leftwards:
		schedule_index += entry.amount - 1
	schedule.erase_at(schedule_index)

	if entry.amount <= 1 and erase_leftwards:
		selected_index -= 1

func _erase_all_in_direction(erase_leftwards: bool) -> void:
	var schedule_index = _get_schedule_selected_index()
	if erase_leftwards:
		schedule.erase_range(0, schedule_index)
		selected_index = 0
	else:
		var final_entry := entries[-1]
		schedule.erase_range(schedule_index, final_entry.schedule_entry_index + final_entry.amount)

func _erase_at_selection(action_modifier: bool, erase_leftwards: bool) -> void:
	var index := selected_index
	if erase_leftwards and not action_modifier:
		index -= 1
	var max_index = entries.size() - 1
	if action_modifier and erase_leftwards:
		max_index += 1
	if index < 0 or index > max_index:
		return
	
	if action_modifier:
		_erase_all_in_direction(erase_leftwards)
	else:
		_erase_single(index, erase_leftwards)
	
	_recreate_entries()
	updated.emit()

func _actions_replaced() -> void:
	selected_index = -1
	_recreate_entries()
	selected_index = entries.size() if pawn_index == 0 else -1
	updated.emit()

func get_selected_entry() -> ScheduleEntry:
	if selected_index <= 0:
		return null
	
	return entries[selected_index - 1]

func _on_viewed_map_set(old_map: int) -> void:
	if old_map == main.play_area.map.viewed_map:
		return

	_actions_replaced()

func is_selected() -> bool:
	return selected_index >= 0
