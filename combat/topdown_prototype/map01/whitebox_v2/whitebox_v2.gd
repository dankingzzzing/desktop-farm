extends "res://combat/topdown_prototype/map01/map01.gd"

const Campus = preload("res://combat/topdown_prototype/map01/whitebox_v2/layout_v2.gd")
const POINTS: Array[Vector2] = [
	Vector2(-22,18),Vector2(22,18),Vector2(-30,9),Vector2(-22,7),
	Vector2(-29,-9),Vector2(-20,-10),Vector2(-20,-19),Vector2(-32,-22),
	Vector2(0,0),Vector2(0,-21),Vector2(15,3),Vector2(22,12),
	Vector2(32,-5),Vector2(20,-14),Vector2(28,-25),Vector2(10,-29),
	Vector2(-10,-29),Vector2(0,-36)
]

func build_map() -> void:
	spawn = Vector3(0,.04,32)
	site.build("industrial")
	site.follow_bounds = Rect2(-37,-38,74,73)
	site.camera.far = 220
	site.add_child(Campus.new())

func world_point(at: Vector2) -> Vector3:
	return Vector3(at.x,0,at.y)

func initial_spawns() -> Array[Vector3]:
	return [Vector3(-6,.04,3),Vector3(8,.04,3),Vector3(0,.04,-7)]

func make_reinforcements() -> Node:
	var director := super.make_reinforcements()
	director.interval = 9.0
	director.spawn_points.clear()
	for point in POINTS:
		director.spawn_points.append(world_point(point))
	return director

func portal_position() -> Vector3:
	return Vector3(0,0,-33)

func entrance_position() -> Vector3:
	return Vector3(-4.7,0,30)
