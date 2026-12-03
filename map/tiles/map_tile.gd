class_name MapTile

extends Control

@export var display_name: String
@export var replacement_on_entering: PackedScene
@export var enter_cost: int = 0
@export var enter_consumable: Inventory.Consumable = Inventory.Consumable.NONE
@export var granted_consumable: Inventory.Consumable = Inventory.Consumable.NONE
@export var opaque = true

@export_group("Interaction")
@export var interaction_consumable: Inventory.Consumable
@export var interaction_consumable_exponent: float = 1.0
@export var interaction_cost: int = 0
@export var interaction_cost_exponent: float = 1.0
@export var interaction_equipment_produced: Inventory.Equipment
@export var max_energy_granted: int = 0
@export var energy_granted: int = 0
@export var repeat_interaction: bool = false
@export var keep_progress_on_interaction_repeat: bool = false
@export var spawn_pawn: bool = false

@export_group("Combat")
@export var strength: int = 0

var map_manager: MapManager = null
var tile_pos: Vector2i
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

func _calc_interaction_consumable_count(num_interactions: int) -> int:
	assert(num_interactions >= 0, "Negative interaction count")
	if interaction_consumable == Inventory.Consumable.NONE:
		return 0
	return floor(pow(interaction_consumable_exponent, num_interactions))

func calc_interaction_consumable_count() -> int:
	return _calc_interaction_consumable_count(interaction_count)

func calc_last_interaction_consumable_count() -> int:
	return _calc_interaction_consumable_count(interaction_count - 1)

func is_interactible() -> bool:
	return interaction_cost > 0

func _make_custom_tooltip(_for_text: String) -> Object:
	return Tooltip.create_tile_tooltip(self)

func _gui_input(event: InputEvent) -> void:
	if event is InputEventMouseButton:
		if event.button_index == MOUSE_BUTTON_LEFT and event.pressed:
			map_manager.play_area.select_tile(self)

func is_move_progress_shared() -> bool:
	return replacement_on_entering != null
