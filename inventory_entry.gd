class_name InventoryEntry

extends Label

func setup(item: Inventory.Item, amount: int) -> void:
	text = "%s: %d" % [Inventory.Item.keys()[item], amount]
