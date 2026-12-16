extends Button

class_name GenericButton

var background: StyleBoxFlat = null
var selected: bool = false

func _ready() -> void:
	background = get_theme_stylebox("normal").duplicate()
	add_theme_stylebox_override("normal", background)
	focus_mode = Control.FOCUS_NONE

func set_selected(value: bool) -> void:
	background.set_border_width_all(2 if value else 0)
	selected = value
