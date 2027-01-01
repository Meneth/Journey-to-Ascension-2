class_name MapManager

extends Control

const ScheduleEntryData = Schedule.ScheduleEntryData

class MapData:
	var tile_interact_counts: Dictionary[Vector2i, int] = {}
	var uncovered_tiles: Dictionary[Vector2i, bool] = {}
	var best_tile_paths: Dictionary[Vector2i, StoredSchedules] = {}
	var best_portal_paths: Array[StoredSchedules] = []

	# This is all calculated on demand
	var spawn_location: MapTile = null
	var tiles: TileMapLayer = null
	var tile_lookup: Dictionary[Vector2i, MapTile] = {}
	var astar_grid: AStarGrid2D = null
	var index: int = 0

	func to_json_data() -> Dictionary:
		var serialized_tile_paths : Dictionary = {}
		for tile_id in best_tile_paths.keys():
			serialized_tile_paths[tile_id] = best_tile_paths[tile_id].to_json_data()
		var serialized_portal_paths: Array = []
		for path in best_portal_paths:
			serialized_portal_paths.push_back(path.to_json_data())

		var dict = {
			"tile_interact_counts": tile_interact_counts,
			"uncovered_tiles": uncovered_tiles,
			"best_paths": serialized_tile_paths,
			"best_portal_paths": serialized_portal_paths,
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

		best_tile_paths.clear()
		best_portal_paths.clear()
		var best_paths_dict := {}
		_read_tile_dict(data.get("best_paths", {}), best_paths_dict)
		for tile_id in best_paths_dict.keys():
			var schedules = StoredSchedules.new()
			schedules.from_json_data(best_paths_dict[tile_id])
			best_tile_paths[tile_id] = schedules
		for path in data.get("best_portal_paths", []):
			var schedules = StoredSchedules.new()
			schedules.from_json_data(path)
			best_portal_paths.push_back(schedules)

class StoredSchedules:
	var schedules: Array[Schedule] = []
	var total_cost: int = 0
	var num_pawns: int = 0
	var num_pawns_available: int = 1
	var items: Dictionary[Inventory.Item, int] = {}

	func get_level_count() -> int:
		return schedules[0].map_datas.size()
	
	func calc_energy_used() -> int:
		return ceil(float(total_cost) / num_pawns_available)

	func to_json_data() -> Dictionary:
		var serialized_schedules: Array[Dictionary] = []
		for schedule in schedules:
			serialized_schedules.push_back(schedule.to_json_data())

		var dict = {
			"total_cost": total_cost,
			"num_pawns": num_pawns,
			"num_pawns_available": num_pawns_available,
			"schedules": serialized_schedules,
			"items": items,
		}
		return dict

	func from_json_data(data: Dictionary) -> void:
		total_cost = data["total_cost"]
		num_pawns = data["num_pawns"]
		num_pawns_available = data["num_pawns_available"]
		schedules.clear()

		for schedule_json in data["schedules"]:
			var schedule = Schedule.new()
			schedule.from_json_data(schedule_json, false)
			schedules.push_back(schedule)
		
		var raw_items: Dictionary = data.get("items", {})
		for key in raw_items:
			items[int(key)] = raw_items[key]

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
signal viewed_map_set(old_map: int)
signal portal_paths_updated()
signal tile_uncovered(tile: MapTile)

var play_area: PlayArea = null
var inventory: Inventory = null

var maps: Array[Control] = []
var map_datas: Array[MapData] = []
var active_map: int = 0
var viewed_map: int = 0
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
		map_datas[i].index = i

	_reload_maps()
	set_viewed_map(0)

func _process(_delta: float) -> void:
	if get_viewport_rect() != _viewport_rect:
		_viewport_rect = get_viewport_rect()
		apply_fit_transform(get_uncovered_bounds(get_viewed_map_data()))

func setup_astar_grid(map_data: MapData) -> void:
	var astar_grid := AStarGrid2D.new()
	astar_grid.region = map_data.tiles.get_used_rect()
	astar_grid.cell_size = map_data.tiles.tile_set.tile_size
	astar_grid.diagonal_mode = AStarGrid2D.DIAGONAL_MODE_NEVER
	astar_grid.default_estimate_heuristic = AStarGrid2D.HEURISTIC_MANHATTAN

	astar_grid.update()

	astar_grid.fill_solid_region(astar_grid.region)
	map_data.astar_grid = astar_grid

func get_active_map_data() -> MapData:
	return map_datas[active_map]

func get_viewed_map_data() -> MapData:
	return map_datas[viewed_map]

func get_tile(tile_pos: Vector2i, map_data: MapData) -> MapTile:
	return map_data.tile_lookup.get(tile_pos, null)

func _get_tile_from_map_layer(tile_pos: Vector2i, map_data: MapData) -> MapTile:
	var tiles := map_data.tiles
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

func get_tile_from_mouse_pos() -> MapTile:
	var map_data := get_viewed_map_data()
	var tile := get_tile_from_local_pos(map_data.tiles.get_local_mouse_position(), get_viewed_map_data())
	if not tile or not tile.visible:
		return null
	return tile

func get_tile_from_local_pos(pos: Vector2, map_data: MapData) -> MapTile:
	return get_tile(map_data.tiles.local_to_map(pos), map_data)

func assign_tile_datas(map_data: MapData) -> void:
	for child in map_data.tiles.get_children():
		var tile = child as MapTile
		assign_tile_data(tile, map_data)
	
	for tile in map_data.uncovered_tiles.keys():
		uncover_tile(get_tile(tile, map_data))

func assign_tile_data(tile: MapTile, map_data: MapData) -> void:
	tile.setup(map_data.tiles.local_to_map(tile.position), self, map_data)
	var cost := tile.calc_enter_cost()
	if tile.is_combat() or tile.has_item_enter_cost():
		# We can't make the point solid as it'll break destination prediction
		# So we just make it a last resort instead
		cost += 1000000
	map_data.astar_grid.set_point_weight_scale(tile.tile_pos, cost)
	map_data.tile_lookup[tile.tile_pos] = tile

func get_pathfinding_cost(tile_id: Vector2i, map_data: MapData) -> int:
	var astar := map_data.astar_grid
	if astar.is_point_solid(tile_id):
		return INT32_MAX
	
	return int(astar.get_point_weight_scale(tile_id))

func _find_tile_data_for_scene(scene: PackedScene, map_data: MapData) -> Dictionary:
	var tile_set = map_data.tiles.tile_set
	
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
	var map_data := tile.map_data
	var tile_info = _find_tile_data_for_scene(replacement, map_data)
	if tile_info.is_empty():
		push_error("Couldn't find scene")
		return null
	
	map_data.tiles.set_cell(
		tile.tile_pos,
		tile_info["source_id"],
		tile_info["atlas_coords"],
		tile_info["alternative_tile"]
	)
	map_data.tiles.update_internals()
	var return_tile = _get_tile_from_map_layer(tile.tile_pos, map_data)
	assign_tile_data(return_tile, map_data)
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
		var map_data := map_datas[maps.size()]
		maps.push_back(fresh_map)

		map_data.tile_lookup.clear()
		map_data.tiles = fresh_map.get_node("TileMapLayer")
		var spawn = fresh_map.get_node("SpawnLocation")
		spawn.visible = false
		map_data.tiles.update_internals() # Ensure the map is fully instantiated
		setup_astar_grid(map_data)
		assign_tile_datas(map_data)
		map_data.spawn_location = get_tile_from_local_pos(spawn.position, map_data)
		var revealed_tiles := fresh_map.get_node("RevealedTiles") as TileMapLayer
		for tile_id in revealed_tiles.get_used_cells():
			var tile := get_tile(tile_id, map_data)
			uncover_tile(tile) # After assign_tile_data as we don't have tile_pos until then
		revealed_tiles.queue_free()
	
	set_viewed_map(viewed_map)

func set_active_map(index: int) -> void:
	var old_active_map := active_map
	active_map = index
	if old_active_map == viewed_map:
		set_viewed_map(index)

	active_map_set.emit()

func set_viewed_map(index: int) -> void:
	var old_map := viewed_map
	viewed_map = index

	for map_ in maps:
		map_.visible = false
	maps[index].visible = true

	apply_fit_transform(get_uncovered_bounds(get_viewed_map_data()))

	viewed_map_set.emit(old_map)

func restart_loop() -> void:
	_reload_maps()
	set_active_map(0)

func try_move_to(pawn: Pawn, tile: MapTile) -> void:
	if !tile or !tile.is_traverisble():
		return
	
	pawn.set_tile(tile)

	if tile.replacement_on_entering:
		var replacement := replace_tile(tile, tile.replacement_on_entering)
		pawn.set_tile(replacement)
	
	uncover_tiles_around(tile, false)
	entered_tile.emit(tile)

func interact_with(_pawn: Pawn, tile: MapTile) -> void:
	add_tile_interactions(tile, 1)

	if tile.type != MapTile.TileType.MANA_CRYSTAL:
		tile.action_progress = 0
	
	tile_interaction_completed.emit(tile)

func add_tile_interactions(tile: MapTile, amount: int) -> void:
	var tile_interact_counts := tile.map_data.tile_interact_counts
	tile_interact_counts[tile.tile_pos] = tile_interact_counts.get(tile.tile_pos, 0) + amount
	
	tile.interaction_count += amount

func start_interaction_with(tile: MapTile) -> void:
	tile_interaction_started.emit(tile)

func uncover_tiles_around(tile: MapTile, is_repeat: bool) -> void:
	for x in range(-1, 2):
		for y in range(-1, 2):
			if is_repeat and abs(x) + abs(y) >= 2:
				continue # Get a +sign pattern

			var adjacent_tile := get_tile(tile.tile_pos + Vector2i(x, y), tile.map_data)
			if !adjacent_tile:
				continue
			uncover_tile(adjacent_tile)
			if !is_repeat and tile != self and not adjacent_tile.opaque:
				uncover_tiles_around(adjacent_tile, true)
	
	if tile.map_data.index == viewed_map and not is_repeat:
		apply_fit_transform(get_uncovered_bounds(get_viewed_map_data()))

func uncover_tile(tile: MapTile) -> void:
	if not tile:
		return
	tile.visible = true
	if tile.is_traverisble():
		tile.map_data.astar_grid.set_point_solid(tile.tile_pos, false)
	
	if not tile.map_data.uncovered_tiles.has(tile.tile_pos):
		tile.map_data.uncovered_tiles[tile.tile_pos] = true
		tile_uncovered.emit(tile)

func get_uncovered_bounds(map_data: MapData) -> Rect2i:
	var uncovered_tiles := map_data.uncovered_tiles
	assert(not uncovered_tiles.is_empty())
	var ret: Rect2i = Rect2i(uncovered_tiles.keys()[0], Vector2i(0, 0))

	for tile_id in map_data.uncovered_tiles:
		ret = ret.expand(tile_id)

		var tile := get_tile(tile_id, map_data)
		if tile and tile.is_traverisble():
			ret = ret.expand(tile_id + Vector2i.ONE)
			ret = ret.expand(tile_id - Vector2i.ONE)

	return ret.expand(ret.end + Vector2i.ONE)

func apply_fit_transform(uncovered: Rect2i) -> void:
	var map_data := get_viewed_map_data()
	var uncovered_rect := Rect2(
		Vector2(uncovered.position * map_data.tiles.tile_set.tile_size),
		Vector2(uncovered.size * map_data.tiles.tile_set.tile_size) 
	)

	uncovered_rect = uncovered_rect.grow(2.0) # Leave room for our tile selection border
	var scale_x := _viewport_rect.size.x / uncovered_rect.size.x
	var scale_y := _viewport_rect.size.y / uncovered_rect.size.y
	var scale_combined := minf(scale_x, scale_y)

	var target_center := _viewport_rect.get_center()
	play_area.scale = Vector2(scale_combined, scale_combined)
	play_area.position = target_center - uncovered_rect.get_center() * scale_combined

func get_simplified_path_between(tile_a: MapTile, tile_b: MapTile) -> Array[Vector2i]:
	var path := get_path_between(tile_a, tile_b)
	var pathfinder := Pathfinding.new(self, tile_a.map_data)
	return pathfinder.simplify_path(path)

func get_path_between(tile_a: MapTile, tile_b: MapTile) -> Array[Vector2i]:
	assert(tile_a.map_data == tile_b.map_data)
	var path := tile_a.map_data.astar_grid.get_id_path(tile_a.tile_pos, tile_b.tile_pos)
	return path

func has_path_between(tile_a: MapTile, tile_b: MapTile) -> bool:
	return get_path_between(tile_a, tile_b).size() > 1

func calc_path_cost(path: Array[Vector2i], map_data: MapData) -> int:
	var path_cost := 0
	for tile_id in path.slice(1):
		var tile := get_tile(tile_id, map_data)
		path_cost += tile.calc_enter_cost()
		if tile.is_combat():
			return 0
		if tile.has_item_enter_cost() and tile.tile_pos != path[-1]:
			return 0
	
	return path_cost

func find_path_cost(tile_a: MapTile, tile_b: MapTile) -> int:
	if tile_a.map_data != tile_b.map_data:
		return 0

	var path := get_path_between(tile_a, tile_b)
	return calc_path_cost(path, tile_a.map_data)

func is_tile_in_fow(tile: MapTile) -> bool:
	return !tile.map_data.uncovered_tiles.get(tile.tile_pos, false)

func get_tile_size() -> Vector2:
	return get_viewed_map_data().tiles.tile_set.tile_size

func get_half_tile_size() -> Vector2:
	return get_viewed_map_data().tiles.tile_set.tile_size / 2.0

func click_tile(tile: MapTile) -> void:
	play_area.select_tile(tile)

func _on_tile_interaction_completed(tile: MapTile) -> void:
	if tile.type == MapTile.TileType.PORTAL:
		advance_map_next_frame = true

func go_to_next_map():
	assert(active_map < MAPS.size())
	_try_store_portal_path()
	set_active_map(active_map + 1)
	highest_map = max(highest_map, active_map)
	advance_map_next_frame = false
	went_to_next_map.emit()

func get_best_schedules_to_tile(tile: MapTile) -> StoredSchedules:
	return tile.map_data.best_tile_paths.get(tile.tile_pos, null)

func can_repeat_tile_interaction_on_best_path(tile: MapTile) -> bool:
	var path := get_best_schedules_to_tile(tile)
	if not path:
		return false

	var remaining_energy := play_area.main.max_energy - path.calc_energy_used()
	var total_remaining_energy := remaining_energy * path.num_pawns
	return total_remaining_energy >= tile.calc_interaction_cost()

func _try_store_best_mana_path(tile: MapTile, add_tick_to_cost: bool):
	if tile.type != MapTile.TileType.MANA_CRYSTAL:
		return

	var pawns_in_tile := pawn_manager.get_pawns_in_tile(tile).size()
	var path := _setup_stored_path(add_tick_to_cost, pawns_in_tile, tile, tile.map_data.index)

	var existing_path := get_best_schedules_to_tile(tile)
	if existing_path:
		if pawns_in_tile < existing_path.num_pawns:
			return
		elif pawns_in_tile == existing_path.num_pawns and path.total_cost > existing_path.total_cost:
			return
	
	tile.map_data.best_tile_paths[tile.tile_pos] = path

func _setup_stored_path(add_tick_to_cost: bool, pawn_count: int, tile: MapTile, to_level: int) -> StoredSchedules:
	var cost := play_area.main.max_energy - play_area.main.remaining_energy
	if add_tick_to_cost:
		cost += play_area.main.ticking.energy_per_tick
	cost *= pawn_manager.pawn_count
	if tile:
		cost -= tile.action_progress
	
	var path = StoredSchedules.new()
	path.total_cost = cost
	path.num_pawns = pawn_count
	path.num_pawns_available = pawn_manager.pawn_count
	var only_load_final_level: bool = false
	
	for pawn in pawn_manager.pawns:
		var new_schedule = Schedule.new()
		new_schedule.map = self
		new_schedule.copy_executed_actions_from_schedule(pawn.schedule, only_load_final_level, to_level)
		path.schedules.push_back(new_schedule)
	
	for item in inventory.items.keys():
		var amount := inventory.items[item]
		if amount <= 0:
			continue
		path.items[item] = amount
	
	return path

func _try_store_portal_path() -> void:
	var map_data = get_active_map_data()
	var path := _setup_stored_path(false, pawn_manager.pawn_count, null, map_data.index)

	_remove_portal_paths_worse_than(path)
	var add_path: bool = true
	for other_path in map_data.best_portal_paths:
		if not _should_keep_path(path, other_path):
			add_path = false
			break
	
	if add_path:
		map_data.best_portal_paths.push_back(path)
	
	_sort_paths()
	portal_paths_updated.emit()

func _should_keep_path(path: StoredSchedules, other_path: StoredSchedules) -> bool:
	var cost := float(path.total_cost) / path.num_pawns_available
	var other_cost := float(other_path.total_cost) / other_path.num_pawns_available
	if cost < other_cost:
		return true
	for item in path.items.keys():
		if path.items[item] > other_path.items.get(item, 0):
			return true
	
	return false

func _remove_portal_paths_worse_than(path: StoredSchedules) -> void:
	var map_data = get_active_map_data()
	map_data.best_portal_paths = map_data.best_portal_paths.filter(
		func(other_path: StoredSchedules):
			return _should_keep_path(other_path, path)
	)

static func _should_path_sort_before(path: StoredSchedules, other_path: StoredSchedules) -> bool:
	for item in Inventory.Item.values():
		if path.items.get(item, 0) != other_path.items.get(item, 0):
			return path.items.get(item, 0) > other_path.items.get(item, 0)
	
	return false

func _sort_paths() -> void:
	var map_data = get_active_map_data()
	map_data.best_portal_paths.sort_custom(_should_path_sort_before)

func delete_portal_path(path: StoredSchedules) -> void:
	var map_data := map_datas[path.get_level_count() - 1]
	assert(map_data.best_portal_paths.has(path))
	map_data.best_portal_paths.erase(path)
	portal_paths_updated.emit()

func get_map_data(index: int) -> MapData:
	return map_datas[index]

func calc_unique_tile_interactions_of_type(type: MapTile.TileType) -> int:
	var ret := 0

	for map_data in map_datas:
		for tile_id in map_data.tile_interact_counts:
			var tile := get_tile(tile_id, map_data)
			if tile.type == type:
				ret += min(map_data.tile_interact_counts[tile_id], 1)
	
	return ret

func calc_tile_interactions_of_type(type: MapTile.TileType) -> int:
	var ret := 0

	for map_data in map_datas:
		for tile_id in map_data.tile_interact_counts:
			var tile := get_tile(tile_id, map_data)
			if tile.type == type:
				ret += map_data.tile_interact_counts[tile_id]
	
	return ret

func is_viewing_active_map() -> bool:
	return active_map == viewed_map

func to_json_data() -> Dictionary:
	var serialized_maps: Array[Dictionary] = []
	for data in map_datas:
		serialized_maps.push_back(data.to_json_data())

	var dict := {
		"map_datas": serialized_maps,
		"active_map": active_map,
		"viewed_map": viewed_map,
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
	viewed_map = data.get("viewed_map", active_map)
	advance_map_next_frame = data.get("advance_map_next_frame", false)
	highest_map = data.get("highest_map", false)
	for dict in data["map_datas"]:
		var map_data := MapData.new()
		map_data.from_json_data(dict)
		map_data.index = map_datas.size()
		map_datas.push_back(map_data)
	
	for i in range(map_datas.size(), MapManager.MAPS.size()):
		map_datas.push_back(MapData.new())

	_sort_paths()
	_reload_maps()
	set_viewed_map(viewed_map)
