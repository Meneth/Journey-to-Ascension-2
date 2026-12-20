class_name InventoryEntry

extends Control

const Item = Inventory.Item

const ICONS := {
	Item.AMBIENT_ENERGY: preload("res://icons/items/ambient_energy.png"),
	Item.WOODEN_SPEAR: preload("res://icons/items/spear.png"),
	Item.LUMBER: preload("res://icons/items/lumber.png"),
	Item.PLANKS: preload("res://icons/items/planks.png"),
	Item.WOODEN_SHIELD: preload("res://icons/items/shield.png"),
}

@export var amount_label: Label
@export var icon: TextureRect

var item: Item = Item.NONE
var amount = 1

func setup_item(item_: Inventory.Item, amount_: int) -> void:
	item = item_
	amount = amount_
	amount_label.text = "x%d" % amount

	if ICONS.has(item_):
		icon.texture = ICONS[item_]

func _make_custom_tooltip(_for_text: String) -> Object:
	var generator := Tooltip.InventoryEntryGenerator.new(self)
	return Tooltip.create_generator_tooltip(generator)

func get_tooltip_name() -> String:
	return Inventory.ItemNames[item]
