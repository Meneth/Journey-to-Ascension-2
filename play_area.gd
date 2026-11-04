class_name PlayArea

extends Node2D

@export var pawn_scene: PackedScene

var pawn: Pawn = null
var map: Map = null

# Called when the node enters the scene tree for the first time.
func _ready() -> void:
	map = $Map
	pawn = pawn_scene.instantiate()
	pawn.tile = map.spawn_location
	pawn.update_position()
	add_child(pawn)

func try_move_to(pawn: Pawn, tile: MapTile) -> void:
	if !tile or !tile.is_traverisble():
		return
	
	pawn.tile = tile
	pawn.update_position()

	if tile.replacement_on_entering:
		map.replace_tile(tile, tile.replacement_on_entering)
		pawn.tile = map.get_tile(tile.tile_pos)


# Called every frame. 'delta' is the elapsed time since the previous frame.
func _process(delta: float) -> void:
	pass
