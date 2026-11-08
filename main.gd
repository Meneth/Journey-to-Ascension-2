extends Control

var max_energy := 30
var remaining_energy := max_energy
var play_area: PlayArea = null
var inventory: Inventory = null
var progress_towards_next_tick := 0.0
var time_per_tick = 0.1
var energy_per_tick = 1

# Called when the node enters the scene tree for the first time.
func _ready() -> void:
	play_area = $VBoxContainer/PlayArea
	inventory = $Inventory
	play_area.inventory = inventory
	update_energy_bar()
	play_area.tile_interacted_with.connect(_on_tile_interacted_with)
	play_area.entered_tile.connect(inventory._on_entered_tile)

func tick() -> void:
	if play_area.pawn_singleton.is_acting():
		remaining_energy -= energy_per_tick
		play_area.tick(energy_per_tick)
	if remaining_energy <= 0:
		remaining_energy = max_energy
		play_area.restart_loop()
		# play_area.is_active = false

	update_energy_bar()

func _process(delta: float) -> void:
	progress_towards_next_tick += delta
	while progress_towards_next_tick > time_per_tick:
		progress_towards_next_tick -= time_per_tick
		tick()

func update_energy_bar() -> void:
	$VBoxContainer/PanelContainer/EnergyBar.value = remaining_energy
	$VBoxContainer/PanelContainer/EnergyBar.max_value = max_energy
	$VBoxContainer/PanelContainer/Label.text = "%d/%d" % [remaining_energy, max_energy]

func _on_tile_interacted_with(tile: MapTile) -> void:
	max_energy += tile.max_energy_granted
	remaining_energy += tile.max_energy_granted + tile.energy_granted
	update_energy_bar()
	inventory.use_item(tile.interaction_item)
