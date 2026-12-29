class_name Pathfinding

var map: MapManager
var map_data: MapManager.MapData

var _prefix_bounds := Rect2i()
var _row_prefix: Array[PackedInt64Array] = []   # _row_prefix[y - min.y][x - min.x]
var _col_prefix: Array[PackedInt64Array] = []   # _col_prefix[x - min.x][y - min.y]
var _path_prefix := PackedInt64Array()          # rebuilt per simplify_path call

func _init(map_: MapManager, map_data_: MapManager.MapData) -> void:
	map = map_
	map_data = map_data_
	_build_map_prefixes(map.get_uncovered_bounds())

func _get_tile_cost(tile_id: Vector2i) -> int:
	return map.get_pathfinding_cost(tile_id, map_data)

func _build_map_prefixes(bounds: Rect2i) -> void:
	# bounds = the rectangle of walkable-relevant map, e.g. your AStarGrid2D region
	_prefix_bounds = bounds
	_row_prefix.clear()
	_col_prefix.clear()
	for _y in bounds.size.y:
		var row := PackedInt64Array()
		row.resize(bounds.size.x)
		_row_prefix.append(row)
	for _x in bounds.size.x:
		var col := PackedInt64Array()
		col.resize(bounds.size.y)
		_col_prefix.append(col)

	for y in range(bounds.position.y, bounds.end.y):
		var ri := y - bounds.position.y
		for x in range(bounds.position.x, bounds.end.x):
			var ci := x - bounds.position.x
			var cost := _get_tile_cost(Vector2i(x, y))
			# inclusive prefix: sum of costs from the rect edge up to and including this cell
			_row_prefix[ri][ci] = (_row_prefix[ri][ci - 1] if ci > 0 else 0) + cost
			_col_prefix[ci][ri] = (_col_prefix[ci][ri - 1] if ri > 0 else 0) + cost

func _sub_path_cost(i: int, j: int) -> float:
	return float(_path_prefix[j] - _path_prefix[i])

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
	# requires a, b inside _prefix_bounds and aligned on one axis
	if a.x == b.x:
		var col := _col_prefix[a.x - _prefix_bounds.position.x]
		var ai := a.y - _prefix_bounds.position.y
		var bi := b.y - _prefix_bounds.position.y
		if ai > bi:
			var temp := ai
			ai = bi - 1
			bi = temp -1
		
		return float(col[bi] - col[ai])
	else:
		var row := _row_prefix[a.y - _prefix_bounds.position.y]
		var ai := a.x - _prefix_bounds.position.x
		var bi := b.x - _prefix_bounds.position.x
		if ai > bi:
			var temp := ai
			ai = bi - 1
			bi = temp -1
		return float(row[bi] - row[ai])

func _l_cells(a: Vector2i, b: Vector2i, incoming_dir: Vector2i) -> Array[Vector2i]:
	# The full cell list of the cheaper L from a to b.
	var corner_x_first := Vector2i(b.x, a.y)
	var corner_y_first := Vector2i(a.x, b.y)
	var cost_x := _axis_cost(a, corner_x_first) + _axis_cost(corner_x_first, b)
	var cost_y := _axis_cost(a, corner_y_first) + _axis_cost(corner_y_first, b)
	
	var continues_x = false
	if cost_x == cost_y:
		var dir_x := signi(b.x - a.x)
		var dir_y := signi(b.y - a.y)
		continues_x = (dir_x != 0 and incoming_dir.x == dir_x) or (dir_x == 0 and incoming_dir.x != 0)

	if continues_x or cost_x < cost_y:
		return _get_straight_line_cells(a, corner_x_first) + _get_straight_line_cells(corner_x_first, b)
	return _get_straight_line_cells(a, corner_y_first) + _get_straight_line_cells(corner_y_first, b)

func simplify_path(raw: Array[Vector2i]) -> Array[Vector2i]:
	if raw.is_empty():
		return raw
	
	var n := raw.size()
	_path_prefix = PackedInt64Array()
	_path_prefix.resize(n)
	_path_prefix[0] = 0
	for k in range(1, n):
		_path_prefix[k] = _path_prefix[k - 1] + _get_tile_cost(raw[k])

	var result: Array[Vector2i] = [raw[0]]
	var i := 0
	var incoming := Vector2i.ZERO
	while i < raw.size() - 1:
		var j := raw.size() - 1
		# find as big a chunk of tiles as possible to replace with an L
		while j > i + 1 and _l_path_cost(raw[i], raw[j]) > _sub_path_cost(i, j) + 0.001:
			j -= 1
		assert(_l_path_cost(raw[i], raw[j]) == _sub_path_cost(i, j))
		for cell in _l_cells(raw[i], raw[j], incoming):
			result.append(cell)
		
		incoming = result[-1] - result[-2]
		i = j
	return result
