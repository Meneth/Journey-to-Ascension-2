extends Control

var max_energy := 100.0
var remaining_energy := max_energy
var play_area: PlayArea = null

# Called when the node enters the scene tree for the first time.
func _ready() -> void:
	play_area = $VBoxContainer/PlayArea
	$VBoxContainer/EnergyBar.max_value = max_energy


# Called every frame. 'delta' is the elapsed time since the previous frame.
func _process(delta: float) -> void:
	if play_area.pawn.is_acting():
		remaining_energy -= delta * 20
	if remaining_energy <= 0:
		remaining_energy = 0
		play_area.is_active = false
	
	$VBoxContainer/EnergyBar.value = remaining_energy
