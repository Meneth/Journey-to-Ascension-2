class_name MapTile

extends Control

@export var display_name: String
@export var traversible: bool
@export var replacement_on_entering: PackedScene
@export var enter_cost: float
@export var item: Inventory.Item

@export_group("Interaction")
@export var interaction_item: Inventory.Item
@export var interaction_cost: float = 0
@export var max_energy_granted: int = 0
@export var energy_granted: int = 0

var tile_pos: Vector2i
var interaction_count: int = 0

func is_traverisble() -> bool:
	return traversible

func calc_enter_cost() -> float:
	return enter_cost
	
func calc_interaction_cost() -> float:
	return interaction_cost

func can_interact() -> bool:
	return interaction_cost > 0

func get_tooltip_contents() -> String:
	var ret := ""
	var interaction_time = calc_interaction_cost()
	if enter_cost > 0:
		ret += "\nTime to enter: %.1fs" % enter_cost
	if interaction_time > 0:
		ret += "\nInteraction time: %.1fs" % interaction_time
		if interaction_item != Inventory.Item.NONE:
			ret += "\nUses item: %s" % Inventory.ItemNames[interaction_item]
	if max_energy_granted > 0:
		ret += "\nIncreases Max Energy by %d" % max_energy_granted
	if energy_granted > 0:
		ret += "\nIncreases Energy by %d" % energy_granted
	if item != Inventory.Item.NONE:
		ret += "\nGives item: %s" % Inventory.ItemNames[item]

	return ret.trim_prefix("\n")

func _get_tooltip(_at_position: Vector2) -> String:
	var contents := get_tooltip_contents()
	if !contents:
		return display_name
	
	return display_name + "\n" + contents
