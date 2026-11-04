extends Node2D

@export var pawn_scene: PackedScene

var pawn: Pawn = null
var map: Map = null

# Called when the node enters the scene tree for the first time.
func _ready() -> void:
	map = $Map
	pawn = pawn_scene.instantiate()
	pawn.position = map.spawn_location.position
	pawn.tile = map.spawn_location
	add_child(pawn)


# Called every frame. 'delta' is the elapsed time since the previous frame.
func _process(delta: float) -> void:
	pass
