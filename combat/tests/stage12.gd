extends SceneTree

const Paths := ["res://combat/maps/checkpoint_expedition.tscn","res://combat/maps/map02_test.tscn","res://combat/maps/map03_test.tscn"]
const Ranged = preload("res://combat/maps/enemy_ranged.tscn")
const Heavy = preload("res://combat/maps/enemy_heavy.tscn")
const Agile = preload("res://combat/maps/enemy_agile.tscn")
const Bolt = preload("res://combat/maps/expedition_projectile.gd")
var fails := 0

func _initialize() -> void:
	call_deferred("run")

func check(ok: bool, label: String) -> void:
	print("CHECK ", label, " ", "PASS" if ok else "FAIL")
	fails += int(not ok)

func ticks(n: int) -> void:
	for i in n: await physics_frame

func shot(name: String) -> void:
	if DisplayServer.get_name() == "headless":
		return
	for i in 3: await RenderingServer.frame_post_draw
	var dir: String = root.get_node("Farm").save_dir
	check(root.get_texture().get_image().save_png(dir.path_join(name + ".png")) == OK, name)

func run() -> void:
	for i in Paths.size():
		var scene := load(Paths[i]) as PackedScene
		var map = scene.instantiate()
		map.initial_enemies = 0
		root.add_child(map)
		current_scene = map
		await ticks(20)
		check(map.state == map.RunState.ACTIVE and map.player.is_on_floor(), "map loads and player grounded %d" % i)
		var nav: RID = map.navigation.get_navigation_map()
		var route := NavigationServer3D.map_get_path(nav, map.player.position, map.portal, true)
		check(route.size() > 2 and route[-1].distance_to(map.portal) < 0.8, "portal path %d" % i)
		await shot("map0%d" % (i + 1))
		map.free()
		await process_frame
	var map = load(Paths[2]).instantiate()
	map.initial_enemies = 0
	root.add_child(map)
	current_scene = map
	await ticks(15)
	var actor = map.player
	var enemy = map._spawn(Ranged, actor.position + Vector3(0,0,-5))
	await ticks(208)
	check(actor.health == 4, "ranged AI fires a projectile that hits")
	enemy.apply_damage(999)
	check(enemy.state == enemy.State.DEFEATED and not map.enemies.has(enemy), "ranged death leaves active pool")
	await ticks(2)
	check(enemy.get_children().all(func(child):return not child is Bolt) and enemy.get_node("CollisionShape3D").disabled, "death clears projectile and collision")
	await ticks(184)
	check(not is_instance_valid(enemy), "corpse automatically cleaned")
	map.reset_map()
	await ticks(12)
	var heavy = map._spawn(Heavy, actor.position + Vector3(0,0,-1.8))
	await ticks(190)
	check(actor.health < 5 and actor._control_left > 0, "heavy AI deals special control")
	heavy.receive_strike(1,1,Vector3.ZERO)
	check(heavy.state == heavy.State.HURT, "heavy lacks ordinary super armour")
	map.reset_map()
	await ticks(10)
	var agile = map._spawn(Agile, actor.position + Vector3(0,0,-1.5))
	await ticks(153)
	check(agile.state == agile.State.ATTACK and not agile._push.is_zero_approx(), "agile commit produces lunge")
	map.reset_map()
	await ticks(12)
	actor.position = map.portal + Vector3.UP * 0.04
	actor.rotation.y = PI
	map.charge_duration = 0.05
	map.interact()
	await ticks(12)
	var boss = map.boss
	check(is_instance_valid(boss) and boss.expanded_attacks, "expanded guardian appears")
	if not is_instance_valid(boss):
		quit(1)
		return
	boss.position = actor.position + Vector3(0,0,2.2)
	boss.set_physics_process(false)
	check(boss._first_attack_left > 0.0, "boss starts with reaction window")
	boss._first_attack_left = 0.0
	boss.attack_index = 1
	boss.start_attack()
	check(is_instance_valid(boss.attack_cue), "heavy telegraph")
	await shot("boss_telegraph")
	boss.receive_strike(1,0,Vector3.ZERO,false,boss.max_poise)
	check(boss.stunned and not is_instance_valid(boss.attack_cue), "stun cancels telegraph")
	await shot("boss_stunned")
	boss.apply_damage(999)
	check(map.phase == map.Expedition.OPEN, "defeating expanded boss opens portal")
	map.interact()
	check(map.result.outcome == &"success", "map settles once")
	await ticks(4)
	map.queue_free()
	await ticks(4)
	print("STAGE12 errors ",fails)
	quit(int(fails > 0))
