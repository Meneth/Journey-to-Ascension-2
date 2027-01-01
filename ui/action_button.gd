@tool
extends GenericButton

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
	WAIT_WHEN_DONE,
	LOAD_BEST_PATH,
	ERASE,
	ERASE_NEXT,
	CLEAR_SCHEDULE,
	TRIGGER_PAUSE,
	SAVE_CLEAR,
	ESC_MENU,
	CLOSE_ESC_MENU,
	PAUSE_AT_END_OF_LOOP,
	CREDITS,
	CLOSE_CREDITS,
	NONE
}

@export var action: UiAction = UiAction.UP: set = _set_action
@export var main: Main

const EVENTS : Dictionary[UiAction, String] = {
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
	UiAction.ERASE: "erase",
	UiAction.ERASE_NEXT: "erase_next",
	UiAction.WAIT_WHEN_DONE: "wait_when_done",
	UiAction.ESC_MENU: "esc_menu",
	UiAction.CLOSE_ESC_MENU: "esc_menu",
	UiAction.CLOSE_CREDITS: "esc_menu",
}

const ALLOW_REPEAT := {
	UiAction.ERASE: true,
	UiAction.ERASE_NEXT: true,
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
	UiAction.SAVE_CLEAR: preload("res://icons/save_clear.png"),
	UiAction.LOAD: preload("res://icons/load.png"),
	UiAction.PAUSE: preload("res://icons/pause.png"),
	UiAction.UNPAUSE: preload("res://icons/unpause.png"),
	UiAction.RESTART: preload("res://icons/restart.png"),
	UiAction.WAIT_WHEN_DONE: preload("res://icons/wait_when_done.png"),
	UiAction.PAUSE_AT_END_OF_LOOP: preload("res://icons/wait_when_done.png"),
	UiAction.LOAD_BEST_PATH: preload("res://icons/load_path.png"),
	UiAction.ERASE: preload("res://icons/erase.png"),
	UiAction.ERASE_NEXT: preload("res://icons/erase_next.png"),
	UiAction.TRIGGER_PAUSE: preload("res://icons/pause.png"),
	UiAction.CLEAR_SCHEDULE: preload("res://icons/clear_schedule.png"),
	UiAction.ESC_MENU: preload("res://icons/esc_menu.png"),
	UiAction.CLOSE_ESC_MENU: preload("res://icons/close.png"),
	UiAction.CREDITS: preload("res://icons/credits.png"),
	UiAction.CLOSE_CREDITS: preload("res://icons/close.png"),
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
	
	if background and main:
		if _is_speed_setting(action):
			var is_selected: bool = (action - UiAction.SPEED_1 + 1) == main.get_speed_setting()
			set_selected(is_selected)
		elif action == UiAction.WAIT_WHEN_DONE:
			set_selected(main.ticking.wait_when_any_done)
		elif action == UiAction.PAUSE_AT_END_OF_LOOP:
			set_selected(main.ticking.pause_at_end_of_loop)
	
	if ICONS.has(action):
		icon = ICONS[action]
	
	if LABELS.has(action):
		text = LABELS[action]

func _shortcut_input(event: InputEvent) -> void:
	if not is_visible_in_tree() or disabled:
		return

	if not EVENTS.has(action):
		return
	
	if event.is_action_pressed(EVENTS[action], ALLOW_REPEAT.get(action, false)):
		accept_event()
		_pressed()

func set_selected(value: bool) -> void:
	background.set_border_width_all(2 if value else 0)
	selected = value

func _ready() -> void:
	background = get_theme_stylebox("normal").duplicate()
	add_theme_stylebox_override("normal", background)

	if not main and not Engine.is_editor_hint():
		main = get_node("/root/Main")

	_update_action()
	if _is_speed_setting(action):
		main.changed_speed.connect(_on_changed_speed)
	
	if Engine.is_editor_hint():
		return
	
	if action == UiAction.PATHFIND:
		main.play_area.tile_selected.connect(_on_tile_selected)
		disabled = true
	
	main.save_loaded.connect(_update_action)

func _pressed() -> void:
	main.trigger_action(action)
	_update_action()

func create_tooltip_generator() -> Tooltip.TooltipGenerator:
	var generator := ActionButtonGenerator.new(self)
	return generator

static func _is_speed_setting(action_: UiAction) -> bool:
	match action_:
			UiAction.SPEED_1, UiAction.SPEED_2, UiAction.SPEED_3:
				return true
	return false

func _on_changed_speed() -> void:
	_update_action()

func _on_tile_selected(tile: MapTile) -> void:
	if not tile:
		disabled = true
		return

	if action == UiAction.PATHFIND:
		disabled = tile == null or not tile.is_traverisble()

func _update_schedule_deletion_action() -> void:
	var schedules := main.get_selected_schedules()
	if not schedules.any(func(schedule: ScheduleView):
		return not schedule.entries.is_empty()):
			disabled = true
			return
	
	if action == UiAction.CLEAR_SCHEDULE:
		disabled = false
		return
	
	var can_erase := func (schedule: ScheduleView):
		if action == UiAction.ERASE:
			return schedule.selected_index > 0
		return schedule.selected_index < schedule.entries.size()
	
	disabled = not schedules.any(can_erase)

func _process(_delta: float) -> void:
	if Engine.is_editor_hint():
		return

	match action:
		UiAction.CLEAR_SCHEDULE, UiAction.ERASE, UiAction.ERASE_NEXT:
			visible = main.tutorial.has_seen_lesson(Tutorial.Lesson.TIME_LOOP)
			_update_schedule_deletion_action()
		UiAction.LOAD:
			disabled = not main.has_save(main.SAVE_NAME) and not main.has_save(main.CLEAR_BACKUP_NAME)
		UiAction.LOAD_BEST_PATH:
			visible = main.tutorial.has_seen_lesson(Tutorial.Lesson.SECOND_RIP_IN_TIME)
			var tile := main.play_area.selected_tile
			var map := main.play_area.map
			disabled = tile == null or map.get_best_schedules_to_tile(tile) == null
		UiAction.RESTART:
			visible = main.tutorial.has_seen_lesson(Tutorial.Lesson.OUT_OF_ENERGY)
			disabled = not main.ticking.has_ticked_this_loop
		UiAction.INTERACT:
			visible = main.tutorial.has_seen_lesson(Tutorial.Lesson.MEDITATION_SPOT_WITH_MANA)
		UiAction.PATHFIND:
			visible = main.tutorial.has_seen_lesson(Tutorial.Lesson.MANA)
		UiAction.TRIGGER_PAUSE:
			visible = main.tutorial.has_seen_lesson(Tutorial.Lesson.PAUSE_ACTION)
