extends Control

class_name Tutorial

@export var title: Label
@export var text: Label
@export var panel: PanelContainer
@export var close_button: GenericButton
@export var main: Main

@export var STROKE_COLOR: Color
@export var stroke_width: float

var finished_lessons: Array[Lesson] = []
var highlighted_elements: Array[Control] = []
var inventory: Inventory = null

enum Lesson {
	INTRO,
	MEDITATION_SPOT_WITHOUT_MANA,
	MEDITATION_SPOT_WITH_MANA,
	MANA,
	OUT_OF_ENERGY,
	TIME_LOOP,
	RIP_IN_TIME,
	RIP_IN_TIME_REPEAT,
	SECOND_RIP_IN_TIME,
	# TODO:
	# Spear station
	# Combat
	# Second pawn
	# Pause action
	# Editing an already executed part of the schedule
	# Amulet - Including a note that stored paths won't calculate the Energy increase
	# Defense
	# Planks
	# Ravine
	# Second map
}

const LESSON_TITLES: Dictionary[Lesson, String] = {
	Lesson.INTRO: "A New Day",
	Lesson.MEDITATION_SPOT_WITHOUT_MANA: "Meditation Spot",
	Lesson.MEDITATION_SPOT_WITH_MANA: "Meditation",
	Lesson.MANA: "Mana",
	Lesson.OUT_OF_ENERGY: "Out of Energy",
	Lesson.TIME_LOOP: "Time Loop",
	Lesson.RIP_IN_TIME: "Rip in Time",
	Lesson.RIP_IN_TIME_REPEAT: "Rip in Time",
	Lesson.SECOND_RIP_IN_TIME: "Another Rip in Time",
}

const LESSON_TEXTS: Dictionary[Lesson, String] = {
	Lesson.INTRO: "You awaken on a day seemingly like any other, at home in your village. You're a young mage with no formal training; your only ability so far being the harvesting of Mana, which you use for very effective power naps.\n\nTime to get out of bed and see what the day has to offer.\nYou can move using the highlighted buttons in the top-left.",
	Lesson.MEDITATION_SPOT_WITHOUT_MANA: "This is a Meditation Spot. AKA your bed.\n\nYou have no Mana, so best go get some.",
	Lesson.MEDITATION_SPOT_WITH_MANA: "This is a Meditation Spot. AKA your bed.\n\nYou now have an Interact button; use it to spend one Mana to get Energy.\nYou'll now be able to explore further away!",
	Lesson.MANA: "You successfully picked up some Mana!\n\nYou can now go back to bed for a well deserved nap.\nYou now have a handy Pathfind action to easily find your way back.",
	Lesson.OUT_OF_ENERGY: "You find yourself strangely exhausted. It seems it's not quite such a normal day after all.\n\nWhen out of Energy, your only option is to restart the loop. And you better find some way to improve your Energy.",
	Lesson.TIME_LOOP: "You're back in bed, as if nothing happened at all. Time to relive this day.\n\nYou now have the ability to change your Schedule. Note that you can click within the Schedule on the right to choose where actions are added and removed.",
	Lesson.RIP_IN_TIME: "You encounter something you've never seen before: a rip in the fabric of time itself. You realize that by pouring Energy into it, you can extend the time loop you find yourself stuck in.\n\nInteract with this tile to permanently improve your Starting Energy.\nIt gets more and more costly to interact with it.",
	Lesson.RIP_IN_TIME_REPEAT: "You realize there's not going to be anything else useful to do until the loop resets, so when you notice your Energy improving, you continue pouring more Energy into the tear in time.\n\nWhenever you finish interacting with a Rip in Time, you'll automatically keep interacting with it until you run out of Energy. The Energy already spent counts towards the next interaction, and the boost to your Starting Energy is granted to your Current Energy too.\nThis means you will interact with it as many times as your current Schedule can support. No need to rerun the Schedule unless something has changed, or you figure out a better Schedule to get here.",
	Lesson.SECOND_RIP_IN_TIME: "You pour your Energy into this second Rip in Time. You realize that at some point, you'll be able to return here with more Energy and further extend the loop.\n\nYou now have an action that loads the best Schedule you've made to any Rip in Time. The tile will also get an on-map icon when said Schedule can be repeated to provide more Starting Energy."
}

func _ready() -> void:
	close_button.pressed.connect(_on_close_button_pressed)
	main.play_area.map.entered_tile.connect(_on_entered_tile)
	main.play_area.map.tile_interaction_completed.connect(_on_tile_interacted_with)

	inventory = main.inventory

func has_seen_lesson(lesson: Lesson) -> bool:
	return finished_lessons.has(lesson)

func trigger_lesson(lesson: Lesson) -> void:
	if has_seen_lesson(lesson):
		return

	highlighted_elements.clear()
	finished_lessons.append(lesson)
	title.text = LESSON_TITLES[lesson]
	text.text = LESSON_TEXTS[lesson]
	panel.size.y = panel.get_minimum_size().y

	match lesson:
		Lesson.INTRO:
			highlighted_elements.append(main.move_buttons)
		Lesson.MEDITATION_SPOT_WITH_MANA:
			highlighted_elements.append(main.interact_button)
			if not has_seen_lesson(Lesson.MEDITATION_SPOT_WITHOUT_MANA):
				finished_lessons.append(Lesson.MEDITATION_SPOT_WITHOUT_MANA)
		Lesson.MANA:
			highlighted_elements.append(main.pathfind_button)
		Lesson.OUT_OF_ENERGY:
			highlighted_elements.append(main.restart_button)
		Lesson.TIME_LOOP:
			highlighted_elements.append(main.schedule_erase_buttons)

	visible = true
	queue_redraw()

func _on_close_button_pressed() -> void:
	visible = false

func _draw() -> void:
	for element in highlighted_elements:
		var rect = element.get_global_rect().grow(stroke_width / 2)
		var points = [rect.position, rect.position + Vector2(rect.size.x, 0), rect.end, rect.position + Vector2(0, rect.size.y), rect.position]
		draw_polyline(points, STROKE_COLOR, stroke_width, true)

func _process(_delta: float) -> void:
	queue_redraw()

func _on_entered_tile(tile: MapTile) -> void:
	if tile.energy_granted > 0:
		if not inventory.has_item(tile.interaction_item):
			trigger_lesson(Lesson.MEDITATION_SPOT_WITHOUT_MANA)
		elif main.remaining_energy > main.ticking.energy_per_tick:
			trigger_lesson(Lesson.MEDITATION_SPOT_WITH_MANA)
	if tile.granted_item == Inventory.Item.MANA:
		trigger_lesson(Lesson.MANA)
	if tile.type == MapTile.TileType.MANA_CRYSTAL:
		trigger_lesson(Lesson.RIP_IN_TIME)

func _on_tile_interacted_with(tile: MapTile) -> void:
	if tile.type == MapTile.TileType.MANA_CRYSTAL:
		trigger_lesson(Lesson.RIP_IN_TIME_REPEAT)
		if main.play_area.map.calc_unique_tile_interactions_of_type(MapTile.TileType.MANA_CRYSTAL) > 1:
			trigger_lesson(Lesson.SECOND_RIP_IN_TIME)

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
