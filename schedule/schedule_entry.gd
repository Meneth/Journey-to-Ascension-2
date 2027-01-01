@tool
class_name ScheduleEntry
extends Control

const Action = Schedule.Action

@export var amount_label: Label
@export var infinity_icon: TextureRect

var data: Schedule.ScheduleEntryData = null
var schedule: Schedule = null
var schedule_view: ScheduleView = null
var amount: int = 1: set = _set_amount
var schedule_entry_index: int

const ICONS := {
	Action.UP: preload("res://icons/up.png"),
	Action.DOWN: preload("res://icons/down.png"),
	Action.LEFT: preload("res://icons/left.png"),
	Action.RIGHT: preload("res://icons/right.png"),
	Action.INTERACT: preload("res://icons/interact.png"),
	Action.INTERACT_REPEATEDLY: preload("res://icons/interact.png"),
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
	Action.INTERACT_REPEATEDLY: "Interact repeatedly",
	Action.PATHFIND: "Pathfind",
	Action.SYNC: "Sync with other pawns",
	Action.TRIGGER_PAUSE: "Trigger pause",
}

func setup(data_: Schedule.ScheduleEntryData, view: ScheduleView, amount_: int, end_index: int) -> void:
	data = data_
	schedule = view.schedule
	schedule_view = view
	_set_amount(amount_)
	schedule_entry_index = end_index - amount
	_update_icon()

func _ready() -> void:
	_update_icon()
	mouse_entered.connect(_on_mouse_entered)

func _update_icon() -> void:
	var icon := get_node_or_null("Icon") as TextureRect
	if data and icon and ICONS.has(data.action):
		icon.texture = ICONS[data.action]

	infinity_icon.visible = not data or data.action == Action.INTERACT_REPEATEDLY

func _set_amount(new_amount: int) -> void:
	amount = new_amount
	if amount > 1:
		amount_label.visible = true
		amount_label.text = "%d" % amount
	else:
		amount_label.visible = false

func get_tooltip_name() -> String:
	return NAMES[data.action]

func _on_mouse_entered() -> void:
	schedule.map.play_area.set_destination(self)

func create_tooltip_generator() -> Tooltip.TooltipGenerator:
	var generator := Tooltip.ScheduleEntryGenerator.new(self)
	return generator

func _gui_input(event: InputEvent) -> void:
	if event.is_action_pressed("click_schedule"):
		schedule_view.on_schedule_clicked(event as InputEventMouseButton)

func find_destination() -> MapTile:
	return schedule.find_destination(data)

func get_view_path() -> Array[Vector2i]:
	return schedule.get_view_path(data, amount)
