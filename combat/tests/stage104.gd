extends SceneTree

const Arena = preload("res://combat/maps/checkpoint_boss_expedition.tscn")
var failures := 0

func _initialize() -> void:
	call_deferred("run")

func check(ok: bool, label: String) -> void:
	print("CHECK ", label, " ", "PASS" if ok else "FAIL")
	failures += int(not ok)

func ticks(n: int) -> void:
	for frame in n:
		await physics_frame

func run() -> void:
	var map = Arena.instantiate()
	map.initial_enemies = 0
	map.supply_quality = Vector3i(1, 3, 1)
	root.add_child(map)
	current_scene = map
	await ticks(15)
	var actor = map.player
	actor.take_damage(3)
	check(map.use_supply(0) and not actor.request_attack() and not actor.request_dodge(Vector2.RIGHT) and not map.use_supply(1), "eating locks actions and duplicate use")
	actor.take_damage(1)
	map._input_router.set_paused(true)
	var remaining: float = map.supplies.remaining
	await ticks(15)
	check(map.supplies.remaining == remaining and map.supplies.total() == 3, "pause freezes pending food")
	map._input_router.set_paused(false)
	await ticks(95)
	check(actor.health == 3 and map.supplies.total() == 2 and not map.use_supply(0), "heals despite damage and consumes once")
	check(map.use_supply(1), "attack dish starts")
	await ticks(96)
	check(actor.supply_attack == 1.75 and map.supplies.buffs.attack.left > 11.5 and map.supplies.buffs.attack.left <= 12.0, "quality increases strength while duration is fixed")
	map.supplies.add_buff("attack", 0.25, 99.0)
	check(map.supplies.buffs.attack.strength == 0.75, "weaker same type cannot overwrite")
	check(map.use_supply(2), "speed dish starts")
	await ticks(96)
	check(actor.supply_speed > 1.0 and actor.supply_attack > 1.0, "distinct buffs coexist")
	map.player.position = map.portal + Vector3.UP * 0.04
	map.charge_duration = 0.1
	map.interact()
	await ticks(12)
	check(is_instance_valid(map.boss) and map.boss.animation_for_state(&"hit") == &"hit", "guardian and default animation mapping")
	map.boss.animation_names[&"stunned"] = &"stun_clip"
	actor.rotation.y = PI
	map.boss.receive_strike(1, 0.0, Vector3.ZERO, false, map.boss.max_poise)
	check(map.boss.animation_for_state(&"hit") == &"stun_clip", "stun animation alias")
	if DisplayServer.get_name() != "headless":
		for frame in 4: await RenderingServer.frame_post_draw
		check(map.display.boss_poise.visible and not map.display.portal_pointer.text.is_empty(), "Vulkan HUD and directions")
		check(root.get_texture().get_image().save_png(root.get_node("Farm").save_dir.path_join("boss_hud.png")) == OK, "capture")
	map.finish(&"retreated")
	check(map.result.supply_remaining == 0 and actor.supply_attack == 1.0 and map.supplies.buffs.is_empty(), "settlement clears benefits, retains counts")
	map.reset_map()
	check(map.supplies.total() == 3 and map.enemies.is_empty() and actor.health == 5, "retry restores independent test loadout")
	map.supplies.add_buff("speed", 0.2, 6.0)
	map.supplies.add_buff("speed", 0.2, 10.0)
	check(map.supplies.buffs.speed.left == 10.0, "equal strength refreshes duration")
	map.supplies.tick(11.0, actor)
	check(actor.supply_speed == 1.0 and map.supplies.buffs.is_empty(), "expired buffs restore base stats")
	check(map.use_supply(0), "pending dish before early retreat")
	map.finish(&"retreated")
	check(map.result.supply_remaining == 3 and not actor.consuming_supply, "unfinished food is retained on retreat")
	map.reset_map()
	await ticks(4)
	if DisplayServer.get_name() != "headless":
		var enemy = map._spawn(map.config.default_enemy, actor.global_position + Vector3(0, 0, -3.2))
		enemy.apply_damage(1)
		var readout = enemy.get_children().filter(func(child): return child.get_script() == map.Readout)[0]
		await ticks(2)
		check(readout.bar.visible and readout.bar.target < 1.0, "ordinary enemy displays remaining health")
		check(map.get_children().any(func(child): return child.has_meta(&"expedition_damage")), "floating damage is present")
		for frame in 3: await RenderingServer.frame_post_draw
		check(root.get_texture().get_image().save_png(root.get_node("Farm").save_dir.path_join("ordinary_hit.png")) == OK, "hit feedback capture")
	print("STAGE104 errors ", failures)
	quit(int(failures > 0))
