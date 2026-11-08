class_name Inventory

extends Control

enum Item { NONE, AMBIENT_ENERGY }

signal used_item(item: Item)

var items: Dictionary[Item, int] = {}

func get_item_count(item: Item) -> int:
	return items.get(item, 0)

func use_item(item: Item) -> void:
	var item_count := get_item_count(item)
	if item_count <= 0:
		push_error("Trying to use item you don't have")
		return
	
	items[item] -= 1
	used_item.emit(item)

func add_item(item: Item) -> void:
	items[item] = get_item_count(item) + 1

func has_item(item: Item) -> bool:
	return get_item_count(item) > 0 or item == Item.NONE

func _on_entered_tile(tile: MapTile) -> void:
	if tile.item != Item.NONE:
		add_item(tile.item)
