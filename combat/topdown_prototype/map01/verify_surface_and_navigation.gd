extends SceneTree

var map
var failed := 0
var checks := 0

func _initialize() -> void:
	call_deferred("run")

func check(ok: bool, label: String) -> void:
	checks += 1
	failed += int(not ok)
	print("CHECK ",label," ","PASS" if ok else "FAIL")

func frames(count: int) -> void:
	for _i in count:
		await physics_frame

func at(x: float, z: float) -> Vector3:
	return map.world_point(Vector2(x,z)) + Vector3.UP*.045

func run() -> void:
	map = load("res://combat/topdown_prototype/map01/map01.tscn").instantiate()
	root.add_child(map)
	map.reset_fight(0)
	map.reinforcements.set_physics_process(false)
	await frames(6)
	var terrain := get_nodes_in_group(&"walkable_surface")
	check(terrain.size() == 25,"all lane and slope meshes are marked")
	for point in [Vector2(-11,-41),Vector2(-11,-46),Vector2(0,-72),Vector2(10,-78),Vector2(0,-112)]:
		map.player.position = at(point.x,point.y)
		await frames(30)
		var correct := true
		for mesh in terrain:
			correct = correct and is_zero_approx(mesh.transparency) and not map.presentation.occluders.has(mesh)
		check(correct,"ground never fades %s" % point)
		var avatar = map.player.avatar
		var target: Vector3 = at(point.x,point.y)
		check(absf(map.player.floor_height(point)-(target.y-.045)) < .002 and avatar.pelvis_height > .15 and map.player.is_on_floor(),"avatar stands on terrain %s" % point)
	if DisplayServer.get_name() != "headless":
		map.player.position = at(-11,-42)
		await frames(45)
		await RenderingServer.frame_post_draw
		check(root.get_texture().get_image().save_png("res://map01-surface-fixed.png")==OK,"Vulkan screenshot of reported route")

	for fixture in [[-11.0,-18.5,-33.0],[8.5,-43.0,-55.0]]:
		map.reset_fight(0)
		map.player.position = at(fixture[0],fixture[2])
		for i in 3:
			var actor: CharacterBody3D = map.spawn_enemy(at(fixture[0]+float(i-1)*1.35,fixture[1]),map.matchup[i],true)
			actor.first_attack_delay = 20.0
			actor._first_attack_left = 20.0
		var largest_turn := 0.0
		var closest := [INF,INF,INF]
		for _i in 720:
			var yaw: Array[float] = []
			for actor in map.enemies:
				yaw.append(actor.rotation.y)
			await physics_frame
			for i in 3:
				var actor = map.enemies[i]
				largest_turn = maxf(largest_turn,absf(angle_difference(yaw[i],actor.rotation.y)))
				closest[i] = minf(closest[i], actor.position.distance_to(map.player.position))
		print("DETOUR fixture=",fixture," closest=",closest," turn=",largest_turn)
		check(closest.max()<2.3,"three monsters physically round obstacle %s" % str(fixture))
		check(largest_turn < .25,"no instantaneous rotation at obstacle %s" % str(fixture))
	print("MAP01_SURFACE checks=",checks," failures=",failed)
	quit(failed)

