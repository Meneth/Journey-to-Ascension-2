class_name Pawn

extends Node2D

var tile: MapTile = null
var map: Map = null

# Called when the node enters the scene tree for the first time.
func _ready() -> void:
	map = $"../Map"

# Called every frame. 'delta' is the elapsed time since the previous frame.
func _process(delta: float) -> void:
	pass
