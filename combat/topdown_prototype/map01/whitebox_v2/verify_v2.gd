extends SceneTree

const V2 := "res://combat/topdown_prototype/map01/whitebox_v2/map01_whitebox_v2.tscn"
const V1 := "res://combat/topdown_prototype/map01/map01.tscn"
const PARK := Vector2(0,32)
const HUB := Vector2(0,5)
const WEST := Vector2(-22,7)
const WORKSHOP := Vector2(-20,-19)
const EAST := Vector2(21,1)
const CONTROL := Vector2(20,-17)
const GATE := Vector2(0,-33)
const WEST_LINK := Vector2(-32,-27)
const EAST_LINK := Vector2(31,-27)
var map
var nav: RID
var axis := Vector2.ZERO
var failures := 0
var checks := 0
var ticks := 0

func _initialize() -> void:
	call_deferred("run")

func check(ok: bool, note: String) -> void:
	checks += 1
	failures += int(not ok)
	print("CHECK ",note," ","PASS" if ok else "FAIL")

func step(count: int) -> void:
	for _i in count:
		await physics_frame

func boot(path: String) -> void:
	if is_instance_valid(map):
		root.remove_child(map)
		map.queue_free()
	map = load(path).instantiate()
	root.add_child(map)
	await step(8)
	nav = map.region.get_navigation_map()

func locate(point: Vector2) -> Vector2:
	var nav_point := NavigationServer3D.map_get_closest_point(nav,Vector3(point.x,0,point.y))
	return Vector2(nav_point.x,nav_point.z)

func position_2d() -> Vector2:
	return Vector2(map.player.position.x,map.player.position.z)

func clean(from: Vector2) -> void:
	map.reset_fight(0)
	map.player.position = Vector3(from.x,.04,from.y)
	map.player.scripted_movement = func() -> Vector2: return axis
	map.reinforcements.set_physics_process(false)

func walk(target: Vector2) -> bool:
	var here := position_2d()
	var path := NavigationServer3D.map_get_path(nav,Vector3(here.x,0,here.y),Vector3(target.x,0,target.y),true)
	for corner in path:
		var waypoint := Vector2(corner.x,corner.z)
		for _i in 1800:
			var offset := waypoint-position_2d()
			if offset.length() < .31:
				break
			axis = offset.normalized()
			ticks += 1
			await physics_frame
		if position_2d().distance_to(waypoint) >= .36:
			axis = Vector2.ZERO
			return false
	axis = Vector2.ZERO
	return position_2d().distance_to(target)<.55

func route(from: Vector2, stops: Array, title: String) -> void:
	clean(from)
	ticks = 0
	await step(5)
	var passed := true
	for target: Vector2 in stops:
		if not await walk(target):
			print("STUCK ",title," at ", position_2d()," goal ",target)
			passed = false
			break
	print("ROUTE ",title," seconds=",ticks/60.0)
	check(passed,title)

func shot(name: String) -> void:
	await RenderingServer.frame_post_draw
	var picture := root.get_texture().get_image()
	check(picture.save_png(OS.get_environment("MAP01V2_SHOTS").path_join(name+".png")) == OK,"Vulkan capture "+name)

func overview(name: String, center: Vector3, size: float) -> void:
	var camera := Camera3D.new()
	camera.projection = Camera3D.PROJECTION_ORTHOGONAL
	camera.size = size
	camera.far = 300
	camera.environment = map.site.camera.environment
	root.add_child(camera)
	camera.look_at_from_position(center+Vector3(0,135,0),center,Vector3.FORWARD)
	camera.make_current()
	await shot(name)
	map.site.camera.make_current()
	camera.queue_free()

func measure(label: String, target: Vector2, enemies: Array[Vector2]) -> void:
	clean(target)
	for i in enemies.size():
		var at: Vector2 = enemies[i]
		var enemy = map.spawn_enemy(map.world_point(at) + Vector3.UP*.04,map.matchup[i%3],true)
		enemy._first_attack_left = 10.0
	var elapsed := PackedFloat64Array()
	await step(20)
	var last := Time.get_ticks_usec()
	for i in 150:
		await process_frame
		var stamp := Time.get_ticks_usec()
		elapsed.append((stamp-last)/1000.0)
		last = stamp
	elapsed.sort()
	print("PERF ",label,",",root.size,",",Engine.get_frames_per_second(),",",elapsed[142],",",OS.get_static_memory_usage(),",",Performance.get_monitor(Performance.OBJECT_NODE_COUNT))
	check(map.enemies.size()==5,"five live AI sample "+label)

func render_checks() -> void:
	root.size = Vector2i(1920,1080)
	await step(6)
	check(root.size==Vector2i(1920,1080),"1920x1080 viewport window")
	await boot(V1)
	await overview("v1-overview",Vector3(0,0,-56),136)
	await measure("v1",Vector2(0,-39),[Vector2(-4,-34),Vector2(-2,-35),Vector2(0,-35),Vector2(2,-35),Vector2(4,-34)])
	await boot(V2)
	await overview("v2-overview",Vector3.ZERO,85)
	var points := {"central":HUB,"containers":WEST,"warehouse":EAST,"workshop":WORKSHOP,"control":CONTROL,"portal":GATE}
	for title in points:
		clean(points[title])
		await step(38)
		await shot(title)
	await measure("v2",HUB,[Vector2(-4,0),Vector2(-2,1),Vector2(0,1),Vector2(2,1),Vector2(4,0)])
	await shot("battle-1920x1080")

func monster_case(count: int, player_at: Vector2, attackers: Array[Vector2], label: String) -> void:
	clean(player_at)
	for i in count:
		var pos: Vector2 = attackers[i]
		var enemy = map.spawn_enemy(map.world_point(pos)+Vector3.UP*.04,map.matchup[i%3],true)
		enemy._first_attack_left = 18.0
	await step(4)
	var closest: Array[float] = []
	closest.resize(count)
	closest.fill(INF)
	for _i in 780:
		await physics_frame
		for i in count:
			closest[i] = minf(closest[i],map.enemies[i].position.distance_to(map.player.position))
	print("NAV ",label," count=",count," closest=",closest)
	check(closest.max()<2.7,label)

func play_checks() -> void:
	await boot(V2)
	check(map.enemies.size() == 3 and map.run.charge_radius==4.0 and map.run.CHARGE_SECONDS==15.0,"original roster and interaction rules")
	var terrain := get_nodes_in_group(&"walkable_surface")
	check(terrain.size()==5 and not terrain.any(func(mesh):return map.presentation.occluders.has(mesh)),"walkable ground cannot fade")
	await route(PARK,[HUB],"pickup to hub")
	await route(HUB,[WEST,WORKSHOP,Vector2(-10,-27),GATE],"west to portal")
	await route(HUB,[EAST,CONTROL,Vector2(10,-27),GATE],"east to portal")
	await route(HUB,[Vector2(0,-18),GATE],"central to portal")
	await route(HUB,[WEST,Vector2(-22,15),Vector2(0,17),Vector2(21,16.5),EAST,HUB],"south cross-link loop")
	await route(WEST,[Vector2(-22,15),Vector2(0,17),Vector2(21,16.5),EAST],"west to east freight connector")
	await route(WORKSHOP,[Vector2(-10,-27),Vector2(0,-27),Vector2(10,-27),CONTROL,EAST,HUB,WEST,WORKSHOP],"north cross-link loop")
	await route(PARK,[HUB,WEST,WORKSHOP,Vector2(-10,-27),GATE,Vector2(10,-27),CONTROL,EAST,HUB,PARK],"seven-zone exploration lap")
	await route(PARK,[Vector2(-17,21),Vector2(-32,20),WEST_LINK,EAST_LINK,Vector2(31,20),Vector2(18,21),PARK],"outer ring returns to pickup")
	clean(Vector2(35,0))
	await step(5)
	axis = Vector2.RIGHT
	await step(100)
	check(position_2d().x < 37.8 and map.player.is_on_floor(),"boundary stops player capsule")
	axis = Vector2(1,1).normalized()
	await step(75)
	check(position_2d().x < 37.8 and position_2d().y > 1.5,"diagonal slides along boundary")
	axis = Vector2.ZERO
	for p: Vector2 in map.POINTS:
		clean(p+Vector2(0,6))
		var sample: Vector2 = locate(p)
		if position_2d().distance_to(sample)<4.1:
			map.player.position.z += 1.0
		await step(3)
		check(sample.distance_to(p)<.25 and map.reinforcements.legal(map.world_point(p)),"valid reinforcement point "+str(p))
	await monster_case(1,HUB,[Vector2(0,-8)],"hub pursuit")
	await monster_case(3,Vector2(-21,-7),[Vector2(-30,11),Vector2(-21,13),Vector2(-29,7)],"container pursuit")
	await monster_case(5,Vector2(21,0),[Vector2(20,17),Vector2(21,16),Vector2(22,17),Vector2(23,16),Vector2(24,17)],"five enter and move inside warehouse")
	clean(HUB)
	await step(6)
	var hunter = map.spawn_enemy(Vector3(0,.04,-7),&"Crab",true)
	hunter._first_attack_left = 15.0
	var origin := position_2d()
	var dodged: bool = map.player.request_dodge(Vector2.RIGHT)
	await step(300)
	check(dodged and position_2d().distance_to(origin)>1.0 and hunter.position.distance_to(map.player.position)<2.0,"monster follows player after dodge")
	clean(GATE+Vector2(4.1,0))
	await step(3)
	map.run.interact()
	check(not map.run.in_portal_range() and map.run.charged == 0.0,"4.1m rejects E")
	map.player.position.x=4.0
	map.run.interact()
	await step(30)
	var saved: float = map.run.charged
	map.player.position.x=4.1
	await step(20)
	check(saved>.4 and is_equal_approx(map.run.charged,saved),"4.0m accepted and leaving pauses")
	map.player.position.x=3.9
	await step(900)
	check(map.run.charged==15.0 and not map.run.allow_reinforcements(),"reentry resumes, full charge stops reinforcements")
	map.run.interact()
	check(map.run.result==&"success","portal successful evacuation")
	clean(Vector2(-4.7,30))
	map.run.interact()
	check(map.run.result==&"retreated","pickup retreat")
	map.reset_fight(3)
	map.end_battle()
	check(map.run.result==&"defeated" and map.hud.defeat_overlay.visible,"defeat result")
	map.reset_fight(3)
	check(map.run.charged==0.0 and map.enemies.size()==3,"reset restores battle")

func run() -> void:
	if DisplayServer.get_name()=="headless":
		await play_checks()
	else:
		await render_checks()
	print("WHITEBOX checks=",checks," failures=",failures)
	quit(failures)

