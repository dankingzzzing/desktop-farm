extends "res://combat/topdown_prototype/candidate_monster.gd"

func _follow(destination: Vector3, speed: float) -> bool:
	if profile.title == &"Deer" and state == State.CHASE:
		var approach := (player.global_position - global_position).slide(Vector3.UP)
		var distance := approach.length()
		if distance > 2.7 and distance < 7.0 and _visible_player():
			var side := 1.0 if get_instance_id() % 2 == 0 else -1.0
			var lateral := approach.normalized().cross(Vector3.UP) * side
			var flank := player.global_position + lateral * 1.35
			var nav := agent.get_navigation_map()
			if NavigationServer3D.map_get_iteration_id(nav) > 0:
				var surface := NavigationServer3D.map_get_closest_point(nav, flank)
				if surface.distance_to(flank) < .55:
					destination = surface
	return super._follow(destination, speed)
