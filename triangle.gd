extends Control
## An isosceles triangle centered on its centroid, not its bounding box.
## Same fixed geometry and color in presentation and every answer button.
const RADIUS := 43.0
var angle := 0.0:
	set(value):
		angle = value
		queue_redraw()

func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	resized.connect(queue_redraw)

func vertices() -> PackedVector2Array:
	var points := PackedVector2Array()
	# Deliberately not equilateral: 0 and 135 degrees must remain distinct.
	for point in [Vector2(0, -42), Vector2(30, 21), Vector2(-30, 21)]:
		points.append(point.rotated(deg_to_rad(angle)) + size / 2.0)
	return points

func _draw() -> void:
	var points := vertices()
	draw_colored_polygon(points, Color("e9b949"))
	points.append(points[0])
	draw_polyline(points, Color("e9b949").lightened(0.22), 1.5, true)
