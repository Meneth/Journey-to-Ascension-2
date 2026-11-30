@tool
class_name ScheduleEntry
extends Control

enum Action {
	UP,
	DOWN,
	LEFT,
	RIGHT,
	INTERACT,
	PATHFIND,
	SYNC,
	NONE
}

@export var amount_label: Label
@export var action: Action = Action.UP: set = _set_action
var target_tile: Vector2i = Vector2i.MIN
var schedule: Schedule = null
var amount: int = 1

const ICONS := {
	Action.UP: preload("res://icons/up.png"),
	Action.DOWN: preload("res://icons/down.png"),
	Action.LEFT: preload("res://icons/left.png"),
	Action.RIGHT: preload("res://icons/right.png"),
	Action.INTERACT: preload("res://icons/interact.png"),
	Action.PATHFIND: preload("res://icons/pathfind.png"),
	Action.SYNC: preload("res://icons/sync.png"),
}

func _set_action(value: Action) -> void:
	action = value
	_update_icon()

func _ready() -> void:
	_update_icon()
	mouse_entered.connect(_on_mouse_entered)

func _update_icon() -> void:
	var icon := get_node_or_null("Icon") as TextureRect
	if icon and ICONS.has(action):
		icon.texture = ICONS[action]

func set_amount(new_amount: int) -> void:
	amount = new_amount
	if amount > 1:
		amount_label.visible = true
		amount_label.text = "x%d" % amount
	else:
		amount_label.visible = false

static func is_move_action(action: Action) -> bool:
	match action:
		Action.LEFT, Action.RIGHT, Action.UP, Action.DOWN, Action.PATHFIND:
			return true
		_:
			return false

static func is_same_kind_of_action(action: Action, other_action: Action) -> bool:
	if action == other_action:
		return true
	
	return is_move_action(action) and is_move_action(other_action)

func _on_mouse_entered() -> void:
	schedule.map.play_area.set_destination(self)
