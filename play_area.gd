class_name PlayArea

extends Control

@export var pawn_scene: PackedScene

var pawn: Pawn = null
var map: Map = null
var schedule: Schedule = null

# Called when the node enters the scene tree for the first time.
func _ready() -> void:
	map = $Map
	schedule = $Schedule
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


func handle_action(action: ScheduleEntry.Action) -> void:
	var tile = pawn.tile
	var target_tile: MapTile = null
	match action:
		ScheduleEntry.Action.LEFT:
			target_tile = map.get_tile(tile.tile_pos + Vector2i(-1, 0))
		ScheduleEntry.Action.RIGHT:
			target_tile = map.get_tile(tile.tile_pos + Vector2i(1, 0))
		ScheduleEntry.Action.UP:
			target_tile = map.get_tile(tile.tile_pos + Vector2i(0, -1))
		ScheduleEntry.Action.DOWN:
			target_tile = map.get_tile(tile.tile_pos + Vector2i(0, 1))
		
	if target_tile:
		try_move_to(pawn, target_tile)


# Called every frame. 'delta' is the elapsed time since the previous frame.
func _process(delta: float) -> void:
	var action := schedule.advance_and_return_action()
	if action != ScheduleEntry.Action.NONE:
		handle_action(action)
