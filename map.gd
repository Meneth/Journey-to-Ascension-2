class_name Map

extends Node2D

var spawn_location: MapTile = null
var tile_map: TileMapLayer = null

# Called when the node enters the scene tree for the first time.
func _ready() -> void:
	tile_map = $TileMapLayer
	tile_map.update_internals() # Ensure the map is fully instantiated
	spawn_location = get_tile(tile_map.local_to_map($SpawnLocation.position))
	$SpawnLocation.visible = false
	assign_tile_data()

func get_tile(tile_pos: Vector2i) -> MapTile:
	var source_id = tile_map.get_cell_source_id(tile_pos)
	if source_id < 0:
		return null
	
	var scene_source = tile_map.tile_set.get_source(source_id)
	if scene_source is TileSetScenesCollectionSource:
		var alt_id = tile_map.get_cell_alternative_tile(tile_pos)
		var scene = scene_source.get_scene_tile_scene(alt_id)
		var tile_global_pos = tile_map.map_to_local(tile_pos)
		for child in tile_map.get_children():
			if child.scene_file_path == scene.resource_path:
				if child.global_position == tile_global_pos:
					return child
	
	return null

func assign_tile_data() -> void:
	for child in tile_map.get_children():
		var tile = child as MapTile
		tile.tile_pos = tile_map.local_to_map(tile.global_position)

# Called every frame. 'delta' is the elapsed time since the previous frame.
func _process(delta: float) -> void:
	pass
