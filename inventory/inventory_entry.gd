class_name InventoryEntry

extends Label

func setup_consumable(item: Inventory.Item, amount: int) -> void:
	text = "%s: %d" % [Inventory.ItemNames[item], amount]

func setup_equipment(item: Inventory.Item, amount: int) -> void:
	text = "%s: %d" % [Inventory.ItemNames[item], amount]
