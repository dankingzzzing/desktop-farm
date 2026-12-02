extends SceneTree

const Paths := ["res://combat/maps/checkpoint_expedition.tscn","res://combat/maps/map02_test.tscn","res://combat/maps/map03_test.tscn"]

func _initialize() -> void:
	call_deferred("run")

func run() -> void:
	var failures := 0
	var initial := root.get_child_count()
	for cycle in 12:
		var packed := load(Paths[cycle % 3]) as PackedScene
		var map = packed.instantiate()
		root.add_child(map)
		current_scene = map
		for frame in 20: await physics_frame
		map.finish(&"abandoned")
		await process_frame
		map.queue_free()
		for frame in 4: await process_frame
		var remaining := root.get_child_count()
		failures += int(remaining != initial)
		print("CYCLE ", cycle + 1, " children ", remaining, " nodes ", Performance.get_monitor(Performance.OBJECT_NODE_COUNT), " memory ", Performance.get_monitor(Performance.MEMORY_STATIC))
	print("STABILITY errors ", failures)
	quit(int(failures > 0))
