class_name MapTile

extends Control

@export var display_name: String
@export var traversible: bool
@export var replacement_on_entering: PackedScene
@export var enter_cost: float
@export var item: Inventory.Item

@export_group("Interaction")
@export var interaction_item: Inventory.Item
@export var max_energy_granted: int = 0
@export var energy_granted: int = 0

var tile_pos: Vector2i
var interaction_count: int = 0

func is_traverisble() -> bool:
	return traversible

func calc_enter_cost() -> float:
	return enter_cost
	
func calc_interaction_cost() -> float:
	return 0.0

func can_interact() -> bool:
	return false

func get_tooltip_contents() -> String:
	var ret := ""
	var interaction_time = calc_interaction_cost()
	if interaction_time > 0:
		ret += "Interaction time: %.1fs" % interaction_time
	return ret

func _get_tooltip(at_position: Vector2) -> String:
	var contents := get_tooltip_contents()
	if !contents:
		return display_name
	
	return display_name + "\n" + contents
