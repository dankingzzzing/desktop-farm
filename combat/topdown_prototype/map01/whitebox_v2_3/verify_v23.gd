extends "res://combat/topdown_prototype/map01/whitebox_v2_1/verify_v21.gd"

const V23 := "res://combat/topdown_prototype/map01/whitebox_v2_3/map01_whitebox_v2_3.tscn"
const WEST_ROUTE := [Vector2(-16,32),Vector2(-21,21),Vector2(-29,20),Vector2(-32,15),Vector2(-32,-24),Vector2(-27,-27),Vector2(-5,-27),GATE]
const EAST_ROUTE := [Vector2(20,35),Vector2(23,21),Vector2(31,17),Vector2(32,14),Vector2(32,-20),Vector2(28,-27),Vector2(5,-27),GATE]

func boot(path: String) -> void:
	await super.boot(V23 if path in [V2,V21] else path)

func investigate(index: int) -> void:
	var note: Array = map.RECORDS[index]
	clean(Vector2(note[0].x,note[0].z) + Vector2(0,.45))
	await step(25)
	var phase: int = map.run.phase
	var event := InputEventKey.new()
	event.physical_keycode = KEY_E
	event.pressed = true
	root.push_input(event)
	await step(3)
	check(map.record_panel.visible and map.record_text.text.contains(note[2]),"E reads " + note[1])
	check(map.run.phase == phase and map.run.kills == 0,"investigation neither changes expedition phase nor requires kills")
	if DisplayServer.get_name() != "headless":
		await shot("record-%d" % (index+1))

func play_checks() -> void:
	await super.play_checks()
	await route(PARK,WEST_ROUTE,"marked western freight route to portal")
	check(ticks >= 30*60 and ticks <= 60*60,"western walking time in 30–60 s")
	await route(PARK,EAST_ROUTE,"marked eastern maintenance route to portal")
	check(ticks >= 30*60 and ticks <= 60*60,"eastern walking time in 30–60 s")
	await route(PARK,[GATE],"shortest unobstructed connector to portal")
	for index in 3:
		await investigate(index)
	clean(HUB)
	var start := position_2d()
	await step(8)
	check(map.player.request_dodge(Vector2.RIGHT),"apron dodge starts")
	await step(18)
	check(position_2d().distance_to(start)>1.0 and map.player.is_on_floor(),"apron dodge displaces without collision or floor glitch")

func render_checks() -> void:
	root.size = Vector2i(1920,1080)
	await boot(V23)
	await overview("overview",Vector3.ZERO,99)
	var points := {"old-bridge":Vector2(0,35),"checkpoint":PARK,"freight-apron":Vector2(0,13),
		"container-yard":WEST,"repair":WORKSHOP,"warehouse":EAST,"control":CONTROL,"lockdown":GATE}
	for label in points:
		clean(points[label])
		await step(38)
		await shot(label)
	for index in 3:
		await investigate(index)
	var roof: MeshInstance3D
	for mesh: MeshInstance3D in map.site.find_children("*","MeshInstance3D",true,false):
		if mesh.global_position.is_equal_approx(Vector3(15,2.28,-22)):
			roof = mesh
			break
	check(is_instance_valid(roof),"control roof available for occlusion checks")
	if is_instance_valid(roof):
		var original := roof.cast_shadow
		map.player.set_physics_process(false)
		for i in range(1,35):
			clean(Vector2(15,-22+float(i)*.12))
			map.site.frame(2.0,position_2d(),false)
			map.presentation.fade_left.clear()
			map.presentation.sample_occlusion()
			if map.presentation.fade_left.has(roof):
				break
		await step(38)
		check(roof.transparency >= .58 and roof.cast_shadow == original,"occluding roof fades and retains shadow")
		await shot("occlusion")
		clean(Vector2(19,-12))
		await step(44)
		check(is_zero_approx(roof.transparency),"roof restores opacity after moving away")
		map.player.set_physics_process(true)
	await measure("v23",HUB,[Vector2(-4,0),Vector2(-2,1),Vector2(0,1),Vector2(2,1),Vector2(4,0)])
	var before: int = map.player.health
	for foe in map.enemies:
		foe._first_attack_left = 0.0
	for _i in 180:
		if map.player.health < before:
			break
		await physics_frame
	check(map.player.health < before,"live mixed enemies reach and damage player")
	await shot("mixed-battle")



