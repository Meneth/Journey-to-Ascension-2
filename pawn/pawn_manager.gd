extends Node2D

class_name PawnManager

const UiAction = ActionButton.UiAction
const ScheduleEntryData = Schedule.ScheduleEntryData

@export var map: MapManager
@export var play_area: PlayArea
@export var PAWN_SCENE: PackedScene

signal toggled_pause(paused: bool)
signal pawn_created(pawn: Pawn, index: int)
signal pawn_count_increased()
signal shared_action_completed(action: ScheduleEntryData, tile: MapTile, pawn: Pawn, cost: int)

var inventory: Inventory

var pawns: Array[Pawn] = []
var pawn_count: int = 1
var is_active := true
var _combat_ticks: Dictionary[MapTile, PawnArray] = {}

class PawnArray:
	var pawns: Array[Pawn] = []

func finish_game_startup() -> void:
	inventory = play_area.inventory
	map.tile_interaction_completed.connect(_on_tile_interacted_with)
	for _i in pawn_count:
		create_pawn()
	play_area.main.ui_action_triggered.connect(_on_ui_action_triggered)
	play_area.main.loop_restarted.connect(_on_loop_restarted)

func start_loop() -> void:
	while pawns.size() < pawn_count:
		create_pawn()

	for pawn in pawns:
		pawn.restart(play_area.inventory.calc_max_health())

func tick(energy_per_tick: int) -> void:
	if not is_active:
		return

	_handle_sync_actions()
	_handle_pause_actions()
	for pawn in pawns:
		pawn.tick(energy_per_tick)
	_handle_combat()

	var log_cost := pawns[0].schedule.calc_log_total_cost()
	for pawn in pawns:
		assert(pawn.schedule.calc_log_total_cost() == log_cost, "Logs out of sync")

func _handle_combat() -> void:
	for tile in _combat_ticks.keys():
		var fighters := _combat_ticks[tile]
		var num_fighters := fighters.pawns.size()
		var total_strength := play_area.inventory.calc_strength() * num_fighters
		total_strength -= tile.defense * num_fighters
		total_strength = max(0, total_strength)
		tile.action_progress += total_strength
		if tile.action_progress >= tile.enter_cost:
			for pawn in fighters.pawns:
				pawn.schedule.complete_action(tile)
		else:
			var enemy_strength: int = max(0, tile.strength - inventory.calc_defense())
			for pawn in fighters.pawns:
				pawn.take_damage(float(enemy_strength) / fighters.pawns.size())

	_combat_ticks.clear()

func _can_sync_be_executed() -> bool:
	for pawn in pawns:
		if not pawn.is_alive():
			continue
		if not pawn.schedule.has_actions_left():
			return false
		if pawn.schedule.get_next_action().action != Schedule.Action.SYNC:
			return false
	
	return true

func _handle_sync_actions() -> void:
	if not _can_sync_be_executed():
		return
	
	for pawn in pawns:
		pawn.schedule.complete_action(pawn.tile)

func _handle_pause_actions() -> void:
	for pawn in pawns:
		if not pawn.schedule.has_actions_left():
			continue
		if pawn.schedule.get_next_action().action != Schedule.Action.TRIGGER_PAUSE:
			continue
		pawn.schedule.complete_action(pawn.tile)

func create_pawn() -> void:
	var pawn = PAWN_SCENE.instantiate() as Pawn
	pawn.pawn_manager = self
	pawn.main = play_area.main
	pawns.push_back(pawn)
	pawn.map = map
	add_child(pawn)
	pawn.restart(play_area.inventory.calc_max_health())
	pawn.set_index(pawns.size() - 1)
	pawn.schedule.shared_action_completed.connect(_on_shared_action_completed)
	pawn.schedule.action_completed.connect(_on_action_completed)
	pawn.schedule.combat_tick.connect(_on_combat_tick)
	pawn_created.emit(pawn, pawns.size() - 1)

func is_any_pawn_acting() -> bool:
	if not is_active:
		return false

	if _can_sync_be_executed():
		return true

	for pawn in pawns:
		if pawn.get_state() == Pawn.State.ACTING:
			return true
	
	for pawn in pawns:
		var state := pawn.get_state()
		if state != Pawn.State.WAITING:
			return true # We can't *all* be waiting

	return false

func is_every_pawn_acting() -> bool:
	if not is_any_pawn_acting():
		return false

	if not is_active:
		return false

	for pawn in pawns:
		var state := pawn.get_state()
		if state == Pawn.State.OUT_OF_ACTIONS:
			return false

	return true

func _on_ui_action_triggered(action: UiAction) -> void:
	if action == UiAction.PAUSE || action == UiAction.UNPAUSE:
		_set_paused(is_active)

func _set_paused(value: bool) -> void:
	is_active = !value
	toggled_pause.emit(value)

func _on_tile_interacted_with(tile: MapTile) -> void:
	if tile.type == MapTile.TileType.PAWN_SPAWNER:
		pawn_count += 1
		pawn_count_increased.emit()

func _on_shared_action_completed(action: ScheduleEntryData, tile: MapTile, pawn: Pawn, cost: int) -> void:
	shared_action_completed.emit(action, tile, pawn, cost)

func _on_action_completed(action: ScheduleEntryData) -> void:
	if action.action == Schedule.Action.TRIGGER_PAUSE:
		_set_paused(true)

func _on_combat_tick(tile: MapTile, pawn: Pawn) -> void:
	var fighters: PawnArray = _combat_ticks.get(tile, PawnArray.new())
	fighters.pawns.append(pawn)
	_combat_ticks[tile] = fighters

func to_json_data() -> Dictionary:
	var serialized_pawns: Array[Dictionary] = []
	for pawn in pawns:
		serialized_pawns.push_back(pawn.to_json_data())

	var dict = {
		"pawns": serialized_pawns,
		"is_active": is_active,
		"pawn_count": pawn_count,
	}

	return dict

func from_json_data(data: Dictionary) -> void:
	pawn_count = data["pawn_count"]
	pawns.clear()
	for pawn in get_children():
		pawn.queue_free()
	for pawn_data in data["pawns"]:
		create_pawn()
		pawns[pawns.size() - 1].from_json_data(pawn_data)
	is_active = data["is_active"]

func is_action_legal(target_tile: MapTile, entry: ScheduleEntryData) -> bool:
	if Schedule.is_move_action(entry.action):
		return target_tile.is_traverisble()
	elif Schedule.is_interaction(entry.action):
		if not target_tile.is_interactible():
			return false
		if not inventory.can_get_more_of_item(target_tile.interaction_item_produced):
			return false
	
	return true

func is_action_executable(target_tile: MapTile, entry: ScheduleEntryData) -> bool:
	if not is_action_legal(target_tile, entry):
		return false
	
	if Schedule.is_interaction(entry.action):
		var item_count = target_tile.calc_interaction_item_count()
		if play_area.inventory.get_item_count(target_tile.interaction_item) < item_count:
			return false

	if Schedule.is_move_action(entry.action) and target_tile.enter_item_cost != Inventory.Item.NONE:
		if !play_area.inventory.has_item(target_tile.enter_item_cost):
			return false

	if entry.action == Schedule.Action.SYNC:
		return false # Handled by the pawn manager

	return true

func get_pawns_in_tile(tile: MapTile) -> Array[Pawn]:
	var ret: Array[Pawn] = []
	for pawn in pawns:
		if pawn.tile == tile:
			ret.append(pawn)

	return ret

func _on_loop_restarted() -> void:
	_set_paused(true)
