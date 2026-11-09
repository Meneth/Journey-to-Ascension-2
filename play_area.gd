class_name PlayArea

extends Control

@export var pawn_scene: PackedScene
const ORIGINAL_MAP_FILE = preload("res://map.tscn")
signal tile_interacted_with()
signal entered_tile(tile: MapTile)
signal toggled_pause(paused: bool)

var pawn_singleton: Pawn = null
var map: Map = null
var schedule_view: ScheduleView = null
var is_active := true
var tile_interact_counts: Dictionary[Vector2i, int] = {}
var inventory: Inventory = null

func _ready() -> void:
	map = $Map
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
	for tile_pos in tile_interact_counts:
		var count := tile_interact_counts[tile_pos]
		var tile := map.get_tile(tile_pos)
		tile.interaction_count = count
	
	pawn_singleton.restart(map)

func restart_loop() -> void:
	var fresh_map = ORIGINAL_MAP_FILE.instantiate()
	add_child(fresh_map)
	move_child(fresh_map, map.get_index())
	map.queue_free()
	map = fresh_map
	start_loop()

func try_move_to(pawn: Pawn, tile: MapTile) -> void:
	if !tile or !tile.is_traverisble():
		return
	
	pawn.set_tile(tile)

	if tile.replacement_on_entering:
		map.replace_tile(tile, tile.replacement_on_entering)
		pawn.set_tile(map.get_tile(tile.tile_pos))
	
	entered_tile.emit(tile)


func interact_with(_pawn: Pawn, tile: MapTile) -> void:
	tile_interact_counts[tile.tile_pos] = tile_interact_counts.get(tile.tile_pos, 0) + 1
	tile_interacted_with.emit(tile)
	map.get_tile(tile.tile_pos).interaction_count += 1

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
