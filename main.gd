@tool
class_name Main

extends Control

const GAME_VERSION := "0.1"
const BORDER_PLAY := Color.TRANSPARENT
const BORDER_PAUSE := Color.ORANGE
const BORDER_SCHEDULE_DONE := Color.BLUE
const BORDER_OUT_OF_ENERGY := Color.RED
const SPEED_1_TIME_PER_TICK: float = 1.0 / 60.0
const SPEED_2_TIME_PER_TICK: float = SPEED_1_TIME_PER_TICK / 2.0
const SPEED_3_TIME_PER_TICK: float = SPEED_2_TIME_PER_TICK / 2.0
const SAVE_BASE_PATH = "user://%s.save"
const SAVE_NAME := "savegame"
const CLEAR_BACKUP_NAME = "clear_backup_savegame"
const UiAction = ActionButton.UiAction

@export_group("Scenes")
@export var SCHEDULE_VIEW_SCENE: PackedScene
@export var SCHEDULE_LOG_VIEW_SCENE: PackedScene
@export var LEVEL_BUTTON_SCENE: PackedScene
@export var PERMANENT_BOOST_SCENE: PackedScene
@export_group("Nodes")
@export var play_area: PlayArea
@export var inventory: Inventory
@export var permanent_boosts: GridContainer
@export var schedules_container: Container
@export var schedule_logs_container: Container
@export var level_selection_container: HBoxContainer
@export var energy_bar: ProgressBar
@export var energy_label: Label
@export var energy_status_label: Label
@export var sync_action: ActionButton
@export var wait_when_done_action: ActionButton
@export var play_area_container: SubViewportContainer
@export var esc_menu: Panel
@export var credits: Panel
@export var toast: Toast
@export var tutorial: Tutorial
@export_group("Tutorial Highlight Nodes")
@export var move_buttons: Container
@export var interact_button: ActionButton
@export var pathfind_button: ActionButton
@export var restart_button: ActionButton
@export var pause_action_button: ActionButton
@export var schedule_erase_buttons: Container
@export var schedules_and_logs: Container
@export_group("Constants")
@export var mana_crystal_energy_amount: int
@export var magic_amulet_strength: float

signal ui_action_triggered(action: UiAction)
signal changed_speed()
signal save_loaded()
signal post_save_loaded()
signal loop_restarted()
signal schedule_view_updated(schedule: ScheduleView)
signal schedule_clicked(schedule: ScheduleView)

var max_energy := 150
var remaining_energy := max_energy
var energy_granted_mult := 1.0
var schedules: Array[ScheduleView] = []
var level_selection_tabs: Array[LevelButton] = []
var energy_background: StyleBoxFlat = null
var ticking = Ticking.new()
var tick_times: Array[int] = []
var tick_times_enabled = false

enum TickStatus {
	TICKING,
	PAUSED,
	OUT_OF_ENERGY,
	SCHEDULE_DONE,
}

func default_from_json_data(object: Object, data: Dictionary) -> void:
	for key in data:
		object.set(key, data[key])

class Ticking:
	var progress_towards_next_tick := 0.0
	var time_per_tick = SPEED_1_TIME_PER_TICK
	var energy_per_tick = 1
	var wait_when_any_done = true
	var pause_at_end_of_loop = true
	var restart_next_frame = false
	var advance_map_next_frame = false
	var has_ticked_this_loop = false

	func calc_ticks(energy: int) -> int:
		return ceil(float(energy) / energy_per_tick)
	
	func calc_time(energy: int) -> float:
		return calc_ticks(energy) * time_per_tick

	func to_json_data() -> Dictionary:
		return {
			"time_per_tick": time_per_tick,
			"wait_when_any_done": wait_when_any_done,
			"restart_next_frame": restart_next_frame,
			"advance_map_next_frame": advance_map_next_frame,
			"has_ticked_this_loop": has_ticked_this_loop,
			"pause_at_end_of_loop": pause_at_end_of_loop,
		}

func _ready() -> void:
	if Engine.is_editor_hint():
		return
	
	energy_background = energy_bar.get_theme_stylebox("background").duplicate()
	energy_bar.add_theme_stylebox_override("background", energy_background)
	finish_game_startup()

func finish_game_startup():
	play_area.pawn_manager.pawn_created.connect(_on_pawn_created)
	play_area.pawn_manager.pawn_count_increased.connect(_on_pawn_count_increased)
	for i in play_area.pawn_manager.pawns.size():
		_on_pawn_created(play_area.pawn_manager.pawns[i])

	play_area.inventory = inventory
	play_area.ticking = ticking
	play_area.map.tile_interaction_completed.connect(_on_tile_interacted_with)
	play_area.map.entered_tile.connect(inventory._on_entered_tile)
	play_area.map.went_to_next_map.connect(_on_went_to_next_map)
	inventory.pawn_manager = play_area.pawn_manager

	ui_action_triggered.connect(_on_ui_action_triggered)
	post_save_loaded.connect(_on_post_save_loaded)
	sync_action.visible = false
	wait_when_done_action.visible = false
	_setup_level_tabs()
	_rebuild_permanent_boosts()
	tutorial.trigger_lesson(Tutorial.Lesson.INTRO)

	play_area.finish_game_startup()
	load_game(SAVE_NAME)

func get_tick_status() -> TickStatus:
	if ticking.wait_when_any_done:
		if not play_area.pawn_manager.is_every_pawn_acting():
			return TickStatus.SCHEDULE_DONE
	elif not play_area.pawn_manager.is_any_pawn_acting():
		return TickStatus.SCHEDULE_DONE

	if remaining_energy <= 0:
		return TickStatus.OUT_OF_ENERGY

	if is_paused():
		return TickStatus.PAUSED
	
	return TickStatus.TICKING

func _should_tick(status: TickStatus) -> bool:
	match status:
		TickStatus.TICKING, TickStatus.OUT_OF_ENERGY:
			return true
	return false

func tick() -> void:
	var status := get_tick_status()
	update_energy_bar(status)
	if remaining_energy <= 0:
		tutorial.trigger_lesson(Tutorial.Lesson.OUT_OF_ENERGY)

	if not _should_tick(status):
		return

	ticking.has_ticked_this_loop = true
	if remaining_energy > 0:
		play_area.tick(ticking.energy_per_tick)
		remaining_energy -= ticking.energy_per_tick
	if remaining_energy <= 0 and not ticking.pause_at_end_of_loop:
		restart_loop()
		tutorial.trigger_lesson(Tutorial.Lesson.TIME_LOOP)

func is_paused() -> bool:
	if Engine.is_editor_hint():
		return true
	
	return !play_area.pawn_manager.is_active

func restart_loop() -> void:
	remaining_energy = max_energy
	play_area.restart_loop()
	inventory.restart_loop()
	for schedule in schedules:
		schedule.restart()
	ticking.restart_next_frame = false
	ticking.has_ticked_this_loop = false
	save_game()
	loop_restarted.emit()

func get_speed_setting() -> int:
	if ticking.time_per_tick == SPEED_1_TIME_PER_TICK:
		return 1
	elif ticking.time_per_tick == SPEED_2_TIME_PER_TICK:
		return 2
	return 3

func _process(delta: float) -> void:
	if Engine.is_editor_hint():
		return

	# Avoid the framerate tanking if ticks get slow. Or execution is paused by debugging or similar
	delta = min(delta, SPEED_1_TIME_PER_TICK * 1.1) 

	if ticking.restart_next_frame:
		restart_loop()

	if play_area.map.advance_map_next_frame:
		play_area.map.go_to_next_map()
	
	ticking.progress_towards_next_tick += delta
	while ticking.progress_towards_next_tick > ticking.time_per_tick:
		ticking.progress_towards_next_tick -= ticking.time_per_tick
		var time_start = Time.get_ticks_usec()
		tick()
		var elapsed = Time.get_ticks_usec() - time_start
		tick_times.push_back(elapsed)

	_print_tick_times_if_relevant()
	
func _print_tick_times_if_relevant() -> void:
	if not tick_times_enabled:
		tick_times.clear()
		return

	var print_interval = 1.0 / ticking.time_per_tick
	if tick_times.size() < print_interval:
		return
	
	var total_time = 0
	var longest_tick = 0
	for tick_time in tick_times:
		total_time += tick_time
		longest_tick = max(tick_time, longest_tick)
	
	print("Did %d ticks in %d us" % [tick_times.size(), total_time])
	print("Longest tick was %d us" % longest_tick)
	tick_times.clear()

func update_energy_bar(status: TickStatus) -> void:
	energy_bar.value = remaining_energy
	energy_bar.max_value = max_energy
	var text := ""
	match status:
		TickStatus.TICKING:
			energy_background.border_color = BORDER_PLAY
		TickStatus.OUT_OF_ENERGY:
			text = "Out of Energy"
			energy_background.border_color = BORDER_OUT_OF_ENERGY
		TickStatus.PAUSED:
			text = "Paused"
			energy_background.border_color = BORDER_PAUSE
		TickStatus.SCHEDULE_DONE:
			text = "Schedule complete"
			energy_background.border_color = BORDER_SCHEDULE_DONE

	energy_status_label.text = text
	energy_label.text = "%d/%d" % [remaining_energy, max_energy]

func _on_tile_interacted_with(tile: MapTile) -> void:
	var item_cost := tile.calc_last_interaction_item_count()

	if tile.type == MapTile.TileType.MANA_CRYSTAL:
		max_energy += mana_crystal_energy_amount
		remaining_energy += mana_crystal_energy_amount
	elif tile.type == MapTile.TileType.AMULET:
		var extra_items := inventory.get_item_count(tile.interaction_item) - item_cost
		item_cost += extra_items
		play_area.map.add_tile_interactions(tile, extra_items)
		var interaction_mult := 1 + extra_items
		energy_granted_mult += magic_amulet_strength * interaction_mult
		ticking.restart_next_frame = true

	remaining_energy += round(tile.energy_granted * energy_granted_mult)
	inventory.use_item(tile.interaction_item, item_cost)
	inventory.add_item(tile.interaction_item_produced, 1)

	match tile.type:
		MapTile.TileType.MANA_CRYSTAL, MapTile.TileType.AMULET:
			_rebuild_permanent_boosts()

func _on_ui_action_triggered(action: UiAction) -> void:
	match action:
		UiAction.SPEED_1:
			ticking.time_per_tick = SPEED_1_TIME_PER_TICK
			changed_speed.emit()
		UiAction.SPEED_2:
			ticking.time_per_tick = SPEED_2_TIME_PER_TICK
			changed_speed.emit()
		UiAction.SPEED_3:
			ticking.time_per_tick = SPEED_3_TIME_PER_TICK
			changed_speed.emit()
		UiAction.SAVE:
			save_game()
			show_toast("Game saved")
		UiAction.LOAD:
			var save_name := CLEAR_BACKUP_NAME if Input.is_action_pressed("load_backup_save") else SAVE_NAME
			load_game(save_name)
			show_toast("Game loaded")
		UiAction.RESTART:
			restart_loop()
			tutorial.trigger_lesson(Tutorial.Lesson.TIME_LOOP)
		UiAction.WAIT_WHEN_DONE:
			ticking.wait_when_any_done = not ticking.wait_when_any_done
		UiAction.LOAD_BEST_PATH:
			load_best_path_to_selected_tile()
		UiAction.SAVE_CLEAR:
			_make_backup_save("clear_backup_savegame")
			_delete_save()
			get_tree().reload_current_scene()
			show_toast("Save cleared")
		UiAction.ESC_MENU, UiAction.CLOSE_ESC_MENU:
			esc_menu.visible = not esc_menu.visible
		UiAction.CREDITS, UiAction.CLEAR_SCHEDULE:
			credits.visible = not credits.visible
		UiAction.PAUSE_AT_END_OF_LOOP:
			ticking.pause_at_end_of_loop = not ticking.pause_at_end_of_loop

func _on_schedule_clicked(clicked_schedule: ScheduleView) -> void:
	if Input.is_action_pressed("multi_select_schedules"):
		return

	for schedule in schedules:
		if schedule != clicked_schedule:
			schedule.deselect_schedule()
	
	schedule_clicked.emit(clicked_schedule)

func _on_pawn_created(pawn: Pawn) -> void:
	var schedule_view := SCHEDULE_VIEW_SCENE.instantiate() as ScheduleView
	schedule_view.pawn_index = pawn.index
	schedule_view.pawn_sprite.pawn = pawn
	schedule_view.updated.connect(func (): schedule_view_updated.emit(schedule_view))
	schedule_view.main = self
	schedule_view.set_schedule(pawn.schedule)
	schedules_container.add_child(schedule_view)
	schedules.append(schedule_view)
	schedule_view.schedule_clicked.connect(_on_schedule_clicked)
	
	pawn.pawn_died.connect(schedule_view._on_pawn_died)

	var log_view := SCHEDULE_LOG_VIEW_SCENE.instantiate() as ScheduleLogView
	log_view.set_pawn(pawn)
	schedule_logs_container.add_child(log_view)
	sync_action.visible = pawn.index > 0
	wait_when_done_action.visible = pawn.index > 0

	if pawn.index > 0:
		tutorial.trigger_lesson(Tutorial.Lesson.SECOND_PAWN)

func _on_pawn_count_increased() -> void:
	ticking.restart_next_frame = true

func trigger_action(action: UiAction) -> void:
	ui_action_triggered.emit(action)

func load_best_path_to_selected_tile() -> void:
	var path := play_area.map.get_best_schedules_to_tile(play_area.selected_tile)
	load_path(path)

func load_path(path: MapManager.StoredSchedules) -> void:
	var only_load_final_level: bool = Input.is_action_pressed("load_final_level")
	var pawns = play_area.pawn_manager.pawns
	assert(path != null, "No path found")
	for i in range(path.schedules.size()):
		pawns[i].schedule.copy_actions_from_schedule(path.schedules[i], only_load_final_level)
	
	for i in range(path.schedules.size(), pawns.size()):
		pawns[i].schedule.copy_actions_from_schedule(path.schedules[-1], only_load_final_level)
	
	restart_loop()

func delete_portal_path(path: MapManager.StoredSchedules) -> void:
	play_area.map.delete_portal_path(path)

func _setup_level_tabs() -> void:
	for tab in level_selection_container.get_children():
		tab.queue_free()
	
	level_selection_tabs.clear()

	var num_levels = play_area.map.highest_map + 1
	if num_levels == 1:
		return

	for i in range(num_levels):
		var tab : LevelButton = LEVEL_BUTTON_SCENE.instantiate()
		tab.setup(play_area.map.get_map_data(i), play_area.map)
		level_selection_container.add_child(tab)
		level_selection_tabs.push_back(tab)

func to_json_data() -> Dictionary:
	var dict = {
		"version": GAME_VERSION,
		"ticking": ticking.to_json_data(),
		"max_energy": max_energy,
		"remaining_energy": remaining_energy,
		"energy_granted_mult": energy_granted_mult,
		"inventory": inventory.to_json_data(),
		"play_area": play_area.to_json_data(),
		"tutorial": tutorial.to_json_data(),
	}

	return dict

func from_json_data(data: Dictionary) -> void:
	for child in schedules_container.get_children():
		child.queue_free()
	for child in schedule_logs_container.get_children():
		child.queue_free()
	schedules.clear()

	default_from_json_data(ticking, data["ticking"])
	inventory.from_json_data(data["inventory"])
	play_area.from_json_data(data["play_area"])
	if data.has("tutorial"):
		tutorial.from_json_data(data["tutorial"])
	max_energy = data["max_energy"]
	remaining_energy = data["remaining_energy"]
	energy_granted_mult = data.get("energy_granted_mult", 1.0)

func _make_backup_save(save_name: String) -> void:
	if FileAccess.file_exists(SAVE_BASE_PATH % SAVE_NAME):
		DirAccess.copy_absolute(SAVE_BASE_PATH % SAVE_NAME, SAVE_BASE_PATH % save_name)

func _delete_save() -> void:
	DirAccess.remove_absolute(SAVE_BASE_PATH % SAVE_NAME)

func has_save(save_name: String) -> bool:
	return FileAccess.file_exists(SAVE_BASE_PATH % save_name)

func save_game() -> void:
	_make_backup_save("backup_savegame")
	var save_file = FileAccess.open(SAVE_BASE_PATH % SAVE_NAME, FileAccess.WRITE)
	var json_string = JSON.stringify(to_json_data())
	save_file.store_line(json_string)

func load_game(save_name: String) -> void:
	var save_file = FileAccess.open(SAVE_BASE_PATH % save_name, FileAccess.READ)
	if not save_file:
		return
	
	var json_string = save_file.get_line()
	var json = JSON.new()
	var parse_result := json.parse(json_string)
	if parse_result == OK:
		from_json_data(json.data)
	
	save_loaded.emit()
	post_save_loaded.emit()

func _on_post_save_loaded() -> void:
	# For now we don't support mid-loop progress
	restart_loop()
	_setup_level_tabs()
	_rebuild_permanent_boosts()

func _on_went_to_next_map() -> void:
	_setup_level_tabs()

func _rebuild_permanent_boosts() -> void:
	for child in permanent_boosts.get_children():
		child.queue_free()
	
	var mana_crystal_count = play_area.map.calc_tile_interactions_of_type(MapTile.TileType.MANA_CRYSTAL)
	if mana_crystal_count > 0:
		var scene: PermanentBoost = PERMANENT_BOOST_SCENE.instantiate()
		scene.setup(PermanentBoost.Boost.MANA_CRYSTAL, mana_crystal_count)
		permanent_boosts.add_child(scene)
	
	var amulet_count = play_area.map.calc_tile_interactions_of_type(MapTile.TileType.AMULET)
	if amulet_count > 0:
		var scene: PermanentBoost = PERMANENT_BOOST_SCENE.instantiate()
		scene.setup(PermanentBoost.Boost.MAGICAL_AMULET, amulet_count)
		permanent_boosts.add_child(scene)

func get_selected_schedules() -> Array[ScheduleView]:
	var ret: Array[ScheduleView] = []
	for schedule in schedules:
		if schedule.selected_index >= 0:
			ret.push_back(schedule)
	return ret

func _unhandled_input(event: InputEvent) -> void:
	# These buttons are on the pause menu, so we need to handle it ourselves when it's not open
	if event.is_action_pressed("save"):
		ui_action_triggered.emit(UiAction.SAVE)
	if event.is_action_pressed("load"):
		ui_action_triggered.emit(UiAction.LOAD)

func show_toast(text: String) -> void:
	toast.show_toast(text)
