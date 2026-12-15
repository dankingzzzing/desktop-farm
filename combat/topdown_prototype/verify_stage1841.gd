extends SceneTree

var arena: Node3D
var failures := 0
var outcomes: Array[StringName] = []

func _initialize() -> void:
	call_deferred("run")

func frames(count: int) -> void:
	for i in count:
		await physics_frame

func check(ok: bool, detail: String) -> void:
	print("CHECK ", detail, " ", "PASS" if ok else "FAIL")
	failures += int(not ok)

func shift(pressed: bool) -> void:
	var event := InputEventKey.new()
	event.physical_keycode = KEY_SHIFT
	event.pressed = pressed
	root.push_input(event)

func tap() -> void:
	shift(true)
	shift(false)

func run() -> void:
	seed(1841)
	arena = load("res://combat/topdown_prototype/arena.tscn").instantiate()
	arena.enemy_count = 0
	root.add_child(arena)
	arena.reinforcements.set_physics_process(false)
	var p: CharacterBody3D = arena.player
	p.input_active = true
	p.input_armed = true
	p.shift_classified.connect(func(outcome): outcomes.append(outcome))
	await frames(10)
	tap()
	check(outcomes == [&"dodge"], "single tap captured on input path")
	tap()
	check(outcomes.back() == &"busy" and p.dodge_charges == 1, "rapid tap recognized during dodge without spending charge")
	await frames(20)
	tap()
	check(outcomes.back() == &"dodge" and p.dodge_charges == 0, "second eligible tap discharges one")
	await frames(20)
	tap()
	check(outcomes.back() == &"recharging" and p.dodge_charges == 0, "no-charge tap recognized with explicit reason")
	await frames(125)
	tap()
	check(outcomes.back() == &"dodge", "charge regained through real timer")
	await frames(20)
	shift(true)
	await frames(12)
	check(p._sprinting, "held Shift reaches sprint threshold")
	shift(false)
	check(not p._sprinting and p._shift_elapsed < 0.0 and outcomes.back() == &"sprint_released", "release ends sprint without dodge")
	shift(true)
	p.notification(Node.NOTIFICATION_WM_WINDOW_FOCUS_OUT)
	shift(false)
	var before := outcomes.size()
	p.notification(Node.NOTIFICATION_WM_WINDOW_FOCUS_IN)
	await frames(3)
	check(outcomes.size() == before and not p._sprinting and p._shift_elapsed < 0.0, "focus cycle cancels previous press")
	var dodges := outcomes.count(&"dodge")
	for i in 20:
		await frames(123)
		tap()
	check(outcomes.count(&"dodge") - dodges == 20, "20 separate eligible taps dodge after real recharge")
	arena.reset_fight(0)
	arena.reinforcements.set_physics_process(true)
	p.input_active = false
	var wave: Node = arena.reinforcements
	await frames(418)
	check(not wave.pending.is_finite() and wave.living_count() == 0, "normal start waits nearly seven seconds")
	await frames(4)
	check(wave.pending.is_finite() and wave.marker.visible and wave.living_count() == 0, "first central warning at seven seconds")
	var offscreen: bool = arena.hud.edge_tip.visible
	await frames(50)
	check(wave.pending.is_finite() and wave.living_count() == 0, "no spawn before warning expires")
	await frames(7)
	check(wave.living_count() == 1 and wave.species_cursor == 1 and not arena.hud.edge_tip.visible, "first reinforcement actually spawns and clears arrow")
	check(offscreen, "offscreen spawn points show directional warning")
	var enemy: CharacterBody3D = arena.enemies[0]
	check(enemy._first_attack_left > 0.0 and enemy.state == enemy.State.CHASE, "reinforcement chases with first attack preparation")
	await frames(475)
	check(wave.species_cursor >= 2, "second natural full-cycle reinforcement")
	arena.reset_fight(0)
	await frames(4)
	for i in 5:
		arena.spawn_enemy(Vector3(-4+i*2,0.04,1.8),&"Orc")
	wave.left = 0.0
	await frames(5)
	check(wave.living_count() == 5 and not wave.pending.is_finite(), "cap prevents sixth enemy")
	var victim: CharacterBody3D = arena.enemies[2]
	for i in 300:
		if victim.health <= 0 or p.health <= 0:
			break
		var delta: Vector3 = victim.position-p.position
		p.facing_direction = Vector2(delta.x,delta.z).normalized()
		p.request_attack()
		await physics_frame
	check(victim.health <= 0, "player strike frees a slot at cap")
	await frames(65)
	check(wave.species_cursor >= 1 and wave.living_count() <= 5, "reinforcement resumes after player kill")
	arena.reset_fight(0)
	await frames(4)
	var screen_point: Vector3 = p.global_position + Vector3.FORWARD * 3.0
	arena.hud.set_spawn_warning(screen_point)
	check(not arena.hud.edge_tip.visible, "visible ground point needs no edge label")
	arena.hud.set_spawn_warning(Vector3(100,0,-100))
	check(arena.hud.edge_tip.visible and root.get_visible_rect().encloses(arena.hud.edge_tip.get_rect()), "edge cue stays inside viewport")
	arena.hud.set_spawn_warning(Vector3.INF)
	var blockers: Array[Node3D] = []
	var map = load("res://combat/topdown_prototype/ruins_extension.gd")
	for point in map.SPAWN_POINTS:
		if wave.legal(point):
			arena.solid(point + Vector3.UP * .7, Vector3.ONE)
			blockers.append(arena.get_child(arena.get_child_count() - 1))
	await frames(3)
	wave.left = 0
	await frames(4)
	check(blockers.size() >= 2 and not wave.pending.is_finite() and wave.left <= wave.RETRY, "multiple blocked sites enter timed retry")
	var unblocked: Node3D = blockers.pop_back()
	unblocked.queue_free()
	await frames(66)
	check(wave.pending.is_finite() and wave.marker != null, "retry finds reopened site and warns again")
	print("STAGE1841 errors ", failures)
	quit(failures)


