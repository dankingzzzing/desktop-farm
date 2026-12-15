extends SceneTree

const LEVEL := "res://combat/topdown_prototype/map01/map01.tscn"
var arena
var player
var failed := 0
var total := 0
var intervals: Array[float] = []

func _initialize() -> void:
	call_deferred("run")

func check(ok: bool, label: String) -> void:
	total += 1
	failed += int(not ok)
	print("CHECK ", label, " ", "PASS" if ok else "FAIL")

func frames(count: int) -> void:
	for _i in count:
		await physics_frame

func key(code: int, active: bool) -> void:
	var event := InputEventKey.new()
	event.physical_keycode = code
	event.pressed = active
	Input.parse_input_event(event)
	Input.flush_buffered_events()

func screenshot(label: String) -> void:
	if DisplayServer.get_name() != "headless":
		await RenderingServer.frame_post_draw
		var path := ProjectSettings.globalize_path("res://").path_join(label+".png")
		check(root.get_texture().get_image().save_png(path) == OK, "capture " + label)

func combat_samples() -> void:
	arena.reinforcements.set_physics_process(false)
	for species in arena.matchup:
		arena.reset_fight(0)
		player.position = arena.world_point(Vector2(0,-31)) + Vector3.UP*.04
		var enemy: CharacterBody3D = arena.spawn_enemy(player.position+Vector3(0.98,0,0),species,true)
		var initial_health: int = player.health
		var sample: Array[float] = []
		enemy.impact_sample.connect(func(time: float, _amount: int): sample.append(time))
		for _i in 165:
			if not sample.is_empty():
				break
			await physics_frame
		check(player.health < initial_health and not sample.is_empty() and absf(sample[0]-enemy.profile.contact) < .08,"enemy damage at contact " + str(species))
		await screenshot("candidate-" + str(species))
		var hp: int = enemy.health
		var registered_hit := [false]
		enemy.state_changed.connect(func(state): if state == &"hit": registered_hit[0] = true)
		var accepted: bool = player.request_attack(true)
		await frames(45)
		check(accepted and enemy.health < hp and registered_hit[0],"player heavy hits and triggers reaction " + str(species))
		for _i in 4:
			if enemy.health <= 0 or player.health <= 0:
				break
			player.request_attack(true)
			await frames(45)
		check(enemy.health<=0 and enemy.get_node("CollisionShape3D").disabled,"enemy death frees collision " + str(species))
	arena.reset_fight(0)
	await frames(8)
	var before: Vector3 = player.position
	var accepted: bool = player.request_dodge(Vector2.RIGHT)
	await frames(20)
	check(accepted and player.position.distance_to(before)>1.0,"physical dodge displacement")

func map_overview() -> void:
	if DisplayServer.get_name() == "headless":
		return
	var overview := Camera3D.new()
	overview.projection = Camera3D.PROJECTION_ORTHOGONAL
	overview.size = 132.0
	overview.far = 350
	overview.environment = arena.site.camera.environment
	root.add_child(overview)
	overview.look_at_from_position(Vector3(0,135,-37),Vector3(0,0,-56),Vector3.FORWARD)
	overview.make_current()
	await screenshot("map-overview")
	overview.queue_free()
	arena.site.camera.make_current()

func run() -> void:
	arena = load(LEVEL).instantiate()
	root.add_child(arena)
	player = arena.player
	if not is_instance_valid(arena.run):
		quit(1)
		return
	await frames(8)
	check(arena.enemies.size()==3 and arena.matchup.size()==3,"unique initial profiles")
	check(arena.run.charge_radius == 4.0 and arena.run.CHARGE_SECONDS == 15.0,"portal timing and radius")
	var nav: RID = arena.region.get_navigation_map()
	var home: Vector3 = NavigationServer3D.map_get_closest_point(nav, arena.spawn)
	var destination: Vector3 = NavigationServer3D.map_get_closest_point(nav, arena.run.portal)
	var route := NavigationServer3D.map_get_path(nav,home,destination,true)
	check(route.size() >= 2 and route[-1].distance_to(destination)<0.5,"pickup and portal connected")
	for at: Vector2 in arena.SPAWN_AREAS:
		var point: Vector3 = arena.world_point(at)
		var snapped := NavigationServer3D.map_get_closest_point(nav,point)
		var path := NavigationServer3D.map_get_path(nav,snapped,home,true)
		check(Vector2(snapped.x-point.x,snapped.z-point.z).length() <= .3 and path.size()>=2 and path[-1].distance_to(home)<.5,"navigation at %s" % at)
	for side in [-1.0,1.0]:
		var flank := NavigationServer3D.map_get_closest_point(nav,arena.world_point(Vector2(17.5*side,-66)))
		var detour := NavigationServer3D.map_get_path(nav,home,flank,true)
		var exit := NavigationServer3D.map_get_path(nav,flank,destination,true)
		check(detour.size()>=2 and exit.size()>=2 and detour[-1].distance_to(flank)<.5 and exit[-1].distance_to(destination)<.5,"connected side route " + str(side))
	var wall := PhysicsRayQueryParameters3D.create(Vector3(18,1,-12),Vector3(22,1,-12),1)
	check(not arena.get_world_3d().direct_space_state.intersect_ray(wall).is_empty(),"solid outer boundary")
	for enemy in arena.enemies:
		var clips: AnimationPlayer = enemy.visual._animations
		var valid := true
		for role in [&"idle",&"chase",&"attack",&"hit",&"defeated"]:
			var name: StringName = enemy.profile.clips[role]
			valid = valid and clips.has_animation(name)
		check(valid and clips.get_animation(enemy.profile.clips[&"idle"]).loop_mode == Animation.LOOP_LINEAR,"clips and loop " + str(enemy.profile.title))
	await screenshot("pickup")
	await map_overview()
	player.position = arena.entrance_position()+Vector3.UP*.04
	arena.run.interact()
	check(arena.run.result==&"retreated","pickup retreat")
	arena.reset_fight(0)
	await frames(5)
	arena.reinforcements.set_physics_process(false)
	player.input_active = true
	player.input_armed = true
	key(KEY_W,true)
	var ticks := 0
	while ticks < 3700 and not arena.run.in_portal_range():
		await physics_frame
		ticks += 1
	key(KEY_W,false)
	print("WALK_SECONDS,",ticks/60.0,",end_z,",player.position.z)
	check(ticks >= 1800 and ticks <= 3600 and arena.run.in_portal_range(),"actual unopposed walk within target")
	arena.reset_fight(0)
	player.position = arena.run.portal + Vector3(4.1,.04,0)
	await frames(3)
	arena.run.interact()
	check(arena.run.charged==0.0 and not arena.run.in_portal_range(),"4.1 m interaction blocked")
	player.position = arena.run.portal + Vector3(4.0,.04,0)
	arena.run.interact()
	await frames(25)
	check(arena.run.charged > .3 and arena.run.in_portal_range(),"4.0 m starts charging")
	player.position.x = 4.1
	var kept: float = arena.run.charged
	await frames(12)
	check(arena.run.charged==kept,"outside pauses")
	player.position.x = 3.9
	await frames(20)
	check(arena.run.charged>kept,"3.9 m resumes")
	await screenshot("portal-charging")
	await frames(900)
	check(is_equal_approx(arena.run.charged,15.0) and not arena.run.allow_reinforcements(),"charge completes at 15 seconds")
	arena.run.interact()
	check(arena.run.result==&"success","portal evacuation")
	arena.reset_fight(3)
	await frames(3)
	check(arena.enemies.size()==3 and player.health>0 and arena.run.charged==0.0,"restart restores three profiles")
	var pool: Dictionary = {}
	for i in 100:
		pool[arena.reinforcement_species(i)] = true
	check(pool.size()==3 and arena.reinforcements.limit==5,"weighted 3-species pool and cap")
	player.position = arena.world_point(Vector2(0,-39)) + Vector3.UP*.04
	await frames(12)
	arena.reinforcements.set_physics_process(true)
	arena.reinforcements.expedite()
	var start: int = arena.enemies.size()
	await frames(12)
	check(arena.reinforcements.pending.is_finite(),"reinforcement gives warning")
	await frames(80)
	check(arena.enemies.size()>start,"reinforcement becomes live enemy")
	await screenshot("freight-fight")
	if DisplayServer.get_name() != "headless":
		var original_size := root.size
		for resolution in [Vector2i(960,640),Vector2i(1920,1080)]:
			root.size = resolution
			await frames(6)
			print("WINDOW requested=",resolution," actual=",root.size)
			check(root.size == resolution,"window resize to %s" % resolution)
			await screenshot("freight-%dx%d" % [resolution.x,resolution.y])
		root.size = original_size
	if DisplayServer.get_name() != "headless":
		for i in 150:
			await process_frame
			intervals.append(arena.get_process_delta_time()*1000.0)
		intervals.sort()
		print("PERF fps=",Engine.get_frames_per_second()," p95_ms=",intervals[142]," p99_ms=",intervals[148]," static_bytes=",OS.get_static_memory_usage())
	await combat_samples()
	print("MAP01 ",total," checks; failures=",failed)
	quit(failed)





