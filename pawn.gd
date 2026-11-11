class_name Pawn

extends Node2D

const SCHEDULE_SCENE := preload("res://schedule.tscn")

var tile: MapTile = null
var map: MapManager = null
var play_area: PlayArea = null
var schedule: Schedule = null

func _ready() -> void:
	play_area = $".."
	schedule = SCHEDULE_SCENE.instantiate()
	schedule.pawn = self
	schedule.action_completed.connect(_on_action_completed)
	add_child(schedule)

func tick(energy_per_tick: int) -> void:
	schedule.tick(energy_per_tick)

func set_tile(new_tile: MapTile) -> void:
	tile = new_tile
	position = tile.position

func restart(new_map: MapManager) -> void:
	map = new_map
	set_tile(map.spawn_location)
	schedule.restart()

func get_target_tile(entry: ScheduleEntry) -> MapTile:
	var target_tile: MapTile = null
	match entry.action:
		ScheduleEntry.Action.LEFT:
			target_tile = map.get_tile(tile.tile_pos + Vector2i(-1, 0))
		ScheduleEntry.Action.RIGHT:
			target_tile = map.get_tile(tile.tile_pos + Vector2i(1, 0))
		ScheduleEntry.Action.UP:
			target_tile = map.get_tile(tile.tile_pos + Vector2i(0, -1))
		ScheduleEntry.Action.DOWN:
			target_tile = map.get_tile(tile.tile_pos + Vector2i(0, 1))
		ScheduleEntry.Action.PATHFIND:
			var path := map.get_path_between(tile, map.get_tile(entry.target_tile))
			if path.size() > 1:
				target_tile = map.get_tile_from_local_pos(path[1])
		_:
			target_tile = tile
	
	return target_tile

func is_acting() -> bool:
	return schedule.is_active()

func _on_action_completed(entry: ScheduleEntry) -> void:
	var target_tile: MapTile = get_target_tile(entry)
	if not target_tile:
		push_error("No target tile")
		return
	
	if ScheduleEntry.is_move_action(entry.action):
		play_area.map.try_move_to(self, target_tile)
	elif entry.action == ScheduleEntry.Action.INTERACT:
		play_area.map.interact_with(self, target_tile)

func calc_action_cost(entry: ScheduleEntry) -> int:
	var target_tile: MapTile = get_target_tile(entry)
	
	if !target_tile:
		push_error("No target tile")
		return 0
	
	if ScheduleEntry.is_move_action(entry.action):
		return target_tile.calc_enter_cost()
	elif entry.action == ScheduleEntry.Action.INTERACT:
		return target_tile.calc_interaction_cost()
	return 0

func is_action_legal(entry: ScheduleEntry) -> bool:
	var target_tile: MapTile = get_target_tile(entry)
	
	if !target_tile:
		if entry.action != ScheduleEntry.Action.PATHFIND:
			push_error("No target tile")
		return false

	return play_area.is_action_legal(target_tile, entry)
