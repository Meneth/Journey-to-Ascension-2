@tool
extends Sprite2D

class_name PawnSprite

func set_color_index(index: int) -> void:
	index = index % 7 + 1 # Avoid index 0 being black
	modulate.r = index % 2
	index /= 2
	modulate.g = index % 2
	index /= 2
	modulate.b = index % 2

func set_alive(value: bool) -> void:
	$Dead.visible = !value
