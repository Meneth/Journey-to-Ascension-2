extends Control

class_name Tutorial

enum Lesson {
	INTRO
}

@export var title: Label
@export var text: Label
@export var panel: PanelContainer
@export var close_button: GenericButton
@export var main: Main

@export var STROKE_COLOR: Color
@export var stroke_width: float

var finished_lessons: Array[Lesson] = []
var highlighted_elements: Array[Control] = []

const LESSON_TITLES: Dictionary[Lesson, String] = {
	Lesson.INTRO: "A New Day"
}

const LESSON_TEXTS: Dictionary[Lesson, String] = {
	Lesson.INTRO: "You awaken on a day seemingly like any other, at home in your village. You're a young mage with no formal training; your only ability so far being the harvesting of Mana, which you use for very effective power naps.\n\nTime to get out of bed and see what the day has to offer.\nYou can move using the highlighted buttons in the top-left."
}

# MAGNE TODO - Persistence

func _ready() -> void:
	close_button.pressed.connect(_on_close_button_pressed)

func trigger_lesson(lesson: Lesson) -> void:
	if finished_lessons.has(lesson):
		return

	highlighted_elements.clear()
	finished_lessons.append(lesson)
	title.text = LESSON_TITLES[lesson]
	text.text = LESSON_TEXTS[lesson]
	panel.size.y = panel.get_minimum_size().y

	match lesson:
		Lesson.INTRO:
			highlighted_elements.append(main.move_buttons)

	visible = true
	queue_redraw()

func _on_close_button_pressed() -> void:
	visible = false

func _draw() -> void:
	for element in highlighted_elements:
		var rect = element.get_global_rect().grow(stroke_width / 2)
		var points = [rect.position, rect.position + Vector2(rect.size.x, 0), rect.end, rect.position + Vector2(0, rect.size.y), rect.position]
		draw_polyline(points, STROKE_COLOR, stroke_width, true)


func to_json_data() -> Dictionary:
	var dict = {
		"finished_lessons": finished_lessons
	}

	return dict

func from_json_data(data: Dictionary) -> void:
	visible = false
	finished_lessons.clear()
	highlighted_elements.clear()
	# Necessary cuz of differing types. Annoying
	var raw_lessons: Array = data.get("finished_lessons", [])
	for key in raw_lessons:
		finished_lessons.append(key)
