@tool
class_name Schedule

extends Node

const ENTRY_SCENE := preload("res://schedule/schedule_entry.tscn")
const UiAction = ActionButton.UiAction

enum ScheduleLogEntryType {
	MOVE,
	DOOR,
	CHOP,
	MANA_CRYSTAL,
	GATHER_AMBIENT_ENERGY,
	GATHER_WOOD,
	BRIDGE_BUILDING,
	COMBAT,
	MAKE_EQUIPMENT,
	MAKE_CONSUMABLE,
	GENERATE_MANA,
	INTERACT,
	WAIT,
}

class ScheduleLogEntry:
	var type: ScheduleLogEntryType
	var energy_use: int

var actions: Array[ScheduleEntry] = []
var action_log: Array[ScheduleLogEntry] = []
var next_action: int = 0
var progress_towards_next_solo_action: int = 0
var pawn: Pawn = null
var map: MapManager = null
var main: Main = null
var selected_index: int = -1

signal action_added(action: ScheduleEntry, index: int)
signal action_removed(index: int)
signal action_completed(action: ScheduleEntry)
signal shared_action_completed(action: ScheduleEntry, tile: MapTile, pawn: Pawn)
signal combat_tick(tile: MapTile, pawn: Pawn)
signal log_updated()

func _ready() -> void:
	pawn.pawn_manager.shared_action_completed.connect(_on_shared_action_completed)
	main.ui_action_triggered.connect(_on_ui_action_triggered)

func tick(energy_per_tick: int) -> void:
	_skip_illegal_actions()

	if not is_active() or is_syncing():
		_add_to_log(ScheduleLogEntryType.WAIT, energy_per_tick)
		return

	var action_entry := actions[next_action]
	var tile := get_next_target_tile(pawn.tile, action_entry)
	if action_entry.action == ScheduleEntry.Action.INTERACT:
		_add_to_log(tile.interaction_log_entry, energy_per_tick)
	else:
		_add_to_log(tile.log_entry, energy_per_tick)

	if tile.is_combat():
		combat_tick.emit(tile, pawn)
		return

	var progress := get_progress()
	progress += energy_per_tick
	
	var cost: int = pawn.calc_action_cost(action_entry)
	var finished := progress >= cost
	set_progress(progress)

	if finished:
		complete_action()

func _add_to_log(type: ScheduleLogEntryType, energy: int) -> void:
	if action_log.is_empty() or action_log[-1].type != type:
		action_log.push_back(ScheduleLogEntry.new())
		action_log[-1].type = type
	
	var entry := action_log[-1]
	entry.energy_use += energy
	log_updated.emit()

func _skip_illegal_actions() -> void:
	if not has_actions_left():
		return

	var action_entry := actions[next_action]
	while not pawn.is_action_legal(pawn.tile, action_entry) and next_action < actions.size():
		next_action += 1
		action_entry = actions[next_action]

func complete_action():
	var action_entry := actions[next_action]
	var tile := get_next_target_tile(pawn.tile, action_entry)
	_complete_action_affect_only_schedule(action_entry)
	action_completed.emit(action_entry)
	if is_shared_task(action_entry, tile):
		shared_action_completed.emit(action_entry, tile, pawn)

func _complete_action_affect_only_schedule(entry: ScheduleEntry) -> void:
	if !should_repeat_action(entry):
		next_action += 1
	
	var tile := get_next_target_tile(pawn.tile, entry)
	if not is_shared_task(entry, tile):
		progress_towards_next_solo_action -= pawn.calc_action_cost(entry)


func has_pending_action() -> bool:
	for i in range(next_action, actions.size()):
		var action := actions[i]
		if pawn.is_action_legal(pawn.tile, action):
			return pawn.is_action_executable(pawn.tile, action) or action.action == ScheduleEntry.Action.SYNC

	return false

func get_next_action() -> ScheduleEntry:
	assert(has_actions_left(), "Trying to get action when there's no next one")
	return actions[next_action]

func has_actions_left() -> bool:
	return next_action < actions.size()

func _get_target_tile_internal(from_tile: MapTile, entry: ScheduleEntry, final_destination: bool) -> MapTile:
	var target_tile: MapTile = null
	match entry.action:
		ScheduleEntry.Action.LEFT:
			target_tile = map.get_tile(from_tile.tile_pos + Vector2i(-1, 0))
		ScheduleEntry.Action.RIGHT:
			target_tile = map.get_tile(from_tile.tile_pos + Vector2i(1, 0))
		ScheduleEntry.Action.UP:
			target_tile = map.get_tile(from_tile.tile_pos + Vector2i(0, -1))
		ScheduleEntry.Action.DOWN:
			target_tile = map.get_tile(from_tile.tile_pos + Vector2i(0, 1))
		ScheduleEntry.Action.PATHFIND:
			var path := map.get_path_between(from_tile, map.get_tile(entry.target_tile))
			if final_destination:
				var target = path[path.size() - 1] if not path.is_empty() else from_tile.position
				target_tile = map.get_tile_from_local_pos(target)
			elif path.size() > 1:
				target_tile = map.get_tile_from_local_pos(path[1])
		_:
			target_tile = from_tile
	
	return target_tile

func get_next_target_tile(from_tile: MapTile, entry: ScheduleEntry) -> MapTile:
	return _get_target_tile_internal(from_tile, entry, false)

func get_final_target_tile(from_tile: MapTile, entry: ScheduleEntry) -> MapTile:
	return _get_target_tile_internal(from_tile, entry, true)

func should_repeat_action(entry: ScheduleEntry) -> bool:
	match entry.action:
		ScheduleEntry.Action.INTERACT:
			var target_tile = get_next_target_tile(pawn.tile, entry)
			return target_tile.repeat_interaction
		ScheduleEntry.Action.PATHFIND:
			return get_next_target_tile(pawn.tile, entry) != null
	
	return false

func _erase_at(index: int) -> void:
	if index < 0 or index >= actions.size():
		return

	actions.remove_at(index)
	if next_action > index:
		next_action -= 1
	if selected_index > index:
		selected_index -= 1
	action_removed.emit(index)

func _on_ui_action_triggered(action: UiAction) -> void:
	match action:
		UiAction.LEFT:
			add_action(ScheduleEntry.Action.LEFT)
		UiAction.RIGHT:
			add_action(ScheduleEntry.Action.RIGHT)
		UiAction.UP:
			add_action(ScheduleEntry.Action.UP)
		UiAction.DOWN:
			add_action(ScheduleEntry.Action.DOWN)
		UiAction.INTERACT:
			add_action(ScheduleEntry.Action.INTERACT)
		UiAction.PATHFIND:
			add_action(ScheduleEntry.Action.PATHFIND)
		UiAction.SYNC:
			add_action(ScheduleEntry.Action.SYNC)


func _unhandled_input(event: InputEvent) -> void:
	if selected_index < 0:
		return

	if event.is_action_pressed("erase", true):
		_erase_at(selected_index - 1)
	if event.is_action_pressed("erase_next", true):
		_erase_at(selected_index)

func _add_action(action: ScheduleEntry.Action, tile_pos: Vector2i) -> void:
	var entry: ScheduleEntry = ENTRY_SCENE.instantiate() as ScheduleEntry
	entry.action = action
	entry.schedule = self
	entry.target_tile = tile_pos

	actions.insert(selected_index, entry)

	var old_selection = selected_index
	if selected_index < next_action:
		next_action += 1
	selected_index += 1
	action_added.emit(entry, old_selection)

func add_action(action: ScheduleEntry.Action) -> void:
	if selected_index < 0:
		return

	var target_tile = Vector2i.MIN

	if action == ScheduleEntry.Action.PATHFIND and not Engine.is_editor_hint():
		var tile = pawn.map.play_area.selected_tile
		if not tile:
			return
		target_tile = tile.tile_pos

	_add_action(action, target_tile)

func is_active() -> bool:
	return has_pending_action() or is_syncing()

func is_syncing() -> bool:
	return next_action < actions.size() and actions[next_action].action == ScheduleEntry.Action.SYNC

func restart(new_map: MapManager) -> void:
	next_action = 0
	progress_towards_next_solo_action = 0
	map = new_map
	action_log.clear()
	log_updated.emit()

func find_destination(destination_entry: ScheduleEntry) -> MapTile:
	var tile := map.spawn_location

	for entry in actions:
		if not pawn.is_action_legal(tile, entry):
			continue
		tile = get_final_target_tile(tile, entry)

		if entry == destination_entry:
			for i in range(entry.amount - 1):
				tile = get_final_target_tile(tile, entry)
			break

		if map.is_tile_in_fow(tile):
			break

	return tile

func is_shared_task(entry: ScheduleEntry, tile: MapTile) -> bool:
	if ScheduleEntry.is_move_action(entry.action):
		return tile.is_move_progress_shared()
	if entry.action == ScheduleEntry.Action.SYNC:
		return false
	return true

func set_progress(progress: int) -> void:
	var entry := actions[next_action]
	var tile := get_next_target_tile(pawn.tile, entry)
	var shared_task := is_shared_task(entry, tile)
	if shared_task:
		tile.action_progress = progress
	else:
		progress_towards_next_solo_action = progress

func get_progress() -> int:
	var entry := actions[next_action]
	var tile := get_next_target_tile(pawn.tile, entry)
	var shared_task := is_shared_task(entry, tile)
	var progress: int = tile.action_progress if shared_task else progress_towards_next_solo_action
	return progress

func _on_shared_action_completed(action: ScheduleEntry, tile: MapTile, other_pawn: Pawn) -> void:
	if pawn == other_pawn:
		return
	
	if not has_actions_left():
		return

	var our_action := actions[next_action]
	var our_target_tile := get_next_target_tile(pawn.tile, our_action)

	if tile != our_target_tile:
		return

	if not ScheduleEntry.is_same_kind_of_action(action.action, our_action.action):
		return
	
	_complete_action_affect_only_schedule(our_action)

	# All other actions will have had their effects applied from the first pawn
	if ScheduleEntry.is_move_action(action.action):
		action_completed.emit(our_action)

func to_json_data() -> Dictionary:
	var serialized_entries: Array[Dictionary] = []
	for entry in actions:
		serialized_entries.push_back({"action": entry.action, "target_tile": entry.target_tile})

	var dict = {
		"actions": serialized_entries
	}

	return dict

func from_json_data(data: Dictionary) -> void:
	selected_index = 0 # Ensure adding actions doesn't error
	for entry in data["actions"]:
		_add_action(entry["action"], str_to_var("Vector2i" + entry["target_tile"]))
	
	selected_index = -1
