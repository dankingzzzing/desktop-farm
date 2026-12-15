extends SceneTree

const Arena = preload("res://combat/maps/map03_test.tscn")

func _initialize() -> void:
	call_deferred("_run")

func _run() -> void:
	var map := Arena.instantiate()
	map.initial_enemies = 0
	map.phase_batches = PackedInt32Array([0, 0, 0, 0, 0])
	root.add_child(map)
	current_scene = map
	for frame in 8:
		await physics_frame
	var nav: RID = map.navigation.get_navigation_map()
	var space: PhysicsDirectSpaceState3D = map.get_world_3d().direct_space_state
	var failures := 0
	for x in [-2.0, 0.0, 2.0]:
		var front := Vector3(x, 1.8, -57.5)
		var back := Vector3(x, 1.8, -63)
		var route := NavigationServer3D.map_get_path(nav, front, back, true)
		var clear := true
		for y in [0.45, 1.4, 2.0]:
			var ray := PhysicsRayQueryParameters3D.create(front + Vector3.UP * y, back + Vector3.UP * y, 1)
			clear = clear and space.intersect_ray(ray).is_empty()
		var ok := clear and route.size() >= 2 and route[-1].distance_to(back) < 0.55
		print("GATE x=", x, " ", "PASS" if ok else "FAIL")
		failures += int(not ok)
	print("GATE errors ", failures)
	quit(int(failures > 0))
