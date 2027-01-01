extends Control

class_name Tutorial

enum Lesson {
	INTRO
}

@export var title: Label
@export var text: Label
@export var panel: PanelContainer
@export var close_button: GenericButton

var finished_lessons: Array[Lesson] = []

const LESSON_TITLES: Dictionary[Lesson, String] = {
	Lesson.INTRO: "Test"
}

const LESSON_TEXTS: Dictionary[Lesson, String] = {
	Lesson.INTRO: "Test Body"
}

# MAGNE TODO - Persistence

func _ready() -> void:
	close_button.pressed.connect(_on_close_button_pressed)

func trigger_lesson(lesson: Lesson) -> void:
	if finished_lessons.has(lesson):
		return

	finished_lessons.append(lesson)
	title.text = LESSON_TITLES[lesson]
	text.text = LESSON_TEXTS[lesson]
	panel.size.y = panel.get_minimum_size().y

	visible = true

func _on_close_button_pressed() -> void:
	visible = false

func to_json_data() -> Dictionary:
	var dict = {
		"finished_lessons": finished_lessons
	}

	return dict

func from_json_data(data: Dictionary) -> void:
	finished_lessons.clear()
	# Necessary cuz of differing types. Annoying
	var raw_lessons: Array = data.get("finished_lessons", [])
	for key in raw_lessons:
		finished_lessons.append(key)
