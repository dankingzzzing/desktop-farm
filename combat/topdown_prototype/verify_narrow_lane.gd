extends SceneTree

func _initialize() -> void:
	call_deferred("run")

func run() -> void:
	var arena = load("res://combat/topdown_prototype/arena.tscn").instantiate()
	arena.enemy_count = 0
	root.add_child(arena)
	var player = arena.player
	player.input_active = false
	player.position = Vector3(2.7,0.02,-0.55)
	for frame in 12: await physics_frame
	var orcs := [arena.spawn_orc(Vector3(2.7,0.04,1.7)),arena.spawn_orc(Vector3(2.7,0.04,3.1))]
	var starts: Array[Vector3] = [orcs[0].position,orcs[1].position]
	var last := starts.duplicate()
	var largest := 0.0
	for frame in 210:
		await physics_frame
		for i in orcs.size():
			var point: Vector3 = orcs[i].position
			largest = maxf(largest,point.distance_to(last[i]))
			last[i]=point
	var lead: float = starts[0].z-last[0].z
	var rear: float = starts[1].z-last[1].z
	var stable := largest < 0.20 and lead > 0.55 and rear > 0.30
	print("LANE lead_progress=",lead," rear_progress=",rear," max_step=",largest)
	print("LANE errors ",int(not stable))
	quit(int(not stable))
