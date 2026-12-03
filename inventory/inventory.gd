class_name Inventory

extends Control

enum Consumable { 
	NONE, 
	AMBIENT_ENERGY,
	WOOD,
	PLANKS,
}
static var ConsumableNames: Dictionary[Consumable, String] = {
	Consumable.AMBIENT_ENERGY: "Ambient Energy",
	Consumable.WOOD: "Wood",
	Consumable.PLANKS: "Planks",
}

enum Equipment { NONE, WOODEN_SPEAR }
static var EquipmentNames: Dictionary[Equipment, String] = {
	Equipment.WOODEN_SPEAR: "Wooden Spear"
}

const ENTRY_SCENE := preload("res://inventory/inventory_entry.tscn")

var consumables: Dictionary[Consumable, int] = {}
var equipment: Dictionary[Equipment, int] = {}

func get_consumable_count(item: Consumable) -> int:
	return consumables.get(item, 0)

func get_equipment_count(item: Equipment) -> int:
	return equipment.get(item, 0)

func use_consumable(consumable: Consumable, amount: int) -> void:
	if consumable == Consumable.NONE:
		return

	var count := get_consumable_count(consumable)
	if count < amount:
		push_error("Trying to use consumable you don't have")
		return
	
	consumables[consumable] -= amount
	render_item_list()

func add_consumable(consumable: Consumable) -> void:
	consumables[consumable] = get_consumable_count(consumable) + 1
	render_item_list()

func add_equipment(item: Equipment) -> void:
	if item == Equipment.NONE:
		return

	equipment[item] = get_equipment_count(item) + 1
	render_item_list()

func has_consumable(consumable: Consumable) -> bool:
	return get_consumable_count(consumable) > 0 or consumable == Consumable.NONE

func _on_entered_tile(tile: MapTile) -> void:
	if tile.granted_consumable != Consumable.NONE:
		add_consumable(tile.granted_consumable)

func render_item_list() -> void:
	for node in get_children():
		remove_child(node)
		node.queue_free()
	
	for item in Consumable.values():
		if consumables.has(item):
			var entry = ENTRY_SCENE.instantiate()
			entry.setup_consumable(item, get_consumable_count(item))
			add_child(entry)
	
	for item in Equipment.values():
		if equipment.has(item):
			var entry = ENTRY_SCENE.instantiate()
			entry.setup_equipment(item, get_equipment_count(item))
			add_child(entry)

func restart_loop() -> void:
	for item in consumables.keys():
		consumables[item] = 0
	for item in equipment.keys():
		equipment[item] = 0
	
	render_item_list()

func calc_strength() -> int:
	return get_equipment_count(Equipment.WOODEN_SPEAR) * 1

func calc_max_health() -> int:
	return 100

func to_json_data() -> Dictionary:
	return {
		"consumables": consumables,
		"equipment": equipment,
	}

func from_json_data(data: Dictionary) -> void:
	consumables.clear()
	equipment.clear()
	# Necessary cuz of differing types. Annoying
	var raw_consumables: Dictionary = data.get("consumables", {})
	for key in raw_consumables:
		consumables[int(key)] = int(raw_consumables[key])
	
	var raw_equipment: Dictionary = data.get("equipment", {})
	for key in raw_equipment:
		equipment[int(key)] = int(raw_equipment[key])
