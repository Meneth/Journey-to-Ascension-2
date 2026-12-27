class_name DestinationIndicator

extends Control

@export var STROKE_COLOR: Color
@export var FILL_COLOR: Color
@export var width: float
@export var stroke_width: float
@export var arrowhead_width: float

var points: Array[Vector2] = []
var tri_points: Array[Vector2] = []

func setup(points_: Array[Vector2]) -> void:
	points = points_
	tri_points.clear()
	
	if not points.is_empty():
		var last_point := points[-1]
		var angle := (points[-2] - points[-1]).angle() + PI / 2.0
		var head_length : = arrowhead_width * sqrt(3) / 2.0
		var head_offset = head_length * 0.4
		tri_points.append(last_point + Vector2(-arrowhead_width / 2.0, -head_offset).rotated(angle))
		tri_points.append(last_point + Vector2(arrowhead_width / 2.0, -head_offset).rotated(angle))
		tri_points.append(last_point + Vector2(0, head_length - head_offset).rotated(angle))
		# Ensures it overlaps the viewport and doesn't get culled
		set_size(points[-1])
		
	queue_redraw()

func _draw() -> void:
	if points.is_empty():
		return
		
	var stroke_points := points.duplicate()
	var start_dir := (points[1] - points[0]).normalized()
	stroke_points[0] -= start_dir * (stroke_width * 0.5)
	draw_polyline(stroke_points, STROKE_COLOR, width + stroke_width, true)
	
	draw_colored_polygon(tri_points, FILL_COLOR)
	var outline := tri_points.duplicate()
	outline.append(tri_points[0])
	draw_polyline(outline, STROKE_COLOR, stroke_width / 2.0, true)
	# Fill is last so it is on top of the arrow's stroke
	draw_polyline(points, FILL_COLOR, width)
