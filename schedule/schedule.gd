@tool
class_name Schedule

extends Node

const ENTRY_SCENE := preload("res://schedule/schedule_entry.tscn")
const UiAction = ActionButton.UiAction

enum Action {
	UP,
	DOWN,
	LEFT,
	RIGHT,
	INTERACT,
	PATHFIND,
	SYNC,
	TRIGGER_PAUSE,
	INTERACT_REPEATEDLY,
	NONE
}

enum ScheduleLogEntryType {
	MOVE,
	DOOR,
	CHOP,
	RIP_IN_TIME,
	GATHER_MANA,
	GATHER_LUMBER,
	BRIDGE_BUILDING,
	COMBAT,
	MAKE_EQUIPMENT,
	MAKE_CONSUMABLE,
	MEDITATION,
	INTERACT,
	OUT_OF_ACTIONS,
	DEAD,
	HEALING,
	SYNCING,
	MISSING_RESOURCE,
}

enum State {
	ACTING,
	WAITING_FOR_ACTION_TO_BE_EXECUTABLE,
	OUT_OF_ACTIONS,
}

class ScheduleLogEntryData:
	var type: ScheduleLogEntryType
	var energy_use: int

class ExecutedActionData extends ScheduleEntryData:
	var cost: int = 0
	var matching_entry: ScheduleEntryData = null

class ScheduleEntryData:
	var action: Action = Action.UP
	var target_tile: Vector2i = Vector2i.MIN
	var _cached_path: Array[Vector2i] = []
	
	func copy() -> ScheduleEntryData:
		var ret := ScheduleEntryData.new()
		ret.action = action
		ret.target_tile = target_tile
		return ret
	
	func calc_or_get_cached_path(from_tile: MapTile, map: MapManager) -> Array[Vector2i]:
		if _cached_path.find(from_tile.tile_pos) < 0:
			cache_path(from_tile, map)
		
		var start_index = _cached_path.find(from_tile.tile_pos)
		assert(start_index >= 0)
		return _cached_path.slice(start_index)
	
	func cache_path(from_tile: MapTile, map: MapManager) -> void:
		var map_data := from_tile.map_data
		_cached_path = map.get_simplified_path_between(from_tile, map.get_tile(target_tile, map_data))

class MapData:
	var actions: Array[ScheduleEntryData] = []
	var action_log: Array[ScheduleLogEntryData] = []
	var actions_executed: Array[ExecutedActionData] = []

	func to_json_data() -> Dictionary:
		var serialized_entries: Array[Dictionary] = []
		for entry in actions:
			serialized_entries.push_back({"action": entry.action, "target_tile": entry.target_tile})

		var dict = {
			"actions": serialized_entries
		}

		return dict
	
	func from_json_data(data: Dictionary) -> void:
		for entry in data["actions"]:
			var action := ScheduleEntryData.new()
			action.action = entry["action"]
			action.target_tile = str_to_var("Vector2i" + entry["target_tile"])
			actions.push_back(action)
	
	func copy_actions(copy_executed_actions: bool) -> MapData:
		var res = MapData.new()
		@warning_ignore("INCOMPATIBLE_TERNARY")
		var source: Array = actions_executed if copy_executed_actions else actions
		for action in source:
			res.actions.push_back(action.copy())
		return res
	
	func invalidate_cached_paths(map: MapManager, map_data: MapManager.MapData, from_index: int) -> void:
		for entry in actions.slice(from_index):
			if entry._cached_path.is_empty():
				continue
			
			var start := map.get_tile(entry._cached_path[0], map_data)
			var end := map.get_tile(entry.target_tile, map_data)
			var old_cost = map.calc_path_cost(entry._cached_path, start.map_data)
			var new_cost = map.find_path_cost(start, end)
			if (old_cost != new_cost):
				entry.cache_path(start, map)

var map_datas: Array[MapData] = []
var next_action: int = 0
var last_action_started: int = -1
var progress_towards_next_solo_action: int = 0
var pawn: Pawn = null
var map: MapManager = null
var main: Main = null
var skip_tick: bool = false

signal action_completed(action: ScheduleEntryData)
signal action_started(action: ScheduleEntryData)
signal action_added(action: ScheduleEntryData)
signal schedule_loaded()
signal shared_action_completed(action: ScheduleEntryData, tile: MapTile, pawn: Pawn, cost: int)
signal combat_tick(tile: MapTile, pawn: Pawn)
signal healing_tick(amount: int)
signal log_updated()

func _ready() -> void:
	for i in range(MapManager.MAPS.size()):
		map_datas.push_back(MapData.new())
	pawn.pawn_manager.shared_action_completed.connect(_on_shared_action_completed)
	map.went_to_next_map.connect(_on_went_to_next_map)
	map.replaced_tile.connect(_on_tile_replaced)

func tick(energy_per_tick: int) -> void:
	if skip_tick:
		skip_tick = false
		return

	_skip_illegal_actions()

	if not is_active():
		_add_to_log(ScheduleLogEntryType.OUT_OF_ACTIONS, energy_per_tick)
		return

	var action_entry := get_active_actions()[next_action]
	if not is_action_executable(pawn.tile, action_entry):
		var log_type: ScheduleLogEntryType = ScheduleLogEntryType.SYNCING if action_entry.action == Action.SYNC else ScheduleLogEntryType.MISSING_RESOURCE
		_add_to_log(log_type, energy_per_tick)
		return

	var tile := get_next_target_tile(pawn.tile, action_entry)
	_add_to_log_helper(action_entry, tile)

	if last_action_started != next_action:
		last_action_started = next_action
		action_started.emit(action_entry)

	if tile.is_combat():
		combat_tick.emit(tile, pawn)
		return
	
	if is_interaction(action_entry.action) and tile.healing > 0:
		set_progress(get_progress(tile) + energy_per_tick, tile)
		healing_tick.emit(tile.healing)
		return

	var progress := get_progress(tile)
	progress += energy_per_tick
	
	var cost: int = pawn.calc_action_cost(action_entry, tile)
	var finished := progress >= cost
	set_progress(progress, tile)

	if finished:
		complete_action(tile)

func _get_active_map_data() -> MapData:
	return map_datas[map.active_map]

func get_viewed_map_data() -> MapData:
	return map_datas[map.viewed_map]

func get_active_actions() -> Array[ScheduleEntryData]:
	return _get_active_map_data().actions

func get_viewed_actions() -> Array[ScheduleEntryData]:
	return get_viewed_map_data().actions

func _add_to_log_helper(entry: ScheduleEntryData, tile: MapTile) -> void:
	if is_interaction(entry.action):
		_add_to_log(tile.interaction_log_entry, main.ticking.energy_per_tick)
	else:
		_add_to_log(tile.log_entry, main.ticking.energy_per_tick)

func _add_to_log(type: ScheduleLogEntryType, energy: int) -> void:
	var action_log := _get_active_map_data().action_log
	if action_log.is_empty() or action_log[-1].type != type:
		action_log.push_back(ScheduleLogEntryData.new())
		action_log[-1].type = type
	
	var entry := action_log[-1]
	entry.energy_use += energy
	log_updated.emit()

func _skip_illegal_actions() -> void:
	if not has_actions_left():
		return

	while next_action < get_active_actions().size() and not is_action_legal(pawn.tile, get_active_actions()[next_action]):
		next_action += 1

func complete_action(tile: MapTile):
	var action_entry := get_active_actions()[next_action]
	var cost := get_progress(tile)
	action_completed.emit(action_entry)
	_complete_action_affect_only_schedule(action_entry, tile, cost)
	if is_shared_task(action_entry, tile):
		shared_action_completed.emit(action_entry, tile, pawn, cost)

func _should_subtract_progress_on_task_finish(entry: ScheduleEntryData, tile: MapTile) -> bool:
	if is_shared_task(entry, tile):
		return false
	if tile.is_combat():
		return false

	return true

func _complete_action_affect_only_schedule(entry: ScheduleEntryData, tile: MapTile, cost: int) -> void:
	var actions_executed := _get_active_map_data().actions_executed
	var executed_action_entry = null
	if !actions_executed.is_empty() and actions_executed[-1].matching_entry == entry:
		executed_action_entry = actions_executed[-1]
	else:
		executed_action_entry = ExecutedActionData.new()
		executed_action_entry.action = entry.action
		executed_action_entry.matching_entry = entry
		actions_executed.push_back(executed_action_entry)

	executed_action_entry.cost += cost
	executed_action_entry.target_tile = tile.tile_pos
	
	if !should_repeat_action(entry):
		next_action += 1
	
	if _should_subtract_progress_on_task_finish(entry, tile):
		progress_towards_next_solo_action = 0

func has_pending_action() -> bool:
	if skip_tick:
		return true
	
	for i in range(next_action, get_active_actions().size()):
		var action := get_active_actions()[i]
		if is_action_legal(pawn.tile, action):
			return true

	return false

func has_pending_executable_action() -> bool:
	if skip_tick:
		return true
	
	for i in range(next_action, get_active_actions().size()):
		var action := get_active_actions()[i]
		if is_action_executable(pawn.tile, action):
			return true

	return false

func get_next_action() -> ScheduleEntryData:
	assert(has_actions_left(), "Trying to get action when there's no next one")
	return get_active_actions()[next_action]

func has_actions_left() -> bool:
	return next_action < get_active_actions().size()

func _get_target_tile_internal(from_tile: MapTile, entry: ScheduleEntryData, final_destination: bool) -> MapTile:
	var target_tile: MapTile = null
	var map_data := from_tile.map_data
	match entry.action:
		Action.LEFT:
			target_tile = map.get_tile(from_tile.tile_pos + Vector2i(-1, 0), map_data)
		Action.RIGHT:
			target_tile = map.get_tile(from_tile.tile_pos + Vector2i(1, 0), map_data)
		Action.UP:
			target_tile = map.get_tile(from_tile.tile_pos + Vector2i(0, -1), map_data)
		Action.DOWN:
			target_tile = map.get_tile(from_tile.tile_pos + Vector2i(0, 1), map_data)
		Action.PATHFIND:
			if final_destination:
				target_tile = map.get_tile(entry.target_tile, map_data)
				if not map.has_path_between(from_tile, target_tile):
					target_tile = from_tile
			else:
				var path := entry.calc_or_get_cached_path(from_tile, map)
				if path.size() > 1:
					target_tile = map.get_tile(path[1], map_data)
		_:
			target_tile = from_tile
	
	return target_tile

func get_next_target_tile(from_tile: MapTile, entry: ScheduleEntryData) -> MapTile:
	return _get_target_tile_internal(from_tile, entry, false)

# Note that unlike get_next_target_tile, this checks the move is legal
func get_final_target_tile(from_tile: MapTile, entry: ScheduleEntryData) -> MapTile:
	if not is_action_legal(from_tile, entry):
		return from_tile
	
	return _get_target_tile_internal(from_tile, entry, true)

func should_repeat_action(entry: ScheduleEntryData) -> bool:
	match entry.action:
		Action.INTERACT:
			var target_tile = get_next_target_tile(pawn.tile, entry)
			return target_tile.type == MapTile.TileType.MANA_CRYSTAL
		Action.INTERACT_REPEATEDLY:
			return is_action_executable(pawn.tile, entry)
		Action.PATHFIND:
			return get_next_target_tile(pawn.tile, entry) != null
	
	return false

func erase_at(index: int) -> void:
	var max_index = get_viewed_actions().size() - 1
	assert(index >= 0 and index <= max_index)
	if index < 0 or index > max_index:
		return
	
	var actions := get_viewed_actions()
	actions.remove_at(index)

	if next_action > index:
		next_action -= 1
		main.tutorial.trigger_lesson(Tutorial.Lesson.EXECUTED_SCHEDULE_EDITING)
	if last_action_started > index:
		last_action_started -= 1

func erase_range(start: int, end: int) -> void:
	var original_actions := get_viewed_actions()
	var new_actions := get_viewed_actions()
	var actions_deleted := end - start
	new_actions = original_actions.slice(0, start)
	new_actions += original_actions.slice(end)
	if next_action > start and next_action < end:
		next_action = start
		main.tutorial.trigger_lesson(Tutorial.Lesson.EXECUTED_SCHEDULE_EDITING)
	elif next_action >= end:
		next_action -= actions_deleted
		main.tutorial.trigger_lesson(Tutorial.Lesson.EXECUTED_SCHEDULE_EDITING)
	if last_action_started >= start and last_action_started < end:
		last_action_started = start - 1
	elif last_action_started >= end:
		last_action_started -= actions_deleted
	
	get_viewed_map_data().actions = new_actions

func clear_active_schedule() -> void:
	get_viewed_actions().clear()
	_reset_for_new_map()

func add_action(action: Action, tile_pos: Vector2i, index: int) -> void:
	var entry := ScheduleEntryData.new()
	entry.action = action
	entry.target_tile = tile_pos

	get_viewed_actions().insert(index, entry)

	if map.is_viewing_active_map():
		if index < next_action:
			next_action += 1
			main.tutorial.trigger_lesson(Tutorial.Lesson.EXECUTED_SCHEDULE_EDITING)
		if index < last_action_started:
			last_action_started += 1
	
	action_added.emit(entry)

func is_active() -> bool:
	return has_pending_action()

func is_syncing() -> bool:
	return next_action < get_active_actions().size() and get_active_actions()[next_action].action == Action.SYNC

func restart() -> void:
	_reset_for_new_map()
	for map_data in map_datas:
		map_data.action_log.clear()
		map_data.actions_executed.clear()
		var from_index := 0
		map_data.invalidate_cached_paths(map, map.map_datas[map_datas.find(map_data)], from_index)
	log_updated.emit()

func _reset_for_new_map() -> void:
	next_action = 0
	last_action_started = -1
	progress_towards_next_solo_action = 0

func find_destination(destination_entry: ScheduleEntryData) -> MapTile:
	var tile := map.get_viewed_map_data().spawn_location
	if not destination_entry:
		return tile

	assert(get_viewed_actions().has(destination_entry))

	for entry in get_viewed_actions():
		tile = get_final_target_tile(tile, entry)

		if entry == destination_entry:
			break

		if map.is_tile_in_fow(tile):
			break

	return tile

func _find_executed_entries_destination() -> MapTile:
	var map_data := get_viewed_map_data()
	if map_data.actions_executed.is_empty():
		return map.get_viewed_map_data().spawn_location

	return map.get_tile(map_data.actions_executed[-1].target_tile, map.get_viewed_map_data())

func is_shared_task(entry: ScheduleEntryData, tile: MapTile) -> bool:
	if is_move_action(entry.action):
		return tile.is_move_progress_shared()
	if entry.action == Schedule.Action.SYNC:
		return false
	if tile.type == MapTile.TileType.HEALING:
		return false
	return true

func set_progress(progress: int, tile: MapTile) -> void:
	var entry := get_active_actions()[next_action]
	var shared_task := is_shared_task(entry, tile)
	if shared_task:
		tile.action_progress = progress
	else:
		progress_towards_next_solo_action = progress

func get_progress(tile: MapTile) -> int:
	if not has_actions_left():
		return 0

	var entry := get_active_actions()[next_action]
	if not tile:
		return 0
	var shared_task := is_shared_task(entry, tile)
	var progress: int = tile.action_progress if shared_task else progress_towards_next_solo_action
	return progress

func _calc_pathfinding_progress() -> float:
	var entry := get_active_actions()[next_action]
	var previous_tile := _find_executed_entries_destination()
	var map_data := previous_tile.map_data
	var path := entry.calc_or_get_cached_path(previous_tile, map)
	var energy_used := 0 if path.size() <= 1 else get_progress(map.get_tile(path[1], map_data))
	var total_cost := 0
	var actions_executed := _get_active_map_data().actions_executed
	if !actions_executed.is_empty() and actions_executed[-1].matching_entry == entry:
		total_cost = actions_executed[-1].cost
		energy_used += total_cost

	for tile_id in path.slice(1):
		var tile := map.get_tile(tile_id, map_data)
		var tile_cost := tile.calc_enter_cost()
		total_cost += tile_cost

	if total_cost <= 0:
		return 0.0
	
	return float(energy_used) / total_cost

func get_view_path(entry: ScheduleEntryData, repetitions: int) -> Array[Vector2i]:
	if not is_move_action(entry.action):
		return []

	var destination = find_destination(entry)
	var entry_index := get_viewed_actions().find(entry)
	var previous_destination := map.get_viewed_map_data().spawn_location
	if entry_index >= repetitions:
		var previous_entry := get_viewed_actions()[entry_index - repetitions]
		previous_destination = find_destination(previous_entry)

	if destination == previous_destination:
		return []
	
	if entry.action == Action.PATHFIND:
		return entry.calc_or_get_cached_path(previous_destination, map)

	return [previous_destination.tile_pos, destination.tile_pos]

func _calc_healing_progress(tile: MapTile) -> float:
	var progress := get_progress(tile)
	var remaining: int = ceil(float(pawn.get_max_health() - pawn.health) / tile.healing)
	remaining *= main.ticking.energy_per_tick
	return float(progress) / (progress + remaining)

func get_progress_as_percent() -> float:
	if not has_actions_left():
		return 0.0
	var entry := get_active_actions()[next_action]
	if entry.action == Action.PATHFIND:
		return _calc_pathfinding_progress()
	var tile := get_next_target_tile(pawn.tile, entry)
	if entry.action == Action.INTERACT and tile.type == MapTile.TileType.HEALING:
		return _calc_healing_progress(tile)

	var progress := get_progress(tile)
	var cost := pawn.calc_action_cost(entry, tile)
	if cost <= 0:
		return 0.0
	
	return float(progress) / cost

func _on_shared_action_completed(action: ScheduleEntryData, tile: MapTile, other_pawn: Pawn, cost: int) -> void:
	if pawn == other_pawn:
		return
	
	if not has_actions_left():
		return

	if tile.is_combat():
		return # Handled by pawn manager

	var our_action := get_active_actions()[next_action]
	var our_target_tile := get_next_target_tile(pawn.tile, our_action)
	if not our_target_tile:
		return

	if tile.tile_pos != our_target_tile.tile_pos:
		return

	if not is_same_kind_of_action(action.action, our_action.action):
		return
	
	_complete_action_affect_only_schedule(our_action, tile, cost)
	if pawn.index > other_pawn.index: # Ensures we log the correct task
		_add_to_log_helper(our_action, tile)
		skip_tick = true

	# All other actions will have had their effects applied from the first pawn
	if is_move_action(action.action):
		action_completed.emit(our_action)

func to_json_data() -> Dictionary:
	var serialized_schedules: Array[Dictionary] = []
	for data in map_datas:
		serialized_schedules.push_back(data.to_json_data())

	var dict := {
		"map_datas": serialized_schedules,
	}

	return dict

func from_json_data(data: Dictionary, add_missing_maps: bool = true) -> void:
	map_datas.clear()
	for dict in data["map_datas"]:
		var map_data := MapData.new()
		map_data.from_json_data(dict)
		map_datas.push_back(map_data)

	if add_missing_maps:
		for i in range(map_datas.size(), MapManager.MAPS.size()):
			map_datas.push_back(MapData.new())

func calc_log_total_cost() -> int:
	var cost := 0
	for entry in _get_active_map_data().action_log:
		cost += entry.energy_use
	
	return cost

func _on_went_to_next_map() -> void:
	_reset_for_new_map()

func _copy_actions_from_schedule(other: Schedule, only_load_final_level: bool, final_level: int, copy_executed_actions: bool) -> void:
	if final_level < 0:
		final_level = other.map_datas.size() - 1

	if only_load_final_level:
		assert(map_datas.size() >= final_level)
		var map_data := other.map_datas[final_level].copy_actions(copy_executed_actions)
		map_datas[final_level] = map_data
	else:
		for i in final_level + 1:
			var map_data := other.map_datas[i].copy_actions(copy_executed_actions)
			if map_datas.size() > i:
				map_datas[i] = map_data
			else:
				map_datas.push_back(map_data)
	
	# Ensure we include the player having started an interaction
	if copy_executed_actions and final_level == map.active_map:
		if other.next_action == other.last_action_started:
			var map_data := other.map_datas[final_level]
			map_datas[final_level].actions.push_back(map_data.actions[other.next_action].copy())

	restart()
	schedule_loaded.emit()

func copy_actions_from_schedule(other: Schedule, only_load_final_level: bool, final_level: int = -1) -> void:
	_copy_actions_from_schedule(other, only_load_final_level, final_level, false)

func copy_executed_actions_from_schedule(other: Schedule, only_load_final_level: bool, final_level: int = -1) -> void:
	_copy_actions_from_schedule(other, only_load_final_level, final_level, true)

static func is_move_action(action_: Action) -> bool:
	match action_:
		Action.LEFT, Action.RIGHT, Action.UP, Action.DOWN, Action.PATHFIND:
			return true
		_:
			return false

static func is_basic_move_action(action_: Action) -> bool:
	match action_:
		Action.LEFT, Action.RIGHT, Action.UP, Action.DOWN:
			return true
		_:
			return false

static func is_interaction(action_: Action) -> bool:
	match action_:
		Action.INTERACT, Action.INTERACT_REPEATEDLY:
			return true
		_:
			return false

static func is_same_kind_of_action(action_: Action, other_action: Action) -> bool:
	if action_ == other_action:
		return true
	
	if is_move_action(action_) and is_move_action(other_action):
		return true

	return false

func get_state() -> State:
	if skip_tick:
		return State.ACTING
	
	for i in range(next_action, get_active_actions().size()):
		var action := get_active_actions()[i]
		if is_action_legal(pawn.tile, action):
			return State.ACTING if is_action_executable(pawn.tile, action) else State.WAITING_FOR_ACTION_TO_BE_EXECUTABLE
	
	return State.OUT_OF_ACTIONS

func is_action_legal(from_tile: MapTile, entry: ScheduleEntryData) -> bool:
	if is_basic_move_action(entry.action):
		return get_next_target_tile(from_tile, entry).is_traverisble()
	elif entry.action == Action.PATHFIND:
		var target_tile := map.get_tile(entry.target_tile, from_tile.map_data)
		return map.has_path_between(from_tile, target_tile)
	elif is_interaction(entry.action):
		if not from_tile.is_interactible():
			return false
		var inventory := map.inventory
		if not inventory.can_get_more_of_item(from_tile.interaction_item_produced):
			return false
	
	return true

func is_action_executable(from_tile: MapTile, entry: ScheduleEntryData) -> bool:
	if not is_action_legal(from_tile, entry):
		return false

	if is_interaction(entry.action):
		var item_count = from_tile.calc_interaction_item_count()
		if map.inventory.get_item_count(from_tile.interaction_item) < item_count:
			return false

	if is_move_action(entry.action):
		var target_tile: MapTile = get_next_target_tile(from_tile, entry)
		if !map.inventory.has_item(target_tile.enter_item_cost):
			return false

	if entry.action == Schedule.Action.SYNC:
		return false # Handled by the pawn manager

	return true

func _on_tile_replaced(old_tile: MapTile, _new_tile: MapTile) -> void:
	map_datas[old_tile.map_data.index].invalidate_cached_paths(map, old_tile.map_data, next_action)
