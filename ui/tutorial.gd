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
	SPEAR_STATION,
	GOBLIN_INVADERS,
	SOLO_COMBAT,
	TEAM_COMBAT,
	RAVINE,
	SCHEDULE,
	PAUSE_ACTION,
	SECOND_PAWN,
	COMBAT_NO_WEAPON,
	SECOND_MAP,
	HEALING,
	MAGICAL_AMULET,
	DEFENSE_GOBLIN,
	DEFENSE_SHIELD,
	EXECUTED_SCHEDULE_EDITING,
	END_OF_CONTENT,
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
	Lesson.SPEAR_STATION: "Spear Whittling Station",
	Lesson.GOBLIN_INVADERS: "Goblin Invaders",
	Lesson.SOLO_COMBAT: "Combat",
	Lesson.TEAM_COMBAT: "Team Combat",
	Lesson.COMBAT_NO_WEAPON: "Unarmed Combat!?",
	Lesson.RAVINE: "Ravine",
	Lesson.SCHEDULE: "Schedule",
	Lesson.PAUSE_ACTION: "Pause Action",
	Lesson.SECOND_PAWN: "Overlapping Time Loop",
	Lesson.SECOND_MAP: "Goblin Hills",
	Lesson.HEALING: "Healing",
	Lesson.MAGICAL_AMULET: "Magical Amulet",
	Lesson.DEFENSE_GOBLIN: "Armored Enemies",
	Lesson.DEFENSE_SHIELD: "Shield",
	Lesson.EXECUTED_SCHEDULE_EDITING: "Editing Completed Actions",
	Lesson.END_OF_CONTENT: "End of Content",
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
	Lesson.SECOND_RIP_IN_TIME: "You pour your Energy into this second Rip in Time. You realize that at some point, you'll be able to return here with more Energy and further extend the loop.\n\nYou now have an action that loads the best Schedule you've made to any Rip in Time. The tile will also get an on-map icon when said Schedule can be repeated to provide more Starting Energy.",
	Lesson.SPEAR_STATION: "You've whittled many a spear here, for hunting game in the forest.\n\nSpears are used for fighting, but at this point you're in no state to successfully fight anyone.",
	Lesson.GOBLIN_INVADERS: "Not far away you see a truly rare sight: a goblin. And you hear more in the distance. The village is under attack.\n\nTo fight the goblin you need a weapon.",
	Lesson.COMBAT_NO_WEAPON: "You try to fight the goblin. You don't have a weapon. You're not sure what you were thinking.\n\nPerhaps make a weapon first.",
	Lesson.SOLO_COMBAT: "You try to fight the goblin. It's not going well. It's far stronger than you are.\n\nBest leave it alone until you find some way to be more powerful.\nCombat is pretty simple; each tick you and your opponent both deal your Strength as Damage to one another.",
	Lesson.TEAM_COMBAT: "You try to fight the goblin. It's going much better as a team.\n\nCombat is pretty simple; each tick you and your opponent both deal your Strength as Damage to one another\nNote that every piece of equipment buffs every single Pawn. Two Pawns with two spears are 4x as strong as a single Pawn with one spear.",
	Lesson.RAVINE: "There used to be a bridge here. Something must've destroyed it, quite possibly the goblins.\n\nWith some planks though, rebuilding a makeshift bridge is simple enough.",
	Lesson.SCHEDULE: "Over on the right you can see your Schedule, and a log of how your Energy was spent.",
	Lesson.PAUSE_ACTION: "As your Schedule gets more complicated, it can be useful to pause at a specified point within it to assess how you want the rest of it to look\nYou now have a Pause action that does exactly that.",
	Lesson.SECOND_PAWN: "You managed to figure out a way to overlap the time loop with itself. As a result, there's now effectively two of you.\n\nYou now have two Pawns, each with their own Schedule. This means that most things can be done twice as fast if both Pawns are working on it. Note however that Pawns do not help one another with walking, so sending both across the map won't be any quicker than sending one, unless there's obstacles in the way.",
	Lesson.SECOND_MAP: "You manage to escape the goblin vanguard, leaving your village doomed behind you.\nYou've followed the tracks the goblins left to some hills. You hope to enact some revenge on them for their attack\n\nYou now have two Levels. Each has their own schedules. Each Level has resources, Rips in Time, and so on for you to make use of.\nThe best paths you've found to a Level are stored and can be loaded from the Level tabs",
	Lesson.HEALING: "You find a shrine in the woods around the hills. You quickly recognize its healing properties.\n\nThis will heal your Pawn to full. The only cost is a bit of Energy",
	Lesson.MAGICAL_AMULET: "You pour all your Mana into the amulet, which greedily sucks it all up. You sense that you'll now have an easier time gaining Energy.\n\nHaving interacted with the amulet permanently boosts how much Energy you get from Meditation. If you're able to return in another loop with more Mana, you'll further strengthen that boost.\nOne thing to note is that the Energy cost of stored paths (level and Rip in Time both) do not recalculate when you boost the amulet. You'll have to rerun the path to account for the amulet's effects",
	Lesson.DEFENSE_GOBLIN: "In front of you is a goblin decked out in armor. You're unsure if your spears will do anything at all to it.\n\nEnemies's Defense effectively reduces your Pawns Strength by one. If your Strength is 2 and their Defense is 1, that means your Damage output is halved. This reduction happens before accounting for the number of Pawns in the battle",
	Lesson.DEFENSE_SHIELD: "You've made a shield. This will make it far harder for the goblins to hurt you.\n\nEDefense effectively reduces enemy Strength by one. If their Strength is one and your Defense is one, you'll take no Damage at all",
	Lesson.EXECUTED_SCHEDULE_EDITING: "You changed a part of the Schedule that's already been completed. This will only take effect during the next Loop.\nNote that however, all position prediction is based on running the Schedule from the start, so until you start a new loop, your Pawn may be going elsewhere than the predictions say. E.G., if you add an extra move, all subsequent moves will be off by one",
	Lesson.END_OF_CONTENT: "You've reached the end of the game, congrats!\n\nCome back when I've added more to it, and please let me know what you thought of the game!",
}

func _ready() -> void:
	close_button.pressed.connect(_on_close_button_pressed)
	main.play_area.map.entered_tile.connect(_on_entered_tile)
	main.play_area.map.tile_interaction_completed.connect(_on_tile_interacted_with)
	main.play_area.pawn_manager.combat_tick.connect(_on_combat_tick)
	main.play_area.map.tile_uncovered.connect(_on_tile_uncovered)
	main.play_area.map.went_to_next_map.connect(_on_went_to_next_map)
	main.loop_restarted.connect(_on_loop_restarted)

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
		Lesson.TEAM_COMBAT:
			if not has_seen_lesson(Lesson.SOLO_COMBAT):
				finished_lessons.append(Lesson.SOLO_COMBAT)
		Lesson.SCHEDULE, Lesson.SECOND_PAWN:
			highlighted_elements.append(main.schedules_and_logs)
		Lesson.PAUSE_ACTION:
			highlighted_elements.append(main.pause_action_button)
		Lesson.SECOND_MAP:
			highlighted_elements.append(main.level_selection_container)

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
	if tile.interaction_item_produced == Inventory.Item.WOODEN_SPEAR:
		trigger_lesson(Lesson.SPEAR_STATION)
	if tile.log_entry == Schedule.ScheduleLogEntryType.DOOR:
		trigger_lesson(Lesson.SCHEDULE)
	if tile.type == MapTile.TileType.END_OF_CONTENT:
		trigger_lesson(Lesson.END_OF_CONTENT)

func _on_tile_interacted_with(tile: MapTile) -> void:
	if tile.type == MapTile.TileType.MANA_CRYSTAL:
		trigger_lesson(Lesson.RIP_IN_TIME_REPEAT)
		if main.play_area.map.calc_unique_tile_interactions_of_type(MapTile.TileType.MANA_CRYSTAL) > 1:
			trigger_lesson(Lesson.SECOND_RIP_IN_TIME)
	if tile.type == MapTile.TileType.AMULET:
		trigger_lesson(Lesson.MAGICAL_AMULET)
	if tile.interaction_item_produced == Inventory.Item.WOODEN_SHIELD:
		trigger_lesson(Lesson.DEFENSE_SHIELD)

func _on_combat_tick(pawns: Array[Pawn]) -> void:
	if inventory.calc_strength() > 0:
		trigger_lesson(Lesson.SOLO_COMBAT if pawns.size() == 1 else Lesson.TEAM_COMBAT)
	else:
		trigger_lesson(Lesson.COMBAT_NO_WEAPON)

func _on_tile_uncovered(tile: MapTile) -> void:
	if tile.type == MapTile.TileType.COMBAT:
		trigger_lesson(Lesson.GOBLIN_INVADERS)
		if tile.defense > 0:
			trigger_lesson(Lesson.DEFENSE_GOBLIN)
	if tile.enter_item_cost == Inventory.Item.PLANKS:
		trigger_lesson(Lesson.RAVINE)
	if tile.type == MapTile.TileType.HEALING:
		trigger_lesson(Lesson.HEALING)

func _on_loop_restarted() -> void:
	if main.max_energy >= 500:
		trigger_lesson(Lesson.PAUSE_ACTION)

func _on_went_to_next_map() -> void:
	trigger_lesson(Lesson.SECOND_MAP)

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
