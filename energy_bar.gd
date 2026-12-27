extends ProgressBar

func create_tooltip_generator() -> Tooltip.TooltipGenerator:
	var generator := Tooltip.EnergyGenerator.new()
	return generator
