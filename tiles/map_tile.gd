class_name MapTile

extends Control

@export var display_name: String
@export var replacement_on_entering: PackedScene
@export var enter_cost: int = 0
@export var granted_item: Inventory.Item = Inventory.Item.NONE

@export_group("Interaction")
@export var interaction_item: Inventory.Item
@export var interaction_item_exponent: float = 1.0
@export var interaction_cost: int = 0
@export var interaction_cost_exponent: float = 1.0
@export var max_energy_granted: int = 0
@export var energy_granted: int = 0
@export var repeat_interaction: bool = false
@export var keep_progress_on_interaction_repeat: bool = false
@export var spawn_pawn: bool = false

var map_manager: MapManager = null
var tile_pos: Vector2i
var interaction_count: int = 0
var action_progress: int = 0

func is_traverisble() -> bool:
	return enter_cost > 0

func calc_enter_cost() -> int:
	return enter_cost
	
func calc_interaction_cost() -> int:
	return floor(interaction_cost * pow(interaction_cost_exponent, interaction_count))

func calc_interaction_item_count() -> int:
	return floor(pow(interaction_item_exponent, interaction_count))

func can_interact() -> bool:
	return interaction_cost > 0

func _get_interaction_rewards_tooltip_contents() -> String:
	var ret := ""
	if max_energy_granted > 0:
		ret += "\nPermanently increases Max Energy by %d" % max_energy_granted
	if energy_granted > 0:
		ret += "\nIncreases Energy by %d" % energy_granted
	if spawn_pawn:
		ret += "\nCreates another Pawn"

	if not ret.is_empty():
		ret = "\n\nInteraction rewards:" + ret
	
	return ret

func _get_cost_tooltip_contents() -> String:
	var ret := ""
	var ticking = map_manager.play_area.ticking
	if enter_cost > 0:
		if replacement_on_entering == null:
			ret += "\nMove energy cost: %d (%.1fs)" % [enter_cost, ticking.calc_time(enter_cost)]
		else:
			ret += "\nExcavate energy cost: %d (%.1fs)" % [enter_cost, ticking.calc_time(enter_cost)]
	
	var interaction_cost_ = calc_interaction_cost()
	if interaction_cost_ > 0:
		ret += "\nInteraction energy cost: %d (%.1fs)" % [interaction_cost_, ticking.calc_time(interaction_cost_)]
		if interaction_item != Inventory.Item.NONE:
			ret += "\nUses item: %d %s" % [calc_interaction_item_count(), Inventory.ItemNames[interaction_item]]
	
	if action_progress > 0:
		var remaining_cost: int = interaction_cost_ if interaction_cost_ > 0 else enter_cost
		remaining_cost -= action_progress

		if replacement_on_entering == null:
			ret += "\nRemaining interaction cost: %d (%.1fs)" % [remaining_cost, ticking.calc_time(remaining_cost)]
		else:
			ret += "\nRemaining excavation cost: %d (%.1fs)" % [remaining_cost, ticking.calc_time(remaining_cost)]
	
	return ret

func get_tooltip_contents() -> String:
	var ret := ""
	
	ret += _get_cost_tooltip_contents()

	if granted_item != Inventory.Item.NONE:
		ret += "\nGives item: %s" % Inventory.ItemNames[granted_item]
	
	ret += _get_interaction_rewards_tooltip_contents()

	return ret.trim_prefix("\n")

func _get_tooltip(_at_position: Vector2) -> String:
	var contents := get_tooltip_contents()
	if !contents:
		return display_name
	
	return display_name + "\n" + contents

func _gui_input(event: InputEvent) -> void:
	if event is InputEventMouseButton:
		if event.button_index == MOUSE_BUTTON_LEFT and event.pressed:
			map_manager.play_area.select_tile(self)

func is_move_progress_shared() -> bool:
	return replacement_on_entering != null
