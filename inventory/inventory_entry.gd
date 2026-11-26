class_name InventoryEntry

extends Label

func setup_consumable(item: Inventory.Consumable, amount: int) -> void:
	text = "%s: %d" % [Inventory.ConsumableNames[item], amount]

func setup_equipment(item: Inventory.Equipment, amount: int) -> void:
	text = "%s: %d" % [Inventory.EquipmentNames[item], amount]
