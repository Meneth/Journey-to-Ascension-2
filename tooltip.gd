extends PanelContainer

class_name Tooltip

@export var text: RichTextLabel

const ScheduleLogEntryType = Schedule.ScheduleLogEntryType
const UiAction = ActionButton.UiAction

var tooltip_generator: TooltipGenerator = null
var schedule_log_entry: ScheduleLogEntry = null
var schedule_entry: ScheduleEntry = null
var inventory_entry: InventoryEntry = null
var action_button: ActionButton = null
var level_path: LevelPath = null
var permanent_boost: PermanentBoost = null

var main: Main = null
var ticking: Main.Ticking

const ACTION_HEADERS := {
	UiAction.UP: "Move up",
	UiAction.DOWN: "Move down",
	UiAction.LEFT: "Move left",
	UiAction.RIGHT: "Move right",
	UiAction.INTERACT: "Interact with current tile",
	UiAction.PATHFIND: "Pathfind to selected tile",
	UiAction.SYNC: "Wait until all other pawns are also doing a Sync action",
	UiAction.SAVE: "Save game",
	UiAction.SAVE_CLEAR: "Clear save",
	UiAction.LOAD: "Load game",
	UiAction.SPEED_1: "Speed 1",
	UiAction.SPEED_2: "Speed 2",
	UiAction.SPEED_3: "Speed 3",
	UiAction.PAUSE: "Pause schedule execution",
	UiAction.UNPAUSE: "Unpause schedule execution",
	UiAction.RESTART: "Restart loop",
	UiAction.WAIT_WHEN_DONE: "Wait when any Pawn is out of actions",
	UiAction.LOAD_BEST_PATH: "Load best path to tile",
	UiAction.ERASE: "Erase last",
	UiAction.ERASE_NEXT: "Erase next",
	UiAction.CLEAR_SCHEDULE: "Clear Schedule",
	UiAction.TRIGGER_PAUSE: "Pause Action",
}

const EXACATION_NAMES := {
	ScheduleLogEntryType.MOVE: "Move",
	ScheduleLogEntryType.CHOP: "Chop",
	ScheduleLogEntryType.DOOR: "Open",
	ScheduleLogEntryType.BRIDGE_BUILDING: "Bridge Building",
	ScheduleLogEntryType.GATHER_AMBIENT_ENERGY: "Gathering",
	ScheduleLogEntryType.GATHER_LUMBER: "Gathering",
}

@abstract
class TooltipGenerator:
	var tooltip: Tooltip

	func _add_paragraph(string: String) -> void:
		tooltip.text.push_paragraph(HORIZONTAL_ALIGNMENT_LEFT)
		tooltip.text.add_text(string)
		tooltip.text.pop()
		_add_blank_line()

	func _add_blank_line() -> void:
		tooltip.text.newline()

	func _add_header(string: String) -> void:
		if tooltip.text.get_content_height() > 0:
			_add_blank_line()

		tooltip.text.push_paragraph(HORIZONTAL_ALIGNMENT_LEFT)
		tooltip.text.push_font_size(20)
		tooltip.text.push_underline()
		tooltip.text.add_text(string)
		tooltip.text.pop_all()
	
	@abstract
	func generate_tooltip() -> void

class PawnTooltipGenerator extends TooltipGenerator:
	var pawn: Pawn

	static func create(pawn_: Pawn) -> PawnTooltipGenerator:
		var ret := PawnTooltipGenerator.new()
		ret.pawn = pawn_
		return ret

	func generate_tooltip() -> void:
		tooltip._add_pawn_tooltip(pawn)

static func _create_panel() -> Tooltip:
	return preload("res://tooltip.tscn").instantiate()

static func create_generator_tooltip(generator: TooltipGenerator) -> Tooltip:
	var panel := _create_panel()
	generator.tooltip = panel
	panel.tooltip_generator = generator
	return panel

static func create_schedule_log_entry_tooltip(entry: ScheduleLogEntry) -> Tooltip:
	var panel := _create_panel()
	panel.schedule_log_entry = entry
	return panel

static func create_schedule_entry_tooltip(entry: ScheduleEntry) -> Tooltip:
	var panel := _create_panel()
	panel.schedule_entry = entry
	return panel

static func create_inventory_entry_tooltip(entry: InventoryEntry) -> Tooltip:
	var panel := _create_panel()
	panel.inventory_entry = entry
	return panel

static func create_action_button_tooltip(button: ActionButton) -> Tooltip:
	var panel := _create_panel()
	panel.action_button = button
	return panel

static func create_level_path_tooltip(entry: LevelPath) -> Tooltip:
	var panel := _create_panel()
	panel.level_path = entry
	return panel

static func create_permanent_boost_tooltip(entry: PermanentBoost) -> Tooltip:
	var panel := _create_panel()
	panel.permanent_boost = entry
	return panel

func _ready() -> void:
	text.text = ""
	if not tooltip_generator and not schedule_log_entry and not schedule_entry and not inventory_entry and not action_button and not level_path and not permanent_boost:
		push_error("No source set for tooltip")
		return
	main = get_node("/root/Main")
	ticking = main.ticking
	_generate_tooltip()
	main.play_area.map.viewed_map_set.connect(_on_viewed_map_set)

func _add_paragraph(string: String) -> void:
	text.push_paragraph(HORIZONTAL_ALIGNMENT_LEFT)
	text.add_text(string)
	text.pop()
	_add_blank_line()

func _add_blank_line() -> void:
	text.newline()

func _add_header(string: String) -> void:
	if text.get_content_height() > 0:
		_add_blank_line()

	text.push_paragraph(HORIZONTAL_ALIGNMENT_LEFT)
	text.push_font_size(20)
	text.push_underline()
	text.add_text(string)
	text.pop_all()

func _add_pawn_tooltip(in_pawn: Pawn) -> void:
	_add_header("Pawn %d" % (in_pawn.index + 1))
	_add_paragraph("Health: %d/%d" % [in_pawn.health, main.inventory.calc_max_health()])
	_add_paragraph("Strength: %d" % main.inventory.calc_strength())

func _add_schedule_log_entry_tooltip() -> void:
	var data := schedule_log_entry.data
	_add_header(schedule_log_entry.get_tooltip_name())
	_add_paragraph("Energy used: %d" % data.energy_use)

func _add_schedule_entry_tooltip() -> void:
	_add_header(schedule_entry.get_tooltip_name())
	if schedule_entry.amount > 1:
		_add_paragraph("Happening %d times" % schedule_entry.amount)
	if schedule_entry.data.action == Schedule.Action.PATHFIND:
		var map_data := main.play_area.map.get_viewed_map_data()
		var target_tile := main.play_area.map.get_tile(schedule_entry.data.target_tile, map_data)
		_add_paragraph("Pathfinding to a %s tile" % target_tile.display_name)

func _add_inventory_entry_tooltip() -> void:
	_add_header(inventory_entry.get_tooltip_name())
	_add_paragraph(Inventory.ItemDescriptions[inventory_entry.item])
	_add_blank_line()
	_add_paragraph("Amount: %d" % inventory_entry.amount)

func _add_action_button_tooltip() -> void:
	if not ACTION_HEADERS.has(action_button.action):
		push_error("No tooltip for UiAction %d" % action_button.action)
		return

	_add_header(ACTION_HEADERS[action_button.action])

	match action_button.action:
		UiAction.PATHFIND:
			_add_paragraph("Will only ever pathfind into combat if that's the only possible path")
			if action_button.disabled:
				_add_paragraph("Disabled - No traversible tile selected")
		UiAction.WAIT_WHEN_DONE:
			_add_paragraph("When enabled, schedule execution pauses if any pawn has nothing to do, thus no Energy is used until you give the finished Pawn(s) more actions")
			_add_paragraph("Currently enabled" if action_button.selected else "Currently disabled")
		UiAction.LOAD_BEST_PATH:
			_add_paragraph("Loads the best path to the selected Mana tile, and restarts the loop")
			_add_paragraph("Hold CTRL to only change the schedule on this level. Note that this might mean you'll lack Items you need")
			if action_button.disabled:
				_add_paragraph("Disabled - No Mana tile selected, or said Mana tile has no recorded path")
		UiAction.ERASE:
			_add_paragraph("Erase Schedule entry prior to the selection indicator")
			_add_paragraph("Hold CTRL to erase *all* entries prior to the indicator")
			if action_button.disabled:
				_add_paragraph("Disabled - There's no action before the selection indicator")
		UiAction.ERASE_NEXT:
			_add_paragraph("Erase Schedule entry after the selection indicator")
			_add_paragraph("Hold CTRL to erase *all* entries after the indicator")
			if action_button.disabled:
				_add_paragraph("Disabled - There's no action after the selection indicator")
		UiAction.CLEAR_SCHEDULE:
			if main.play_area.pawn_manager.pawn_count > 1:
				_add_paragraph("Clear selected schedule(s)")
			if main.play_area.map.highest_map > 0:
				_add_paragraph("Only affects the viewed level")
			if action_button.disabled:
				_add_paragraph("Disabled - Selected Schedule is already empty")
		UiAction.TRIGGER_PAUSE:
			_add_paragraph("The game will pause when the Pawn reaches this point in the schedule")
		UiAction.SAVE:
			_add_paragraph("Game autosaves whenever you loop")
		UiAction.SAVE_CLEAR:
			_add_paragraph("A backup save will be made")
		UiAction.LOAD:
			if action_button.disabled:
				_add_paragraph("Disabled - No save has been made")
			elif not main.has_save(Main.SAVE_NAME):
				_add_paragraph("No normal save available, just the backup save")
			if main.has_save(Main.CLEAR_BACKUP_NAME):
				_add_paragraph("Hold CTRL to load the backup made when you last cleared your save")
		UiAction.INTERACT:
			_add_paragraph("Hold CTRL to keep interacting until you're out of the relevant resource")

func _add_level_path_tooltip() -> void:
	var path := level_path.schedules
	_add_header("Path to Level %d" % (path.schedules[0].map_datas.size() + 1))
	_add_paragraph("Click to load")

	if path.num_pawns_available < main.play_area.pawn_manager.pawn_count:
		_add_paragraph("Path was recorded with %d Pawns. Re-running it will likely lower its cost")

	if not path.items.is_empty():
		_add_blank_line()
		_add_paragraph("Items:")

	for item in path.items.keys():
		_add_paragraph("%s x%d" % [Inventory.ItemNames[item], path.items[item]])

func _add_permanent_boost_tooltip() -> void:
	_add_header(PermanentBoost.Names[permanent_boost.boost])
	match permanent_boost.boost:
		PermanentBoost.Boost.MANA_CRYSTAL:
			var gain: int = permanent_boost.amount * main.mana_crystal_energy_amount
			_add_paragraph("%d Max Energy gained" % gain)
		PermanentBoost.Boost.MAGICAL_AMULET:
			var gain: float = main.energy_granted_mult - 1.0
			_add_paragraph("+%d%% Energy gained from Meditation" % (gain * 100))

func _generate_tooltip() -> void:
	text.clear()
	if tooltip_generator:
		tooltip_generator.generate_tooltip()
	elif schedule_log_entry:
		_add_schedule_log_entry_tooltip()
	elif schedule_entry:
		_add_schedule_entry_tooltip()
	elif inventory_entry:
		_add_inventory_entry_tooltip()
	elif action_button:
		_add_action_button_tooltip()
	elif level_path:
		_add_level_path_tooltip()
	elif permanent_boost:
		_add_permanent_boost_tooltip()

func _process(_delta: float) -> void:
	_generate_tooltip()

static func cause_tooltip_refresh(viewport: Viewport) -> void:
	var ev := InputEventMouseMotion.new()
	ev.position = viewport.get_mouse_position()
	ev.global_position = ev.position
	Input.parse_input_event(ev)

func _on_viewed_map_set(_old_map: int) -> void:
	if visible:
		process_mode = Node.PROCESS_MODE_DISABLED
		cause_tooltip_refresh(get_viewport())
