@tool
extends TextureRect

class_name PawnSprite

@export var pawn: Pawn = null

func _ready() -> void:
	if not Engine.is_editor_hint():
		assert(pawn != null, "No pawn set")
	
	mouse_entered.connect(_on_mouse_entered)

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
	
	var generator := Tooltip.PawnTooltipGenerator.create(pawn)
	return Tooltip.create_generator_tooltip(generator)

func hide_if_only_one_pawn() -> void:
	visible = pawn.pawn_manager.pawn_count > 1

func _on_mouse_entered() -> void:
	if is_on_map(): # Cuz why would we need to highlight the tile you're literally hovering?
		return

	if pawn.tile.map_data != pawn.map.get_viewed_map_data():
		return
	pawn.schedule.map.play_area.set_destination_tile(pawn.tile)

func _gui_input(event: InputEvent) -> void:
	if not is_on_map():
		return

	if event is InputEventMouseButton:
		if event.button_index == MOUSE_BUTTON_LEFT and event.pressed:
			pawn.map.click_tile(pawn.tile)
