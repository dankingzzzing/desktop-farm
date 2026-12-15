extends SceneTree
var arena: Node3D
var failures := 0
var p: CharacterBody3D


func _initialize() -> void:
	call_deferred("run")

func frames(count: int) -> void:
	for i in count:
		await physics_frame

func check(ok: bool, detail: String) -> void:
	print("CHECK ", detail, " ", "PASS" if ok else "FAIL")
	failures += int(not ok)

func shot(name: String) -> void:
	if DisplayServer.get_name() == "headless":
		return
	await RenderingServer.frame_post_draw
	var image := root.get_texture().get_image()
	assert(image.save_png(OS.get_user_data_dir().path_join(name + ".png")) == OK)

func key(code: int, down: bool) -> void:
	var event := InputEventKey.new()
	event.physical_keycode = code
	event.pressed = down
	Input.parse_input_event(event)
	Input.flush_buffered_events()

func run() -> void:
	arena = load("res://combat/topdown_prototype/arena.tscn").instantiate()
	arena.enemy_count = 0
	root.add_child(arena)
	p = arena.player
	p.input_active = true
	p.input_armed = true
	var wave: Node = arena.reinforcements
	wave.set_physics_process(false)
	var expected: Array[Vector2] = [Vector2.UP, Vector2.DOWN, Vector2.LEFT, Vector2.RIGHT,
		Vector2(-1,-1),Vector2(1,-1),Vector2(-1,1),Vector2(1,1)]
	var directions := [[KEY_W],[KEY_S],[KEY_A],[KEY_D],[KEY_W,KEY_A],[KEY_W,KEY_D],[KEY_S,KEY_A],[KEY_S,KEY_D]]
	var outcomes: Array[StringName] = []
	p.shift_classified.connect(func(outcome): outcomes.append(outcome))
	for i in 32:
		arena.reset_fight(0)
		p.position = Vector3(0,.04,-5.7)
		var axis: Vector2 = expected[i % 8].normalized()
		var world: Vector3 = p.movement_world(axis)
		await frames(12)
		for code in directions[i % 8]: key(code,true)
		await frames(8)
		var was_moving := p.velocity.dot(world) > 0.6
		var origin: Vector3 = p.position
		var old_count := outcomes.count(&"dodge")
		key(KEY_SHIFT,true)
		await frames(2)
		key(KEY_SHIFT,false)
		await frames(6)
		var moved: Vector3 = p.position-origin
		var locked: Vector3 = p._dodge_direction
		var ok: bool = was_moving and outcomes.count(&"dodge") == old_count+1 and p.dodge_charges == 1
		ok = ok and absf(locked.length()-1.0)<0.01 and locked.dot(world)>0.99 and moved.dot(world)>0.5
		await frames(16)
		ok = ok and p._dodge_left == 0 and p.velocity.dot(world)>0.5
		check(ok,"WASD dodge group %d direction %s" % [i+1,axis])
		for code in directions[i % 8]: key(code,false)
	arena.reset_fight(0)
	p.position = Vector3(0,.04,-5.7)
	await frames(12)
	key(KEY_D,true)
	await frames(8)
	p.position.y = 0.18
	p.velocity.y = 0.0
	p.move_and_slide()
	var contact_lost: bool = not p.is_on_floor()
	var prior := outcomes.count(&"dodge")
	key(KEY_SHIFT,true)
	key(KEY_SHIFT,false)
	check(contact_lost and not p.pending_dodge.is_zero_approx() and outcomes.count(&"dodge")==prior, "moving tap survives transient missing floor result")
	p.velocity.y = -15.0
	await frames(3)
	check(outcomes.count(&"dodge") == prior+1 and p.dodge_charges==1, "confirmed landing performs the queued dodge once")
	key(KEY_D,false)
	var visual: Node3D = arena.presentation
	arena.reset_fight(0)
	await process_frame
	check(not visual.arrow.visible,"arrow hides without monsters")
	var a: CharacterBody3D = arena.spawn_orc(Vector3(-2,.04,2.5))
	var b: CharacterBody3D = arena.spawn_enemy(Vector3(4,.04,3.0),&"Pig")
	visual.update_arrow()
	check(visual.arrow.visible and visual.target == a,"arrow selects nearer living monster")
	p.position = Vector3(3.0,.04,4.0)
	visual.update_arrow()
	check(visual.target == b and absf(visual.arrow.position.distance_to(p.position)-visual.ARROW_RADIUS)<0.02,"arrow follows player and switches nearest")
	b.apply_damage(99)
	visual.update_arrow()
	check(visual.target == a,"arrow switches after nearest defeated")
	await shot("01-nearest-arrow")
	var deaths: Array[int] = []
	p.defeated.connect(func(): deaths.append(1))
	p.take_damage(p.health)
	await frames(4)
	check(arena.battle_ended and arena.hud.defeat_overlay.visible and deaths.size()==1,"separate defeat overlay appears once")
	await shot("02-defeat")
	var left: float = wave.left
	var move_before: Vector3 = p.position
	var monster_before: Vector3 = a.position
	key(KEY_W,true)
	key(KEY_SHIFT,true)
	key(KEY_SHIFT,false)
	await frames(16)
	key(KEY_W,false)
	check(not p.request_attack() and not p.take_damage(1) and p.position == move_before and a.position == monster_before and deaths.size()==1,"defeat freezes movement actions and enemy")
	check(wave.left == left and not wave.pending.is_finite() and not visual.arrow.visible,"defeat freezes reinforcement and hides guide")
	key(KEY_R,true)
	key(KEY_R,false)
	await frames(5)
	check(not arena.battle_ended and not arena.hud.defeat_overlay.visible and p.health == p.settings.player_health and wave.left == wave.INTERVAL and arena.enemies.is_empty(),"R restarts health HUD monsters and wave schedule")
	var site: Node3D = arena.site
	arena.set_physics_process(false)
	p.position = Vector3(0,.04,-10)
	site.frame(2,Vector2(0,-10),false)
	await frames(4)
	var cam: Camera3D = site.camera
	var tree: MeshInstance3D
	for piece: MeshInstance3D in visual.occluders:
		var parent: Node = piece
		while parent != site:
			if parent.scene_file_path.contains("/oak_") and absf(piece.global_position.x) > 11:
				tree = piece
				break
			parent = parent.get_parent()
		if tree:
			break
	check(tree != null, "existing oak registered for occlusion")
	if tree:
		var tree_center: Vector3 = tree.global_transform * tree.get_aabb().get_center()
		var camera_back := cam.global_basis.z
		var behind := tree_center - camera_back * ((tree_center.y - 0.82) / camera_back.y)
		p.position = Vector3(behind.x,0.04,behind.z)
		site.frame(2,Vector2(p.position.x,p.position.z),false)
		await frames(30)
		check(tree.transparency > 0.6,"existing oak fades from camera-player line")
		await shot("03-tree-occlusion")
	p.position = Vector3(0,.04,-10)
	site.frame(2,Vector2(0,-10),false)
	await frames(12)
	var height := Vector3.UP * .82
	var projected := cam.unproject_position(p.position + height)
	var direction := cam.project_ray_normal(projected)
	var material := StandardMaterial3D.new()
	var pieces: Array[MeshInstance3D] = []
	for distance in [2.2,3.8]:
		var point := p.position + height - direction*float(distance)
		var obstacle: MeshInstance3D = site.box(site,point,Vector3(1.6,1.6,1.6),Color("#798578"))
		obstacle.material_override = material
		visual.occluders[obstacle] = 0.0
		pieces.append(obstacle)
	var other: MeshInstance3D = site.box(site,Vector3(12,2,-10),Vector3.ONE,Color.WHITE)
	other.material_override = material
	visual.occluders[other] = 0.0
	var wall_position := p.position + height - direction * 2.2
	arena.solid(wall_position, Vector3(1.6,1.6,1.6))
	await frames(32)
	check(pieces.all(func(piece): return piece.transparency > 0.70),"two overlapping architecture meshes fade")
	check(other.transparency == 0.0 and pieces.all(func(piece):return piece.material_override == material),"shared material and unseen mesh unchanged")
	await shot("04-multiple-occluders")
	var ray := PhysicsRayQueryParameters3D.create(wall_position + Vector3.FORWARD * 2, wall_position + Vector3.BACK * 2, 1)
	var hit: Dictionary = arena.get_world_3d().direct_space_state.intersect_ray(ray)
	check(not hit.is_empty(),"occlusion leaves collision enabled")
	p.position.x += 3
	await frames(5)
	check(pieces[0].transparency > 0.60,"short edge exit respects hysteresis")
	await frames(48)
	check(pieces.all(func(piece): return piece.transparency < 0.01),"leaving occluders restores original opacity")
	print("STAGE1842 errors ", failures)
	quit(failures)






