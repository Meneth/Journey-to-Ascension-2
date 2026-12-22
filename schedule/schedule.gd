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
	MANA_CRYSTAL,
	GATHER_AMBIENT_ENERGY,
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

class ScheduleLogEntryData:
	var type: ScheduleLogEntryType
	var energy_use: int

class ExecutedActionData extends ScheduleEntryData:
	var cost: int = 0
	var matching_entry: ScheduleEntryData = null

class ScheduleEntryData:
	var action: Action = Action.UP
	var target_tile: Vector2i = Vector2i.MIN
	
	func copy() -> ScheduleEntryData:
		var ret := ScheduleEntryData.new()
		ret.action = action
		ret.target_tile = target_tile
		return ret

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

var map_datas: Array[MapData] = []
var next_action: int = 0
var last_action_started: int = -1
var progress_towards_next_solo_action: int = 0
var pawn: Pawn = null
var map: MapManager = null
var main: Main = null
var selected_index: int = -1: set = _set_selected_index
var skip_tick: bool = false

signal action_added(action: ScheduleEntryData, index: int)
signal action_removed(index: int)
signal action_completed(action: ScheduleEntryData)
signal action_started(action: ScheduleEntryData)
signal actions_replaced()
signal shared_action_completed(action: ScheduleEntryData, tile: MapTile, pawn: Pawn, cost: int)
signal combat_tick(tile: MapTile, pawn: Pawn)
signal healing_tick(amount: int)
signal log_updated()

func _ready() -> void:
	for i in range(MapManager.MAPS.size()):
		map_datas.push_back(MapData.new())
	pawn.pawn_manager.shared_action_completed.connect(_on_shared_action_completed)
	main.ui_action_triggered.connect(_on_ui_action_triggered)
	map.went_to_next_map.connect(_on_went_to_next_map)
	map.viewed_map_set.connect(_on_viewed_map_set)

func tick(energy_per_tick: int) -> void:
	if skip_tick:
		skip_tick = false
		return

	_skip_illegal_actions()

	if not is_active():
		_add_to_log(ScheduleLogEntryType.OUT_OF_ACTIONS, energy_per_tick)
		return

	var action_entry := get_active_actions()[next_action]
	if not pawn.is_action_executable(pawn.tile, action_entry):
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
		set_progress(get_progress() + energy_per_tick)
		healing_tick.emit(tile.healing)
		return

	var progress := get_progress()
	progress += energy_per_tick
	
	var cost: int = pawn.calc_action_cost(action_entry, tile)
	var finished := progress >= cost
	set_progress(progress)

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
	if entry.action == Action.INTERACT:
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

	while next_action < get_active_actions().size() and not pawn.is_action_legal(pawn.tile, get_active_actions()[next_action]):
		next_action += 1

func complete_action(tile: MapTile):
	var action_entry := get_active_actions()[next_action]
	var cost := get_progress()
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
		if pawn.is_action_legal(pawn.tile, action):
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
			var path := map.get_path_between(from_tile, map.get_tile(entry.target_tile, map_data))
			if final_destination:
				var target = path[-1] if not path.is_empty() else from_tile.tile_pos
				target_tile = map.get_tile(target, map_data)
			elif path.size() > 1:
				target_tile = map.get_tile(path[1], map_data)
		_:
			target_tile = from_tile
	
	return target_tile

func get_next_target_tile(from_tile: MapTile, entry: ScheduleEntryData) -> MapTile:
	return _get_target_tile_internal(from_tile, entry, false)

# Note that unlike get_next_target_tile, this checks the move is legal
func get_final_target_tile(from_tile: MapTile, entry: ScheduleEntryData) -> MapTile:
	if not pawn.is_action_legal(from_tile, entry):
		return from_tile
	
	return _get_target_tile_internal(from_tile, entry, true)

func should_repeat_action(entry: ScheduleEntryData) -> bool:
	match entry.action:
		Action.INTERACT:
			var target_tile = get_next_target_tile(pawn.tile, entry)
			return target_tile.type == MapTile.TileType.MANA_CRYSTAL
		Action.INTERACT_REPEATEDLY:
			return pawn.is_action_executable(pawn.tile, entry)
		Action.PATHFIND:
			return get_next_target_tile(pawn.tile, entry) != null
	
	return false

func _erase_at(index: int, action_modifier: bool, erase_leftwards: bool) -> void:
	if erase_leftwards and not action_modifier:
		index -= 1
	var max_index = get_viewed_actions().size() - 1
	if action_modifier and erase_leftwards:
		max_index += 1
	if index < 0 or index > max_index:
		return
	
	if action_modifier:
		var actions := get_viewed_actions()
		if erase_leftwards:
			actions = actions.slice(index)
			next_action = max(0, next_action - index)
			selected_index = max(0, selected_index - index)
			last_action_started = max(-1, last_action_started - index)
		else:
			actions = actions.slice(0, index)
			next_action = min(actions.size(), next_action)
			selected_index = min(actions.size(), selected_index)
			last_action_started = min(actions.size() - 1, last_action_started)
		get_viewed_map_data().actions = actions
		actions_replaced.emit()
	else:
		get_viewed_actions().remove_at(index)
		if next_action > index:
			next_action -= 1
		if last_action_started > index:
			last_action_started -= 1
		if selected_index > index:
			selected_index -= 1
		action_removed.emit(index)

func _clear_active_schedule() -> void:
	get_viewed_actions().clear()
	selected_index = 0
	_reset_for_new_map()
	actions_replaced.emit()

func _on_ui_action_triggered(action: UiAction) -> void:
	match action:
		UiAction.LEFT:
			add_action(Action.LEFT)
		UiAction.RIGHT:
			add_action(Action.RIGHT)
		UiAction.UP:
			add_action(Action.UP)
		UiAction.DOWN:
			add_action(Action.DOWN)
		UiAction.INTERACT:
			var interaction := Action.INTERACT_REPEATEDLY if Input.is_action_pressed("action_modifier") else Action.INTERACT
			add_action(interaction)
		UiAction.PATHFIND:
			add_action(Action.PATHFIND)
		UiAction.SYNC:
			add_action(Action.SYNC)
		UiAction.TRIGGER_PAUSE:
			add_action(Action.TRIGGER_PAUSE)
		UiAction.ERASE:
			_erase_at(selected_index, Input.is_action_pressed("action_modifier"), true)
		UiAction.ERASE_NEXT:
			_erase_at(selected_index, Input.is_action_pressed("action_modifier"), false)
		UiAction.CLEAR_SCHEDULE:
			if selected_index >= 0:
				_clear_active_schedule()

func _add_action(action: Action, tile_pos: Vector2i) -> void:
	var entry := ScheduleEntryData.new()
	entry.action = action
	entry.target_tile = tile_pos

	get_viewed_actions().insert(selected_index, entry)

	var old_selection = selected_index
	if selected_index < next_action:
		next_action += 1
	if selected_index < last_action_started:
		last_action_started += 1
	selected_index += 1
	action_added.emit(entry, old_selection)

func add_action(action: Action) -> void:
	if selected_index < 0:
		return

	var target_tile = Vector2i.MIN

	if action == Action.PATHFIND and not Engine.is_editor_hint():
		var tile = pawn.map.play_area.selected_tile
		if not tile:
			return
		target_tile = tile.tile_pos

	_add_action(action, target_tile)

func is_active() -> bool:
	return has_pending_action()

func is_syncing() -> bool:
	return next_action < get_active_actions().size() and get_active_actions()[next_action].action == Action.SYNC

func restart() -> void:
	_reset_for_new_map()
	for map_data in map_datas:
		map_data.action_log.clear()
		map_data.actions_executed.clear()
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

func set_progress(progress: int) -> void:
	var entry := get_active_actions()[next_action]
	var tile := get_next_target_tile(pawn.tile, entry)
	var shared_task := is_shared_task(entry, tile)
	if shared_task:
		tile.action_progress = progress
	else:
		progress_towards_next_solo_action = progress

func get_progress() -> int:
	if not has_actions_left():
		return 0

	var entry := get_active_actions()[next_action]
	var tile := get_next_target_tile(pawn.tile, entry)
	if not tile:
		return 0
	var shared_task := is_shared_task(entry, tile)
	var progress: int = tile.action_progress if shared_task else progress_towards_next_solo_action
	return progress

func _calc_pathfinding_progress() -> float:
	var entry := get_active_actions()[next_action]
	var previous_tile := _find_executed_entries_destination()
	var map_data := previous_tile.map_data
	var path := map.get_path_between(previous_tile, map.get_tile(entry.target_tile, map_data))
	var energy_used := get_progress()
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

func get_view_path(entry: ScheduleEntryData) -> Array[Vector2i]:
	if not is_move_action(entry.action):
		return []

	var destination = find_destination(entry)
	var entry_index := get_viewed_actions().find(entry)
	var previous_destination := map.get_viewed_map_data().spawn_location
	if entry_index > 0:
		var previous_entry := get_viewed_actions()[entry_index - 1]
		previous_destination = find_destination(previous_entry)

	if destination == previous_destination:
		return []
	
	if entry.action == Action.PATHFIND:
		return map.get_path_between(previous_destination, destination)

	return [previous_destination.tile_pos, destination.tile_pos]

func _calc_healing_progress(tile: MapTile) -> float:
	var progress := get_progress()
	var remaining: int = ceil(float(pawn.get_max_health() - pawn.health) / tile.healing)
	remaining *= main.ticking.energy_per_tick
	return float(progress) / (progress + remaining)

func get_progress_as_percent() -> float:
	var entry := get_active_actions()[next_action]
	if entry.action == Action.PATHFIND:
		return _calc_pathfinding_progress()
	var tile := get_next_target_tile(pawn.tile, entry)
	if entry.action == Action.INTERACT and tile.type == MapTile.TileType.HEALING:
		return _calc_healing_progress(tile)

	var progress := get_progress()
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

func is_selected() -> bool:
	return selected_index >= 0

func calc_log_total_cost() -> int:
	var cost := 0
	for entry in _get_active_map_data().action_log:
		cost += entry.energy_use
	
	return cost

func _on_went_to_next_map() -> void:
	_reset_for_new_map()

func _on_viewed_map_set(old_map: int) -> void:
	if old_map == map.viewed_map:
		return
	selected_index = get_viewed_actions().size() if pawn.index == 0 else -1
	actions_replaced.emit()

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
	if pawn:
		selected_index = get_viewed_actions().size() if pawn.index == 0 else -1
	actions_replaced.emit()

func copy_actions_from_schedule(other: Schedule, only_load_final_level: bool, final_level: int = -1) -> void:
	_copy_actions_from_schedule(other, only_load_final_level, final_level, false)

func copy_executed_actions_from_schedule(other: Schedule, only_load_final_level: bool, final_level: int = -1) -> void:
	_copy_actions_from_schedule(other, only_load_final_level, final_level, true)

func _set_selected_index(index: int) -> void:
	selected_index = index
	if selected_index > 0:
		map.play_area.set_destination(get_viewed_actions()[selected_index - 1], self)

static func is_move_action(action_: Action) -> bool:
	match action_:
		Action.LEFT, Action.RIGHT, Action.UP, Action.DOWN, Action.PATHFIND:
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
