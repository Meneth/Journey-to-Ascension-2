extends PanelContainer

class_name Tooltip

var tile: MapTile = null
var pawn: Pawn = null
var main: Main = null
var ticking: Main.Ticking = null

func _ready() -> void:
	if not tile and not pawn:
		push_error("No source set for tooltip")
		return
	
	main = get_node("/root/Main")
	ticking = main.ticking
	$Label.text = _generate_tooltip()

func _get_interaction_rewards_tooltip() -> String:
	var ret := ""
	if tile.max_energy_granted > 0:
		ret += "\nPermanently increases Max Energy by %d" % tile.max_energy_granted
	if tile.energy_granted > 0:
		ret += "\nIncreases Energy by %d" % tile.energy_granted
	if tile.spawn_pawn:
		ret += "\nCreates another Pawn"

	if not ret.is_empty():
		ret = "\n\nInteraction rewards:" + ret
	
	return ret

func _to_cost_and_time(cost: int) -> Array:
	return [cost, ticking.calc_time(cost)]

func _get_tile_combat_tooltip() -> String:
	var ret := ""

	var damage := tile.action_progress
	var total_health := tile.enter_cost
	var remaining_health := total_health - damage

	ret += "\nHealth: %d/%d" % [remaining_health, total_health]
	ret += "\nStrength: %d" % tile.strength

	return ret

func _get_tile_cost_tooltip() -> String:
	var ret := ""
	if tile.enter_cost > 0:
		if tile.replacement_on_entering == null:
			ret += "\nMove energy cost: %d (%.1fs)" % _to_cost_and_time(tile.enter_cost)
		else:
			ret += "\nExcavate energy cost: %d (%.1fs)" % _to_cost_and_time(tile.enter_cost)
	
	var interaction_cost = tile.calc_interaction_cost()
	if interaction_cost > 0:
		ret += "\nInteraction energy cost: %d (%.1fs)" % _to_cost_and_time(interaction_cost)
		if tile.interaction_consumable != Inventory.Consumable.NONE:
			ret += "\nUses consumable: %d %s" % [tile.calc_interaction_consumable_count(), Inventory.ConsumableNames[tile.interaction_consumable]]
	
	if tile.action_progress > 0:
		var remaining_cost: int = interaction_cost if interaction_cost > 0 else tile.enter_cost
		remaining_cost -= tile.action_progress

		if tile.replacement_on_entering == null:
			ret += "\nRemaining interaction cost: %d (%.1fs)" % _to_cost_and_time(remaining_cost)
		else:
			ret += "\nRemaining excavation cost: %d (%.1fs)" % _to_cost_and_time(remaining_cost)
	
	return ret

func _generate_tile_tooltip() -> String:
	var ret := tile.display_name
	
	if tile.is_combat():
		ret += _get_tile_combat_tooltip()
	else:
		ret += _get_tile_cost_tooltip()

	if tile.granted_consumable != Inventory.Consumable.NONE:
		ret += "\nGives consumable: %s" % Inventory.ConsumableNames[tile.granted_consumable]
	if tile.interaction_equipment_produced != Inventory.Equipment.NONE:
		ret += "\nInteraction produces: %s" % Inventory.EquipmentNames[tile.interaction_equipment_produced]

	ret += _get_interaction_rewards_tooltip()

	for pawn_ in main.play_area.pawn_manager.get_pawns_in_tile(tile):
		ret += "\n\n" + _generate_pawn_tooltip(pawn_)

	return ret.trim_prefix("\n")

func _generate_pawn_tooltip(in_pawn: Pawn) -> String:
	var ret := "Pawn %d" % (in_pawn.index + 1)

	ret += "\nHealth: %d/%d" % [in_pawn.health, main.inventory.calc_max_health()]

	return ret


func _generate_tooltip() -> String:
	if tile:
		return _generate_tile_tooltip()
	elif pawn:
		return _generate_pawn_tooltip(pawn)
	assert(false, "Unknown tooltip source")
	return ""

func _process(_delta: float) -> void:
	$Label.text = _generate_tooltip()
