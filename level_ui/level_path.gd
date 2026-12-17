extends PanelContainer

class_name LevelPath

const StoredSchedules = MapManager.StoredSchedules

@export var label: Label
@export var item_container: HBoxContainer
@export var button: GenericButton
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
	
	label.text = text

	button.pressed.connect(_on_pressed)

func _on_pressed() -> void:
	main.load_path(schedules)

	# MAGNE TODO - Show items
	# MAGNE TODO - Show if it was last run with less pawns than you've got
