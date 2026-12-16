extends Control

class_name ScheduleLogView

@export var pawn_sprite: PawnSprite
@export var log_hbox: HBoxContainer
@export var ENTRY_SCENE: PackedScene

const ScheduleLogEntryType = Schedule.ScheduleLogEntryType

var schedule: Schedule = null
var last_size_seen: int = 0

func set_pawn(pawn: Pawn, index: int) -> void:
	pawn_sprite.pawn = pawn
	pawn_sprite.set_color_index(index)
	schedule = pawn.schedule
	schedule.log_updated.connect(_on_log_updated)
	pawn_sprite.hide_if_only_one_pawn()
	pawn.pawn_manager.pawn_created.connect(func(_pawn, _index): pawn_sprite.hide_if_only_one_pawn())
	pawn.map.viewed_map_set.connect(_on_viewed_map_set)

func _on_log_updated() -> void:
	var action_log := schedule.get_viewed_map_data().action_log
	if action_log.is_empty():
		_clear_log()
		return

	if last_size_seen != action_log.size():
		var latest_entry := action_log[-1]
		var child : ScheduleLogEntry = ENTRY_SCENE.instantiate()
		child.setup(latest_entry)
		last_size_seen = action_log.size()
		log_hbox.add_child(child)

	_set_log_sizes()

func _clear_log() -> void:
	for child in log_hbox.get_children():
		child.queue_free()
		log_hbox.remove_child(child)
	last_size_seen = 0

func _recreate_log() -> void:
	_clear_log()

	for entry in schedule.get_viewed_map_data().action_log:
		var child : ScheduleLogEntry = ENTRY_SCENE.instantiate()
		child.setup(entry)
		log_hbox.add_child(child)
	
	last_size_seen = schedule.get_viewed_map_data().action_log.size()
	_set_log_sizes()

func _set_log_sizes() -> void:
	var action_log := schedule.get_viewed_map_data().action_log
	for i in range(last_size_seen):
		var child: ColorRect = log_hbox.get_child(i)
		child.size_flags_stretch_ratio = action_log[i].energy_use
	
	# Ensure that tooltips update as the log moves around
	var mouse := get_global_mouse_position()
	if get_global_rect().has_point(mouse):
		Tooltip.cause_tooltip_refresh(get_viewport())

func _on_viewed_map_set(_old_map: int) -> void:
	_recreate_log()
