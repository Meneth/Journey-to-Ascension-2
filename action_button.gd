@tool
extends Button

class_name ActionButton

enum UiAction {
	UP,
	DOWN,
	LEFT,
	RIGHT,
	INTERACT,
	PATHFIND,
	SYNC,
	SAVE,
	LOAD,
	SPEED_1,
	SPEED_2,
	SPEED_3,
	PAUSE,
	UNPAUSE,
	RESTART,
	NONE
}

@export var action: UiAction = UiAction.UP: set = _set_action
@export var main: Main

var background: StyleBoxFlat = null

const EVENTS := {
	UiAction.UP: "up",
	UiAction.DOWN: "down",
	UiAction.LEFT: "left",
	UiAction.RIGHT: "right",
	UiAction.INTERACT: "interact",
	UiAction.PATHFIND: "pathfind",
	UiAction.SYNC: "sync",
	UiAction.SAVE: "save",
	UiAction.LOAD: "load",
	UiAction.SPEED_1: "speed_1",
	UiAction.SPEED_2: "speed_2",
	UiAction.SPEED_3: "speed_3",
	UiAction.PAUSE: "pause",
	UiAction.UNPAUSE: "pause", # It's a toggle
	UiAction.RESTART: "restart",
}

const ICONS := {
	UiAction.UP: preload("res://icons/up.png"),
	UiAction.DOWN: preload("res://icons/down.png"),
	UiAction.LEFT: preload("res://icons/left.png"),
	UiAction.RIGHT: preload("res://icons/right.png"),
	UiAction.INTERACT: preload("res://icons/interact.png"),
	UiAction.PATHFIND: preload("res://icons/pathfind.png"),
	UiAction.SYNC: preload("res://icons/sync.png"),
	UiAction.SAVE: preload("res://icons/save.png"),
	UiAction.LOAD: preload("res://icons/load.png"),
	UiAction.PAUSE: preload("res://icons/pause.png"),
	UiAction.UNPAUSE: preload("res://icons/unpause.png"),
	UiAction.RESTART: preload("res://icons/restart.png"),
}

const LABELS := {
	UiAction.SPEED_1: "1",
	UiAction.SPEED_2: "2",
	UiAction.SPEED_3: "3",
}

func _set_action(value: UiAction) -> void:
	action = value
	_update_action()

func _update_action() -> void:
	icon = null
	text = ""

	if action == UiAction.PAUSE || action == UiAction.UNPAUSE:
		var new_action = UiAction.UNPAUSE if main and main.is_paused() else UiAction.PAUSE
		if action != new_action:
			action = new_action
	
	if background and _is_speed_setting(action):
		var is_selected := (action - UiAction.SPEED_1 + 1) == main.get_speed_setting()
		background.set_border_width_all(2 if is_selected else 0)
	
	if ICONS.has(action):
		icon = ICONS[action]
	
	if LABELS.has(action):
		text = LABELS[action]

	var keys = InputMap.action_get_events(EVENTS[action])
	var new_shortcut := Shortcut.new()
	for key in keys:
		new_shortcut.events.append(key)
	shortcut = new_shortcut
	

func _ready() -> void:
	background = get_theme_stylebox("normal").duplicate()
	add_theme_stylebox_override("normal", background)

	_update_action()
	if _is_speed_setting(action):
		main.changed_speed.connect(_on_changed_speed)
	
	if action == UiAction.PATHFIND:
		main.play_area.tile_selected.connect(_on_tile_selected)
		disabled = true

func _pressed() -> void:
	main.trigger_action(action)
	_update_action()

func _get_tooltip(_at_position: Vector2) -> String:
	match action:
		UiAction.UP: 
			return "Move up"
		UiAction.DOWN: 
			return "Move down"
		UiAction.LEFT: 
			return "Move left"
		UiAction.RIGHT: 
			return "Move right"
		UiAction.INTERACT: 
			return "Interact with current tile"
		UiAction.PATHFIND: 
			var ret := "Pathfind to selected tile"
			if disabled:
				ret += "\nDisabled - No traversible tile selected"
			return ret
		UiAction.SYNC: 
			return "Wait until all other pawns are also doing a Sync action"
		UiAction.SAVE:
			return "Save game"
		UiAction.LOAD:
			return "Load game"
		UiAction.SPEED_1:
			return "Speed 1"
		UiAction.SPEED_2:
			return "Speed 2"
		UiAction.SPEED_3:
			return "Speed 3"
		UiAction.PAUSE:
			return "Pause schedule execution"
		UiAction.UNPAUSE:
			return "Unpause schedule execution"
		UiAction.RESTART:
			return "Restart loop"
	
	return ""

static func _is_speed_setting(action_: UiAction) -> bool:
	match action_:
			UiAction.SPEED_1, UiAction.SPEED_2, UiAction.SPEED_3:
				return true
	return false

func _on_changed_speed() -> void:
	_update_action()

func _on_tile_selected(tile: MapTile) -> void:
	disabled = tile == null or not tile.is_traverisble()
