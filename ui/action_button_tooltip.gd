class_name ActionButtonGenerator

extends Tooltip.TooltipGenerator

const UiAction = ActionButton.UiAction

var action_button: ActionButton = null

const ACTION_HEADERS := {
	UiAction.UP: "Move up",
	UiAction.DOWN: "Move down",
	UiAction.LEFT: "Move left",
	UiAction.RIGHT: "Move right",
	UiAction.INTERACT: "Interact with current tile",
	UiAction.PATHFIND: "Pathfind to selected tile",
	UiAction.SYNC: "Sync Pawns",
	UiAction.SAVE: "Save game",
	UiAction.SAVE_CLEAR: "Clear save",
	UiAction.LOAD: "Load game",
	UiAction.SPEED_1: "Speed 1",
	UiAction.SPEED_2: "Speed 2",
	UiAction.SPEED_3: "Speed 3",
	UiAction.PAUSE: "Pause schedule execution",
	UiAction.UNPAUSE: "Unpause schedule execution",
	UiAction.RESTART: "Restart loop",
	UiAction.WAIT_WHEN_DONE: "Wait when any Pawn is out of actions",
	UiAction.PAUSE_AT_END_OF_LOOP: "Pause on running out of Energy",
	UiAction.LOAD_BEST_PATH: "Load best path to tile",
	UiAction.ERASE: "Erase last",
	UiAction.ERASE_NEXT: "Erase next",
	UiAction.CLEAR_SCHEDULE: "Clear Schedule",
	UiAction.TRIGGER_PAUSE: "Pause Action",
	UiAction.ESC_MENU: "Open Pause Menu",
	UiAction.CLOSE_ESC_MENU: "Close Pause Menu",
	UiAction.CREDITS: "Open Credits",
	UiAction.CLOSE_CREDITS: "Close Credits",
}

func _init(entry: ActionButton):
	action_button = entry

func generate_tooltip() -> void:
	var action := action_button.action

	if not ACTION_HEADERS.has(action):
		push_error("No tooltip for UiAction %d" % action)
		return

	_add_header(ACTION_HEADERS[action])

	match action:
		UiAction.PATHFIND:
			_generate_pathfinding_tooltip()
		UiAction.WAIT_WHEN_DONE:
			_add_paragraph("When enabled, schedule execution pauses if any pawn has nothing to do, thus no Energy is used until you give the finished Pawn(s) more actions")
			_add_paragraph("Currently enabled" if action_button.selected else "Currently disabled")
		UiAction.LOAD_BEST_PATH:
			if action_button.disabled:
				_add_paragraph("Disabled - No Rip in Time tile selected, or said tile has no recorded path")
				_add_blank_line()
			_add_paragraph("Loads the best path to the selected tile, and restarts the loop")
			_add_paragraph("Hold CTRL to only change the schedule on this level. Note that this might mean you'll lack Items you need")
		UiAction.ERASE:
			if action_button.disabled:
				_add_paragraph("Disabled - There's no action before the selection indicator")
				_add_blank_line()
			_add_paragraph("Erase Schedule entry prior to the selection indicator")
			_add_paragraph("Hold CTRL to erase *all* entries prior to the indicator")
		UiAction.ERASE_NEXT:
			if action_button.disabled:
				_add_paragraph("Disabled - There's no action after the selection indicator")
				_add_blank_line()
			_add_paragraph("Erase Schedule entry after the selection indicator")
			_add_paragraph("Hold CTRL to erase *all* entries after the indicator")
		UiAction.CLEAR_SCHEDULE:
			if action_button.disabled:
				_add_paragraph("Disabled - Selected Schedule is already empty")
				_add_blank_line()
			if main.play_area.pawn_manager.pawn_count > 1:
				_add_paragraph("Clear selected schedule(s)")
			if main.play_area.map.highest_map > 0:
				_add_paragraph("Only affects the viewed level")
		UiAction.TRIGGER_PAUSE:
			_add_paragraph("The game will pause when the Pawn reaches this point in the schedule")
		UiAction.SAVE:
			_add_paragraph("Game autosaves whenever you loop")
		UiAction.SAVE_CLEAR:
			_add_paragraph("A backup save will be made")
		UiAction.LOAD:
			if action_button.disabled:
				_add_paragraph("Disabled - No save has been made")
				_add_blank_line()
			elif not main.has_save(Main.SAVE_NAME):
				_add_paragraph("No normal save available, just the backup save")
			if main.has_save(Main.CLEAR_BACKUP_NAME):
				_add_paragraph("Hold CTRL to load the backup made when you last cleared your save")
		UiAction.INTERACT:
			_add_paragraph("Hold CTRL to keep interacting until you're out of the relevant resource")
		UiAction.SYNC:
			_add_paragraph("Wait until all other pawns are also doing a Sync action")
		UiAction.RESTART:
			if action_button.disabled:
				_add_paragraph("Disabled - Loop hasn't been started yet")
		UiAction.PAUSE_AT_END_OF_LOOP:
			_add_paragraph("Enabled - Pausing at end of loop" if action_button.selected else "Disabled - Restarting at end of loop")
			_add_blank_line()
			_add_paragraph("When enabled, you instead manually restart by using the Restart button")
		
	if ActionButton.EVENTS.has(action):
		_add_blank_line()
		var action_name := ActionButton.EVENTS[action]
		var hotkeys: Array[String] = []
		for event in InputMap.action_get_events(action_name):
			if event is InputEventKey:
				hotkeys.append(_hotkey_to_string(event))
		_add_paragraph("Hotkey: %s" % ", ".join(hotkeys))

const KEY_DISPLAY_OVERRIDES := {
	KEY_KP_0: "NumPad 0", KEY_KP_1: "NumPad 1", KEY_KP_2: "NumPad 2",
	KEY_KP_3: "NumPad 3", KEY_KP_4: "NumPad 4", KEY_KP_5: "NumPad 5",
	KEY_KP_6: "NumPad 6", KEY_KP_7: "NumPad 7", KEY_KP_8: "NumPad 8",
	KEY_KP_9: "NumPad 9",
	KEY_KP_ADD: "NumPad +", KEY_KP_SUBTRACT: "NumPad -",
	KEY_KP_MULTIPLY: "NumPad *", KEY_KP_DIVIDE: "NumPad /",
	KEY_KP_ENTER: "NumPad Enter", KEY_KP_PERIOD: "NumPad .",
}

func _hotkey_to_string(event: InputEventKey) -> String:
	var key: Key = event.keycode if event.keycode != KEY_NONE else event.physical_keycode
	return KEY_DISPLAY_OVERRIDES.get(key, OS.get_keycode_string(key))

func _generate_pathfinding_tooltip() -> void:
	if action_button.disabled:
		_add_paragraph("Disabled - No traversible tile selected")
		_add_blank_line()
	_add_paragraph("Will only ever pathfind into combat or a tile that costs Items to enter if that's the only possible path")
	_add_paragraph("Note that the on-map pathfinding preview does not account for map changes that have yet to happen; it's whatever would be the fastest path right now")

	var found_pawn_path = false
	var map := main.play_area.map
	var tile := main.play_area.selected_tile
	if not action_button.disabled:
		for schedule in main.schedules:
			if not schedule.is_selected():
				continue
			
			if not found_pawn_path:
				found_pawn_path = true
				_add_blank_line()
			
			var pawn := schedule.pawn_sprite.pawn
			var path_cost := map.find_path_cost(pawn.tile, tile)
			if path_cost > 0:
				_add_paragraph("Energy needed for %s to get here: %d" % [pawn.get_tooltip_name(), path_cost])
			else:
				_add_paragraph("Energy needed for %s to get here: unknown" % [pawn.get_tooltip_name()])
