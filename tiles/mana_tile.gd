extends MapTile

func can_interact() -> bool:
	return true

func calc_interaction_cost() -> float:
	return pow(1.5, interaction_count)
