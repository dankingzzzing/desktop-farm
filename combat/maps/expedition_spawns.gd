extends RefCounted

const POINT_COOLDOWN := 12.0
const OCCUPIED_RADIUS := 2.5
const CHECK_OFFSETS := [Vector3(0, 0.6, 0), Vector3(0, 1.65, 0),
	Vector3(0.37, 1.0, 0), Vector3(-0.37, 1.0, 0),
	Vector3(0, 1.0, 0.37), Vector3(0, 1.0, -0.37)]

var markers: Array[Marker3D] = []
var ready_at: Dictionary = {}
var _clearance := PhysicsShapeQueryParameters3D.new()

func _init() -> void:
	var capsule := CapsuleShape3D.new()
	capsule.radius = 0.50
	capsule.height = 1.85
	_clearance.shape = capsule
	_clearance.collision_mask = 9

func setup(layout: Node3D) -> void:
	for child in layout.get_children():
		if child is Marker3D:
			markers.append(child)

func reset() -> void:
	ready_at.clear()

func deny_near(point: Vector3, elapsed: float) -> void:
	for marker in markers:
		if marker.global_position.distance_squared_to(point) < OCCUPIED_RADIUS * OCCUPIED_RADIUS:
			ready_at[marker] = elapsed + POINT_COOLDOWN

func validate_ground(marker: Marker3D, map: Node3D) -> Vector3:
	var sample := marker.global_position
	var nav: RID = map.navigation.get_navigation_map()
	var vertex := NavigationServer3D.map_get_closest_point(nav, sample)
	if not map.config.bounds.has_point(vertex) or (vertex - sample).slide(Vector3.UP).length_squared() > 0.36:
		return Vector3.INF
	var space := map.get_world_3d().direct_space_state
	var ray := PhysicsRayQueryParameters3D.create(vertex + Vector3.UP * 0.8, vertex - Vector3.UP * 1.2, 1)
	var floor_hit := space.intersect_ray(ray)
	if floor_hit.is_empty() or floor_hit.normal.y < 0.65:
		return Vector3.INF
	var point := Vector3(vertex.x, floor_hit.position.y + 0.10, vertex.z)
	_clearance.transform.origin = point + Vector3.UP
	if not space.intersect_shape(_clearance, 1).is_empty():
		return Vector3.INF
	return point

func choose(map: Node3D) -> Dictionary:
	var origin: Vector3 = map.player.global_position
	var nav: RID = map.navigation.get_navigation_map()
	var camera: Camera3D = map.player.camera
	var choices := markers.duplicate()
	choices.shuffle()
	for marker: Marker3D in choices:
		if float(ready_at.get(marker, -1.0)) > map.elapsed:
			continue
		var distance: float = (marker.global_position - origin).slide(Vector3.UP).length()
		if distance < map.spawn_distance.x or distance > map.spawn_distance.y:
			continue
		var point := validate_ground(marker, map)
		if not point.is_finite():
			continue
		distance = (point - origin).slide(Vector3.UP).length()
		if distance < map.spawn_distance.x or distance > map.spawn_distance.y:
			continue
		if map.enemies.any(func(enemy): return enemy.global_position.distance_squared_to(point) < OCCUPIED_RADIUS * OCCUPIED_RADIUS):
			continue
		if visible_from(camera, map.get_world_3d().direct_space_state, point):
			continue
		var path := NavigationServer3D.map_get_path(nav, origin, point, true)
		if path.size() < 2 or path[-1].distance_to(point) > 0.65:
			continue
		var path_length := 0.0
		for i in range(1, path.size()):
			path_length += path[i - 1].distance_to(path[i])
		ready_at[marker] = map.elapsed + POINT_COOLDOWN
		return {"point": point, "marker": marker.name, "distance": distance, "path_length": path_length}
	return {}

func visible_from(camera: Camera3D, space: PhysicsDirectSpaceState3D, point: Vector3) -> bool:
	for offset: Vector3 in CHECK_OFFSETS:
		var sample := point + offset
		if camera.is_position_in_frustum(sample):
			var ray := PhysicsRayQueryParameters3D.create(camera.global_position, sample, 1)
			if space.intersect_ray(ray).is_empty():
				return true
	return false
