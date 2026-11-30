class_name PlayArea

extends Control

@export var pawn_manager: PawnManager
@export var inventory: Inventory
@export var map: MapManager
@export var main: Main

signal action_added(entry: ScheduleEntry)

var ticking: Main.Ticking = null
var selected_tile: MapTile = null

func _ready() -> void:
	map.replaced_tile.connect(_on_replaced_tile)
	pawn_manager.pawn_created.connect(_on_pawn_created)
	start_loop()

func tick(energy_per_tick: int) -> void:
	pawn_manager.tick(energy_per_tick)

func start_loop() -> void:
	selected_tile = null
	$SelectionIndicator.visible = false
	$DestinationIndicator.visible = false
	pawn_manager.start_loop()

func restart_loop() -> void:
	map.restart_loop()
	start_loop()

func _on_action_added(entry: ScheduleEntry, _index: int) -> void:
	set_destination(entry)
	action_added.emit(entry)

func _on_pawn_created(pawn: Pawn, _index: int) -> void:
	pawn.schedule.action_added.connect(_on_action_added)

func select_tile(tile: MapTile) -> void:
	selected_tile = tile
	if selected_tile:
		$SelectionIndicator.visible = true
		$SelectionIndicator.position = tile.position - map.get_half_tile_size()
	else:
		$SelectionIndicator.visible = false

func set_destination(entry: ScheduleEntry) -> void:
	var destination = entry.schedule.find_destination(entry)
	if destination:
		$DestinationIndicator.visible = true
		$DestinationIndicator.position = destination.position - map.get_half_tile_size()

func _on_replaced_tile(old_tile: MapTile, new_tile: MapTile) -> void:
	if old_tile == selected_tile:
		selected_tile = new_tile

func to_json_data() -> Dictionary:
	var dict = {
		"map": map.to_json_data(),
		"pawn_manager": pawn_manager.to_json_data(),
	}

	return dict

func from_json_data(data: Dictionary) -> void:
	map.from_json_data(data["map"])
	pawn_manager.from_json_data(data["pawn_manager"])
