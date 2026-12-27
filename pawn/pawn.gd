class_name Pawn

extends Control

const SCHEDULE_SCENE := preload("res://schedule/schedule.tscn")
const ScheduleEntryData = Schedule.ScheduleEntryData

@export var sprite: PawnSprite

signal pawn_died(pawn: Pawn)

var tile: MapTile = null
var map: MapManager = null
var pawn_manager: PawnManager = null
var schedule: Schedule = null
var main: Main = null
var health: float = 0
var index: int = 0

enum State {
	ACTING,
	WAITING,
	OUT_OF_ACTIONS,
	DEAD,
}

func _ready() -> void:
	schedule = SCHEDULE_SCENE.instantiate()
	schedule.pawn = self
	schedule.main = main
	schedule.map = map
	schedule.action_completed.connect(_on_action_completed)
	schedule.action_started.connect(_on_action_started)
	schedule.healing_tick.connect(_on_healing_tick)
	map.went_to_next_map.connect(_on_went_to_next_map)
	map.viewed_map_set.connect(_on_viewed_map_set)
	add_child(schedule)

func tick(energy_per_tick: int) -> void:
	if is_alive():
		schedule.tick(energy_per_tick)
	else:
		schedule._add_to_log(Schedule.ScheduleLogEntryType.DEAD, energy_per_tick)

func set_tile(new_tile: MapTile) -> void:
	tile = new_tile
	position = tile.position - map.get_half_tile_size()

func restart(max_health: int) -> void:
	health = max_health
	set_tile(map.get_map_data(0).spawn_location)
	sprite.set_alive(true)
	schedule.restart()
	_update_visibility()

func _is_syncing() -> bool:
	return schedule.is_syncing()

func is_acting() -> bool:
	return schedule.is_active() and is_alive()

func is_alive() -> bool:
	return health > 0

func get_state() -> State:
	if not is_alive():
		return State.DEAD
	
	match schedule.get_state():
		Schedule.State.ACTING:
			return State.ACTING
		Schedule.State.WAITING_FOR_ACTION_TO_BE_EXECUTABLE:
			return State.WAITING
		Schedule.State.OUT_OF_ACTIONS:
			return State.OUT_OF_ACTIONS
	
	assert(false, "Unknown state")
	return State.OUT_OF_ACTIONS

func _on_action_completed(entry: ScheduleEntryData) -> void:
	var target_tile: MapTile = schedule.get_next_target_tile(tile, entry)
	if not target_tile:
		push_error("No target tile")
		return
	
	if Schedule.is_move_action(entry.action):
		pawn_manager.map.try_move_to(self, target_tile)
	elif Schedule.is_interaction(entry.action):
		pawn_manager.map.interact_with(self, target_tile)

func _on_action_started(entry: ScheduleEntryData) -> void:
	var target_tile: MapTile = schedule.get_next_target_tile(tile, entry)
	if not target_tile:
		push_error("No target tile")
		return
	
	if Schedule.is_interaction(entry.action):
		pawn_manager.map.start_interaction_with(target_tile)

func calc_action_cost(entry: ScheduleEntryData, target_tile: MapTile) -> int:
	if !target_tile:
		push_error("No target tile")
		return 0
	
	if Schedule.is_move_action(entry.action):
		return target_tile.calc_enter_cost()
	elif Schedule.is_interaction(entry.action):
		return target_tile.calc_interaction_cost()
	return 0

func is_action_legal(from_tile: MapTile, entry: ScheduleEntryData) -> bool:
	var target_tile: MapTile = schedule.get_next_target_tile(from_tile, entry)
	
	if !target_tile:
		if entry.action != Schedule.Action.PATHFIND:
			push_error("No target tile")
		return false
	
	if Schedule.is_interaction(entry.action) and from_tile.healing > 0:
		if health >= main.inventory.calc_max_health():
			return false

	return pawn_manager.is_action_legal(target_tile, entry)

func is_action_executable(from_tile: MapTile, entry: ScheduleEntryData) -> bool:
	var target_tile: MapTile = schedule.get_next_target_tile(from_tile, entry)
	
	if !target_tile:
		if entry.action != Schedule.Action.PATHFIND:
			push_error("No target tile")
		return false

	return pawn_manager.is_action_executable(target_tile, entry)

func set_index(index_: int) -> void:
	index = index_
	sprite.set_color_index(index)

func take_damage(damage: float) -> void:
	health -= damage
	if health <= 0:
		health = 0
		sprite.set_alive(false)
		pawn_died.emit(self)

func _on_went_to_next_map() -> void:
	set_tile(map.get_active_map_data().spawn_location)
	_update_visibility()

func _on_healing_tick(amount: int) -> void:
	health += amount
	health = min(health, get_max_health())
	if health == get_max_health():
		schedule.complete_action(tile)

func get_max_health() -> int:
	return main.inventory.calc_max_health()

func _update_visibility() -> void:
	visible = tile.map_data == map.get_viewed_map_data()

func _on_viewed_map_set(_old_map: int) -> void:
	_update_visibility()

func create_tooltip_generator() -> Tooltip.TooltipGenerator:
	return Tooltip.PawnGenerator.new(self)

func get_tooltip_name() -> String:
	if pawn_manager.pawn_count > 1:
		return "Pawn %d" % (index + 1)
	return "Pawn"

func to_json_data() -> Dictionary:
	var dict = {
		"schedule": schedule.to_json_data(),
		"health": health,
	}

	return dict

func from_json_data(data: Dictionary) -> void:
	schedule.from_json_data(data["schedule"])
	health = data["health"]
