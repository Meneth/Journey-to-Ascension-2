class_name Pawn

extends Node2D

var tile: MapTile = null
var map: Map = null
var play_area: PlayArea = null

# Called when the node enters the scene tree for the first time.
func _ready() -> void:
	map = $"../Map"
	play_area = $".."

func set_tile(new_tile: MapTile) -> void:
	tile = new_tile
	position = tile.position

# Called every frame. 'delta' is the elapsed time since the previous frame.
func _process(delta: float) -> void:
	pass
