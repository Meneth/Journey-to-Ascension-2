extends PanelContainer

class_name LevelPath

const StoredSchedules = MapManager.StoredSchedules

@export var label: Label
@export var item_container: HBoxContainer
@export var button: GenericButton
@export var delete_button: GenericButton
var schedules: StoredSchedules = null
var main: Main = null

func setup(schedules_: StoredSchedules, main_: Main) -> void:
	schedules = schedules_
	main = main_
	var text := ""
	var energy_use: int = ceil(schedules.total_cost / float(schedules.num_pawns_available))
	if energy_use >= 0:
		text += "Energy used: %d" % energy_use
	else:
		text += "Energy gained: %d" % -energy_use
	
	if not schedules.items.is_empty():
		text += " | Items: "

	label.text = text

	for item in item_container.get_children():
		item.queue_free()
		item_container.remove_child(item)

	for item in schedules.items.keys():
		var entry: InventoryEntry = Inventory.ENTRY_SCENE.instantiate()
		entry.setup_item(item, schedules.items[item])
		entry.mouse_filter = Control.MOUSE_FILTER_IGNORE
		item_container.add_child(entry)

	button.pressed.connect(_on_pressed)
	delete_button.pressed.connect(_on_delete_button_pressed)
	delete_button.tooltip_text = "Delete route"

func _on_pressed() -> void:
	main.load_path(schedules)

func _on_delete_button_pressed() -> void:
	main.delete_portal_path(schedules)

func _make_custom_tooltip(_for_text: String) -> Object:
	var generator := Tooltip.LevelPathGenerator.new(self)
	return Tooltip.create_generator_tooltip(generator)
