extends PanelContainer

class_name Toast

@export var label: Label
var _tween: Tween

func show_toast(text: String, duration := 2.0) -> void:
	label.text = text
	visible = true
	modulate.a = 0.0

	if _tween:
		_tween.kill()
	_tween = create_tween()
	_tween.tween_property(self, "modulate:a", 1.0, 0.15)
	_tween.tween_interval(duration)
	_tween.tween_property(self, "modulate:a", 0.0, 0.3)
	_tween.tween_callback(func(): visible = false)
