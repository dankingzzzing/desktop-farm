extends SceneTree

const Normal = preload("res://combat/maps/checkpoint_expedition.tscn")
const Guardian = preload("res://combat/maps/checkpoint_boss_expedition.tscn")
var failures := 0

func _initialize() -> void:
	call_deferred("run")

func check(condition: bool, label: String) -> void:
	print("CHECK ", label, " ", "PASS" if condition else "FAIL")
	failures += int(not condition)

func ticks(count: int) -> void:
	for frame in count:
		await physics_frame

func run() -> void:
	var map = Normal.instantiate()
	map.charge_duration = 0.4
	root.add_child(map)
	await ticks(10)
	check(map.enemies.size() > 0 and map.groups.is_empty(), "initial marker spawn and no scripted groups")
	map.player.position = map.portal + Vector3.UP * 0.04
	map.interact()
	await ticks(5)
	var prior: float = map.charged
	map.player.position = map.truck + Vector3.UP * 0.04
	await ticks(6)
	check(prior > 0 and prior == map.charged, "leaving radius pauses charge")
	var existing: Array = map.enemies.duplicate()
	map.player.position = map.portal + Vector3.UP * 0.04
	await ticks(32)
	check(map.phase == map.Expedition.OPEN and map.charged == map.charge_duration and not existing.is_empty() and existing.all(func(enemy): return map.enemies.has(enemy)), "ordinary portal opens with existing enemies")
	map.interact()
	check(map.result.get("outcome") == &"success", "enter settles")
	map.finish(&"defeated")
	check(map.result.get("outcome") == &"success", "settlement cannot repeat")
	map.reset_map()
	map.player.position = map.truck + Vector3.UP * 0.04
	map.interact()
	check(map.result.get("outcome") == &"retreated" and map.result.get("delivery_lost") == 0, "retreat keeps delivery")
	map.reset_map()
	map.player.take_damage(999)
	check(map.result.get("delivery_lost") == map.delivery_servings, "defeat loses delivery")
	map.free()
	await ticks(3)
	map = Guardian.instantiate()
	map.initial_enemies = 0
	map.charge_duration = 0.05
	root.add_child(map)
	await ticks(5)
	map.player.position = map.portal + Vector3.UP * 0.04
	map.interact()
	await ticks(8)
	var boss = map.boss
	check(is_instance_valid(boss) and map.enemies.count(boss) == 1 and map.enemies.size() > 1, "one guardian spawns alongside immediate reinforcement")
	if not is_instance_valid(boss):
		quit(1)
		return
	for enemy in map.enemies:
		if enemy != boss:
			enemy.set_physics_process(false)
	boss.receive_strike(1, 99.0, Vector3.ZERO, false, 1.0)
	check(boss.health == 17 and boss.poise == 5.0 and not boss.stunned, "poise protects from stagger, not health damage")
	await ticks(10)
	check(boss.poise == 5.0, "poise does not recover passively")
	boss.receive_strike(1, 0.0, Vector3.ZERO, true, 5.0)
	check(boss.stunned and boss.poise == 0, "poise breaks")
	boss.receive_strike(3, 0.0, Vector3.ZERO, false, 99.0)
	check(boss.health == 12, "stun damage bonus")
	await ticks(190)
	check(not boss.stunned and boss.poise == boss.max_poise, "stun ends with full poise")
	boss.receive_strike(1, 0.0, Vector3.ZERO, false, boss.max_poise)
	check(boss.stunned, "second break")
	boss.apply_damage(999)
	check(map.phase == map.Expedition.OPEN, "boss death opens portal")
	map.interact()
	check(map.result.get("outcome") == &"success", "boss route settles")
	print("EXPEDITION errors ", failures)
	quit(int(failures > 0))
