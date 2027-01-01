class_name MapTile

extends Control

@export var display_name: String
@export var description: String = ""
@export var replacement_on_entering: PackedScene
@export var enter_cost: int = 0
@export var enter_item_cost: Inventory.Item = Inventory.Item.NONE
@export var granted_item: Inventory.Item = Inventory.Item.NONE
@export var granted_item_amount: int = 1
@export var opaque := true
@export var log_entry := Schedule.ScheduleLogEntryType.MOVE
@export var type := TileType.NORMAL

@export_group("Interaction")
@export var interaction_item: Inventory.Item
@export var interaction_item_cost: int = 1
@export var interaction_item_exponent: float = 1.0
@export var interaction_item_cost_mult_after_first: int = 1
@export var interaction_cost: int = 0
@export var interaction_cost_exponent: float = 1.0
@export var interaction_item_produced: Inventory.Item
@export var energy_granted: int = 0
@export var healing: int = 0
@export var interaction_log_entry = Schedule.ScheduleLogEntryType.INTERACT

@export_group("Combat")
@export var strength: int = 0
@export var defense: int = 0

enum TileType {
	NORMAL,
	MANA_CRYSTAL,
	AMULET,
	HEALING,
	COMBAT,
	PAWN_SPAWNER,
	PORTAL,
	END_OF_CONTENT,
}

var map_manager: MapManager = null
var tile_pos: Vector2i
var map_data: MapManager.MapData = null
var interaction_count: int = 0
var action_progress: int = 0

func _ready() -> void:
	match type:
		TileType.NORMAL:
			pass
		TileType.MANA_CRYSTAL:
			assert(is_interactible())
		TileType.AMULET:
			assert(is_interactible())
			assert(interaction_item != Inventory.Item.NONE)
		TileType.HEALING:
			assert(is_interactible())
			assert(healing > 0)
		TileType.COMBAT:
			assert(is_traverisble())
		TileType.PAWN_SPAWNER:
			assert(is_interactible())
			assert(interaction_item != Inventory.Item.NONE)
		TileType.PORTAL:
			assert(is_interactible())
	
	mouse_entered.connect(_on_mouse_entered)
	mouse_exited.connect(_on_mouse_exited)

func setup(tile_pos_: Vector2i, map_manager_: MapManager, map_data_: MapManager.MapData) -> void:
	tile_pos = tile_pos_
	map_manager = map_manager_
	map_data = map_data_
	visible = false
	interaction_count =  map_data.tile_interact_counts.get(tile_pos, 0)

	if type == TileType.MANA_CRYSTAL:
		$ColorRect/Repeat.visible = map_manager.can_repeat_tile_interaction_on_best_path(self)

func is_traverisble() -> bool:
	return enter_cost > 0

func is_combat() -> bool:
	return strength > 0

func has_item_enter_cost() -> bool:
	return enter_item_cost != Inventory.Item.NONE

func calc_enter_cost() -> int:
	return enter_cost
	
func calc_interaction_cost() -> int:
	return floor(interaction_cost * pow(interaction_cost_exponent, interaction_count))

func _interaction_item_count_scales_linearly() -> bool:
	return type == TileType.AMULET

func _calc_interaction_item_count(num_interactions: int) -> int:
	assert(num_interactions >= 0, "Negative interaction count")
	if interaction_item == Inventory.Item.NONE:
		return 0

	if _interaction_item_count_scales_linearly():
		return interaction_item_cost * (num_interactions + 1)

	var interactions := num_interactions
	if type == TileType.PAWN_SPAWNER:
		interactions = map_manager.pawn_manager.pawn_count - 1
	
	var ret: int = floor(pow(interaction_item_exponent, interactions)) * interaction_item_cost
	if interactions >= 1:
		ret *= interaction_item_cost_mult_after_first
	return ret

func calc_interaction_item_count() -> int:
	return _calc_interaction_item_count(interaction_count)

func calc_last_interaction_item_count() -> int:
	return _calc_interaction_item_count(interaction_count - 1)

func is_interactible() -> bool:
	return interaction_cost > 0

func create_tooltip_generator() -> Tooltip.TooltipGenerator:
	var generator := TileTooltipGenerator.create(self, map_manager.play_area.main)
	return generator

func _gui_input(event: InputEvent) -> void:
	if event is InputEventMouseButton:
		if event.button_index == MOUSE_BUTTON_LEFT and event.pressed:
			map_manager.click_tile(self)

func is_move_progress_shared() -> bool:
	return replacement_on_entering != null

func _on_mouse_entered() -> void:
	map_manager.inventory.highlight_items_gained([granted_item, interaction_item_produced])
	map_manager.inventory.highlight_items_used([enter_item_cost, interaction_item])

func _on_mouse_exited() -> void:
	map_manager.inventory.clear_highlights()

func calc_items_granted() -> int:
	return granted_item_amount
