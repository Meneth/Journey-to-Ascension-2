extends Panel

@export var label: RichTextLabel
@export var close_button: GenericButton

func _ready() -> void:
	label.meta_clicked.connect(_on_meta_clicked)
	close_button.pressed.connect(_on_close_button_pressed)

func _on_meta_clicked(meta: Variant) -> void:
	OS.shell_open(str(meta))

func _on_close_button_pressed() -> void:
	visible = false
