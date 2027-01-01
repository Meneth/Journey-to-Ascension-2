class_name TileTooltipGenerator

extends Tooltip.TooltipGenerator

const REPEAT_ICON := preload("res://icons/repeat.png")

var tile: MapTile
var ticking: Main.Ticking

static func create(tile_: MapTile, main_: Main) -> TileTooltipGenerator:
	var ret := TileTooltipGenerator.new()
	ret.tile = tile_
	ret.main = main_
	ret.ticking = main_.ticking
	return ret

func get_tooltip_anchor() -> Rect2:
	return tile.map_manager.play_area.get_tooltip_anchor(tile)

func generate_tooltip() -> void:
	_add_header(tile.display_name)
	# _add_paragraph("%s" % tile.tile_pos)
	if !tile.description.is_empty():
		_add_paragraph(tile.description)
		_add_blank_line()

	if tile.is_combat():
		_add_tile_combat_tooltip()
	else:
		_add_tile_cost_tooltip()

	if tile.granted_item != Inventory.Item.NONE:
		var arr = ["Entering gives item: "]
		arr.append_array(_item_to_parts(tile.granted_item))
		arr.append(" x%d" % tile.calc_items_granted())
		_add_segmented_paragraph(arr)
	if tile.enter_item_cost != Inventory.Item.NONE:
		var arr = ["Entering uses item: "]
		arr.append_array(_item_to_parts(tile.enter_item_cost))
		_add_segmented_paragraph(arr)
	
	if tile.interaction_item_produced != Inventory.Item.NONE:
		var arr = ["Interaction produces: "]
		arr.append_array(_item_to_parts(tile.interaction_item_produced))
		_add_segmented_paragraph(arr)

	_add_interaction_rewards_tooltip()
	_add_pathfinding_tooltip()
	_add_best_path_tooltip()

	if main.play_area.selected_tile == tile:
		_add_blank_line()
		_add_paragraph("This is your currently selected Tile")

	for pawn in main.play_area.pawn_manager.get_pawns_in_tile(tile):
		var generator := pawn.create_tooltip_generator()
		generator.tooltip = tooltip
		generator.main = main
		generator.generate_tooltip()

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
			var arr = ["Uses item: "]
			arr.append_array(_item_to_parts(tile.interaction_item))
			arr.append(" x%d" % tile.calc_interaction_item_count())
			_add_segmented_paragraph(arr)

		if tile.interaction_cost_exponent > 1:
			var percent = (tile.interaction_cost_exponent - 1.0) * 100
			_add_paragraph("Cost increases by %d%% each interaction" % percent)
		if tile.type == MapTile.TileType.MANA_CRYSTAL and main.tutorial.has_seen_lesson(Tutorial.Lesson.RIP_IN_TIME_REPEAT):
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
			lines.append("Permanently increases Starting Energy by %d" % main.mana_crystal_energy_amount)
			if tile.interaction_count > 0:
				lines.append("Starting Energy granted so far: %d" % (tile.interaction_count * main.mana_crystal_energy_amount))
		MapTile.TileType.AMULET:
			var boost := main.magic_amulet_strength * 100
			if main.energy_granted_mult > 1:
				lines.append("Permanently boosts Energy gained from Meditation by %d%% per Mana used" % boost)
				lines.append("Uses the highest amount you've managed to sacrifice in one loop. One interaction will use all your Mana")
			else:
				lines.append("Only one way to find out what this does")
		MapTile.TileType.PAWN_SPAWNER:
			if main.play_area.pawn_manager.pawn_count > 1:
				lines.append("Creates another Pawn")
			else:
				lines.append("Only one way to find out what this does")
		MapTile.TileType.PORTAL:
			lines.append("Takes you to the next map")

	if tile.energy_granted > 0:
		lines.append("Increases Energy by %d" % round(tile.energy_granted * main.energy_granted_mult))
	if tile.healing > 0:
		lines.append("Heals %d every tick" % tile.healing)

	if lines.is_empty():
		return

	_add_blank_line()
	_add_paragraph("Interaction rewards:")
	for line in lines:
		_add_paragraph(line)

func _add_pathfinding_tooltip() -> void:
	var found_pawn_path = false
	var map := main.play_area.map

	for pawn_ in main.play_area.pawn_manager.pawns:
		var path_cost := map.find_path_cost(pawn_.tile, tile)
		
		if path_cost <= 0:
			continue
		
		if not found_pawn_path:
			found_pawn_path = true
			_add_blank_line()
		
		_add_paragraph("Energy needed for %s to get here: %d" % [pawn_.get_tooltip_name(), path_cost])

	var selected_tile := main.play_area.selected_tile
	if selected_tile:
		var path_cost := map.find_path_cost(selected_tile, tile)
		if path_cost > 0:
			if not found_pawn_path:
				found_pawn_path = true
				_add_blank_line()
			
			_add_paragraph("Energy needed to get here from selected Tile: %d" % path_cost)

func _add_best_path_tooltip() -> void:
	var path := main.play_area.map.get_best_schedules_to_tile(tile)
	if not path:
		return
	
	var cost_per_pawn: int = path.calc_energy_used()
	var remaining_energy := main.max_energy - cost_per_pawn
	_add_blank_line()
	if main.play_area.pawn_manager.pawn_count == 1:
		_add_paragraph("Stored path gets to this tile with %d energy remaining" % remaining_energy)
	else:
		_add_paragraph("Stored path gets %d Pawns to this tile with %d energy remaining" % [path.num_pawns, remaining_energy])
	
	var total_remaining_energy := remaining_energy * path.num_pawns
	if total_remaining_energy >= tile.calc_interaction_cost():
		var arr := [REPEAT_ICON]
		arr.append("Rerunning this path should let you Interact with the Rip in Time at least once more")
		_add_segmented_paragraph(arr)
	
	_add_paragraph("You can load that path by selecting the path then using the 'Load best path to tile' button")
