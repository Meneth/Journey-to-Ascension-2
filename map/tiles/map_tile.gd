class_name MapTile

extends Control

@export var display_name: String
@export var description: String = ""
@export var replacement_on_entering: PackedScene
@export var enter_cost: int = 0
@export var enter_item_cost: Inventory.Item = Inventory.Item.NONE
@export var granted_item: Inventory.Item = Inventory.Item.NONE
@export var opaque = true
@export var log_entry = Schedule.ScheduleLogEntryType.MOVE

@export_group("Interaction")
@export var interaction_item: Inventory.Item
@export var interaction_item_exponent: float = 1.0
@export var interaction_item_cost_mult_after_first: int = 1
@export var interaction_cost: int = 0
@export var interaction_cost_exponent: float = 1.0
@export var interaction_item_produced: Inventory.Item
@export var max_energy_granted: int = 0
@export var energy_granted: int = 0
@export var energy_granted_boost: float = 0
@export var repeat_interaction: bool = false
@export var keep_progress_on_interaction_repeat: bool = false
@export var spawn_pawn: bool = false
@export var go_to_next_map: bool = false
@export var healing: int = 0
@export var interaction_log_entry = Schedule.ScheduleLogEntryType.INTERACT

@export_group("Combat")
@export var strength: int = 0
@export var defense: int = 0

var map_manager: MapManager = null
var tile_pos: Vector2i
var map_data: MapManager.MapData = null
var interaction_count: int = 0
var action_progress: int = 0

func is_traverisble() -> bool:
	return enter_cost > 0

func is_combat() -> bool:
	return strength > 0

func calc_enter_cost() -> int:
	return enter_cost
	
func calc_interaction_cost() -> int:
	return floor(interaction_cost * pow(interaction_cost_exponent, interaction_count))

func _interaction_item_count_scales_linearly() -> bool:
	return energy_granted_boost > 0

func interaction_rerun_if_affordable() -> bool:
	return energy_granted_boost > 0

func _calc_interaction_item_count(num_interactions: int) -> int:
	assert(num_interactions >= 0, "Negative interaction count")
	if interaction_item == Inventory.Item.NONE:
		return 0

	if _interaction_item_count_scales_linearly():
		return num_interactions + 1

	var interactions := num_interactions
	if spawn_pawn:
		interactions = map_manager.pawn_manager.pawn_count - 1
	
	var ret: int = floor(pow(interaction_item_exponent, interactions))
	if interactions >= 1:
		ret *= interaction_item_cost_mult_after_first
	return ret

func calc_interaction_item_count() -> int:
	return _calc_interaction_item_count(interaction_count)

func calc_last_interaction_item_count() -> int:
	return _calc_interaction_item_count(interaction_count - 1)

func is_interactible() -> bool:
	return interaction_cost > 0

func _make_custom_tooltip(_for_text: String) -> Object:
	return Tooltip.create_tile_tooltip(self)

func _gui_input(event: InputEvent) -> void:
	if event is InputEventMouseButton:
		if event.button_index == MOUSE_BUTTON_LEFT and event.pressed:
			map_manager.click_tile(self)

func is_move_progress_shared() -> bool:
	return replacement_on_entering != null
