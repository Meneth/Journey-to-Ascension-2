class_name PlayArea

extends Control

@export var pawn_scene: PackedScene
signal toggled_pause(paused: bool)

var pawn_singleton: Pawn = null
var map: Map = null
var schedule_view: ScheduleView = null
var is_active := true
var inventory: Inventory = null

func _ready() -> void:
	map = $MapManager
	schedule_view = $ScheduleView
	pawn_singleton = pawn_scene.instantiate()
	add_child(pawn_singleton)
	pawn_singleton.restart(map)
	schedule_view.set_schedule(pawn_singleton.schedule)
	start_loop()

func tick(energy_per_tick: int) -> void:
	if is_active:
		pawn_singleton.tick(energy_per_tick)

func start_loop() -> void:
	pawn_singleton.restart(map)

func restart_loop() -> void:
	map.restart_loop()
	start_loop()

func is_action_legal(target_tile: MapTile, action: ScheduleEntry.Action) -> bool:
	if ScheduleEntry.is_move_action(action):
		return target_tile.is_traverisble()
	elif action == ScheduleEntry.Action.INTERACT:
		if not target_tile.can_interact():
			return false
		return inventory.has_item(target_tile.interaction_item)
	
	return true

func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("pause"):
		is_active = !is_active
		toggled_pause.emit(!is_active)
