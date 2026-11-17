class_name PlayArea

extends Control

@export var PAWN_SCENE: PackedScene

signal toggled_pause(paused: bool)
signal action_added(entry: ScheduleEntry)

var pawns: Array[Pawn] = []
var map: MapManager = null
var is_active := true
var inventory: Inventory = null
var ticking: Main.Ticking = null

func _ready() -> void:
	map = $MapManager
	create_pawn()
	create_pawn()
	create_pawn()
	create_pawn()
	create_pawn()
	create_pawn()
	create_pawn()
	start_loop()

func tick(energy_per_tick: int) -> void:
	if is_active:
		for pawn in pawns:
			pawn.tick(energy_per_tick)

func start_loop() -> void:
	for pawn in pawns:
		pawn.restart(map)

func restart_loop() -> void:
	map.restart_loop()
	start_loop()

func create_pawn() -> void:
	var pawn = PAWN_SCENE.instantiate() as Pawn
	pawns.push_back(pawn)
	add_child(pawn)
	pawn.restart(map)
	pawn.set_color_index(pawns.size() - 1)
	pawn.schedule.action_added.connect(_on_action_added)

func is_any_pawn_acting() -> bool:
	for pawn in pawns:
		if pawn.is_acting():
			return true
	
	return false

func is_action_legal(target_tile: MapTile, entry: ScheduleEntry) -> bool:
	if ScheduleEntry.is_move_action(entry.action):
		return target_tile.is_traverisble()
	elif entry.action == ScheduleEntry.Action.INTERACT:
		if not target_tile.can_interact():
			return false
		return inventory.has_item(target_tile.interaction_item)
	
	return true

func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("pause"):
		is_active = !is_active
		toggled_pause.emit(!is_active)

func _on_action_added(entry: ScheduleEntry, _index: int) -> void:
	action_added.emit(entry)
