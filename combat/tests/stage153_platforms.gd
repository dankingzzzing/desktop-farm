extends SceneTree

const Map = preload("res://combat/maps/map02_test.tscn")
const Layout = preload("res://combat/maps/checkpoint_layout.gd")

func _initialize() -> void:
	call_deferred("_run")

func _run() -> void:
	var map := Map.instantiate()
	map.initial_enemies = 0
	map.phase_batches = PackedInt32Array([0, 0, 0, 0, 0])
	root.add_child(map)
	current_scene = map
	for frame in 8:
		await physics_frame
	var nav: RID = map.navigation.get_navigation_map()
	var space: PhysicsDirectSpaceState3D = map.get_world_3d().direct_space_state
	var errors := 0
	for x in [-20.0, 20.0]:
		for z in [-16.0, -41.0, -62.0]:
			var height := Layout.ground_height(z) + 0.75
			var top := Vector3(x, height, z)
			var ray := PhysicsRayQueryParameters3D.create(top + Vector3.UP, top - Vector3.UP, 1)
			var hit := space.intersect_ray(ray)
			var ok: bool = not hit.is_empty() and absf(hit.position.y - height) < 0.06
			for direction in [-1.0, 1.0]:
				var end_z: float = z + direction * 6.0
				var approach := Vector3(x, Layout.ground_height(end_z), end_z)
				var route := NavigationServer3D.map_get_path(nav, approach, top, true)
				ok = ok and route.size() >= 2 and route[-1].distance_to(top) < 0.48
			errors += int(not ok)
			print("PLATFORM ", top, " ", "PASS" if ok else "FAIL")
	print("PLATFORM errors ", errors)
	quit(int(errors > 0))
