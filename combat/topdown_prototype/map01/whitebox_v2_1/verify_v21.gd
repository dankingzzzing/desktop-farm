extends "res://combat/topdown_prototype/map01/whitebox_v2/verify_v2.gd"

const V21 := "res://combat/topdown_prototype/map01/whitebox_v2_1/map01_whitebox_v2_1.tscn"

func boot(path: String) -> void:
	await super.boot(V21 if DisplayServer.get_name()=="headless" and path==V2 else path)

func play_checks() -> void:
	await super.play_checks()
	await route(HUB,[Vector2(-12,4),Vector2(-16,4),WEST,Vector2(-20,-7),WORKSHOP],"west inner approach")
	await route(HUB,[Vector2(-12,15),Vector2(-30,16),Vector2(-32,4),Vector2(-31,-9),WORKSHOP],"west outer approach")
	await route(EAST,[Vector2(15,2),Vector2(15,9.5),Vector2(21,10.5),Vector2(21,1)],"west rack aisle and rear connection")
	await route(EAST,[Vector2(28,2),Vector2(28,9.5),Vector2(21,10.5),Vector2(21,1)],"east rack aisle and rear connection")
	await route(Vector2(21,13),[EAST,Vector2(21,-8),CONTROL],"central rack aisle and two doors")
	await monster_case(5,HUB,[Vector2(-5,10),Vector2(-4,1),Vector2(5,2),Vector2(7,5),Vector2(1,-3)],"five pursue around dock and equipment")
	await monster_case(3,WORKSHOP,[Vector2(-21,-9),Vector2(-20,-7),Vector2(-19,-9)],"workshop approach around service equipment")
	await monster_case(3,CONTROL,[Vector2(21,3),Vector2(13,-9),Vector2(31,-9)],"warehouse-to-control cross-zone pursuit")
	clean(PARK)
	await step(5)
	check(map.banner.visible and map.sector=="皮卡停车场" and not map.hud.charge_panel.visible,"area banner with distant E prompt hidden")
	await step(175)
	check(not map.banner.visible,"area banner fades out")
	map.player.position = map.world_point(GATE)+Vector3.UP*.04
	await step(5)
	check(not map.banner.visible and map.hud.charge_panel.visible,"portal prompt takes precedence")

func render_checks() -> void:
	root.size = Vector2i(1920,1080)
	await step(6)
	check(root.size==Vector2i(1920,1080),"1920x1080 viewport window")
	await boot(V2)
	await overview("v2-overview",Vector3.ZERO,85)
	var five: Array[Vector2] = [Vector2(-4,0),Vector2(-2,1),Vector2(0,1),Vector2(2,1),Vector2(4,0)]
	await measure("v2",HUB,five)
	await boot(V21)
	await overview("v21-overview",Vector3.ZERO,85)
	var points := {"parking":PARK,"central":HUB,"containers":WEST,"warehouse":EAST,"workshop":WORKSHOP,"control":CONTROL,"portal":GATE}
	for label in points:
		clean(points[label])
		await step(44)
		await shot(label)
	await measure("v21",HUB,five)
	var before: int = map.player.health
	for enemy in map.enemies:
		enemy._first_attack_left = 0
	for _i in 180:
		if map.player.health < before:
			break
		await physics_frame
	check(map.player.health<before,"five live monsters deliver damage in central hub")
	await shot("battle-1920x1080")
