extends SceneTree

const MAPS := [
	preload("res://combat/maps/checkpoint_expedition.tscn"),
	preload("res://combat/maps/map02_test.tscn"),
	preload("res://combat/maps/map03_test.tscn"),
]
var failures := 0

func _initialize() -> void:
	call_deferred("_run")

func _run() -> void:
	for scene: PackedScene in MAPS:
		var map: Node3D = scene.instantiate()
		map.initial_enemies = 0
		map.phase_batches = PackedInt32Array([0, 0, 0, 0, 0])
		root.add_child(map)
		current_scene = map
		for frame in 8:
			await physics_frame
		var count := 0
		var nav: RID = map.navigation.get_navigation_map()
		var origin: Vector3 = map.player.global_position
		for marker: Marker3D in map.spawns.markers:
			var point: Vector3 = map.spawns.validate_ground(marker, map)
			if point.is_finite():
				var route := NavigationServer3D.map_get_path(nav, origin, point, true)
				if route.size() >= 2 and route[-1].distance_to(point) < 0.65:
					count += 1
					continue
			print("UNREACHABLE ", map.map_id, " ", marker.name, " ", marker.global_position)
			failures += 1
		print("SPAWNS ", map.map_id, " ", count, "/", map.spawns.markers.size())
		current_scene = null
		map.queue_free()
		await process_frame
	print("SPAWN AUDIT errors ", failures)
	quit(int(failures > 0))
