extends MapTile

func calc_interaction_cost() -> int:
	return floor(interaction_cost * pow(1.5, interaction_count))
