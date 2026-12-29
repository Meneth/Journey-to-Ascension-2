class_name Pathfinding

var map: MapManager
var map_data: MapManager.MapData

func _init(map_: MapManager, map_data_: MapManager.MapData) -> void:
	map = map_
	map_data = map_data_

func _get_tile_cost(tile_id: Vector2i) -> int:
	var tile := map.get_tile(tile_id, map_data)
	if not tile:
		return INT32_MAX
	
	if not tile.is_traverisble():
		return  INT32_MAX
	
	return tile.calc_enter_cost()

func _sub_path_cost(raw: Array[Vector2i], i: int, j: int) -> float:
	var cost := 0.0
	for k in range(i, j):
		cost += _get_tile_cost(raw[k + 1])
	return cost

# Gives the cheapest L-shaped path between two positions
func _l_path_cost(a: Vector2i, b: Vector2i) -> float:
	var corner_x_first := Vector2i(b.x, a.y)
	var corner_y_first := Vector2i(a.x, b.y)
	var cost_x := _axis_cost(a, corner_x_first) + _axis_cost(corner_x_first, b)
	var cost_y := _axis_cost(a, corner_y_first) + _axis_cost(corner_y_first, b)
	return minf(cost_x, cost_y)

func _get_straight_line_cells(a: Vector2i, b: Vector2i) -> Array[Vector2i]:
	var cells: Array[Vector2i] = []
	var step := Vector2i(signi(b.x - a.x), signi(b.y - a.y))
	assert(abs(step.x) + abs(step.y) <= 1, "Not a straight line")
	var cur := a
	while cur != b:
		cur += step
		cells.append(cur)
	return cells

func _axis_cost(a: Vector2i, b: Vector2i) -> float:
	var cells := _get_straight_line_cells(a, b)
	return _sub_path_cost(cells, -1, cells.size() - 1)

func _l_cells(a: Vector2i, b: Vector2i) -> Array[Vector2i]:
	# The full cell list of the cheaper L from a to b.
	var corner_x_first := Vector2i(b.x, a.y)
	var corner_y_first := Vector2i(a.x, b.y)
	var cost_x := _axis_cost(a, corner_x_first) + _axis_cost(corner_x_first, b)
	var cost_y := _axis_cost(a, corner_y_first) + _axis_cost(corner_y_first, b)
	if cost_x <= cost_y:
		return _get_straight_line_cells(a, corner_x_first) + _get_straight_line_cells(corner_x_first, b)
	return _get_straight_line_cells(a, corner_y_first) + _get_straight_line_cells(corner_y_first, b)

func simplify_path(raw: Array[Vector2i]) -> Array[Vector2i]:
	if raw.is_empty():
		return raw
	
	var result: Array[Vector2i] = [raw[0]]
	var i := 0
	while i < raw.size() - 1:
		var j := raw.size() - 1
		# find as big a chunk of tiles as possible to replace with an L
		while j > i + 1 and _l_path_cost(raw[i], raw[j]) > _sub_path_cost(raw, i, j) + 0.001:
			j -= 1
		assert(_l_path_cost(raw[i], raw[j]) == _sub_path_cost(raw, i, j))
		for cell in _l_cells(raw[i], raw[j]):
			result.append(cell)
		i = j
	return result
