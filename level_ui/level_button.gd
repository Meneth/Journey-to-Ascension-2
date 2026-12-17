extends Control

class_name LevelButton

@export var path_dropdown: VBoxContainer
@export var button: GenericButton
@export var tooltip: PanelContainer
@export var LEVEL_PATH_SCENE: PackedScene

var map: MapManager
var map_data: MapManager.MapData
var hide_tooltip_next_frame = false

func _process(_delta: float) -> void:
	if tooltip.visible:
		var hovered := get_viewport().gui_get_hovered_control()
		if hovered == null or not is_ancestor_of(hovered):
			tooltip.visible = false
		

func setup(map_data_: MapManager.MapData, map_: MapManager) -> void:
	map = map_
	map_data = map_data_
	button.text = "Level %d" % (map_data.index + 1)
	button.pressed.connect(_on_level_tab_pressed)
	map.viewed_map_set.connect(_on_viewed_map_set)
	_on_viewed_map_set(-1)
	tooltip.top_level = true
	tooltip.visible = false

	for child in path_dropdown.get_children():
		child.queue_free()

	var paths := map_data.best_portal_paths
	var label := Label.new()
	if paths.is_empty():
		label.text = "No known paths to the Portal"
	else:
		label.text = "Routes to the Portal:"
	path_dropdown.add_child(label)
	
	# MAGNE TODO - Items
	for path in paths:
		var path_entry: LevelPath = LEVEL_PATH_SCENE.instantiate()
		path_entry.setup(path, map.play_area.main)
		path_dropdown.add_child(path_entry)

	button.mouse_entered.connect(_on_mouse_entered_button)

func _on_viewed_map_set(_old_map: int) -> void:
	button.set_selected(map_data.index == map.viewed_map)

func _on_level_tab_pressed() -> void:
	map.set_viewed_map(map_data.index)

func _on_mouse_entered_button() -> void:
	tooltip.visible = true
	tooltip.global_position = button.global_position
	tooltip.global_position.y += button.size.y
