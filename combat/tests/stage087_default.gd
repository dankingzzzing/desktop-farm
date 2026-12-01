extends SceneTree

const Arena = preload("res://combat/maps/checkpoint_expedition.tscn")
var map: Node3D

func _initialize() -> void:
	call_deferred("run")

func travel(goal: Vector3) -> bool:
	var actor = map.player
	var nav: RID = map.navigation.get_navigation_map()
	var route := NavigationServer3D.map_get_path(nav, actor.position, goal, true)
	for point in route:
		for attempt in 130:
			var offset: Vector3 = (point - actor.global_position).slide(Vector3.UP)
			if offset.length() < 0.55:
				break
			if actor.health <= 0:
				return false
			var direction := offset.normalized()
			actor.step_movement(actor.get_physics_process_delta_time(), Vector2(direction.x, direction.z), true)
			await physics_frame
	return actor.position.distance_to(goal) < 2.5

func run() -> void:
	seed(8701)
	Engine.time_scale = 2.0
	map = Arena.instantiate()
	root.add_child(map)
	current_scene = map
	for tick in 10:
		await physics_frame
	map.player.set_physics_process(false)
	await travel(map.portal)
	map.interact()
	var direction := Vector3.FORWARD
	var actor = map.player
	var space := map.get_world_3d().direct_space_state
	for frame in 4400:
		if actor.health <= 0 or map.phase == map.Expedition.OPEN:
			break
		if frame % 6 == 0:
			var score_best := -INF
			var next_direction := direction
			for index in 32:
				var angle := TAU * index / 32.0
				var candidate := Vector3(cos(angle),0,sin(angle))
				var future: Vector3 = actor.global_position + candidate * 2.4
				var ray := PhysicsRayQueryParameters3D.create(actor.global_position + Vector3.UP, future + Vector3.UP, 1)
				if not space.intersect_ray(ray).is_empty():
					continue
				var portal_distance: float = future.distance_to(map.portal)
				if portal_distance > 13 or future.z < -82.7:
					continue
				var gap := 10.0
				for enemy in map.enemies:
					var closer: Vector3 = enemy.global_position.move_toward(actor.global_position, 0.7)
					gap = minf(gap, future.distance_to(closer))
				var score := gap + direction.dot(candidate) * 0.6 - portal_distance * 0.08
				if score > score_best:
					score_best = score
					next_direction = candidate
			direction = next_direction
		actor.step_movement(actor.get_physics_process_delta_time(), Vector2(direction.x, direction.z), true)
		await physics_frame
	if map.phase == map.Expedition.OPEN:
		await travel(map.portal)
		map.interact()
	var passed: bool = map.result.get("outcome") == &"success"
	print("DEFAULT outcome ", map.result, " charge ", map.charged, " hp ", map.player.health)
	print("DEFAULT errors ", int(not passed))
	quit(int(not passed))
