extends "res://combat/topdown_prototype/map01/whitebox_v2/verify_v2.gd"

const SCENE := "res://combat/topdown_prototype/map03/map03.tscn"
const START := Vector2(2.5,43.5)
const ALTAR := Vector2(0,6)
const SEAL := Vector2(0,-43)
const WEST_PATH := [Vector2(0,36),Vector2(-18,31),Vector2(-20,22),Vector2(-18,3),Vector2(-14.7,-5),Vector2(-18,-13),Vector2(-18,-25),Vector2(-7,-27),Vector2(-7,-37),SEAL]
const EAST_PATH := [Vector2(0,36),Vector2(18,31),Vector2(20,22),Vector2(18,3),Vector2(14.7,-5),Vector2(18,-13),Vector2(18,-25),Vector2(7,-27),Vector2(7,-37),SEAL]

func clean(from: Vector2) -> void:
	super.clean(from)
	map.player.position = map.world_point(from) + Vector3.UP*.04

func live_enemy(at: Vector2, species: StringName) -> CharacterBody3D:
	return map.spawn_enemy(map.world_point(at)+Vector3.UP*.04,species,true)

func play_checks() -> void:
	await boot(SCENE)
	check(NavigationServer3D.map_get_iteration_id(nav)>0,"navigation initialized")
	check(map.enemies.size()==3 and map.matchup==[&"Ghost",&"Demon"],"two-species roster")
	check(map.run.charge_radius==4.0 and map.run.CHARGE_SECONDS==15.0,"portal rules")
	check(get_nodes_in_group(&"walkable_surface").all(func(mesh): return not map.presentation.occluders.has(mesh)),"walkable surfaces excluded from fading")
	await route(START,WEST_PATH,"western route")
	check(ticks>=1800 and ticks<=3600,"western route 30 to 60 seconds")
	await route(START,EAST_PATH,"eastern route")
	check(ticks>=1800 and ticks<=3600,"eastern route 30 to 60 seconds")
	check(map.player.is_on_floor() and absf(map.player.position.y-.8)<.13,"raised sanctuary reachable")
	await route(ALTAR,[Vector2(-18,3),Vector2(-18,31),Vector2(0,32),Vector2(18,31),Vector2(20,22),Vector2(18,3),ALTAR],"south loop")
	await route(ALTAR,[Vector2(18,3),Vector2(14.7,-5),Vector2(18,-13),Vector2(18,-25),Vector2(0,-26),Vector2(-18,-25),Vector2(-18,3),ALTAR],"north loop")
	clean(Vector2(32,15))
	await step(8)
	axis = Vector2.RIGHT
	await step(105)
	check(position_2d().x<34 and map.player.is_on_floor(),"boundary collision")
	axis = Vector2.ZERO
	clean(Vector2(0,4.1))
	await step(8)
	axis = Vector2.UP
	await step(100)
	check(position_2d().y>2.35,"altar blocks character")
	axis = Vector2.ZERO
	clean(Vector2(26.4,5.55))
	await step(8)
	axis = Vector2.UP
	for i in 85:
		if position_2d().y<2.55:
			break
		await physics_frame
	axis = Vector2.ZERO
	await step(5)
	check(map.player.is_on_floor() and absf(map.player.position.y-.45)<.10,"east ritual steps are walkable")
	for point: Vector3 in map.SPAWNS:
		clean(Vector2(point.x,point.z + (6.0 if point.z < 35.0 else -6.0)))
		await step(3)
		check(map.reinforcements.legal(point),"legal connected reinforcement point "+str(point))
	await mixed_pursuit()
	clean(ALTAR)
	map.reinforcements.set_physics_process(true)
	map.reinforcements.expedite()
	await step(85)
	check(map.enemies.size()==1 and map.enemies[0].get_meta(&"species")==&"Ghost","reinforcements spawn from Map03 roster")
	map.reinforcements.set_physics_process(false)
	for species in [&"Ghost",&"Demon"]:
		await species_check(species)
	await player_attacks()
	clean(SEAL+Vector2(4.1,0))
	await step(5)
	map.run.interact()
	check(not map.run.in_portal_range() and map.run.charged==0.0,"4.1m refuses")
	map.player.position.x = 4.0
	map.run.interact()
	await step(30)
	var saved: float = map.run.charged
	map.player.position.x = 4.1
	await step(20)
	check(saved>.4 and is_equal_approx(map.run.charged,saved),"4.0m charges and leaving pauses")
	map.player.position.x = 3.9
	await step(900)
	check(map.run.charged==15.0 and not map.run.allow_reinforcements(),"charge resumes and stops reinforcement")
	map.run.interact()
	check(map.run.result==&"success","successful extraction")
	clean(Vector2(1,45))
	map.run.interact()
	check(map.run.result==&"retreated","pickup extraction")
	map.reset_fight(3)
	map.end_battle()
	check(map.run.result==&"defeated" and map.hud.defeat_overlay.visible,"defeat result")
	map.reset_fight(3)
	check(map.run.charged==0 and map.enemies.size()==3,"restart restores battle")

func mixed_pursuit() -> void:
	clean(Vector2(-18,4))
	var origins := [Vector2(-19,-3),Vector2(-17.5,10),Vector2(-20,10),Vector2(-18,8),Vector2(-16,0)]
	for i in origins.size():
		var foe = live_enemy(origins[i],map.matchup[i%2])
		foe._first_attack_left = 20.0
	var closest := [INF,INF,INF,INF,INF]
	for tick in 540:
		await physics_frame
		for i in origins.size():
			closest[i] = minf(closest[i],map.enemies[i].position.distance_to(map.player.position))
	print("PURSUIT ",closest)
	check(closest.max()<3.3,"five mixed enemies approach west corridor")
	await step(3)
	check(map.presentation.arrows.size()==5,"one arrow for each living enemy")
	clean(Vector2(18,-23))
	await step(5)
	check(map.player.request_dodge(Vector2.UP),"dodge starts in east gallery")
	await step(18)
	check(position_2d().y<-24.0 and map.player.is_on_floor(),"dodge displaces without clipping")

func species_check(species: StringName) -> void:
	clean(Vector2(0,6))
	await step(5)
	var foe = live_enemy(Vector2(0,7.33),species)
	var hits: Array[float] = []
	foe.impact_sample.connect(func(frame: float,_amount: int) -> void: hits.append(frame))
	foe._first_attack_left = 0.0
	var animation: AnimationPlayer = foe.visual._animations
	check([&"Idle",&"Walk",&"Bite_Front",&"HitRecieve",&"Death"].all(animation.has_animation),str(species)+" animation mapping")
	for i in 150:
		if not hits.is_empty():
			break
		await physics_frame
	print("IMPACT ",species," ",hits)
	check(not hits.is_empty() and absf(hits[0]-.25)<.12,str(species)+" melee impact at mapped contact")
	foe.apply_damage(1)
	await step(3)
	check(animation.current_animation==&"HitRecieve",str(species)+" hit reaction")
	foe.apply_damage(100)
	await step(3)
	check(foe.health==0 and animation.current_animation==&"Death",str(species)+" death animation")
	await step(100)
	check(map.reinforcements.living_count()==0,str(species)+" frees reinforcement slot")

func render_checks() -> void:
	root.size = Vector2i(1920,1080)
	await boot(SCENE)
	var zones := {"01-pickup":Vector2(0,44),"02-stone-gate":Vector2(0,36),"03-broken-court":Vector2(-8,28),"04-altar":ALTAR,"05-west-stelae":Vector2(-21,-11),"06-east-gallery":Vector2(20,-15),"07-sanctuary":SEAL}
	for label in zones:
		clean(zones[label])
		await step(48)
		await shot(label)
	clean(ALTAR)
	await step(10)
	var faded := false
	for point in [Vector2(8.8,7),Vector2(8.8,6.5),Vector2(8.8,7.7),Vector2(0,34),Vector2(0,33)]:
		map.player.position = map.world_point(point)+Vector3.UP*.04
		await step(45)
		faded = map.presentation.occluders.keys().any(func(mesh): return mesh.transparency>.45 and mesh.cast_shadow==GeometryInstance3D.SHADOW_CASTING_SETTING_ON)
		if faded:
			break
	check(faded,"occlusion fades geometry while preserving shadows")
	await shot("08-occlusion")
	clean(ALTAR)
	await step(55)
	check(map.presentation.fade_left.is_empty(),"occluders restore after moving away")
	for i in map.matchup.size():
		clean(ALTAR)
		var foe = live_enemy(Vector2(1.7,4.75),map.matchup[i])
		foe._first_attack_left = 15
		await step(42)
		await shot("monster-"+str(map.matchup[i]))
	await performance_sample()
	for foe in map.enemies:
		foe._first_attack_left = 0
	var before: int = map.player.health
	for i in 160:
		if map.player.health<before:
			break
		await physics_frame
	check(map.player.health<before,"live mixed battle deals damage")
	await shot("09-live-battle")
	clean(ALTAR)
	map.hud.hide()
	map.player.hide()
	root.size = Vector2i(3840,2160)
	await step(15)
	check(root.size==Vector2i(3840,2160),"4K overview viewport")
	await overview("map03-panorama",Vector3.ZERO,115)

func performance_sample() -> void:
	for count in [1,3,5]:
		clean(ALTAR)
		for i in count:
			var foe = live_enemy(Vector2(-4+i*2,10),map.matchup[i%2])
			foe._first_attack_left = 30
		await step(30)
		var frames := PackedFloat64Array()
		var last := Time.get_ticks_usec()
		for i in 150:
			await process_frame
			var now := Time.get_ticks_usec()
			frames.append((now-last)/1000.0)
			last = now
		frames.sort()
		print("PERF count=",count," fps=",Engine.get_frames_per_second()," p95_ms=",frames[142]," p99_ms=",frames[148]," bytes=",OS.get_static_memory_usage())
		check(map.enemies.size()==count,"Vulkan samples active AI "+str(count))



func player_attacks() -> void:
	clean(Vector2(5,6))
	await step(5)
	var ghost = live_enemy(Vector2(5,7.25),&"Ghost")
	ghost._first_attack_left = 30
	var start: int = ghost.health
	check(map.player.request_from_pointer(false,Vector2.DOWN),"player light input accepted")
	await step(25)
	check(ghost.health < start,"player light strike reaches Ghost")
	clean(Vector2(5,6))
	await step(5)
	var front = live_enemy(Vector2(5,7.30),&"Ghost")
	var back = live_enemy(Vector2(5,4.70),&"Demon")
	front._first_attack_left = 30
	back._first_attack_left = 30
	var front_health: int = front.health
	var back_health: int = back.health
	check(map.player.begin_heavy_input(Vector2.DOWN),"player starts heavy charge")
	await step(45)
	check(map.player.finish_heavy_input(),"player releases heavy charge")
	await step(45)
	check(front.health<front_health and back.health<back_health,"heavy strike hits both sides of player")



