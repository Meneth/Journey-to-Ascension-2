extends Button

@export var event_key = ""

func _pressed() -> void:
	var event = InputEventAction.new()
	event.action = event_key
	event.pressed = true
	Input.parse_input_event(event)
