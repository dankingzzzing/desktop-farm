extends SceneTree

const Run = preload("res://combat/topdown_prototype/expedition_run.gd")
const AXES := [Vector2.UP,Vector2.DOWN,Vector2.LEFT,Vector2.RIGHT,Vector2(-1,-1),Vector2(1,-1),Vector2(-1,1),Vector2(1,1)]
const KEYS := [[KEY_W],[KEY_S],[KEY_A],[KEY_D],[KEY_W,KEY_A],[KEY_W,KEY_D],[KEY_S,KEY_A],[KEY_S,KEY_D]]
var arena: Node3D
var player: CharacterBody3D
var failures := 0

func _initialize() -> void:
	call_deferred("run")

func frames(count: int) -> void:
	for i in count: await physics_frame

func check(ok: bool, note: String) -> void:
	print("CHECK ",note," ","PASS" if ok else "FAIL")
	failures += int(not ok)

func key(code: int, pressed: bool) -> void:
	var input := InputEventKey.new()
	input.physical_keycode = code
	input.pressed = pressed
	Input.parse_input_event(input)
	Input.flush_buffered_events()

func click(button: int, pressed: bool) -> void:
	var event := InputEventMouseButton.new()
	event.button_index = button
	event.pressed = pressed
	event.position = root.get_visible_rect().get_center() + Vector2(190,90)
	root.push_input(event,true)

func shot(name: String) -> void:
	if DisplayServer.get_name() == "headless":
		return
	await RenderingServer.frame_post_draw
	assert(root.get_texture().get_image().save_png(OS.get_user_data_dir().path_join(name+".png")) == OK)

func start_clean() -> void:
	arena.reset_fight(0)
	player.position = Vector3(0,.04,-6)
	player.input_active = true
	player.input_armed = true

func gate_boundaries() -> void:
	for meters in [3.9,4.0,4.1]:
		start_clean()
		player.position = Run.PORTAL + Vector3(float(meters),.04,0)
		await frames(4)
		arena.run.interact()
		await frames(30)
		var actual: float = arena.run.distance_to(Run.PORTAL)
		print("BOUNDARY request=",meters," actual=",actual," charged=",arena.run.charged," phase=",arena.run.phase)
		var allowed: bool = meters <= 4.0
		check(absf(actual-meters)<.01 and (arena.run.charged>.45)==allowed and arena.run.in_portal_range()==allowed,"world %.1f m drives activation and progress" % meters)
	start_clean()
	player.position = Run.PORTAL + Vector3.UP*.04
	arena.run.interact()
	await frames(40)
	player.position.x = 4.1
	var before: float = arena.run.charged
	await frames(26)
	check(arena.run.charged==before and arena.run.portal_status().contains("暂停"),"4.1 m pauses without losing charge")
	player.position.x = 3.9
	await frames(20)
	check(arena.run.charged>before and arena.run.portal_status().contains("充能中"),"reenter at 3.9 m resumes same charge")
	player.position = Run.PORTAL+Vector3.UP*.04
	var foe: CharacterBody3D = arena.spawn_enemy(player.position+Vector3(1.24,0,0),&"Pig")
	var health: int = player.health
	for i in 170:
		await physics_frame
		if player.health < health: break
	check(player.health<health and arena.run.phase==Run.Phase.CHARGING and arena.run.charged>before,"real enemy hit during charging does not reset")
	foe.set_physics_process(false)
	await frames(ceili((Run.CHARGE_SECONDS-arena.run.charged)*60.0)+5)
	check(arena.run.phase==Run.Phase.OPEN and not arena.run.allow_reinforcements() and foe.health>0,"15 seconds stops spawning with living enemy retained")
	player.position.x = 4.1
	arena.run.interact()
	check(not arena.battle_ended,"E outside 4 m cannot finish")
	player.position.x = 4.0
	arena.run.interact()
	check(arena.run.result==&"success","E at 4 m evacuates after charge")
	start_clean()
	player.position = Run.ENTRANCE+Vector3.UP*.04
	arena.run.interact()
	check(arena.run.result==&"retreated","E at pickup remains an independent retreat")

func facing_tests() -> void:
	for i in AXES.size():
		start_clean()
		await frames(10)
		var world: Vector3 = player.movement_world(AXES[i])
		var aim := Vector2(world.x,world.z)
		for code in KEYS[i]: key(code,true)
		await frames(14)
		var model := Vector2(sin(player.avatar.rotation.y),cos(player.avatar.rotation.y))
		check(player.facing_direction.dot(aim)>.999 and model.dot(aim)>.995,"WASD and visual face direction %d" % (i+1))
		for code in KEYS[i]: key(code,false)
		await frames(4)
		check(player.facing_direction.dot(aim)>.999,"direction %d holds at idle" % (i+1))
		await shot("facing-%d" % (i+1))
		for side in [-1,1,-1,1]:
			var motion := InputEventMouseMotion.new()
			motion.position = root.get_visible_rect().get_center()+Vector2(side*190,80)
			root.push_input(motion,true)
		await frames(2)
		check(player.facing_direction.dot(aim)>.999,"mouse cannot change direction %d" % (i+1))

func attack_case(moving: bool, heavy: bool) -> void:
	start_clean()
	await frames(10)
	key(KEY_A,true)
	await frames(8)
	if not moving:
		key(KEY_A,false)
		await frames(7)
	var button := MOUSE_BUTTON_RIGHT if heavy else MOUSE_BUTTON_LEFT
	if heavy:
		click(button,true)
		await frames(33)
	var left: CharacterBody3D = arena.spawn_orc(player.position + Vector3.LEFT*1.27)
	var right: CharacterBody3D = arena.spawn_orc(player.position + Vector3.RIGHT*1.27)
	left.set_physics_process(false)
	right.set_physics_process(false)
	var original: int = left.health
	if not heavy:
		click(button,true)
	click(button,false)
	var locked: Vector2 = player.attack_direction
	var now: bool = player._swing_left > 0 and player._heavy==heavy
	key(KEY_A,false)
	key(KEY_D,true)
	await frames(13)
	var kept: bool = player.attack_direction==locked and locked.dot(Vector2.LEFT)>.99
	kept = kept and Vector2(sin(player.avatar.rotation.y),cos(player.avatar.rotation.y)).dot(Vector2.LEFT)>.99
	key(KEY_D,false)
	await frames(30)
	print("ATTACK ",heavy," moving=",moving," heading=",locked," left=",left.health," right=",right.health)
	check(now and kept and left.health<original and right.health==original,"%s %s locks visual and damages same side" % ["heavy" if heavy else "light","moving" if moving else "idle"])

func dodge_test() -> void:
	start_clean()
	await frames(10)
	key(KEY_W,true)
	await frames(5)
	key(KEY_SHIFT,true)
	key(KEY_SHIFT,false)
	key(KEY_W,false)
	key(KEY_D,true)
	await frames(9)
	var model := Vector2(sin(player.avatar.rotation.y),cos(player.avatar.rotation.y))
	check(player._dodge_left>0 and model.dot(Vector2.UP)>.93 and player.velocity.z<-8,"dodge owns velocity and faces locked heading")
	await frames(18)
	check(player._dodge_left==0 and player.facing_direction.dot(Vector2.RIGHT)>.99 and player.velocity.x>0.5,"normal direction resumes after dodge")
	key(KEY_D,false)

func gui_states() -> void:
	for size in [Vector2i(960,640),Vector2i(1280,720),Vector2i(1920,1080)]:
		root.size = size
		await frames(8)
		start_clean()
		player.position = Run.PORTAL+Vector3.UP*.04
		await frames(8)
		var actual := DisplayServer.window_get_size()
		var slug := "%dx%d" % [actual.x,actual.y]
		check(actual==size and root.get_visible_rect().encloses(arena.hud.charge_panel.get_rect()),"status fits requested window "+slug)
		await shot(slug+"-ready")
		arena.run.interact()
		for i in 4:
			var enemy: CharacterBody3D = arena.spawn_enemy(Vector3(-3+i*2,.04,-16.5),[&"Orc",&"Pig",&"Mushroom"][i%3])
			enemy.set_physics_process(false)
		arena.run.advance(5.75)
		await frames(35)
		await shot(slug+"-charging")
		player.position.x = 4.1
		await frames(6)
		await shot(slug+"-paused")
		player.position.x = 3.9
		await frames(8)
		await shot(slug+"-resumed")
		# Boundary and real 15 s timing are checked independently; sample the final
		# state directly here to keep repeatable shots at three resolutions.
		arena.run.advance(Run.CHARGE_SECONDS)
		await frames(4)
		await shot(slug+"-complete")

func run() -> void:
	arena = load("res://combat/topdown_prototype/arena.tscn").instantiate()
	arena.enemy_count = 0
	root.add_child(arena)
	arena.reinforcements.set_physics_process(false)
	player = arena.player
	await frames(15)
	if DisplayServer.get_name() == "headless":
		await gate_boundaries()
		await facing_tests()
		for moving in [false,true]:
			for heavy in [false,true]:
				await attack_case(moving,heavy)
		await dodge_test()
	else:
		await facing_tests()
		await gui_states()
	print("STAGE1931 errors ",failures)
	quit(failures)

