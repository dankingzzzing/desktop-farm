extends Control

const Warnings = preload("res://combat/maps/expedition_warnings.gd")
const COLOR := Color("#ffc26a")
const OUTLINE := Color("#342525")

var _mask := 0

func set_directions(mask: int) -> void:
	if _mask != mask:
		_mask = mask
		queue_redraw()

func _draw() -> void:
	if _mask & Warnings.LEFT:
		_arrow(Vector2(24, size.y * 0.5), Vector2.LEFT)
	if _mask & Warnings.RIGHT:
		_arrow(Vector2(size.x - 24, size.y * 0.5), Vector2.RIGHT)
	if _mask & Warnings.TOP:
		_arrow(Vector2(size.x * 0.5, 145), Vector2.UP)
	if _mask & Warnings.BOTTOM:
		_arrow(Vector2(size.x * 0.5, size.y - 24), Vector2.DOWN)

func _arrow(tip: Vector2, outward: Vector2) -> void:
	var right := outward.orthogonal()
	var inner := tip - outward * 25.0
	var triangle := PackedVector2Array([tip, inner + right * 15.0, inner - outward * 5.0, inner - right * 15.0])
	draw_colored_polygon(triangle, COLOR)
	triangle.append(tip)
	draw_polyline(triangle, OUTLINE, 2.5, true)
