class_name PlayArea

extends Control

@export var pawn_scene: PackedScene
const ORIGINAL_MAP_FILE = preload("res://map.tscn")
signal mana_tile_interacted_with()

var pawn: Pawn = null
var map: Map = null
var schedule_view: ScheduleView = null
var is_active := true
var tile_interact_counts: Dictionary[Vector2i, int] = {}

# Called when the node enters the scene tree for the first time.
func _ready() -> void:
	map = $Map
	schedule_view = $ScheduleView
	pawn = pawn_scene.instantiate()
	add_child(pawn)
	pawn.restart(map)
	schedule_view.set_schedule(pawn.schedule)

func restart_loop() -> void:
	var fresh_map = ORIGINAL_MAP_FILE.instantiate()
	add_child(fresh_map)
	move_child(fresh_map, map.get_index())
	map.queue_free()
	map = fresh_map
	pawn.restart(map)

func try_move_to(pawn: Pawn, tile: MapTile) -> void:
	if !tile or !tile.is_traverisble():
		return
	
	pawn.set_tile(tile)

	if tile.replacement_on_entering:
		map.replace_tile(tile, tile.replacement_on_entering)
		pawn.set_tile(map.get_tile(tile.tile_pos))

func interact_with(pawn: Pawn, tile: MapTile) -> void:
	tile_interact_counts[tile.tile_pos] = tile_interact_counts.get(tile.tile_pos, 0) + 1
	# TODO - Handle future interaction types
	mana_tile_interacted_with.emit()

# Called every frame. 'delta' is the elapsed time since the previous frame.
func _process(delta: float) -> void:
	pass
