extends ColorRect

class_name ScheduleLogEntry

const ScheduleLogEntryType = Schedule.ScheduleLogEntryType

var data: Schedule.ScheduleLogEntryData = null

var COLORS: Dictionary[ScheduleLogEntryType, Color] = {
	ScheduleLogEntryType.MOVE: Color(1, 1, 1),
	ScheduleLogEntryType.DOOR: Color(0.749, 0.353, 0.075),
	ScheduleLogEntryType.CHOP: Color(0.0, 0.388, 0.22),
	ScheduleLogEntryType.MANA_CRYSTAL: Color(0.239, 0.416, 1.0),
	ScheduleLogEntryType.GATHER_AMBIENT_ENERGY: Color(0.678, 0.239, 0.835),
	ScheduleLogEntryType.GATHER_LUMBER: Color(0.518, 0.141, 0.047),
	ScheduleLogEntryType.BRIDGE_BUILDING: Color(0.294, 0.271, 0.208),
	ScheduleLogEntryType.COMBAT: Color(0.67, 0, 0),
	ScheduleLogEntryType.MAKE_EQUIPMENT: Color(0.263, 0.549, 0.42),
	ScheduleLogEntryType.MAKE_CONSUMABLE: Color(0.263, 0.549, 0.42),
	ScheduleLogEntryType.MEDITATION: Color(0.239, 0.416, 1.0),
	ScheduleLogEntryType.INTERACT: Color(0.263, 0.549, 0.42),
	ScheduleLogEntryType.OUT_OF_ACTIONS: Color(0.5, 0.5, 0.5),
	ScheduleLogEntryType.SYNCING: Color(0.5, 0.5, 0.5),
	ScheduleLogEntryType.MISSING_RESOURCE: Color(0.5, 0.5, 0.5),
	ScheduleLogEntryType.DEAD: Color(0.1, 0.1, 0.1),
	ScheduleLogEntryType.HEALING: Color(1.0, 0.0, 0.2),
}

var NAMES: Dictionary[ScheduleLogEntryType, String] = {
	ScheduleLogEntryType.MOVE: "Moving",
	ScheduleLogEntryType.DOOR: "Opening doors",
	ScheduleLogEntryType.CHOP: "Chopping bushes",
	ScheduleLogEntryType.MANA_CRYSTAL: "Infusing mana",
	ScheduleLogEntryType.GATHER_AMBIENT_ENERGY: "Gathering ambient energy",
	ScheduleLogEntryType.GATHER_LUMBER: "Gathering lumber",
	ScheduleLogEntryType.BRIDGE_BUILDING: "Building bridges",
	ScheduleLogEntryType.COMBAT: "Fighting",
	ScheduleLogEntryType.MAKE_EQUIPMENT: "Making equipment",
	ScheduleLogEntryType.MAKE_CONSUMABLE: "Making consumables",
	ScheduleLogEntryType.MEDITATION: "Meditating",
	ScheduleLogEntryType.INTERACT: "Interacting",
	ScheduleLogEntryType.OUT_OF_ACTIONS: "Done with Schedule",
	ScheduleLogEntryType.SYNCING: "Syncing",
	ScheduleLogEntryType.MISSING_RESOURCE: "Waiting for Resource",
	ScheduleLogEntryType.DEAD: "Dead",
	ScheduleLogEntryType.HEALING: "Healing",
}

func _ready() -> void:
	assert(data != null, "Data not set")

func _make_custom_tooltip(_for_text: String) -> Object:
	var generator := Tooltip.ScheduleLogEntryGenerator.new(self)
	return Tooltip.create_generator_tooltip(generator)

func setup(data_: Schedule.ScheduleLogEntryData) -> void:
	data = data_
	color = COLORS[data.type]
	size_flags_horizontal = Control.SIZE_EXPAND_FILL

func get_tooltip_name() -> String:
	return NAMES[data.type]
