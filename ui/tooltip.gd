extends PanelContainer

class_name Tooltip

@export var text: RichTextLabel
@export var TOOLTIP_SCENE: PackedScene

const ScheduleLogEntryType = Schedule.ScheduleLogEntryType


var tooltip_generator: TooltipGenerator = null

var main: Main = null
var tooltip_source: Control = null

const EXACATION_NAMES := {
	ScheduleLogEntryType.MOVE: "Move",
	ScheduleLogEntryType.CHOP: "Chop",
	ScheduleLogEntryType.DOOR: "Break Down",
	ScheduleLogEntryType.BRIDGE_BUILDING: "Bridge Building",
	ScheduleLogEntryType.GATHER_MANA: "Gathering",
	ScheduleLogEntryType.GATHER_LUMBER: "Gathering",
}

@abstract
class TooltipGenerator:
	var tooltip: Tooltip
	var main: Main

	func _add_paragraph(string: String) -> void:
		tooltip.text.push_paragraph(HORIZONTAL_ALIGNMENT_LEFT)
		tooltip.text.add_text(string)
		tooltip.text.pop()
		_add_blank_line()

	func _add_segmented_paragraph(parts: Array) -> void:
		tooltip.text.push_paragraph(HORIZONTAL_ALIGNMENT_LEFT)
		
		for part in parts:
			if part is String:
				tooltip.text.add_text(part)
			elif part is Texture2D:
				_add_image(part)
			else:
				assert(false)
		
		tooltip.text.pop()
		_add_blank_line()

	func _item_to_parts(item: Inventory.Item) -> Array:
		var ret := []
		ret.append(InventoryEntry.ICONS[item])
		ret.append(Inventory.ItemNames[item])
		return ret

	func _add_blank_line() -> void:
		tooltip.text.newline()

	func _add_header(string: String) -> void:
		if tooltip.text.get_content_height() > 0:
			_add_blank_line()

		tooltip.text.push_paragraph(HORIZONTAL_ALIGNMENT_LEFT)
		tooltip.text.push_font_size(24)
		tooltip.text.add_text(string)
		tooltip.text.pop_all()
	
	func _add_image(image: Texture2D) -> void:
		tooltip.text.add_image(image, 24)
	
	@abstract
	func generate_tooltip() -> void

	func get_tooltip_anchor() -> Rect2:
		return tooltip.tooltip_source.get_global_rect()

class PawnGenerator extends TooltipGenerator:
	var pawn: Pawn

	func _init(pawn_: Pawn):
		pawn = pawn_

	func generate_tooltip() -> void:
		_add_header(pawn.get_tooltip_name())
		_add_paragraph("Health: %d/%d" % [pawn.health, main.inventory.calc_max_health()])
		_add_paragraph("Strength: %d" % main.inventory.calc_strength())

class ScheduleLogEntryGenerator extends TooltipGenerator:
	var entry: ScheduleLogEntry

	func _init(entry_: ScheduleLogEntry):
		entry = entry_
	
	func generate_tooltip() -> void:
		var data := entry.data
		_add_header(entry.get_tooltip_name())
		_add_paragraph("Energy used: %d" % data.energy_use)

class ScheduleEntryGenerator extends TooltipGenerator:
	var entry: ScheduleEntry

	func _init(entry_: ScheduleEntry):
		entry = entry_
	
	func generate_tooltip() -> void:
		_add_header(entry.get_tooltip_name())
		if entry.amount > 1:
			_add_paragraph("Happening %d times" % entry.amount)
		if entry.data.action == Schedule.Action.PATHFIND:
			var map_data := main.play_area.map.get_viewed_map_data()
			var target_tile := main.play_area.map.get_tile(entry.data.target_tile, map_data)
			_add_paragraph("Pathfinding to a %s tile" % target_tile.display_name)

class InventoryEntryGenerator extends TooltipGenerator:
	var entry: InventoryEntry

	func _init(entry_: InventoryEntry):
		entry = entry_
	
	func generate_tooltip() -> void:
		_add_header(entry.get_tooltip_name())
		_add_paragraph(Inventory.ItemDescriptions[entry.item])
		_add_blank_line()
		_add_paragraph("Amount: %d" % entry.amount)

class LevelPathGenerator extends TooltipGenerator:
	var level_path: LevelPath

	func _init(level_path_: LevelPath):
		level_path = level_path_
	
	func generate_tooltip() -> void:
		var path := level_path.schedules
		_add_header("Path to Level %d" % (path.schedules[0].map_datas.size() + 1))
		_add_paragraph("Click to load")

		if path.num_pawns_available < main.play_area.pawn_manager.pawn_count:
			_add_paragraph("Path was recorded with %d Pawns. Re-running it will likely lower its cost" % path.num_pawns_available )

		if not path.items.is_empty():
			_add_blank_line()
			_add_paragraph("Items:")

		for item in path.items.keys():
			_add_paragraph("%s x%d" % [Inventory.ItemNames[item], path.items[item]])

class PermanentBoostGenerator extends TooltipGenerator:
	var permanent_boost: PermanentBoost

	func _init(entry: PermanentBoost):
		permanent_boost = entry
	
	func generate_tooltip() -> void:
		_add_header(PermanentBoost.Names[permanent_boost.boost])
		match permanent_boost.boost:
			PermanentBoost.Boost.MANA_CRYSTAL:
				var gain: int = permanent_boost.amount * main.mana_crystal_energy_amount
				_add_paragraph("%d Starting Energy gained" % gain)
			PermanentBoost.Boost.MAGICAL_AMULET:
				var gain: float = main.energy_granted_mult - 1.0
				_add_paragraph("+%d%% Energy gained from Meditation" % round(gain * 100))

class EnergyGenerator extends TooltipGenerator:
	func generate_tooltip() -> void:
		_add_header("Energy - %d" % main.remaining_energy)
		_add_paragraph("Starting Energy - %d" % main.max_energy)
		_add_paragraph("It is possible to have more than your Starting Energy")
		_add_blank_line()
		match main.get_tick_status():
			Main.TickStatus.TICKING:
				_add_paragraph("Schedule execution is happening")
			Main.TickStatus.OUT_OF_ENERGY:
				_add_paragraph("Out of Energy - Restart loop and make a better Schedule")
			Main.TickStatus.PAUSED:
				_add_paragraph("Schedule execution is paused by you")
			Main.TickStatus.SCHEDULE_DONE:
				_add_paragraph("Schedule execution is paused due to a finished Schedule")
	

static func _create_panel() -> Tooltip:
	return preload("res://ui/tooltip.tscn").instantiate()

static func create_generator_tooltip(generator: TooltipGenerator) -> Tooltip:
	var panel := _create_panel()
	generator.tooltip = panel
	panel.tooltip_generator = generator
	return panel

func _ready() -> void:
	text.text = ""
	if not Engine.is_editor_hint():
		main = get_node("/root/Main")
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
	
func _generate_tooltip() -> void:
	text.clear()
	tooltip_generator.generate_tooltip()
	size = get_minimum_size()

func _find_tooltip_source() -> Node:
	var hovered_node: Node = get_viewport().gui_get_hovered_control()
	if hovered_node == main.play_area_container:
		return main.play_area.map.get_tile_from_mouse_pos()

	while hovered_node:
		if hovered_node.has_method("create_tooltip_generator"):
			return hovered_node
		hovered_node = hovered_node.get_parent()
	
	return null

func _update_position() -> void:
	var rect := tooltip_generator.get_tooltip_anchor()
	var margin := 5.0
	global_position = rect.position
	var viewport_rect := get_viewport_rect()

	var too_close_to_right_edge := rect.end.x + margin + size.x > viewport_rect.size.x
	var too_close_to_left_edge := rect.position.x - margin - size.x < 0
	var too_close_to_bottom := rect.position.y + margin + size.y > viewport_rect.size.y
	var too_close_to_top := rect.end.y - margin - size.y < 0
	var place_vertically := too_close_to_right_edge and too_close_to_left_edge
	var place_above := place_vertically and too_close_to_bottom
	var place_below := place_vertically and not too_close_to_bottom
	var place_left := not place_vertically and too_close_to_right_edge
	var place_right := not place_vertically and not too_close_to_right_edge
	var place_fully_right := not place_vertically and too_close_to_bottom and too_close_to_top
	var shift_up := not place_vertically and too_close_to_bottom and not place_fully_right

	if place_above:
		global_position.y -= size.y + margin
	elif place_below:
		global_position.y += rect.size.y + margin
	elif place_left:
		global_position.x -= size.x + margin
	elif place_fully_right:
		global_position.y = 0
		global_position.x += rect.size.x + margin
	else:
		assert(place_right)
		global_position.x += rect.size.x + margin
	
	if shift_up:
		global_position.y -= size.y - rect.size.y

func _process(_delta: float) -> void:
	var new_tooltip_source := _find_tooltip_source()
	if not new_tooltip_source:
		visible = false
		tooltip_source = new_tooltip_source
		tooltip_generator = null
		return

	if tooltip_source != new_tooltip_source:
		tooltip_generator = new_tooltip_source.create_tooltip_generator()
		tooltip_source = new_tooltip_source
		tooltip_generator.main = main
		tooltip_generator.tooltip = self
		visible = true
		
	_generate_tooltip()
	_update_position()

static func cause_tooltip_refresh(viewport: Viewport) -> void:
	var ev := InputEventMouseMotion.new()
	ev.position = viewport.get_mouse_position()
	ev.global_position = ev.position
	Input.parse_input_event(ev)

func _on_viewed_map_set(_old_map: int) -> void:
	if visible:
		cause_tooltip_refresh(get_viewport())
