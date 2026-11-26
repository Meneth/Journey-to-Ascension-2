class_name Pawn

extends Node2D

const SCHEDULE_SCENE := preload("res://schedule/schedule.tscn")

var tile: MapTile = null
var map: MapManager = null
var pawn_manager: PawnManager = null
var schedule: Schedule = null
var health: int = 100

func _ready() -> void:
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
	schedule.restart(new_map)

func is_acting() -> bool:
	return schedule.is_active() and is_alive()

func is_alive() -> bool:
	return health > 0

func _on_action_completed(entry: ScheduleEntry) -> void:
	var target_tile: MapTile = schedule.get_next_target_tile(tile, entry)
	if not target_tile:
		push_error("No target tile")
		return
	
	if ScheduleEntry.is_move_action(entry.action):
		pawn_manager.map.try_move_to(self, target_tile)
	elif entry.action == ScheduleEntry.Action.INTERACT:
		pawn_manager.map.interact_with(self, target_tile)

func calc_action_cost(entry: ScheduleEntry) -> int:
	var target_tile: MapTile = schedule.get_next_target_tile(tile, entry)
	
	if !target_tile:
		push_error("No target tile")
		return 0
	
	if ScheduleEntry.is_move_action(entry.action):
		return target_tile.calc_enter_cost()
	elif entry.action == ScheduleEntry.Action.INTERACT:
		return target_tile.calc_interaction_cost()
	return 0

func is_action_legal(from_tile: MapTile, entry: ScheduleEntry) -> bool:
	var target_tile: MapTile = schedule.get_next_target_tile(from_tile, entry)
	
	if !target_tile:
		if entry.action != ScheduleEntry.Action.PATHFIND:
			push_error("No target tile")
		return false

	return pawn_manager.is_action_legal(target_tile, entry)

func is_action_executable(from_tile: MapTile, entry: ScheduleEntry) -> bool:
	var target_tile: MapTile = schedule.get_next_target_tile(from_tile, entry)
	
	if !target_tile:
		if entry.action != ScheduleEntry.Action.PATHFIND:
			push_error("No target tile")
		return false

	return pawn_manager.is_action_executable(target_tile, entry)

func set_color_index(index: int) -> void:
	$Sprite.set_color_index(index)

func to_json_data() -> Dictionary:
	var dict = {
		"schedule": schedule.to_json_data(),
		"health": health,
	}

	return dict

func from_json_data(data: Dictionary) -> void:
	schedule.from_json_data(data["schedule"])
	health = data["health"]
