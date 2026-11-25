class_name PlayArea

extends Control

@export var PAWN_SCENE: PackedScene

signal toggled_pause(paused: bool)
signal action_added(entry: ScheduleEntry)
signal pawn_created(pawn: Pawn, index: int)
signal shared_action_completed(action: ScheduleEntry, tile: MapTile, pawn: Pawn)

var pawns: Array[Pawn] = []
var map: MapManager = null
var is_active := true
var inventory: Inventory = null
var ticking: Main.Ticking = null
var pawn_count: int = 1
var selected_tile: MapTile = null

func _ready() -> void:
	map = $MapManager
	map.tile_interacted_with.connect(_on_tile_interacted_with)
	map.replaced_tile.connect(_on_replaced_tile)
	for _i in pawn_count:
		create_pawn()
	start_loop()

func tick(energy_per_tick: int) -> void:
	if is_active:
		for pawn in pawns:
			pawn.tick(energy_per_tick)

func start_loop() -> void:
	selected_tile = null
	$SelectionIndicator.visible = false
	$DestinationIndicator.visible = false
	for pawn in pawns:
		pawn.restart(map)

func restart_loop() -> void:
	map.restart_loop()
	start_loop()

func create_pawn() -> void:
	var pawn = PAWN_SCENE.instantiate() as Pawn
	pawn.play_area = self
	pawns.push_back(pawn)
	$Pawns.add_child(pawn)
	pawn.restart(map)
	pawn.set_color_index(pawns.size() - 1)
	pawn.schedule.action_added.connect(_on_action_added)
	pawn.schedule.shared_action_completed.connect(_on_shared_action_completed)
	pawn_created.emit(pawn, pawns.size() - 1)

func is_any_pawn_acting() -> bool:
	for pawn in pawns:
		if pawn.is_acting():
			return true
	
	return false

func is_action_legal(target_tile: MapTile, entry: ScheduleEntry) -> bool:
	if ScheduleEntry.is_move_action(entry.action):
		return target_tile.is_traverisble()
	elif entry.action == ScheduleEntry.Action.INTERACT:
		if not target_tile.is_interactible():
			return false
	
	return true

func is_action_executable(target_tile: MapTile, entry: ScheduleEntry) -> bool:
	if not is_action_legal(target_tile, entry):
		return false
	
	if entry.action == ScheduleEntry.Action.INTERACT:
		var item_count = target_tile.calc_interaction_item_count()
		return inventory.get_item_count(target_tile.interaction_item) >= item_count

	return true

func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("pause"):
		is_active = !is_active
		toggled_pause.emit(!is_active)

func _on_action_added(entry: ScheduleEntry, _index: int) -> void:
	set_destination(entry)
	action_added.emit(entry)

func _on_tile_interacted_with(tile: MapTile) -> void:
	if tile.spawn_pawn:
		pawn_count += 1
		create_pawn()

func _on_shared_action_completed(action: ScheduleEntry, tile: MapTile, pawn: Pawn) -> void:
	shared_action_completed.emit(action, tile, pawn)

func select_tile(tile: MapTile) -> void:
	selected_tile = tile
	if selected_tile:
		$SelectionIndicator.visible = true
		$SelectionIndicator.position = tile.position - map.get_tile_size() / 2.0
	else:
		$SelectionIndicator.visible = false

func set_destination(entry: ScheduleEntry) -> void:
	var destination = entry.schedule.find_destination(entry)
	if destination:
		$DestinationIndicator.visible = true
		$DestinationIndicator.position = destination.position - map.get_tile_size() / 2.0

func _on_replaced_tile(old_tile: MapTile, new_tile: MapTile) -> void:
	if old_tile == selected_tile:
		selected_tile = new_tile

func to_json_data() -> Dictionary:
	var serialized_pawns: Array[Dictionary] = []
	for pawn in pawns:
		serialized_pawns.push_back(pawn.to_json_data())

	var dict = {
		"pawns": serialized_pawns,
		"map": map.to_json_data(),
		"is_active": is_active,
		"pawn_count": pawn_count
	}

	return dict

func from_json_data(data: Dictionary) -> void:
	map.from_json_data(data["map"])

	pawns.clear()
	for pawn in $Pawns.get_children():
		pawn.queue_free()
	for pawn_data in data["pawns"]:
		create_pawn()
		pawns[pawns.size() - 1].from_json_data(pawn_data)
	is_active = data["is_active"]
	pawn_count = data["pawn_count"]
