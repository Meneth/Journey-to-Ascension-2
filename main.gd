extends Control

var max_energy := 25.0
var remaining_energy := max_energy
var play_area: PlayArea = null
var inventory: Inventory = null

# Called when the node enters the scene tree for the first time.
func _ready() -> void:
	play_area = $VBoxContainer/PlayArea
	inventory = $Inventory
	play_area.inventory = inventory
	update_energy_bar()
	play_area.tile_interacted_with.connect(_on_tile_interacted_with)
	inventory.used_item.connect(_on_item_used)
	play_area.entered_tile.connect(inventory._on_entered_tile)


# Called every frame. 'delta' is the elapsed time since the previous frame.
func _process(delta: float) -> void:
	if play_area.pawn_singleton.is_acting():
		remaining_energy -= delta * 10
	if remaining_energy <= 0:
		remaining_energy = max_energy
		play_area.restart_loop()
		# play_area.is_active = false
	
	update_energy_bar()

func update_energy_bar() -> void:
	$VBoxContainer/PanelContainer/EnergyBar.value = remaining_energy
	$VBoxContainer/PanelContainer/EnergyBar.max_value = max_energy
	$VBoxContainer/PanelContainer/Label.text = "%d/%d" % [remaining_energy, max_energy]

func _on_tile_interacted_with(tile: MapTile) -> void:
	max_energy += tile.max_energy_granted
	remaining_energy += tile.max_energy_granted + tile.energy_granted
	update_energy_bar()

func _on_item_used(item: Inventory.Item) -> void:
	match item:
		Inventory.Item.AMBIENT_ENERGY:
			remaining_energy += 10
