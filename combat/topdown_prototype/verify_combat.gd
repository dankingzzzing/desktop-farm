extends SceneTree

var fail := 0
var arena: Node3D
var player: CharacterBody3D

func _initialize() -> void:
	call_deferred("run")

func check(ok: bool, message: String) -> void:
	print("CHECK ",message," ","PASS" if ok else "FAIL")
	fail += int(not ok)

func frames(number: int) -> void:
	for index in number:
		await physics_frame

func run() -> void:
	arena = load("res://combat/topdown_prototype/arena.tscn").instantiate()
	arena.enemy_count = 0
	root.add_child(arena)
	player = arena.player
	player.input_active = false
	await frames(12)
	var initial_charges: int = player.dodge_charges
	player.begin_shift()
	player.step_shift(player.settings.shift_hold_threshold+0.01)
	check(player._sprinting and not player.end_shift(Vector2.UP) and player.dodge_charges == initial_charges,"long shift only sprints")
	player.begin_shift()
	check(player.end_shift(Vector2.UP) and player.dodge_charges == initial_charges-1,"short shift only dodges")
	await frames(40)
	arena.reset_fight(0)
	await frames(4)
	var a: CharacterBody3D = arena.spawn_orc(Vector3(-0.47,0.02,2.55))
	var b: CharacterBody3D = arena.spawn_orc(Vector3(0.47,0.02,2.55))
	var start_hp: int = a.health
	player.facing_direction = Vector2.UP
	check(player.request_attack(),"light command")
	player.facing_direction = Vector2.DOWN
	await frames(20)
	check(a.health < start_hp and b.health == a.health and a.health == start_hp-player.damage,"locked aim and two full hits with no duplicate")
	await frames(40)
	player.facing_direction = Vector2.UP
	var charged: bool = player.begin_heavy_input()
	await frames(ceil(player.settings.charge_threshold*60.0)+3)
	var released: bool = player.finish_heavy_input()
	check(charged and released and player._heavy,"charged heavy releases")
	await frames(55)
	check(a.health < start_hp-player.damage or b.health < start_hp-player.damage,"heavy deals damage")
	arena.reset_fight(0)
	player.position = Vector3(1.4,0.03,0.6)
	var shielded: CharacterBody3D = arena.spawn_orc(Vector3(2.74,0.025,0.6))
	await frames(4)
	shielded.first_attack_delay = 5.0
	player.facing_direction = Vector2.RIGHT
	player.request_attack()
	await frames(18)
	check(shielded.health == shielded.settings.monster_health,"wall blocks slash")
	for count in [1,2,3]:
		arena.reset_fight(count)
		var enemy: CharacterBody3D = arena.enemies[0]
		var start: Vector3 = enemy.position
		var observed := {}
		enemy.state_changed.connect(func(next):
			var ap: AnimationPlayer = enemy.visual._animations
			observed[next]=ap.assigned_animation
		)
		var timings: Array[float] = []
		enemy.impact_sample.connect(func(seconds: float, amount: int):
			timings.append(seconds)
			print("ORC damage animation seconds=",seconds," damage=",amount))
		await frames(240)
		print("NAV ",enemy.position," ",start," player=",player.position," states=",observed," path=",enemy.agent.get_current_navigation_path())
		check(arena.enemies.size() == count and enemy.position.distance_to(start)>0.5 and observed.has(&"chase"),"group pursues "+str(count))
		check(observed.has(&"windup") and observed.has(&"attack") and player.health<player.settings.player_health,"Orc attacks "+str(count))
		check(not timings.is_empty() and timings.all(func(t): return t > 0.39 and t < 0.60),"impact clock "+str(count))
		if count == 1:
			check(enemy.visual._animations.has_animation(&"CharacterArmature|Death"),"real Orc loaded")
			for tick in 240:
				if enemy.health == 0 or player.health == 0: break
				var gap: Vector3 = enemy.position-player.position
				player.facing_direction = Vector2(gap.x,gap.z).normalized()
				player.request_attack()
				await physics_frame
			check(enemy.health==0 and observed.get(&"defeated")==&"CharacterArmature|Death" and observed.has(&"hit"),"player swings interrupt and defeat Orc")
	arena.reset_fight(0)
	await frames(6)
	var pursuer: CharacterBody3D = arena.spawn_orc(Vector3(0,0.03,2.6))
	for tick in 150:
		await physics_frame
		if pursuer.state == pursuer.State.WINDUP: break
	var dodge_started := false
	while pursuer.state == pursuer.State.WINDUP:
		if pursuer._timer <= 0.08:
			player.begin_shift()
			dodge_started = player.end_shift(Vector2.RIGHT)
			break
		await physics_frame
	var before_dodge: int = player.health
	await frames(10)
	check(dodge_started and before_dodge == player.health and player.position.x > 0.2,"real Orc strike avoided by dodge")
	arena.reset_fight(0)
	player.position = Vector3(3.6,0.02,2.5)
	var corner: CharacterBody3D = arena.spawn_orc(Vector3(0.85,0.04,1.8))
	var recovered := 0
	var max_jump := 0.0
	var last: Vector3 = corner.position
	for tick in 390:
		await physics_frame
		max_jump = maxf(max_jump,last.distance_to(corner.position))
		last = corner.position
		recovered = corner.recovery_attempts
	print("CORNER position=",corner.position," max_step=",max_jump," recoveries=",recovered)
	check(max_jump < 0.20 and corner.position.x > 2.0,"corner route crosses around walls without teleport")
	if DisplayServer.get_name() != "headless":
		arena.reset_fight(0)
		player.input_active = true
		player.input_armed = true
		var pointer: Vector2 = arena.site.camera.unproject_position(player.global_position + Vector3(0,0,-2))
		var down := InputEventMouseButton.new()
		down.position = pointer
		down.button_index = MOUSE_BUTTON_LEFT
		down.pressed = true
		root.push_input(down,true)
		check(player._swing_left > 0.0 and not player._heavy,"Vulkan mouse button starts quick strike")
		await frames(45)
		arena.reset_fight(3)
		await frames(180)
		var samples: Array[float] = []
		var last_sample := Time.get_ticks_usec()
		for frame in 120:
			await RenderingServer.frame_post_draw
			var now := Time.get_ticks_usec()
			samples.append((now-last_sample)/1000.0)
			last_sample=now
		samples.sort()
		var report := FileAccess.open(root.get_node("Farm").save_dir.path_join("performance.csv"),FileAccess.WRITE)
		report.store_line("orcs,frames,p50_ms,p95_ms,draw_calls,gpu_bytes")
		report.store_csv_line(PackedStringArray(["3","120",str(samples[59]),str(samples[113]),str(Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME)),str(Performance.get_monitor(Performance.RENDER_VIDEO_MEM_USED))]))
		report.close()
		await RenderingServer.frame_post_draw
		var save := String(root.get_node("Farm").save_dir)
		check(root.get_texture().get_image().save_png(save.path_join("three-orcs.png"))==OK,"Vulkan screenshot")
	print("COMBAT TOPDOWN errors ",fail)
	quit(int(fail>0))
