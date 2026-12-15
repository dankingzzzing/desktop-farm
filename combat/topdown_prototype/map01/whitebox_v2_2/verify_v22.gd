extends "res://combat/topdown_prototype/map01/whitebox_v2_1/verify_v21.gd"

const V22 := "res://combat/topdown_prototype/map01/whitebox_v2_2/map01_whitebox_v2_2.tscn"

func boot(path: String) -> void:
	await super.boot(V22 if DisplayServer.get_name()=="headless" and path==V2 else path)

func collision_signature() -> PackedStringArray:
	var values := PackedStringArray()
	for body: StaticBody3D in map.site.find_children("*","StaticBody3D",true,false):
		for child in body.get_children():
			if child is CollisionShape3D:
				var shape: Shape3D = child.shape
				var dimensions := str(shape.size) if shape is BoxShape3D else str(shape.get_faces()) if shape is ConcavePolygonShape3D else shape.get_class()
				values.append(str(child.global_transform)+":"+dimensions)
	values.sort()
	return values

func play_checks() -> void:
	await boot(V21)
	var original := collision_signature()
	await super.play_checks()
	var current := collision_signature()
	check(not original.is_empty() and current==original,"V2.2 and V2.1 have identical static colliders")
	check(map.site.camera.environment.ssao_enabled,"V2.2 lighting is active")

func render_checks() -> void:
	root.size = Vector2i(1920,1080)
	await step(6)
	check(root.size==Vector2i(1920,1080),"1920x1080 viewport window")
	var five: Array[Vector2] = [Vector2(-4,0),Vector2(-2,1),Vector2(0,1),Vector2(2,1),Vector2(4,0)]
	await boot(V21)
	await overview("v21-overview",Vector3.ZERO,85)
	await measure("v21",HUB,five)
	await boot(V22)
	await overview("v22-overview",Vector3.ZERO,95)
	var samples := {"parking":PARK,"central":HUB,"containers":WEST,"warehouse":EAST,"workshop":WORKSHOP,"control":CONTROL,"portal":GATE}
	for label in samples:
		clean(samples[label])
		await step(50)
		await shot(label)
	await measure("v22",HUB,five)
	for enemy in map.enemies:
		enemy._first_attack_left = 0
	map.player.request_dodge(Vector2.RIGHT)
	await step(22)
	await shot("gameplay-1920x1080")
