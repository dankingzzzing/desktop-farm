extends SceneTree

const Arena = preload("res://combat/maps/checkpoint_expedition.tscn")
var failures := 0

func _initialize() -> void:
	call_deferred("run")

func check(ok: bool, caption: String) -> void:
	print("CHECK ", caption, " ", "PASS" if ok else "FAIL")
	failures += int(not ok)

func run() -> void:
	var map = Arena.instantiate()
	map.initial_enemies = 0
	root.add_child(map)
	current_scene = map
	for tick in 10:
		await physics_frame
	var player = map.player
	check(player.health == 5 and player.damage == 1 and map.charge_duration == map.DEFAULT_CHARGE_DURATION, "default configuration")
	var left = map._spawn(map.config.default_enemy, player.position + Vector3(-0.9, 0, -1.0))
	var right = map._spawn(map.config.default_enemy, player.position + Vector3(0.9, 0, -1.0))
	for tick in 128:
		await physics_frame
	check(left.state == left.State.WINDUP and right.state == right.State.WINDUP, "simultaneous independent windup")
	for tick in 43:
		await physics_frame
	check(player.health == 3, "simultaneous hits both land at default health")
	left.apply_damage(999)
	check(map.charged == 0, "kills cannot add charge")
	map._input_router.set_paused(true)
	var previous: float = map.elapsed
	for tick in 10:
		await physics_frame
	check(previous == map.elapsed and paused, "pause freezes expedition")
	map.finish(&"abandoned")
	check(not paused and map.result.get("delivery_lost") == 0 and map.result.get("supply_remaining") == 3, "abandon preserves supplies and unpauses")
	map.reset_map()
	check(map.enemies.is_empty() and player.health == 5 and map.result.is_empty(), "retry clears encounter")
	player.position = map.portal + Vector3.UP * 0.04
	map.interact()
	if DisplayServer.get_name() != "headless":
		for frame in 3:
			await RenderingServer.frame_post_draw
		var output: String = root.get_node("Farm").save_dir.path_join("portal-charging.png")
		check(root.get_texture().get_image().save_png(output) == OK, "Vulkan capture")
	map.finish(&"abandoned")
	for frame in 4: await physics_frame
	map.queue_free()
	for frame in 4: await physics_frame
	print("EXPEDITION RUNTIME errors ", failures)
	quit(int(failures > 0))
