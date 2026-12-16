class_name MapManager

extends Control

const ScheduleEntryData = Schedule.ScheduleEntryData

class MapData:
	var tile_interact_counts: Dictionary[Vector2i, int] = {}
	var uncovered_tiles: Dictionary[Vector2i, bool] = {}
	var best_paths: Dictionary[Vector2i, StoredSchedules] = {}

	func to_json_data() -> Dictionary:
		var serialized_paths : Dictionary = {}
		for tile_id in best_paths.keys():
			serialized_paths[tile_id] = best_paths[tile_id].to_json_data()

		var dict = {
			"tile_interact_counts": tile_interact_counts,
			"uncovered_tiles": uncovered_tiles,
			"best_paths": serialized_paths,
		}

		return dict

	static func _read_tile_dict(data: Dictionary, out: Dictionary) -> void:
		out.clear()
		for key in data:
			var tile_key: Vector2i = str_to_var("Vector2i" + key)
			out[tile_key] = data[key]

	func from_json_data(data: Dictionary) -> void:
		_read_tile_dict(data["tile_interact_counts"], tile_interact_counts)
		_read_tile_dict(data["uncovered_tiles"], uncovered_tiles)

		best_paths.clear()
		var best_paths_dict := {}
		_read_tile_dict(data["best_paths"], best_paths_dict)
		for tile_id in best_paths_dict.keys():
			var schedules = StoredSchedules.new()
			schedules.from_json_data(best_paths_dict[tile_id])
			best_paths[tile_id] = schedules

class StoredSchedules:
	var schedules: Array[Schedule] = []
	var total_cost: int = 0
	var num_pawns: int = 0
	var num_pawns_available: int = 1

	func to_json_data() -> Dictionary:
		var serialized_schedules: Array[Dictionary] = []
		for schedule in schedules:
			serialized_schedules.push_back(schedule.to_json_data())

		var dict = {
			"total_cost": total_cost,
			"num_pawns": num_pawns,
			"num_pawns_available": num_pawns_available,
			"schedules": serialized_schedules,
		}
		return dict

	func from_json_data(data: Dictionary) -> void:
		total_cost = data["total_cost"]
		num_pawns = data["num_pawns"]
		num_pawns_available = data["num_pawns_available"]
		schedules.clear()

		for schedule_json in data["schedules"]:
			var schedule = Schedule.new()
			schedule.from_json_data(schedule_json)
			schedules.push_back(schedule)

const MAPS: Array[PackedScene] = [
	preload("res://map/map_1.tscn"),
	preload("res://map/map_2.tscn"),
]

@export var selection_indicator: Control
@export var pawn_manager: PawnManager
@export var map_container: Control

signal entered_tile(tile: MapTile)
signal tile_interaction_completed(tile: MapTile)
signal tile_interaction_started(tile: MapTile)
signal replaced_tile(old_tile: MapTile, new_tile: MapTile)
signal went_to_next_map()
signal active_map_set()

var play_area: PlayArea = null
var inventory: Inventory = null

var spawn_location: MapTile = null
var map: Control = null
var maps: Array[Control] = []
var tiles: TileMapLayer = null
var tile_lookup: Dictionary[Vector2i, MapTile] = {}
var astar_grid: AStarGrid2D = null
var map_datas: Array[MapData] = []
var active_map: int = 0
var highest_map: int = 0
var advance_map_next_frame: bool = false

@onready var _viewport_rect: Rect2 = get_viewport_rect()

func _ready() -> void:
	tile_interaction_completed.connect(_on_tile_interaction_completed)
	tile_interaction_started.connect(_try_store_best_mana_path.bind(false))
	entered_tile.connect(_try_store_best_mana_path.bind(true))

func finish_game_startup() -> void:
	play_area = $".."
	for i in range(MAPS.size()):
		map_datas.push_back(MapData.new())

	_reload_maps()
	_set_active_map(active_map)
	
func setup_astar_grid() -> void:
	astar_grid = AStarGrid2D.new()
	astar_grid.region = tiles.get_used_rect()
	astar_grid.cell_size = tiles.tile_set.tile_size
	astar_grid.diagonal_mode = AStarGrid2D.DIAGONAL_MODE_NEVER
	astar_grid.default_estimate_heuristic = AStarGrid2D.HEURISTIC_MANHATTAN

	astar_grid.update()

	astar_grid.fill_solid_region(astar_grid.region)

func _get_active_map_data() -> MapData:
	return map_datas[active_map]

func get_tile(tile_pos: Vector2i) -> MapTile:
	return tile_lookup.get(tile_pos, null)

func _get_tile_from_map_layer(tile_pos: Vector2i) -> MapTile:
	var source_id = tiles.get_cell_source_id(tile_pos)
	if source_id < 0:
		return null
	
	var scene_source = tiles.tile_set.get_source(source_id)
	if scene_source is TileSetScenesCollectionSource:
		var alt_id = tiles.get_cell_alternative_tile(tile_pos)
		var scene = scene_source.get_scene_tile_scene(alt_id)
		var tile_local_pos = tiles.map_to_local(tile_pos)
		for child in tiles.get_children():
			if child.scene_file_path == scene.resource_path:
				if child.position == tile_local_pos:
					return child
	
	return null

func get_tile_from_local_pos(pos: Vector2) -> MapTile:
	return get_tile(tiles.local_to_map(pos))

func assign_tile_datas() -> void:
	for child in tiles.get_children():
		var tile = child as MapTile
		assign_tile_data(tile)
	
	for tile in _get_active_map_data().uncovered_tiles.keys():
		uncover_tile(get_tile(tile))

func assign_tile_data(tile: MapTile) -> void:
	tile.tile_pos = tiles.local_to_map(tile.position)
	tile.visible = false
	tile.map_manager = self
	tile.interaction_count = _get_active_map_data().tile_interact_counts.get(tile.tile_pos, 0)
	astar_grid.set_point_weight_scale(tile.tile_pos, tile.calc_enter_cost())
	tile_lookup[tile.tile_pos] = tile
	
func find_tile_data_for_scene(scene: PackedScene) -> Dictionary:
	var tile_set = tiles.tile_set
	
	for source_index in tile_set.get_source_count():
		var source_id: int = tile_set.get_source_id(source_index)
		var source: TileSetSource = tile_set.get_source(source_id)

		if source is TileSetScenesCollectionSource:
			for scene_index in source.get_scene_tiles_count():
				var scene_tile_id: int = source.get_scene_tile_id(scene_index)
				if source.get_scene_tile_scene(scene_tile_id) == scene:
					return {
						"source_id": source_id,
						"atlas_coords": Vector2i(0, 0),
						"alternative_tile": scene_tile_id
					}
	
	push_error("Couldn't find scene")
	return {}

func replace_tile(tile: MapTile, replacement: PackedScene) -> MapTile:
	var tile_info = find_tile_data_for_scene(replacement)
	if tile_info.is_empty():
		push_error("Couldn't find scene")
		return null
	
	tiles.set_cell(
		tile.tile_pos,
		tile_info["source_id"],
		tile_info["atlas_coords"],
		tile_info["alternative_tile"]
	)
	tiles.update_internals()
	var return_tile = _get_tile_from_map_layer(tile.tile_pos)
	assign_tile_data(return_tile)
	return_tile.visible = tile.visible
	replaced_tile.emit(tile, return_tile)
	return return_tile

func _reload_maps() -> void:
	for map_ in map_container.get_children():
		map_.queue_free()
	
	maps.clear()

	for map_ in MAPS:
		var fresh_map = map_.instantiate()
		map_container.add_child(fresh_map)
		maps.push_back(fresh_map)

func _set_active_map(index: int) -> void:
	active_map = index
	map = maps[index]
	for map_ in maps:
		map_.visible = false
	map.visible = true

	tile_lookup.clear()
	tiles = map.get_node("TileMapLayer")
	var spawn = map.get_node("SpawnLocation")
	spawn.visible = false
	tiles.update_internals() # Ensure the map is fully instantiated
	setup_astar_grid()
	assign_tile_datas()
	spawn_location = get_tile(tiles.local_to_map(spawn.position))
	uncover_tiles_around(spawn_location, false) # After assign_tile_data as we don't have tile_pos yet
	active_map_set.emit()

func restart_loop() -> void:
	_reload_maps()
	_set_active_map(0) # MAGNE TODO - Skip?

func try_move_to(pawn: Pawn, tile: MapTile) -> void:
	if !tile or !tile.is_traverisble():
		return
	
	pawn.set_tile(tile)

	if tile.replacement_on_entering:
		replace_tile(tile, tile.replacement_on_entering)
		pawn.set_tile(get_tile(tile.tile_pos))
	
	uncover_tiles_around(tile, false)
	entered_tile.emit(tile)

func interact_with(_pawn: Pawn, tile: MapTile) -> void:
	add_tile_interactions(tile, 1)

	if not tile.keep_progress_on_interaction_repeat:
		tile.action_progress = 0
	
	tile_interaction_completed.emit(tile)

func add_tile_interactions(tile: MapTile, amount: int) -> void:
	var tile_interact_counts := _get_active_map_data().tile_interact_counts
	tile_interact_counts[tile.tile_pos] = tile_interact_counts.get(tile.tile_pos, 0) + amount
	
	tile.interaction_count += amount

func start_interaction_with(tile: MapTile) -> void:
	tile_interaction_started.emit(tile)

func uncover_tiles_around(tile: MapTile, is_repeat: bool) -> void:
	for x in range(-1, 2):
		for y in range(-1, 2):
			if is_repeat and abs(x) + abs(y) >= 2:
				continue # Get a +sign pattern

			var adjacent_tile := get_tile(tile.tile_pos + Vector2i(x, y))
			if !adjacent_tile:
				continue
			uncover_tile(adjacent_tile)
			if !is_repeat and tile != self and not adjacent_tile.opaque:
				uncover_tiles_around(adjacent_tile, true)
	
	apply_fit_transform(get_uncovered_bounds())

func uncover_tile(tile: MapTile) -> void:
	if not tile:
		return
	_get_active_map_data().uncovered_tiles[tile.tile_pos] = true
	tile.visible = true
	if tile.is_traverisble():
		astar_grid.set_point_solid(tile.tile_pos, false)

func get_uncovered_bounds() -> Rect2i:
	var min_c := Vector2i.ZERO
	var max_c := Vector2i.ZERO
	var found := false

	for tile in _get_active_map_data().uncovered_tiles:
		if not found:
			min_c = tile
			max_c = tile
			found = true
		else:
			min_c = min_c.min(tile)
			max_c = max_c.max(tile)

	if not found:
		push_error("No uncovered tiles")
		return Rect2i()
	return Rect2i(min_c, max_c - min_c + Vector2i.ONE)

func apply_fit_transform(uncovered: Rect2i) -> void:
	var uncovered_rect := Rect2(
		Vector2(uncovered.position * tiles.tile_set.tile_size),
		Vector2(uncovered.size * tiles.tile_set.tile_size) 
	)

	uncovered_rect = uncovered_rect.grow(2.0) # Leave room for our tile selection border
	var scale_x := _viewport_rect.size.x / uncovered_rect.size.x
	var scale_y := _viewport_rect.size.y / uncovered_rect.size.y
	var scale_combined := minf(scale_x, scale_y)

	var target_center := _viewport_rect.get_center()
	play_area.scale = Vector2(scale_combined, scale_combined)
	play_area.position = target_center - uncovered_rect.get_center() * scale_combined

func get_path_between(tile_a: MapTile, tile_b: MapTile) -> Array[Vector2i]:
	return astar_grid.get_id_path(tile_a.tile_pos, tile_b.tile_pos)

func is_tile_in_fow(tile: MapTile) -> bool:
	return !_get_active_map_data().uncovered_tiles.get(tile.tile_pos, false)

func get_tile_size() -> Vector2i:
	return tiles.tile_set.tile_size

func get_half_tile_size() -> Vector2:
	return tiles.tile_set.tile_size / 2.0

func click_tile(tile: MapTile) -> void:
	play_area.select_tile(tile)

func _on_tile_interaction_completed(tile: MapTile) -> void:
	if tile.go_to_next_map:
		advance_map_next_frame = true

func go_to_next_map():
	assert(active_map < MAPS.size())
	_set_active_map(active_map + 1)
	highest_map = max(highest_map, active_map)
	advance_map_next_frame = false
	went_to_next_map.emit()

func get_best_schedules_to_tile(tile: MapTile) -> StoredSchedules:
	return _get_active_map_data().best_paths.get(tile.tile_pos, null)

func _try_store_best_mana_path(tile: MapTile, add_tick_to_cost: bool):
	if tile.max_energy_granted <= 0 and not tile.go_to_next_map:
		return

	var pawns_in_tile := pawn_manager.get_pawns_in_tile(tile).size()
	var cost := play_area.main.max_energy - play_area.main.remaining_energy
	if add_tick_to_cost:
		cost += play_area.main.ticking.energy_per_tick
	cost *= pawn_manager.pawn_count
	cost -= tile.action_progress
	var existing_schedules := get_best_schedules_to_tile(tile)
	if existing_schedules:
		if pawns_in_tile < existing_schedules.num_pawns:
			return
		elif pawns_in_tile == existing_schedules.num_pawns and cost > existing_schedules.total_cost:
			return
	
	var new_schedules = StoredSchedules.new()
	new_schedules.total_cost = cost
	new_schedules.num_pawns = pawns_in_tile
	new_schedules.num_pawns_available = pawn_manager.pawn_count
	for pawn in pawn_manager.pawns:
		var new_schedule = Schedule.new()
		new_schedule.copy_actions_from_schedule(pawn.schedule)
		new_schedules.schedules.push_back(new_schedule)
	_get_active_map_data().best_paths[tile.tile_pos] = new_schedules

func to_json_data() -> Dictionary:
	var serialized_maps: Array[Dictionary] = []
	for data in map_datas:
		serialized_maps.push_back(data.to_json_data())

	var dict := {
		"map_datas": serialized_maps,
		"active_map": active_map,
		"highest_map": highest_map,
		"advance_map_next_frame": advance_map_next_frame,
	}

	return dict

static func _read_tile_dict(data: Dictionary, out: Dictionary) -> void:
	out.clear()
	for key in data:
		var tile_key: Vector2i = str_to_var("Vector2i" + key)
		out[tile_key] = data[key]

func from_json_data(data: Dictionary) -> void:
	map_datas.clear()
	active_map = data["active_map"]
	advance_map_next_frame = data.get("advance_map_next_frame", false)
	highest_map = data.get("highest_map", false)
	for dict in data["map_datas"]:
		var map_data := MapData.new()
		map_data.from_json_data(dict)
		map_datas.push_back(map_data)
	
	for i in range(map_datas.size(), MapManager.MAPS.size()):
		map_datas.push_back(MapData.new())
