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

func _on_log_updated() -> void:
	if schedule.action_log.is_empty():
		for child in log_hbox.get_children():
			child.queue_free()
		last_size_seen = 0
		return

	if last_size_seen != schedule.action_log.size():
		var latest_entry := schedule.action_log[-1]
		var child : ScheduleLogEntry = ENTRY_SCENE.instantiate()
		child.setup(latest_entry)
		last_size_seen = schedule.action_log.size()
		log_hbox.add_child(child)

	for i in range(last_size_seen):
		var child: ColorRect = log_hbox.get_child(i)
		child.size_flags_stretch_ratio = schedule.action_log[i].energy_use
	
	# Ensure that tooltips update as the log moves around
	var mouse := get_global_mouse_position()
	if get_global_rect().has_point(mouse):
		var ev := InputEventMouseMotion.new()
		ev.position = get_viewport().get_mouse_position()
		ev.global_position = ev.position
		Input.parse_input_event(ev)
