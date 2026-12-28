class_name PlayArea

extends Control

const ScheduleEntryData = Schedule.ScheduleEntryData

@export var pawn_manager: PawnManager
@export var inventory: Inventory
@export var map: MapManager
@export var main: Main
@export var viewport_container: SubViewportContainer
@export var destination_indicator: Control
@export var destination_path_drawer: DestinationIndicator

signal tile_selected(tile: MapTile)

var ticking: Main.Ticking = null
var selected_tile: MapTile = null

func finish_game_startup() -> void:
	map.replaced_tile.connect(_on_replaced_tile)

	map.inventory = inventory
	map.finish_game_startup()
	map.viewed_map_set.connect(_on_viewed_map_set)
	main.schedule_view_updated.connect(_set_destination_from_schedule)
	main.schedule_clicked.connect(_set_destination_from_schedule)
	main.post_save_loaded.connect(_on_post_save_loaded)
	pawn_manager.pawn_created.connect(_on_pawn_created)
	pawn_manager.finish_game_startup()
	inventory.render_item_list()
	_hide_destination()
	start_loop()

func tick(energy_per_tick: int) -> void:
	pawn_manager.tick(energy_per_tick)

func start_loop() -> void:
	selected_tile = null
	tile_selected.emit(null)
	$SelectionIndicator.visible = false
	pawn_manager.start_loop()

func restart_loop() -> void:
	map.restart_loop()
	start_loop()

func select_tile(tile: MapTile) -> void:
	selected_tile = tile
	if selected_tile:
		$SelectionIndicator.visible = true
		$SelectionIndicator.position = tile.position - map.get_half_tile_size()
	else:
		$SelectionIndicator.visible = false
	tile_selected.emit(tile)

func _set_destination_from_schedule(schedule: ScheduleView) -> void:
	set_destination(schedule.get_selected_entry())

func set_destination(entry: ScheduleEntry) -> void:
	if not entry:
		_hide_destination()
		return

	var destination = entry.find_destination()
	if destination:
		set_destination_tile(destination)
		_set_destination_path(entry.get_view_path())
	else:
		_hide_destination()

func _set_destination_path(path: Array[Vector2i]) -> void:
	var map_data := map.get_viewed_map_data()
	var points: Array[Vector2] = []

	for tile_id in path:
		var pos := map.get_tile(tile_id, map_data).position
		points.append(pos)
	
	destination_path_drawer.setup(points)
	destination_path_drawer.visible = not points.is_empty()

func set_destination_tile(tile: MapTile) -> void:
	destination_indicator.visible = true
	destination_indicator.position = tile.position - map.get_half_tile_size()

func _hide_destination() -> void:
	destination_indicator.visible = false
	destination_path_drawer.visible = false

func _on_replaced_tile(old_tile: MapTile, new_tile: MapTile) -> void:
	if old_tile == selected_tile:
		selected_tile = new_tile

func _on_viewed_map_set(_old_map: int) -> void:
	select_tile(null)

func get_tooltip_anchor(tile: MapTile) -> Rect2:
	var sub_viewport := get_viewport()
	var pos := tile.global_position
	pos -= map.get_half_tile_size() * scale
	var canvas_pos: Vector2 = sub_viewport.get_canvas_transform() * pos
	var screen_pos := viewport_container.get_global_transform() * canvas_pos
	return Rect2(screen_pos, map.get_tile_size() * scale)

func _on_pawn_created(pawn: Pawn) -> void:
	pawn.schedule.action_added.connect(_on_action_added)

func _on_action_added(action: ScheduleEntryData) -> void:
	if action.action == Schedule.Action.PATHFIND:
		# Deferred since if we're editing multiple schedules, this would cause only the first to get edited
		call_deferred("select_tile", null)

func to_json_data() -> Dictionary:
	var dict = {
		"map": map.to_json_data(),
		"pawn_manager": pawn_manager.to_json_data(),
	}

	return dict

func from_json_data(data: Dictionary) -> void:
	map.from_json_data(data["map"])
	pawn_manager.from_json_data(data["pawn_manager"])

func _on_post_save_loaded() -> void:
	var schedules := main.get_selected_schedules()
	if not schedules.is_empty():
		_set_destination_from_schedule(schedules[0])
