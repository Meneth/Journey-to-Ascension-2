@tool
extends TextureRect

class_name PawnSprite

@export var pawn: Pawn = null

func _ready() -> void:
	assert(pawn != null, "No pawn set")

func set_color_index(index: int) -> void:
	index = index % 7 + 1 # Avoid index 0 being black
	modulate.r = index % 2
	index /= 2
	modulate.g = index % 2
	index /= 2
	modulate.b = index % 2

func set_alive(value: bool) -> void:
	$Dead.visible = !value

func is_on_map() -> bool:
	return pawn.sprite == self

func _make_custom_tooltip(_for_text: String) -> Object:
	# Tile tooltip mentions all pawns on it
	if is_on_map():
		return pawn.tile._make_custom_tooltip(_for_text)
	
	var panel: Tooltip = preload("res://tooltip.tscn").instantiate()
	panel.pawn = pawn
	return panel
