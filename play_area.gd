class_name PlayArea

extends Control

@export var pawn_scene: PackedScene

var pawn: Pawn = null
var map: Map = null
var schedule_view: ScheduleView = null
var is_active := true

# Called when the node enters the scene tree for the first time.
func _ready() -> void:
	map = $Map
	schedule_view = $ScheduleView
	pawn = pawn_scene.instantiate()
	pawn.set_tile(map.spawn_location)
	add_child(pawn)
	schedule_view.set_schedule(pawn.schedule)

func restart_loop() -> void:
	map.reset()
	pawn.restart(map.spawn_location)

func try_move_to(pawn: Pawn, tile: MapTile) -> void:
	if !tile or !tile.is_traverisble():
		return
	
	pawn.set_tile(tile)

	if tile.replacement_on_entering:
		map.replace_tile(tile, tile.replacement_on_entering)
		pawn.set_tile(map.get_tile(tile.tile_pos))

# Called every frame. 'delta' is the elapsed time since the previous frame.
func _process(delta: float) -> void:
	pass
