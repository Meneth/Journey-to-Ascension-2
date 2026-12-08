extends ColorRect

class_name ScheduleLogEntry

const ScheduleLogEntryType = Schedule.ScheduleLogEntryType

var data: Schedule.ScheduleLogEntryData = null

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

func _ready() -> void:
	assert(data != null, "Data not set")

func _make_custom_tooltip(_for_text: String) -> Object:
	return Tooltip.create_schedule_log_entry_tooltip(data)

func setup(data_: Schedule.ScheduleLogEntryData) -> void:
	data = data_
	color = COLORS[data.type]
	size_flags_horizontal = Control.SIZE_EXPAND_FILL
