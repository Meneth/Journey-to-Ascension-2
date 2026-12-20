extends Control

class_name LevelButton

@export var path_dropdown: VBoxContainer
@export var button: GenericButton
@export var tooltip: PanelContainer
@export var LEVEL_PATH_SCENE: PackedScene

var map: MapManager
var map_data: MapManager.MapData
var skip_hover_check = false

func _process(_delta: float) -> void:
	if skip_hover_check:
		skip_hover_check = false
		return

	if tooltip.visible:
		var hovered := get_viewport().gui_get_hovered_control()
		if hovered == null or not is_ancestor_of(hovered):
			tooltip.visible = false

func _ready() -> void:
	if not map:
		return

	map.viewed_map_set.connect(_on_viewed_map_set)
	button.pressed.connect(_on_level_tab_pressed)
	tooltip.top_level = true
	tooltip.visible = false
	button.mouse_entered.connect(_on_mouse_entered_button)
	map.portal_path_deleted.connect(_on_path_deleted)
	_on_viewed_map_set(-1)

func setup(map_data_: MapManager.MapData, map_: MapManager) -> void:
	map = map_
	map_data = map_data_
	button.text = "Level %d" % (map_data.index + 1)

	for child in path_dropdown.get_children():
		child.queue_free()
		path_dropdown.remove_child(child)

	var paths := map_data.best_portal_paths
	var label := Label.new()
	if paths.is_empty():
		label.text = "No known paths to the Portal"
	else:
		label.text = "Routes to the Portal:"
	path_dropdown.add_child(label)

	for path in paths:
		var path_entry: LevelPath = LEVEL_PATH_SCENE.instantiate()
		path_entry.setup(path, map.play_area.main)
		path_dropdown.add_child(path_entry)

	# The tooltip fails to resize for unclear reasons, so we force it
	tooltip.size.y = tooltip.get_minimum_size().y
	skip_hover_check = true # For a single frame Godot doesn't detect our hover

func _on_viewed_map_set(_old_map: int) -> void:
	button.set_selected(map_data.index == map.viewed_map)

func _on_level_tab_pressed() -> void:
	map.set_viewed_map(map_data.index)

func _on_mouse_entered_button() -> void:
	tooltip.visible = true
	tooltip.global_position = button.global_position
	tooltip.global_position.y += button.size.y

func _on_path_deleted(path: MapManager.StoredSchedules) -> void:
	if path.get_level_count() != (map_data.index + 1):
		return
	
	setup(map_data, map)
