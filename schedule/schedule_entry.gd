@tool
class_name ScheduleEntry
extends Control

const Action = Schedule.Action

@export var amount_label: Label
var data: Schedule.ScheduleEntryData = null
var schedule: Schedule = null
var schedule_view: ScheduleView = null
var amount: int = 1: set = _set_amount

const ICONS := {
	Action.UP: preload("res://icons/up.png"),
	Action.DOWN: preload("res://icons/down.png"),
	Action.LEFT: preload("res://icons/left.png"),
	Action.RIGHT: preload("res://icons/right.png"),
	Action.INTERACT: preload("res://icons/interact.png"),
	Action.PATHFIND: preload("res://icons/pathfind.png"),
	Action.SYNC: preload("res://icons/sync.png"),
	Action.TRIGGER_PAUSE: preload("res://icons/pause.png"),
}

const NAMES := {
	Action.UP: "Move up",
	Action.DOWN: "Move down",
	Action.LEFT: "Move left",
	Action.RIGHT: "Move right",
	Action.INTERACT: "Interact",
	Action.PATHFIND: "Pathfind",
	Action.SYNC: "Sync with other pawns",
	Action.TRIGGER_PAUSE: "Trigger pause",
}

func setup(data_: Schedule.ScheduleEntryData, view: ScheduleView, amount_: int) -> void:
	data = data_
	schedule = view.schedule
	schedule_view = view
	_set_amount(amount_)
	_update_icon()

func _ready() -> void:
	_update_icon()
	mouse_entered.connect(_on_mouse_entered)

func _update_icon() -> void:
	var icon := get_node_or_null("Icon") as TextureRect
	if icon and ICONS.has(data.action):
		icon.texture = ICONS[data.action]

func _set_amount(new_amount: int) -> void:
	amount = new_amount
	if amount > 1:
		amount_label.visible = true
		amount_label.text = "x%d" % amount
	else:
		amount_label.visible = false

static func is_move_action(action_: Action) -> bool:
	match action_:
		Action.LEFT, Action.RIGHT, Action.UP, Action.DOWN, Action.PATHFIND:
			return true
		_:
			return false

static func is_same_kind_of_action(action_: Action, other_action: Action) -> bool:
	if action_ == other_action:
		return true
	
	return is_move_action(action_) and is_move_action(other_action)

func get_tooltip_name() -> String:
	return NAMES[data.action]

func _on_mouse_entered() -> void:
	schedule.map.play_area.set_destination(data, schedule)

func _make_custom_tooltip(_for_text: String) -> Object:
	return Tooltip.create_schedule_entry_tooltip(self)

func _gui_input(event: InputEvent) -> void:
	if event.is_action_pressed("click_schedule"):
		schedule_view.on_schedule_clicked(event as InputEventMouseButton)
