extends SceneTree

const Map = preload("res://combat/maps/checkpoint_expedition.tscn")
const Ruins = preload("res://combat/maps/map03_test.tscn")
const ENEMIES := [
	preload("res://combat/melee_monster.tscn"),
	preload("res://combat/maps/enemy_agile.tscn"),
	preload("res://combat/maps/enemy_heavy.tscn"),
	preload("res://combat/maps/enemy_ranged.tscn"),
]

func _initialize() -> void:
	call_deferred("_run")

func _run() -> void:
	var map := Map.instantiate()
	map.initial_enemies = 0
	map.phase_batches = PackedInt32Array([0, 0, 0, 0, 0])
	root.add_child(map)
	current_scene = map
	for frame in 12:
		await physics_frame
	var failures := 0
	for scene: PackedScene in ENEMIES:
		var enemy = map._spawn(scene, Vector3(22.75, 0.1, -5))
		enemy.set_physics_process(false)
		await physics_frame
		var from: Vector3 = enemy.global_position
		var target: Vector3 = enemy._find_recovery_goal(Vector3.RIGHT)
		var motion := (target - from).slide(Vector3.UP)
		var clear: bool = not enemy.test_move(enemy.global_transform, motion)
		var ok: bool = target.is_finite() and clear and absf(motion.z) >= 0.60 and enemy.global_position == from
		print("WALL RECOVERY ", scene.resource_path, " ", "PASS" if ok else "FAIL", " position=", from, " target=", target)
		failures += int(not ok)
		map.enemies.erase(enemy)
		enemy.queue_free()
		await process_frame
	failures += await _pursuit(map, "OUTER WALL", Vector3(22.75, 0.10, -5.0), Vector3(22.75, 0.05, -12.0))
	failures += await _pursuit(map, "CARGO CORNER", Vector3(22.6, 0.10, -15.0), Vector3(17.0, 0.05, -15.0), true)
	failures += await _pursuit(map, "NARROW FREIGHT LANE", Vector3(22.6, 0.10, -10.0), Vector3(22.6, 0.05, -21.0))
	map.queue_free()
	await process_frame
	var ruins := Ruins.instantiate()
	ruins.initial_enemies = 0
	ruins.phase_batches = PackedInt32Array([0, 0, 0, 0, 0])
	root.add_child(ruins)
	current_scene = ruins
	for frame in 12:
		await physics_frame
	failures += await _pursuit(ruins, "RUINS DOORWAY", Vector3(0, 1.9, -55), Vector3(0, 1.85, -65))
	print("WALL RECOVERY errors ", failures)
	quit(int(failures > 0))

func _pursuit(map: Node3D, label: String, start: Vector3, target: Vector3, occlusion_required := false) -> int:
	var failures := 0
	for scene: PackedScene in ENEMIES:
		map.player.health = map.player.settings.player_health
		map.player.global_position = target
		var enemy = map._spawn(scene, start)
		var initially_occluded: bool = not enemy._visible_player()
		var attacked := false
		var occlusion_cleared := not occlusion_required
		var max_step := 0.0
		var previous := start
		var progress_anchor := start
		var stalled := 0
		var longest_stall := 0
		var reversals := 0
		var wall_contacts := 0
		var last_goal := Vector3.INF
		var goal_delta := Vector3.ZERO
		var goal_reversals := 0
		var heading := Vector3.ZERO
		for frame in 480:
			await physics_frame
			var position: Vector3 = enemy.global_position
			var motion := (position - previous).slide(Vector3.UP)
			max_step = maxf(max_step, position.distance_to(previous))
			previous = position
			var eligible: bool = enemy._can_strike(position.distance_to(map.player.global_position))
			occlusion_cleared = occlusion_cleared or enemy._visible_player()
			attacked = attacked or (eligible and enemy.state == enemy.State.WINDUP)
			if eligible or position.distance_squared_to(progress_anchor) > 0.09:
				progress_anchor = position
				stalled = 0
			else:
				stalled += 1
				longest_stall = maxi(longest_stall, stalled)
			for collision_index in enemy.get_slide_collision_count():
				var collision: KinematicCollision3D = enemy.get_slide_collision(collision_index)
				if collision.get_collider() is StaticBody3D and absf(collision.get_normal().y) < 0.4:
					wall_contacts += 1
			var goal: Vector3 = enemy.agent.target_position
			if last_goal.is_finite() and goal.distance_squared_to(last_goal) > 0.04:
				var change := (goal - last_goal).slide(Vector3.UP).normalized()
				goal_reversals += int(change.dot(goal_delta) < -0.75)
				goal_delta = change
			last_goal = goal
			if motion.length_squared() > 0.0001:
				var direction := motion.normalized()
				reversals += int(heading.dot(direction) < -0.75)
				heading = direction
		var ok := (not occlusion_required or initially_occluded) and occlusion_cleared and attacked
		ok = ok and max_step < 0.45 and longest_stall < 180 and reversals < 12 and goal_reversals < 12
		print(label, " ", scene.resource_path, " ", "PASS" if ok else "FAIL", " attacked=", attacked,
			" visible=", occlusion_cleared, " stall_frames=", longest_stall, " reversals=", reversals, " goal_reversals=", goal_reversals, " wall_contacts=", wall_contacts, " max_step=", max_step)
		failures += int(not ok)
		map.enemies.erase(enemy)
		enemy.queue_free()
		await process_frame
	return failures