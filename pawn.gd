class_name Pawn

extends Node2D

var tile: MapTile = null
var map: Map = null

# Called when the node enters the scene tree for the first time.
func _ready() -> void:
	map = $"../Map"

func update_position() -> void:
	position = tile.position

# Called every frame. 'delta' is the elapsed time since the previous frame.
func _process(delta: float) -> void:
	pass

func _unhandled_input(event: InputEvent) -> void:
	var target_tile: MapTile = null
	if Input.is_action_just_pressed("ui_left"):
		target_tile = map.get_tile(tile.tile_pos + Vector2i(-1, 0))
	if Input.is_action_just_pressed("ui_right"):
		target_tile = map.get_tile(tile.tile_pos + Vector2i(1, 0))
	if Input.is_action_just_pressed("ui_up"):
		target_tile = map.get_tile(tile.tile_pos + Vector2i(0, -1))
	if Input.is_action_just_pressed("ui_down"):
		target_tile = map.get_tile(tile.tile_pos + Vector2i(0, 1))
	
	if target_tile:
		tile = target_tile
		update_position()
