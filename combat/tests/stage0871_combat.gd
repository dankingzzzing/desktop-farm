extends SceneTree

const Ordinary = preload("res://combat/maps/checkpoint_expedition.tscn")
const Guardian = preload("res://combat/maps/checkpoint_boss_expedition.tscn")
var map
var axis := Vector2.ZERO
var hits := 0
var misses := 0
var damage_events := 0
var previous_hp := 0
var poise_breaks := 0
var was_stunned := false
var dodges := 0
var light_inputs := 0
var heavies := 0
var switches := 0
var charging := false
var sprinting := false
var use_food := false
var no_attack := false
var enemy_windups := 0
var charge_windups := 0
var charge_spawns := 0
var tracked := {}
var route_id := "checkpoint"
var heading := Vector3.FORWARD

func _initialize() -> void:
	call_deferred("run")

func run() -> void:
	var args := OS.get_cmdline_user_args()
	var mode := "boss" if "--boss" in args else "normal"
	use_food = "--with-food" in args
	no_attack = "--no-attack" in args
	var seed_number := 8701
	for arg in args:
		if arg.begins_with("--map="): route_id = arg.get_slice("=",1)
		if arg.begins_with("--seed="):
			seed_number = int(arg.get_slice("=", 1))
	seed(seed_number)
	var packed := Guardian if mode == "boss" else Ordinary
	if route_id in ["02","03"]:
		packed = load("res://combat/maps/map%s_test.tscn" % route_id) as PackedScene
	map = packed.instantiate()
	if map.boss_required:
		mode = "boss"
	root.add_child(map)
	current_scene = map
	if map.has_signal(&"reinforcement_spawned"):
		map.connect(&"reinforcement_spawned", func(details):
			charge_spawns += int(details.during_charge)
			print("SPAWN marker=%s distance=%.3f path=%.3f charge=%s" % [details.marker, details.distance, details.path_length, details.during_charge]))
	var actor = map.player
	actor.scripted_movement = func(): return axis
	actor.attack_resolved.connect(func(outcome):
		if outcome == &"hit": hits += 1
		else: misses += 1)
	previous_hp = actor.health
	actor.health_changed.connect(func(hp, _maximum):
		if hp < previous_hp: damage_events += 1
		previous_hp = hp)
	actor.defense_feedback.connect(func(outcome):
		if outcome == &"dodge": dodges += 1)
	for frame in 10800:
		await physics_frame
		if map.phase == map.Expedition.ENDED:
			break
		for enemy: Node3D in map.enemies:
			var id := enemy.get_instance_id()
			if not tracked.has(id):
				tracked[id] = true
				if not map.has_signal(&"reinforcement_spawned") and map.phase == map.Expedition.CHARGING:
					charge_spawns += 1
				var spawned_at: float = map.elapsed
				enemy.state_changed.connect(func(next):
					if next == &"windup":
						enemy_windups += 1
						charge_windups += int(map.phase == map.Expedition.CHARGING)
						print("WINDUP age=%.3f charge=%s" % [map.elapsed - spawned_at, map.phase == map.Expedition.CHARGING]))
		var stunned: bool = is_instance_valid(map.boss) and map.boss.stunned
		if stunned and not was_stunned: poise_breaks += 1
		was_stunned = stunned
		if frame % 5 == 0:
			drive(frame)
	var won: bool = map.result.get("outcome") == &"success"
	print("RUN mode=%s seed=%d result=%s light_inputs=%d heavy=%d hits=%d other_impacts=%d kills=%d hurt=%d dodge=%d switches=%d charge=%.3f hp=%d elapsed=%.3f boss_hp=%d" % [
		mode, seed_number, map.result.get("outcome","timeout"), light_inputs, heavies, hits, misses, map.killed, damage_events, dodges, switches, map.charged, actor.health, map.elapsed, map.boss.health if is_instance_valid(map.boss) else -1])
	print("LOADOUT map=", route_id, " food_policy=", use_food, " food_consumed=", 3 - map.supplies.total(), " poise_breaks=", poise_breaks)
	print("ENCOUNTER charge_spawns=%d enemy_windups=%d charge_windups=%d no_attack_policy=%s" % [charge_spawns, enemy_windups, charge_windups, no_attack])
	print("DEFAULT COMBAT errors ", int(not won))
	# Let the settlement's deferred physics changes drain before shutting down.
	for frame in 4:
		await process_frame
	map.queue_free()
	for frame in 4:
		await process_frame
	quit(int(not won))

func drive(frame: int) -> void:
	var actor = map.player
	var origin: Vector3 = actor.global_position
	var goal: Vector3 = map.portal
	if origin.distance_to(goal) <= map.interaction_radius and map.phase in [map.Expedition.EXPLORING, map.Expedition.OPEN]:
		map.interact()
		return
	var space: PhysicsDirectSpaceState3D = map.get_world_3d().direct_space_state
	var nearest: Node3D
	var distance := INF
	var warning := false
	var incoming := false
	var crowd := 0
	var bolt_threats: Array[Dictionary] = []
	for enemy in map.enemies:
		var range_to: float = enemy.global_position.distance_to(origin)
		if range_to < 3.7:
			crowd += 1
		if range_to < 2.4 and enemy.state == enemy.State.WINDUP:
			warning = warning or enemy._timer < 0.16
			incoming = incoming or enemy._timer < 0.43
		for child in enemy.get_children():
			if child.get_script() == preload("res://combat/maps/expedition_projectile.gd"):
				var start: Vector3 = child.global_position
				var end: Vector3 = start + child.velocity * 0.48
				var center := origin + Vector3.UP * 1.05
				if center.distance_to(Geometry3D.get_closest_point_to_segment(center, start, end)) < 1.2:
					bolt_threats.append({"from":start,"end":end})
					incoming = true
					warning = warning or center.distance_to(start) < 2.0
		if range_to < distance:
			nearest = enemy
			distance = range_to
	if map.phase == map.Expedition.BOSS and is_instance_valid(map.boss):
		goal = map.boss.global_position
		var boss_distance := goal.distance_to(origin)
		if boss_distance < 2.3 and (distance > 1.7 or crowd <= 1):
			nearest = map.boss
			distance = boss_distance
	if use_food and distance > 3.5 and not charging:
		if actor.health <= 3:
			map.use_supply(0)
		elif map.phase == map.Expedition.BOSS and not map.supplies.buffs.has("attack"):
			map.use_supply(1)
		elif map.phase == map.Expedition.CHARGING and map.charged > map.charge_duration * 0.28 and crowd == 0 and not map.supplies.buffs.has("speed"):
			map.use_supply(2)
	if frame % 600 == 0:
		actor.switch_weapon()
		switches += 1
	if is_instance_valid(nearest) and distance < 4.1:
		var aim: Vector3 = nearest.global_position - origin
		actor.rotation.y = atan2(-aim.x, -aim.z)
		actor.pitch_pivot.rotation.x = -0.15
	if charging and (warning or actor._charge_time >= actor.settings.charge_threshold):
		if actor.finish_heavy_input(): heavies += 1
		charging = false
	if not no_attack and not charging and nearest and distance < 2.25 and not incoming:
		if distance > 1.85 and crowd <= 2 and nearest.state != nearest.State.WINDUP:
			charging = actor.begin_heavy_input()
		if not charging and actor.request_attack(): light_inputs += 1
	var nav: RID = map.navigation.get_navigation_map()
	var path := NavigationServer3D.map_get_path(nav, origin, goal, true)
	var waypoint := goal
	for point in path:
		if origin.distance_squared_to(point) > 1.0:
			waypoint = point
			break
	var desired := (waypoint - origin).slide(Vector3.UP).normalized()
	var move := desired
	var best := -INF
	for index in 24:
		var angle := TAU * index / 24.0
		var direction := Vector3(cos(angle),0,sin(angle))
		var future := origin + direction * 2.0
		var ray := PhysicsRayQueryParameters3D.create(origin + Vector3.UP, future + Vector3.UP, 1)
		if not space.intersect_ray(ray).is_empty():
			continue
		var worst := 6.0
		for enemy in map.enemies:
			var gap: Vector3 = future - enemy.global_position
			worst = minf(worst, gap.slide(Vector3.UP).length())
		var score := direction.dot(desired) * (3.2 if map.phase in [map.Expedition.EXPLORING, map.Expedition.OPEN] else 0.65)
		score += worst * (1.4 if crowd >= 2 else 0.6) + direction.dot(heading) * 0.65
		for bolt in bolt_threats:
			var estimate := origin + Vector3.UP * 1.05 + direction * 1.3
			var closest := Geometry3D.get_closest_point_to_segment(estimate, bolt.from, bolt.end)
			score += minf(3.0, estimate.distance_to(closest)) * 2.0
		if map.phase == map.Expedition.BOSS and not incoming:
			score -= absf(future.distance_to(goal) - 1.85) * (0.9 if crowd >= 3 else 2.6)
		if map.phase == map.Expedition.CHARGING and future.distance_to(map.portal) > map.charge_radius - 0.5:
			score -= 3.0
		if score > best:
			best = score
			move = direction
	heading = move
	var local: Vector3 = actor.global_basis.inverse() * move
	axis = Vector2(local.x, local.z)
	if warning and actor.dodge_charges > 0:
		if sprinting:
			actor.end_shift(axis)
			sprinting = false
		actor.begin_shift()
		actor.end_shift(axis)
	elif not sprinting:
		actor.begin_shift()
		sprinting = true
