extends PanelContainer

class_name Tooltip

@export var text: RichTextLabel

const ScheduleLogEntryType = Schedule.ScheduleLogEntryType
const UiAction = ActionButton.UiAction

var tile: MapTile = null
var pawn: Pawn = null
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

static func _create_panel() -> Tooltip:
	return preload("res://tooltip.tscn").instantiate()

static func create_tile_tooltip(tile_: MapTile) -> Tooltip:
	var panel := _create_panel()
	panel.tile = tile_
	return panel

static func create_pawn_tooltip(pawn_: Pawn) -> Tooltip:
	var panel := _create_panel()
	panel.pawn = pawn_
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
	if not tile and not pawn and not schedule_log_entry and not schedule_entry and not inventory_entry and not action_button and not level_path and not permanent_boost:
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

func _to_cost_and_time(cost: int) -> Array:
	return [cost, ticking.calc_time(cost)]

func _add_cost_line(label: String, cost: int) -> void:
	_add_paragraph("%s: %d (%.1fs)" % [label, cost, ticking.calc_time(cost)])

func _add_tile_combat_tooltip() -> void:
	var total_health := tile.enter_cost
	var remaining_health := total_health - tile.action_progress

	_add_paragraph("Health: %d/%d" % [remaining_health, total_health])
	_add_paragraph("Strength: %d" % tile.strength)
	_add_paragraph("Defense: %d" % tile.defense)

func _add_tile_cost_tooltip() -> void:
	if tile.enter_cost > 0:
		var exacation_name: String = EXACATION_NAMES[tile.log_entry]
		var label := "%s Energy cost" % exacation_name
		_add_cost_line(label, tile.enter_cost)

	var interaction_cost := tile.calc_interaction_cost()
	if interaction_cost > 0:
		_add_cost_line("Interaction energy cost", interaction_cost)
		if tile.interaction_item != Inventory.Item.NONE:
			_add_paragraph("Uses item: %d %s" % [tile.calc_interaction_item_count(), Inventory.ItemNames[tile.interaction_item]])

		if tile.interaction_cost_exponent > 1:
			var percent = (tile.interaction_cost_exponent - 1.0) * 100
			_add_paragraph("Cost increases by %d%% each interaction" % percent)
		if tile.type == MapTile.TileType.MANA_CRYSTAL:
			_add_paragraph("Will repeat until you run out of Energy, keeping the progress each from the previous interaction as the cost increases. So you won't need to run another loop to max it out")

	if tile.action_progress > 0:
		var remaining_cost: int = interaction_cost if interaction_cost > 0 else tile.enter_cost
		remaining_cost -= tile.action_progress


		var label := "Remaining interaction cost"
		if tile.replacement_on_entering:
			var exacation_name: String = EXACATION_NAMES[tile.log_entry]
			label = "Remaining %s cost" % exacation_name
		_add_cost_line(label, remaining_cost)

func _add_interaction_rewards_tooltip() -> void:
	var lines: Array[String] = []
	match tile.type:
		MapTile.TileType.MANA_CRYSTAL:
			lines.append("Permanently increases Max Energy by %d" % main.mana_crystal_energy_amount)
			if tile.interaction_count > 0:
				lines.append("Max Energy granted so far: %d" % (tile.interaction_count * main.mana_crystal_energy_amount))
		MapTile.TileType.AMULET:
			var boost := main.magic_amulet_strength * 100
			lines.append("Permanently boosts Energy gained from Meditation by %d%% per Ambient Energy used" % boost)
			lines.append("Uses the highest amount you've managed to sacrifice in one loop. One interaction will use all your Ambient Energy")
		MapTile.TileType.PAWN_SPAWNER:
			lines.append("Creates another Pawn")
		MapTile.TileType.PORTAL:
			lines.append("Takes you to the next map")

	if tile.energy_granted > 0:
		lines.append("Increases Energy by %d" % ceil(tile.energy_granted * main.energy_granted_mult))
	if tile.healing > 0:
		lines.append("Heals %d every tick" % tile.healing)

	if lines.is_empty():
		return

	_add_blank_line()
	_add_paragraph("Interaction rewards:")
	for line in lines:
		_add_paragraph(line)

func _calc_path_cost(tile_a: MapTile, tile_b: MapTile) -> int:
	if tile_a.map_data != tile_b.map_data:
		return 0

	var map := main.play_area.map
	var path := map.get_path_between(tile_a, tile_b)
	if path.size() < 2:
		return 0
	
	var path_cost := 0
	for tile_id in path.slice(1):
		var tile_ := map.get_tile(tile_id, tile_b.map_data)
		path_cost += tile_.calc_enter_cost()
		if tile_.is_combat():
			return 0
	
	return path_cost

func _add_pathfinding_tooltip() -> void:
	var found_pawn_path = false

	for pawn_ in main.play_area.pawn_manager.pawns:
		if not pawn_.schedule.is_selected():
			continue
		var path_cost := _calc_path_cost(pawn_.tile, tile)
		
		if path_cost <= 0:
			continue
		
		if not found_pawn_path:
			found_pawn_path = true
			_add_blank_line()
		
		_add_paragraph("Energy needed for Pawn %d to get here: %d" % [pawn_.index + 1, path_cost])

	var selected_tile := main.play_area.selected_tile
	if selected_tile:
		var path_cost := _calc_path_cost(selected_tile, tile)
		if path_cost > 0:
			if not found_pawn_path:
				found_pawn_path = true
				_add_blank_line()
			
			_add_paragraph("Energy needed to get here from selected Tile: %d" % path_cost)

func _add_best_path_tooltip() -> void:
	var path := main.play_area.map.get_best_schedules_to_tile(tile)
	if not path:
		return
	
	var cost_per_pawn: int = ceil(float(path.total_cost) / path.num_pawns_available)
	var remaining_energy = main.max_energy - cost_per_pawn
	_add_blank_line()
	if main.play_area.pawn_manager.pawn_count == 1:
		_add_paragraph("Stored path gets to this tile with %d energy remaining" % remaining_energy)
	else:
		_add_paragraph("Stored path gets %d Pawns to this tile with %d energy remaining" % [path.num_pawns, remaining_energy])
	_add_paragraph("You can load that path by selecting the path then using the 'Load best path to tile' button")

func _add_tile_tooltip() -> void:
	_add_header(tile.display_name)
	if !tile.description.is_empty():
		_add_paragraph(tile.description)
		_add_blank_line()

	if tile.is_combat():
		_add_tile_combat_tooltip()
	else:
		_add_tile_cost_tooltip()

	if tile.granted_item != Inventory.Item.NONE:
		_add_paragraph("Gives item: %s" % Inventory.ItemNames[tile.granted_item])
	if tile.enter_item_cost != Inventory.Item.NONE:
		_add_paragraph("Entering uses item: %s" % Inventory.ItemNames[tile.enter_item_cost])
	
	if tile.interaction_item_produced != Inventory.Item.NONE:
		_add_paragraph("Interaction produces: %s" % Inventory.ItemNames[tile.interaction_item_produced])

	_add_interaction_rewards_tooltip()
	_add_pathfinding_tooltip()
	_add_best_path_tooltip()

	for pawn_ in main.play_area.pawn_manager.get_pawns_in_tile(tile):
		_add_pawn_tooltip(pawn_)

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
	if tile:
		_add_tile_tooltip()
	elif pawn:
		_add_pawn_tooltip(pawn)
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
