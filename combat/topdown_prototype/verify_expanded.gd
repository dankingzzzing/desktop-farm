extends SceneTree

const Layout = preload("res://combat/topdown_prototype/ruins_extension.gd")
var failures := 0
var arena: Node3D

func _initialize() -> void:
	call_deferred("run")

func check(condition: bool, detail: String) -> void:
	print("CHECK ", detail, " ", "PASS" if condition else "FAIL")
	failures += int(not condition)

func frames(number: int) -> void:
	for i in number:
		await physics_frame

func run() -> void:
	arena = load("res://combat/topdown_prototype/arena.tscn").instantiate()
	arena.enemy_count = 0
	root.add_child(arena)
	arena.player.input_active = false
	await frames(20)
	var pig: Resource = arena.PROFILES[&"Pig"]
	var orc: Resource = arena.PROFILES[&"Orc"]
	var mushroom: Resource = arena.PROFILES[&"Mushroom"]
	check(pig.settings.chase_speed > orc.settings.chase_speed and orc.settings.chase_speed > mushroom.settings.chase_speed, "speed config distinct")
	check(mushroom.settings.monster_health > orc.settings.monster_health and mushroom.settings.windup_time > orc.settings.windup_time, "Mushroom tank and slow windup")
	check(pig.clips[&"attack"] == &"Bite_Front" and orc.clips[&"attack"] == &"CharacterArmature|Punch", "config assets and clips")
	var nav: RID = arena.region.get_navigation_map()
	for x in [-9.0, 0.0, 9.0]:
		var from := Vector3(x, 0, -6)
		var to := Vector3(x, 0, -18)
		var path := NavigationServer3D.map_get_path(nav, from, to, true)
		check(path.size() >= 2 and path[-1].distance_to(to) < 0.6, "connected route x=%s" % x)
	var space: PhysicsDirectSpaceState3D = arena.get_world_3d().direct_space_state
	for edge in [Vector3(15, .55, -7), Vector3(-15, .55, -7), Vector3(0, .55, -22), Vector3(0, .55, 8)]:
		var into: Vector3 = edge.move_toward(Vector3(0, .55, -7), 3.0)
		var ray := PhysicsRayQueryParameters3D.create(into, edge, 1)
		check(not space.intersect_ray(ray).is_empty(), "boundary collider %s" % edge)
	var wave: Node = arena.reinforcements
	arena.player.position = Vector3(0,.04,-10)
	await frames(3)
	var candidates := []
	for point in Layout.SPAWN_POINTS:
		if wave.legal(point):
			candidates.append(point)
	check(candidates.size() >= 4, "multiple legal distinct sites")
	check(not wave.legal(Vector3(5.7, 0, -12.4)), "cover rejects occupied coordinates")
	check(not wave.legal(Vector3(0, 0, -10)), "near player rejected")
	check(not wave.legal(Vector3(14.5, 0, -12)), "outside border rejected")
	wave.left = 0
	await frames(3)
	check(wave.pending.is_finite() and wave.marker != null and wave.living_count() == 0, "warning preceding spawn")
	var site: Vector3 = wave.pending
	await frames(60)
	check(wave.living_count() == 1 and not wave.pending.is_finite(), "warned spawn executed once")
	check(not wave.legal(site), "spawn site does not overlap living enemy")
	await frames(390)
	check(wave.living_count() >= 1 and wave.living_count() <= wave.LIMIT, "progressing waves obey live cap")
	arena.reset_fight(0)
	arena.player.position = Vector3(0,.04,-10)
	for point in candidates.slice(0,5):
		arena.spawn_enemy(point+Vector3.UP*0.04,&"Mushroom")
	while wave.living_count() < wave.LIMIT:
		arena.spawn_enemy(Vector3(9-wave.living_count(),.04,-16), &"Pig")
	wave.left = 0.0
	await frames(4)
	check(wave.living_count() == wave.LIMIT and not wave.pending.is_finite(), "cap blocks wave scheduling")
	arena.reset_fight(0)
	arena.player.position = Vector3(0,.04,-10)
	wave.left = 0.0
	await frames(4)
	check(wave.pending.is_finite(), "warning can schedule again after reset")
	arena.reset_fight(0)
	await frames(65)
	check(not wave.pending.is_finite() and wave.living_count() == 0 and wave.marker == null, "reset cancels pending warning and spawn")
	arena.player.position = Vector3(0,.04,-10)
	wave.left = 0.0
	await frames(4)
	var obstructed: Vector3 = wave.pending
	check(obstructed.is_finite(), "revalidation setup warning")
	if obstructed.is_finite():
		arena.solid(obstructed + Vector3.UP * 0.7, Vector3.ONE)
		await frames(60)
		check(wave.living_count() == 0 and not wave.pending.is_finite(), "obstruction added during warning cancels spawn")
	else:
		check(false, "obstruction added during warning cancels spawn")
	check(arena.hud.health_bar.value == 1.0 and arena.hud.foes_label.text.contains("0"), "HUD updates after restart")
	print("STAGE177184 errors ", failures)
	quit(failures)


