@tool
extends Button

class_name ActionButton

@export var action: ScheduleEntry.Action = ScheduleEntry.Action.UP: set = _set_action

const EVENTS := {
	ScheduleEntry.Action.UP: "up",
	ScheduleEntry.Action.DOWN: "down",
	ScheduleEntry.Action.LEFT: "left",
	ScheduleEntry.Action.RIGHT: "right",
	ScheduleEntry.Action.INTERACT: "interact",
	ScheduleEntry.Action.PATHFIND: "pathfind",
	ScheduleEntry.Action.SYNC: "sync",
}

func _set_action(value: ScheduleEntry.Action) -> void:
	action = value
	_update_action()

func _update_action() -> void:
	if ScheduleEntry.ICONS.has(action):
		icon = ScheduleEntry.ICONS[action]

func _ready() -> void:
	_update_action()

func _pressed() -> void:
	var event = InputEventAction.new()
	event.action = EVENTS[action]
	event.pressed = true
	Input.parse_input_event(event)

func _get_tooltip(_at_position: Vector2) -> String:
	match action:
		ScheduleEntry.Action.UP: 
			return "Move up"
		ScheduleEntry.Action.DOWN: 
			return "Move down"
		ScheduleEntry.Action.LEFT: 
			return "Move left"
		ScheduleEntry.Action.RIGHT: 
			return "Move right"
		ScheduleEntry.Action.INTERACT: 
			return "Interact with current tile"
		ScheduleEntry.Action.PATHFIND: 
			return "Pathfind to selected tile"
		ScheduleEntry.Action.SYNC: 
			return "Wait until all other pawns are also doing a Sync action"
	
	return ""
