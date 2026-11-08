extends Control

var max_energy := 25.0
var remaining_energy := max_energy
var play_area: PlayArea = null

# Called when the node enters the scene tree for the first time.
func _ready() -> void:
	play_area = $VBoxContainer/PlayArea
	update_energy_bar()
	play_area.mana_tile_interacted_with.connect(_on_mana_tile_interacted_with)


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

func _on_mana_tile_interacted_with() -> void:
	max_energy += 3
	remaining_energy += 3
	update_energy_bar()
