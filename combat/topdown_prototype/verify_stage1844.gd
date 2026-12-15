extends SceneTree
var arena: Node3D
var failures := 0

func _initialize() -> void:
	call_deferred("run")

func frames(count: int) -> void:
	for i in count: await physics_frame

func check(ok: bool, detail: String) -> void:
	print("CHECK ",detail," ","PASS" if ok else "FAIL")
	failures += int(not ok)

func shot(name: String) -> void:
	if DisplayServer.get_name() == "headless":
		return
	await RenderingServer.frame_post_draw
	assert(root.get_texture().get_image().save_png(OS.get_user_data_dir().path_join(name+".png"))==OK)

func run() -> void:
	arena = load("res://combat/topdown_prototype/arena.tscn").instantiate()
	arena.enemy_count = 0
	root.add_child(arena)
	arena.reinforcements.set_physics_process(false)
	var p: CharacterBody3D = arena.player
	p.input_active = false
	p.position = Vector3(-1.4,.04,-6.9)
	var visual: Node3D = arena.presentation
	await frames(12)
	var enemies: Array[CharacterBody3D] = []
	check(visual.arrows.size()==0,"empty field has zero arrows")
	for i in 5:
		var enemy: CharacterBody3D = arena.spawn_enemy(Vector3(-1.4,.04,-9.4-i*1.65),[&"Pig",&"Orc",&"Mushroom"][i%3])
		enemy.set_physics_process(false)
		enemies.append(enemy)
		visual.update_arrow()
		check(visual.arrows.size()==i+1,"live arrows equal %d monsters" % (i+1))
	var gap := INF
	for a: MeshInstance3D in visual.arrows.values():
		for b: MeshInstance3D in visual.arrows.values():
			if a != b:
				gap = minf(gap,a.position.distance_to(b.position))
	check(gap>.28,"collinear monsters get distinct nonoverlapping slots")
	for enemy in enemies:
		var marker: MeshInstance3D = visual.arrows[enemy.get_instance_id()]
		var toward := enemy.position-marker.global_position
		toward.y=0
		check(toward.normalized().dot(marker.global_basis.z)>0.999,"marker points directly to its monster")
	await shot("five-arrows")
	var removed := enemies[2].get_instance_id()
	enemies[2].apply_damage(99)
	visual.update_arrow()
	check(visual.arrows.size()==4 and not visual.arrows.has(removed),"dead monster only removes its marker")
	var tracked: CharacterBody3D = enemies[0]
	tracked.position.x += 6
	p.position.x -= 1
	await process_frame
	visual.update_arrow()
	var arrow: MeshInstance3D = visual.arrows[tracked.get_instance_id()]
	var toward := tracked.position-arrow.global_position
	toward.y=0
	check(toward.normalized().dot(arrow.global_basis.z)>0.999 and absf(arrow.global_position.distance_to(p.position)-visual.ARROW_RADIUS)<.02,"moving both actor and target updates arrow")
	arena.reset_fight(0)
	await frames(2)
	visual.update_arrow()
	check(visual.arrows.is_empty(),"reset drops stale arrow references")
	p.position=Vector3(0,.04,-6.4)
	await frames(15)
	p._knockback=Vector3.LEFT * 3
	var origin: Vector3=p.position
	p.attempt_tap_dodge(Vector2.RIGHT,Time.get_ticks_usec())
	await frames(12)
	check(p.position.x-origin.x>1.2 and p.dodge_charges==1,"accepted dodge overrides old residual knockback")
	print("STAGE1844 errors ",failures)
	quit(failures)

