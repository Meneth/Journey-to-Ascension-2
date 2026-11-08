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
	schedule.pawn = self
	schedule.action_completed.connect(_on_action_completed)
	add_child(schedule)

func set_tile(new_tile: MapTile) -> void:
	tile = new_tile
	position = tile.position

func restart(new_map: Map) -> void:
	map = new_map
	set_tile(map.spawn_location)
	schedule.restart()

func get_target_tile(action: ScheduleEntry.Action) -> MapTile:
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
		_:
			target_tile = tile
	
	return target_tile

func is_acting() -> bool:
	return schedule.is_active()

func _on_action_completed(action: ScheduleEntry.Action) -> void:
	var target_tile: MapTile = get_target_tile(action)
	if not target_tile:
		push_error("No target tile")
		return
	
	if ScheduleEntry.is_move_action(action):
		play_area.try_move_to(self, target_tile)
	elif action == ScheduleEntry.Action.INTERACT:
		play_area.interact_with(self, target_tile)

func calc_action_duration(action: ScheduleEntry.Action) -> float:
	var target_tile: MapTile = get_target_tile(action)
	
	if !target_tile:
		push_error("No target tile")
		return 0
	
	if ScheduleEntry.is_move_action(action):
		return target_tile.calc_enter_cost()
	elif action == ScheduleEntry.Action.INTERACT:
		return target_tile.calc_interaction_cost()
	return 0

func is_action_legal(action: ScheduleEntry.Action) -> bool:
	var target_tile: MapTile = get_target_tile(action)
	
	if !target_tile:
		push_error("No target tile")
		return false

	return play_area.is_action_legal(target_tile, action)

# Called every frame. 'delta' is the elapsed time since the previous frame.
func _process(delta: float) -> void:
	pass
