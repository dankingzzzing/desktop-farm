extends SceneTree


var fails := 0
var arena: Node3D
var player: CharacterBody3D

func _initialize() -> void:
	call_deferred("run")

func check(ok: bool, label: String) -> void:
	print("CHECK ",label," ","PASS" if ok else "FAIL")
	fails += int(not ok)

func travel(origin: Vector3, axis: Vector2, ticks: int) -> Vector3:
	player.position = origin
	player.velocity = Vector3.ZERO
	player.avatar.reset_feet()
	for tick in ticks:
		await physics_frame
		player.tick_motion(1.0/60.0,axis)
	return player.position - origin

func image(name: String) -> void:
	await RenderingServer.frame_post_draw
	var path: String = root.get_node("Farm").save_dir.path_join(name+".png")
	check(root.get_texture().get_image().save_png(path) == OK, "screenshot "+name)

func run() -> void:
	arena = load("res://combat/topdown_prototype/arena.tscn").instantiate()
	arena.enemy_count = 0
	root.add_child(arena)
	player = arena.player
	player.set_physics_process(false)
	player.input_active = true
	arena.set_physics_process(false)
	for frame in 4:
		await physics_frame
	var origin := Vector3(0,0.03,4)
	var length := 0.0
	for axis in [Vector2.UP,Vector2.DOWN,Vector2.LEFT,Vector2.RIGHT,Vector2(-1,-1),Vector2(1,-1),Vector2(-1,1),Vector2(1,1)]:
		var delta := await travel(origin,axis,20)
		var distance := Vector2(delta.x,delta.z).length()
		if length == 0.0: length = distance
		print("MOVE ",axis," delta=",delta," distance=",distance)
		check(distance > 0.15 and absf(distance-length)<0.045 and Vector2(delta.x,delta.z).normalized().dot(axis.normalized())>0.99,"direction "+str(axis))
	player.position = origin
	var cam: Camera3D = arena.site.camera
	var point := cam.unproject_position(origin+Vector3.RIGHT*2)
	await travel(origin,Vector2.RIGHT,12)
	check(player.facing_direction.dot(Vector2.RIGHT)>0.999,"WASD defines world facing")
	var saved: Vector2 = player.facing_direction
	for cursor in [point, Vector2(-50,-50), arena.panel.get_global_rect().get_center()]:
		var input := InputEventMouseMotion.new()
		input.position = cursor
		root.push_input(input,true)
		await physics_frame
	check(player.facing_direction==saved,"pointer and UI cannot change facing")
	await travel(origin,Vector2.ZERO,4)
	check(player.facing_direction==saved,"idle preserves prior facing")
	var rotation_before: float = player.avatar.rotation.y
	var delta := await travel(origin,Vector2.UP,1)
	check(delta.z<0 and player.facing_direction==Vector2.UP and absf(angle_difference(rotation_before,player.avatar.rotation.y))<1.0,"movement updates facing and smooth yaw")
	var max_turn := 0.0
	for i in 18:
		var prior: float = player.avatar.rotation.y
		await travel(origin,Vector2.RIGHT if i%2==0 else Vector2.LEFT,1)
		max_turn = maxf(max_turn,absf(angle_difference(prior,player.avatar.rotation.y)))
	check(max_turn<0.90,"rapid alternating movement remains smooth")
	check(not player.mouse_in_battle(Vector2(-50,-50)),"offscreen click guard")
	player.notification(Node.NOTIFICATION_WM_WINDOW_FOCUS_OUT)
	check(player.read_world_axis().is_zero_approx() and not player.input_active and player.velocity==Vector3.ZERO,"focus out suppresses input")
	player.notification(Node.NOTIFICATION_WM_WINDOW_FOCUS_IN)
	check(player.input_active and not player.input_armed and player.read_world_axis().is_zero_approx(),"focus restore waits for neutral keyboard")
	player.input_armed = true
	var saved_basis := cam.global_basis
	var start_camera := cam.global_position
	arena.site.frame(1.0/60.0,Vector2(4,4),false)
	check(cam.global_position.distance_to(start_camera) > 0.01 and cam.global_position.distance_to(start_camera)<2.0 and cam.global_basis.is_equal_approx(saved_basis),"fixed smooth camera")
	var wall := await travel(Vector3(0.8,0.025,0.3),Vector2.RIGHT,40)
	check(0.8+wall.x < 1.57 and wall.x > 0.2,"wall barrier")
	var slide := await travel(Vector3(1.1,0.025,1.1),Vector2(1,-1),40)
	check(1.1+slide.x < 1.57 and slide.z < -0.8,"wall sliding")
	var lane := await travel(Vector3(2.7,0.025,2.6),Vector2.UP,45)
	check(lane.z < -1.8 and absf(lane.x)<0.08,"narrow lane")
	if DisplayServer.get_name() != "headless":
		var event := InputEventKey.new()
		event.physical_keycode = KEY_W
		event.pressed = true
		Input.parse_input_event(event)
		Input.flush_buffered_events()
		check(player.keyboard_axis() == Vector2.UP,"injected physical W recognized")
		event = event.duplicate()
		event.pressed = false
		Input.parse_input_event(event)
		Input.flush_buffered_events()
		check(player.keyboard_axis().is_zero_approx(),"injected key releases")
		var motion := InputEventMouseMotion.new()
		motion.position = arena.panel.get_global_rect().get_center()
		root.push_input(motion,true)
		await process_frame
		check(root.gui_get_hovered_control() == arena.panel,"actual GUI hover identified")
		player.position = origin
		arena.set_physics_process(true)
		for size in [Vector2i(1280,720), Vector2i(1920,1080),Vector2i(960,640)]:
			root.size = size
			for frame in 12:
				await process_frame
			var rect := root.get_visible_rect()
			var projected := cam.unproject_position(player.global_position + Vector3.UP)
			print("WINDOW ",root.size," viewport=",rect.size," player=",projected)
			check(rect.has_point(projected),"player in frame "+str(size))
			await image("topdown-"+str(size.x)+"x"+str(size.y))
	print("TOPDOWN errors ",fails)
	quit(int(fails>0))
