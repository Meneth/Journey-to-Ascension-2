class_name Map

extends Control

const ORIGINAL_MAP_FILE = preload("res://map_1.tscn")
var spawn_location: MapTile = null
var map: Control = null
var tiles: TileMapLayer = null

# Called when the node enters the scene tree for the first time.
func _ready() -> void:
	map = $Map
	finalize_map()
	
func finalize_map() -> void:
	tiles = map.get_node("TileMapLayer")
	var spawn = map.get_node("SpawnLocation")
	spawn.visible = false
	tiles.update_internals() # Ensure the map is fully instantiated
	spawn_location = get_tile(tiles.local_to_map(spawn.position))
	assign_tile_data()

func get_tile(tile_pos: Vector2i) -> MapTile:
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

func assign_tile_data() -> void:
	for child in tiles.get_children():
		var tile = child as MapTile
		tile.tile_pos = tiles.local_to_map(tile.position)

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
	var return_tile = get_tile(tile.tile_pos)
	return_tile.tile_pos = tile.tile_pos
	return return_tile

func restart_loop() -> void:
	var fresh_map = ORIGINAL_MAP_FILE.instantiate()
	add_child(fresh_map)
	move_child(fresh_map, tiles.get_index())
	tiles.queue_free()
	map = fresh_map
	finalize_map()
