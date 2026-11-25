class_name Inventory

extends Control

enum Item { NONE, AMBIENT_ENERGY }
static var ItemNames: Dictionary[Item, String] = {
	Item.AMBIENT_ENERGY: "Ambient Energy"
}

const ENTRY_SCENE := preload("res://inventory/inventory_entry.tscn")

var items: Dictionary[Item, int] = {}

func get_item_count(item: Item) -> int:
	return items.get(item, 0)

func use_item(item: Item, amount: int) -> void:
	if item == Item.NONE:
		return

	var item_count := get_item_count(item)
	if item_count < amount:
		push_error("Trying to use item you don't have")
		return
	
	items[item] -= amount
	render_item_list()

func add_item(item: Item) -> void:
	items[item] = get_item_count(item) + 1
	render_item_list()

func has_item(item: Item) -> bool:
	return get_item_count(item) > 0 or item == Item.NONE

func _on_entered_tile(tile: MapTile) -> void:
	if tile.granted_item != Item.NONE:
		add_item(tile.granted_item)

func render_item_list() -> void:
	for node in get_children():
		remove_child(node)
		node.queue_free()
	
	for item in Item.values():
		if items.has(item):
			var entry = ENTRY_SCENE.instantiate()
			entry.setup(item, get_item_count(item))
			add_child(entry)

func restart_loop() -> void:
	for item in items.keys():
		items[item] = 0
	
	render_item_list()

func to_json_data() -> Dictionary:
	return {"items": items, "test": 3}

func from_json_data(data: Dictionary) -> void:
	items.clear()
	# Necessary cuz of differing types. Annoying
	var raw_items: Dictionary = data.get("items", {})
	for key in raw_items:
		items[int(key)] = int(raw_items[key])
