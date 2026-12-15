extends "res://combat/topdown_prototype/candidate_monster.gd"

func _ready() -> void:
	super._ready()
	agent.radius = body_radius()
	agent.avoidance_enabled = true
	agent.target_desired_distance = 0.72
	agent.path_desired_distance = 0.72

func _follow(destination: Vector3, speed: float) -> bool:
	if _fallback_goal.is_finite() and global_position.distance_squared_to(_fallback_goal) > 0.58:
		# Keep the escape waypoint long enough to round the obstacle.
		# The parent's no-progress check can still replace a blocked waypoint.
		_repath = maxf(_repath, 0.05)
	return super._follow(destination, speed)

func _find_recovery_goal(toward: Vector3) -> Vector3:
	var nav := agent.get_navigation_map()
	var side := toward.cross(Vector3.UP) * _stuck_turn
	for direction: Vector3 in [side, -side, -toward, (side-toward).normalized(), (-side-toward).normalized()]:
		for distance: float in [1.45, 2.25]:
			var trial := global_position + direction * distance
			var goal := NavigationServer3D.map_get_closest_point(nav, trial)
			var movement := (goal-global_position).slide(Vector3.UP)
			if movement.length_squared() < 0.64 or movement.dot(direction) < 0.65:
				continue
			if test_move(global_transform, movement):
				continue
			var path := NavigationServer3D.map_get_path(nav, global_position, goal, true)
			if path.size() >= 2 and path[-1].distance_squared_to(goal) < 0.16:
				return goal
	return super._find_recovery_goal(toward)
