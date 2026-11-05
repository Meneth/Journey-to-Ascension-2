class_name Pawn

extends Node2D

const SCHEDULE_SCENE := preload("res://schedule.tscn")

var tile: MapTile = null
var map: Map = null
var play_area: PlayArea = null
var schedule: Schedule = null

# Called when the node enters the scene tree for the first time.
func _ready() -> void:
	map = $"../Map"
	play_area = $".."
	schedule = SCHEDULE_SCENE.instantiate()
	add_child(schedule)

func set_tile(new_tile: MapTile) -> void:
	tile = new_tile
	position = tile.position

func handle_action(action: ScheduleEntry.Action) -> void:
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
		play_area.try_move_to(self, target_tile)


# Called every frame. 'delta' is the elapsed time since the previous frame.
func _process(delta: float) -> void:
	var action := schedule.advance_and_return_action()
	if action != ScheduleEntry.Action.NONE:
		handle_action(action)
