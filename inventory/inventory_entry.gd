class_name InventoryEntry

extends Control

const Item = Inventory.Item

@export var BORDER_NONE := Color.TRANSPARENT
@export var BORDER_GAINED := Color.BLUE
@export var BORDER_USED := Color.ORANGE

const ICONS := {
	Item.MANA: preload("res://icons/items/ambient_energy.png"),
	Item.WOODEN_SPEAR: preload("res://icons/items/spear.png"),
	Item.LUMBER: preload("res://icons/items/lumber.png"),
	Item.PLANKS: preload("res://icons/items/planks.png"),
	Item.WOODEN_SHIELD: preload("res://icons/items/shield.png"),
}

enum Highlight {
	USED,
	GAINED,
	NONE,
}

@export var amount_label: Label
@export var icon: TextureRect

var item: Item = Item.NONE
var amount = 1
var panel: StyleBoxFlat = null

func setup_item(item_: Inventory.Item, amount_: int) -> void:
	item = item_
	amount = amount_
	amount_label.text = "x%d" % amount

	if ICONS.has(item_):
		icon.texture = ICONS[item_]
	
	panel = get_theme_stylebox("panel").duplicate()
	add_theme_stylebox_override("panel", panel)

func create_tooltip_generator() -> Tooltip.TooltipGenerator:
	var generator := Tooltip.InventoryEntryGenerator.new(self)
	return generator

func get_tooltip_name() -> String:
	return Inventory.ItemNames[item]

func set_highlight(value: Highlight) -> void:
	match value:
		Highlight.USED:
			panel.border_color = BORDER_USED
		Highlight.GAINED:
			panel.border_color = BORDER_GAINED
		Highlight.NONE:
			panel.border_color = BORDER_NONE
