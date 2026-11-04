class_name MapTile

extends Area2D

@export var traversible: bool
@export var replacement_on_entering: PackedScene
var tile_pos: Vector2i

func is_traverisble() -> bool:
	return traversible

# Called when the node enters the scene tree for the first time.
func _ready() -> void:
	pass # Replace with function body.


# Called every frame. 'delta' is the elapsed time since the previous frame.
func _process(delta: float) -> void:
	pass
