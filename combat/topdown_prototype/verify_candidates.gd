extends SceneTree

var arena: Node3D
var failures := 0

func _initialize() -> void:
	call_deferred("run")

func check(ok: bool, detail: String) -> void:
	print("CHECK ", detail, " ", "PASS" if ok else "FAIL")
	failures += int(not ok)

func frames(count: int) -> void:
	for i in count:
		await physics_frame

func key(code: Key) -> void:
	var event := InputEventKey.new()
	event.physical_keycode = code
	event.pressed = true
	Input.parse_input_event(event)
	Input.flush_buffered_events()
	await frames(4)

func run() -> void:
	arena = load("res://combat/topdown_prototype/arena.tscn").instantiate()
	root.add_child(arena)
	await frames(12)
	for profile in [[&"Orc", KEY_F1], [&"Pig", KEY_F2], [&"Mushroom", KEY_F3]]:
		await key(profile[1])
		var enemy: CharacterBody3D = arena.enemies[0]
		check(enemy.get_meta(&"species") == profile[0], "%s selected by keyboard" % profile[0])
		var anim: AnimationPlayer = enemy.visual._animations
		var skeleton: Skeleton3D = enemy.find_children("*", "Skeleton3D", true, false)[0]
		var transitions := {}
		var impacts: Array[float] = []
		enemy.state_changed.connect(func(state): transitions[state] = anim.assigned_animation)
		enemy.impact_sample.connect(func(seconds, _damage): impacts.append(seconds))
		var start: Vector3 = enemy.position
		await frames(240)
		check(is_instance_valid(skeleton) and skeleton.get_bone_count() > 0 and anim.get_animation_list().size() >= 5, "%s imported and animated" % profile[0])
		check(enemy.position.distance_to(start) > 1.0 and transitions.has(&"chase"), "%s navigates and chases" % profile[0])
		check(transitions.has(&"windup") and transitions.has(&"attack") and not impacts.is_empty() and arena.player.health < arena.player.settings.player_health, "%s real attacks damage player" % profile[0])
		var expected := 0.488 if profile[0] == &"Orc" else float(enemy.contact_time())
		print("IMPACTS ", profile[0], " ", impacts)
		check(not impacts.is_empty() and impacts.all(func(t): return absf(t - expected) < 0.035), "%s impact clip clock" % profile[0])
		for i in 240:
			if enemy.health <= 0 or arena.player.health <= 0:
				break
			var offset: Vector3 = enemy.position - arena.player.position
			arena.player.facing_direction = Vector2(offset.x, offset.z).normalized()
			arena.player.request_attack()
			await physics_frame
		await frames(4)
		check(enemy.health <= 0 and transitions.has(&"hit") and transitions.has(&"defeated") and enemy.get_node("CollisionShape3D").disabled, "%s hit reaction and death collision" % profile[0])
		await key(KEY_2)
		await frames(175)
		check(arena.enemies.size() == 2 and arena.enemies.all(func(e): return e.get_meta(&"species") == profile[0] and e.agent.get_current_navigation_path().size() > 0), "%s pair uses live navigation" % profile[0])
		await key(KEY_1)
		arena.reset_fight(0)
		arena.player.input_active = false
		arena.player.position = Vector3(2.7, 0.02, -0.55)
		await frames(12)
		var lead: CharacterBody3D = arena.spawn_enemy(Vector3(2.7, 0.04, 1.7), profile[0])
		var rear: CharacterBody3D = arena.spawn_enemy(Vector3(2.7, 0.04, 3.1), profile[0])
		var last: Vector3 = lead.position
		var step := 0.0
		for tick in 210:
			await physics_frame
			step = maxf(step, lead.position.distance_to(last))
			last = lead.position
		print("NARROW ", profile[0], lead.position, rear.position, step)
		check(lead.position.z < 1.15 and rear.position.z < 2.8 and step < 0.20, "%s pair navigates narrow passage" % profile[0])
		arena.reset_fight(0)
		var attacker: CharacterBody3D = arena.spawn_enemy(Vector3(0, 0.03, 2.6), profile[0])
		for tick in 150:
			await physics_frame
			if attacker.state == attacker.State.WINDUP and attacker._timer <= 0.08: break
		var hp: int = arena.player.health
		arena.player.begin_shift()
		var did_dodge: bool = arena.player.end_shift(Vector2.RIGHT)
		await frames(10)
		check(did_dodge and hp == arena.player.health and arena.player.position.x > 0.2 and attacker.state == attacker.State.ATTACK, "%s telegraphed strike avoided by dodge" % profile[0])
		arena.reset_fight(0)
		arena.player.position = Vector3(3.6, 0.02, 2.5)
		var corner: CharacterBody3D = arena.spawn_enemy(Vector3(0.85, 0.04, 1.8), profile[0])
		last = corner.position
		step = 0.0
		for tick in ceili(390.0 * maxf(1.0, 2.8 / corner.settings.chase_speed)):
			await physics_frame
			step = maxf(step, corner.position.distance_to(last))
			last = corner.position
		print("CORNER ", profile[0], corner.position, step, corner.state)
		check(corner.position.x > 2.0 and step < 0.20, "%s takes corner route without teleport" % profile[0])
		arena.player.input_active = true
	await key(KEY_F4)
	await key(KEY_3)
	await frames(180)
	check(arena.enemies.map(func(e): return e.get_meta(&"species")) == [&"Pig", &"Mushroom", &"Orc"], "three species in mixed fight")
	var previous: CharacterBody3D = arena.enemies[0]
	await key(KEY_R)
	await frames(2)
	check(not is_instance_valid(previous) and arena.player.health == arena.player.settings.player_health, "reset removes previous enemies and restores player")
	print("STAGE175176 errors ", failures)
	quit(failures)







