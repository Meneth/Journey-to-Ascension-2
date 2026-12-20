class_name PermanentBoost

extends Control

enum Boost {
	MANA_CRYSTAL,
	MAGICAL_AMULET,
	NONE,
}

const ICONS := {
	Boost.MANA_CRYSTAL: preload("res://icons/items/ambient_energy.png"),
	Boost.MAGICAL_AMULET: preload("res://icons/amulet.png"),
}

const Names: Dictionary[Boost, String] = {
	Boost.MANA_CRYSTAL: "Mana Crystal Interactions",
	Boost.MAGICAL_AMULET: "Magical Amulet Interactions",
}

@export var amount_label: Label
@export var icon: TextureRect

var boost: Boost = Boost.NONE
var amount = 1

func setup(boost_: Boost, amount_: int) -> void:
	boost = boost_
	amount = amount_
	amount_label.text = "x%d" % amount

	if ICONS.has(boost_):
		icon.texture = ICONS[boost_]

func _make_custom_tooltip(_for_text: String) -> Object:
	var generator := Tooltip.PermanentBoostGenerator.new(self)
	return Tooltip.create_generator_tooltip(generator)
