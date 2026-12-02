extends SceneTree

const MAPS := [
	preload("res://combat/maps/checkpoint_expedition.tscn"),
	preload("res://combat/maps/map02_test.tscn"),
	preload("res://combat/maps/map03_test.tscn"),
]
const ENEMIES := [
	preload("res://combat/melee_monster.tscn"),
	preload("res://combat/maps/enemy_agile.tscn"),
	preload("res://combat/maps/enemy_heavy.tscn"),
	preload("res://combat/maps/enemy_ranged.tscn"),
]
const Bolt = preload("res://combat/maps/expedition_projectile.gd")
const Warning = preload("res://combat/maps/expedition_warnings.gd")
const Layout = preload("res://combat/maps/checkpoint_layout.gd")
var failures := 0

func _initialize() -> void:
	call_deferred("run")

func check(ok: bool, label: String) -> void:
	print("CHECK ", label, " ", "PASS" if ok else "FAIL")
	failures += int(not ok)

func ticks(n: int) -> void:
	for i in n:
		await physics_frame

func shot(name: String) -> void:
	if DisplayServer.get_name() == "headless":
		return
	for i in 3:
		await RenderingServer.frame_post_draw
	var dir: String = root.get_node("Farm").save_dir
	check(root.get_texture().get_image().save_png(dir.path_join(name + ".png")) == OK, name)

func boot(index: int, fixed_spawns := true) -> Node3D:
	var map: Node3D = MAPS[index].instantiate()
	map.initial_enemies = 0
	if fixed_spawns:
		map.phase_intervals = PackedFloat32Array([999, 999, 999, 999, 999])
	root.add_child(map)
	current_scene = map
	await ticks(12)
	return map

func dispose(map: Node3D) -> void:
	map.finish(&"abandoned")
	await ticks(3)
	map.queue_free()
	await ticks(4)

func turn_to(actor: Node3D, point: Vector3) -> void:
	var direction: Vector3 = point - actor.camera.global_position
	actor.rotation.y = atan2(-direction.x, -direction.z)
	actor.pitch_pivot.rotation.x = atan2(direction.y, Vector2(direction.x, direction.z).length())

func markers(map: Node3D) -> void:
	check(map.charge_duration == 15.0 and map.charge_radius == 15.0, map.map_id + " 15 seconds and original radius")
	var nav: RID = map.navigation.get_navigation_map()
	var actor: Node3D = map.player
	var all: Array[Marker3D] = map.spawns.markers.duplicate()
	var visible: Marker3D
	for marker in all:
		var point: Vector3 = map.spawns.validate_ground(marker, map)
		var path := NavigationServer3D.map_get_path(nav, actor.global_position, point, true) if point.is_finite() else PackedVector3Array()
		check(point.is_finite() and path.size() >= 2 and path[-1].distance_to(point) <= 0.65, "%s marker %s walkable %s" % [map.map_id, marker.name, marker.position])
		if point.is_finite() and (point - actor.global_position).slide(Vector3.UP).length() > 15.0 and (point - actor.global_position).slide(Vector3.UP).length() < 34.9:
			turn_to(actor, point + Vector3.UP)
			if map.spawns.visible_from(actor.camera, map.get_world_3d().direct_space_state, point):
				visible = marker
	if not visible:
		check(false, map.map_id + " fixture: direct line of sight")
		return
	var goal: Vector3 = map.spawns.validate_ground(visible, map)
	map.spawns.markers.assign([visible])
	turn_to(actor, goal + Vector3.UP)
	check(map.spawns.choose(map).is_empty(), map.map_id + " rejects visible point")
	actor.rotation.y += PI
	var chosen: Dictionary = map.spawns.choose(map)
	check(not chosen.is_empty() and chosen.get("distance", 0) >= 15.0 and chosen.get("distance", INF) <= 35.0, map.map_id + " rear point at safe distance")
	if not chosen.is_empty():
		print("MARKER map=%s distance=%.3f path=%.3f" % [map.map_id, chosen.distance, chosen.path_length])
	turn_to(actor, goal + Vector3.UP)
	actor.rotation.y += PI
	check(map.spawns.choose(map).is_empty(), map.map_id + " repeated view turn cannot reuse recent point")
	map.spawns.reset()
	map.spawns.deny_near(goal, map.elapsed)
	check(map.spawns.choose(map).is_empty(), map.map_id + " recently cleared point cooling down")
	map.spawns.reset()
	actor.position = goal + Vector3(0, 0.15, 3)
	actor.rotation.y = 0.0
	actor.rotation.y += PI
	check(map.spawns.choose(map).is_empty(), map.map_id + " just behind at 3 m rejected")
	map._spawn_batch(4)
	check(map.enemies.is_empty(), map.map_id + " no valid points skips entire batch")
	map.spawns.markers = all

func delay_and_warnings() -> void:
	var map := await boot(0)
	var actor: Node3D = map.player
	for i in ENEMIES.size():
		map.reset_map()
		await ticks(6)
		var enemy: Node3D = map._spawn(ENEMIES[i], actor.global_position + Vector3(1.0, 0.0, -5.0))
		var initial: Vector3 = enemy.global_position
		var spawn_time: float = map.elapsed
		var first := [-1.0]
		enemy.state_changed.connect(func(state):
			if state == &"windup" and first[0] < 0.0:
				first[0] = map.elapsed - spawn_time)
		enemy.start_attack()
		check(enemy.state == enemy.State.CHASE, "variant %d cannot start attack on spawn" % i)
		await ticks(110)
		check(first[0] < 0 and actor.health == 5 and enemy.get_children().all(func(part): return not part is Bolt), "variant %d no attack or projectile within 2 s" % i)
		check(enemy.global_position.distance_to(initial) > 0.2, "variant %d chases during attack delay" % i)
		await ticks(55)
		check(first[0] >= 1.999, "variant %d starts after delay" % i)
		print("FIRST_ATTACK variant=%d seconds=%.3f" % [i, first[0]])
	map.reset_map()
	await ticks(6)
	actor.position = Vector3(0, 0.04, 0)
	actor.rotation.y = 0
	var left: Node3D = map._spawn(ENEMIES[0], actor.position + Vector3(-1.05, 0, 0.65))
	var right: Node3D = map._spawn(ENEMIES[0], actor.position + Vector3(1.05, 0, 0.65))
	for enemy in [left, right]:
		enemy.settings = enemy.settings.duplicate()
		enemy.settings.chase_speed = 0.0
	await ticks(123)
	var hp: int = actor.health
	var shown_time: float = map.elapsed
	print("DIRECTIONS mask=", map.warnings.mask, " left=", left.state, " right=", right.state, " pos=", actor.position, " eyes=", actor.camera.global_position, " enemies=", left.position, " ", right.position, " local=", actor.camera.to_local(left.position + Vector3.UP), " ", actor.camera.to_local(right.position + Vector3.UP))
	check(hp == 5 and map.warnings.mask & Warning.LEFT and map.warnings.mask & Warning.RIGHT, "simultaneous rear attacks display both sides before damage")
	turn_to(actor, left.global_position + Vector3.UP)
	await ticks(2)
	print("FACING mask=", map.warnings.mask, " dir=", Warning.direction(actor.camera, left.global_position + Vector3.UP))
	check(Warning.direction(actor.camera, left.global_position + Vector3.UP) == 0 and map.warnings.mask == Warning.direction(actor.camera, right.global_position + Vector3.UP), "facing the threat clears its arrow")
	actor.rotation.y = 0.0
	actor.pitch_pivot.rotation.x = 0.0
	left.receive_strike(1, 1.0, Vector3.ZERO)
	await ticks(2)
	check(not (map.warnings.mask & Warning.LEFT) and bool(map.warnings.mask & Warning.RIGHT), "stagger clears its warning without hiding the other threat")
	await shot("rear_attack_warning")
	var first_hit := -1.0
	for tick in 70:
		await physics_frame
		if actor.health < hp:
			first_hit = map.elapsed
			break
	check(first_hit > shown_time, "actual hit follows earlier warning")
	print("WARNING_LEAD observed=%.3f" % (first_hit - shown_time))
	right.apply_damage(999)
	left.apply_damage(999)
	await ticks(2)
	check(map.warnings.mask == 0 and map.warnings.windups.is_empty(), "death clears warnings")
	map.reset_map()
	await ticks(6)
	actor.position = Vector3(0, 0.04, 0)
	var blocked: Node3D = map._spawn(ENEMIES[3], actor.position + Vector3(-2, 0, 2))
	await ticks(122)
	check(map.warnings.mask != 0, "ranged windup outside view warns")
	var barrier := StaticBody3D.new()
	var wall := CollisionShape3D.new()
	var shape := BoxShape3D.new()
	shape.size = Vector3(1.6, 2.6, 0.5)
	wall.shape = shape
	barrier.add_child(wall)
	barrier.position = (actor.position + blocked.position) * 0.5 + Vector3.UP
	map.add_child(barrier)
	await ticks(2)
	check(map.warnings.mask == 0, "obstructed attack clears danger warning")
	await dispose(map)

func portal(index: int) -> void:
	var map := await boot(index, false)
	var actor: Node3D = map.player
	var portal_spawns := [0]
	map.reinforcement_spawned.connect(func(row): portal_spawns[0] += int(row.during_charge))
	# Isolate the charge clock from player survival. The default-route test runs full AI.
	map.enemy_spawned.connect(func(enemy): enemy.set_physics_process(false))
	actor.position = map.portal + Vector3.UP * 0.04
	actor.rotation.y = PI
	await ticks(2)
	map.interact()
	await ticks(2)
	check(map.phase == map.Expedition.CHARGING and map.charged > 0.0 and portal_spawns[0] > 0, map.map_id + " E and immediate legal wave")
	await ticks(60)
	actor.position = Vector3(0, Layout.ground_height(-50) + 0.04, -50)
	await ticks(2)
	var saved: float = map.charged
	await ticks(30)
	check(is_equal_approx(map.charged, saved), map.map_id + " leaving pauses charge")
	if not map.enemies.is_empty():
		map.enemies[0].apply_damage(999)
	check(is_equal_approx(map.charged, saved), map.map_id + " kill does not increase charge")
	actor.position = map.portal + Vector3.UP * 0.04
	await ticks(2)
	check(map.charged > saved, map.map_id + " reenter resumes charge")
	if index == 0:
		await shot("charge_15_seconds")
	var age := 0
	while map.phase == map.Expedition.CHARGING and age < 920:
		await physics_frame
		age += 1
		if actor.health <= 0:
			break
	if map.phase == map.Expedition.CHARGING or map.phase == map.Expedition.ENDED:
		check(false, map.map_id + " fixture survives until complete")
		await dispose(map)
		return
	check(map.charged == 15.0, map.map_id + " exact charge maximum")
	var wave_count: int = portal_spawns[0]
	var saved_boss: Node3D = map.boss
	var existing: int = map.enemies.size()
	await ticks(8)
	check(portal_spawns[0] == wave_count and map.enemies.size() == existing, map.map_id + " stop refresh and keep existing enemies")
	if map.boss_required:
		check(is_instance_valid(saved_boss) and map.boss == saved_boss and saved_boss._first_attack_left > 0.0, "one delayed boss, gate waits for defeat")
		saved_boss.apply_damage(999)
		check(map.phase == map.Expedition.OPEN, "boss death opens portal")
	actor.position = map.portal + Vector3.UP * 0.04
	map.interact()
	check(map.result.get("outcome") == &"success", map.map_id + " complete and settle")
	await dispose(map)

func run() -> void:
	for i in MAPS.size():
		var map := await boot(i)
		markers(map)
		await dispose(map)
	await delay_and_warnings()
	await portal(0)
	await portal(2)
	print("STAGE141 errors ", failures)
	quit(int(failures > 0))
