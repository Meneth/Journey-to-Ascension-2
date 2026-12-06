extends Control

class_name ScheduleLogView

@export var pawn_sprite: PawnSprite
@export var log_hbox: HBoxContainer

const ScheduleLogEntryType = Schedule.ScheduleLogEntryType

var schedule: Schedule = null
var last_size_seen: int = 0

var COLORS: Dictionary[ScheduleLogEntryType, Color] = {
	ScheduleLogEntryType.MOVE: Color(0.23, 0.76, 0.67),
	ScheduleLogEntryType.DOOR: Color(0.179, 0.67, 0.23),
	ScheduleLogEntryType.CHOP: Color(0.67, 0.179, 0.67),
	ScheduleLogEntryType.MANA_CRYSTAL: Color(0.179, 0.179, 0.67),
	ScheduleLogEntryType.GATHER_AMBIENT_ENERGY: Color(0.23, 0.179, 0.179),
	ScheduleLogEntryType.GATHER_WOOD: Color(0.179, 0.179, 0.179),
	ScheduleLogEntryType.BRIDGE_BUILDING: Color(0.23, 0.23, 0.23),
	ScheduleLogEntryType.COMBAT: Color(0.67, 0.67, 0.67),
	ScheduleLogEntryType.MAKE_EQUIPMENT: Color(0.84, 0.14, 0.200),
	ScheduleLogEntryType.MAKE_CONSUMABLE: Color(0.200, 0.100, 0.21),
	ScheduleLogEntryType.GENERATE_MANA: Color(0.75, 0.129, 0.97),
	ScheduleLogEntryType.INTERACT: Color(0.53, 0.129, 0.17),
	ScheduleLogEntryType.WAIT: Color(0.73, 0.129, 0.17),
}

func set_pawn(pawn: Pawn, index: int) -> void:
	pawn_sprite.pawn = pawn
	pawn_sprite.set_color_index(index)
	schedule = pawn.schedule
	schedule.log_updated.connect(_on_log_updated)

func _on_log_updated() -> void:
	if schedule.action_log.is_empty():
		for child in log_hbox.get_children():
			child.queue_free()
		last_size_seen = 0
		return

	if last_size_seen != schedule.action_log.size():
		var latest_entry := schedule.action_log[-1]
		var child := ColorRect.new()
		child.color = COLORS[latest_entry.type]
		child.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		last_size_seen = schedule.action_log.size()
		log_hbox.add_child(child)

	for i in range(last_size_seen):
		var child: ColorRect = log_hbox.get_child(i)
		child.size_flags_stretch_ratio = schedule.action_log[i].energy_use
