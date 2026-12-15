extends SceneTree

var arena: Node3D

func _initialize() -> void:
	call_deferred("run")

func run() -> void:
	arena = load("res://combat/topdown_prototype/arena.tscn").instantiate()
	root.add_child(arena)
	arena.player.input_active = false
	arena.matchup.assign([&"Orc", &"Pig", &"Mushroom"])
	var rows := PackedStringArray(["monsters,window,viewport,frames,fps,p95_ms,static_bytes,draw_calls"])
	var good := true
	for count in [1, 3, 5]:
		arena.reset_fight(0)
		arena.player.position = Vector3(0,.04,-9)
		var points := [Vector3(-3,.04,-12),Vector3(3,.04,-12),Vector3(0,.04,-14),Vector3(-7,.04,-10),Vector3(7,.04,-10)]
		for i in count:
			var enemy: CharacterBody3D = arena.spawn_enemy(points[i], arena.matchup[i % 3])
			enemy.expedition_pursuit = true
			enemy.agent.avoidance_enabled = true
		arena.reinforcements.left = 30.0
		for i in 45:
			await physics_frame
		var start_time := Time.get_ticks_usec()
		var last := start_time
		var elapsed: Array[float] = []
		while Time.get_ticks_usec() - start_time < 2500000:
			await RenderingServer.frame_post_draw
			var now := Time.get_ticks_usec()
			elapsed.append(float(now-last)*0.001)
			last = now
		elapsed.sort()
		var win := DisplayServer.window_get_size()
		var viewport := root.get_visible_rect().size
		rows.append("%d,%dx%d,%dx%d,%d,%.2f,%.3f,%d,%d" % [
			count,win.x,win.y,viewport.x,viewport.y,elapsed.size(),elapsed.size()*1000000.0/(last-start_time),
			elapsed[mini(elapsed.size()-1,ceili(elapsed.size()*0.95)-1)],OS.get_static_memory_usage(),
			int(Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME))])
		var panel: Rect2 = arena.panel.get_global_rect()
		good = good and Rect2(Vector2.ZERO, viewport).encloses(panel)
		await RenderingServer.frame_post_draw
		good = good and root.get_texture().get_image().save_png("user://fight-%dx%d-%d.png" % [win.x,win.y,count]) == OK
	var csv := FileAccess.open("user://vulkan-%dx%d.csv" % [root.size.x,root.size.y], FileAccess.WRITE)
	csv.store_string("\n".join(rows)+"\n")
	csv.close()
	print("STAGE177184 VULKAN ", "PASS" if good else "FAIL")
	quit(int(not good))
