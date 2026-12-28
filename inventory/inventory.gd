class_name Inventory

extends Control

enum Item { 
	NONE, 
	MANA,
	LUMBER,
	PLANKS,
	WOODEN_SPEAR,
	WOODEN_SHIELD,
}

const ItemNames: Dictionary[Item, String] = {
	Item.MANA: "Mana",
	Item.LUMBER: "Lumber",
	Item.PLANKS: "Planks",
	Item.WOODEN_SPEAR: "Wooden Spear",
	Item.WOODEN_SHIELD: "Wooden Shield",
}

const ItemDescriptions: Dictionary[Item, String] = {
	Item.MANA: "Can be turned into Energy at a Meditation Spot. Has other uses as well",
	Item.LUMBER: "Can be used for crafting a variety of Items",
	Item.PLANKS: "Handy for building things",
	Item.WOODEN_SPEAR: "Lets you fight enemies.\nIncreases Strength by 1",
	Item.WOODEN_SHIELD: "Increases Defense of Pawns by 1, effectively reducing enemy Strength by 1",
}

const ENTRY_SCENE := preload("res://inventory/inventory_entry.tscn")

@export var pawn_manager = PawnManager

var items: Dictionary[Item, int] = {
	Item.MANA: 0 # Shown from start for UX purposes
}
var item_entries: Dictionary[Item, InventoryEntry] = {}

func is_equipment(item: Item) -> bool:
	match item:
		Item.WOODEN_SPEAR:
			return true
	
	return false

func get_item_count(item: Item) -> int:
	return items.get(item, 0)

func use_item(item: Item, amount: int) -> void:
	if item == Item.NONE:
		return
	
	assert(!is_equipment(item), "Trying to use up equipment")

	var count := get_item_count(item)
	if count < amount:
		push_error("Trying to use item you don't have")
		return
	
	items[item] -= amount
	render_item_list()

func add_item(item: Item, amount: int) -> void:
	if item == Item.NONE:
		return

	items[item] = get_item_count(item) + amount
	render_item_list()

func has_item(item: Item) -> bool:
	return get_item_count(item) > 0 or item == Item.NONE

func _on_entered_tile(tile: MapTile) -> void:
	if tile.granted_item != Item.NONE:
		add_item(tile.granted_item, tile.calc_items_granted())
	if tile.enter_item_cost != Item.NONE:
		use_item(tile.enter_item_cost, 1)

func render_item_list() -> void:
	item_entries.clear()

	for node in get_children():
		remove_child(node)
		node.queue_free()
	
	for item in Item.values():
		if is_equipment(item):
			continue

		if items.has(item):
			var entry = ENTRY_SCENE.instantiate()
			entry.setup_item(item, get_item_count(item))
			add_child(entry)
			item_entries[item] = entry
	
	for item in Item.values():
		if !is_equipment(item):
			continue

		if items.has(item):
			var entry = ENTRY_SCENE.instantiate()
			entry.setup_item(item, get_item_count(item))
			add_child(entry)
			item_entries[item] = entry

func restart_loop() -> void:
	for item in items.keys():
		items[item] = 0
	
	render_item_list()

func calc_strength() -> int:
	return get_item_count(Item.WOODEN_SPEAR) * 1

func calc_defense() -> int:
	return get_item_count(Item.WOODEN_SHIELD) * 1

func calc_max_health() -> int:
	return 500

func can_get_more_of_item(item: Item) -> bool:
	if not is_equipment(item):
		return true
	
	return get_item_count(item) < pawn_manager.pawn_count

func clear_highlights() -> void:
	for item in item_entries.keys():
		item_entries[item].set_highlight(InventoryEntry.Highlight.NONE)

func highlight_items_gained(items_: Array[Item]) -> void:
	for item in items_:
		if item_entries.has(item):
			item_entries[item].set_highlight(InventoryEntry.Highlight.GAINED)

func highlight_items_used(items_: Array[Item]) -> void:
	for item in items_:
		if item_entries.has(item):
			item_entries[item].set_highlight(InventoryEntry.Highlight.USED)

func to_json_data() -> Dictionary:
	return {
		"items": items,
	}

func from_json_data(data: Dictionary) -> void:
	items.clear()
	# Necessary cuz of differing types. Annoying
	var raw_items: Dictionary = data.get("items", {})
	for key in raw_items:
		items[int(key)] = raw_items[key]
