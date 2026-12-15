extends SceneTree
var arena: Node3D
var failures := 0
var outcomes: Array[StringName] = []

func _initialize() -> void:
	call_deferred("run")

func frames(count: int) -> void:
	for i in count: await physics_frame

func check(ok: bool, test: String) -> void:
	print("CHECK ",test," ","PASS" if ok else "FAIL")
	failures += int(not ok)

func key(code: int, down: bool) -> void:
	var ev := InputEventKey.new()
	ev.physical_keycode = code
	ev.pressed = down
	Input.parse_input_event(ev)
	Input.flush_buffered_events()

func tap() -> void:
	key(KEY_SHIFT,true)
	key(KEY_SHIFT,false)

func run() -> void:
	arena = load("res://combat/topdown_prototype/arena.tscn").instantiate()
	arena.enemy_count = 0
	root.add_child(arena)
	arena.reinforcements.set_physics_process(false)
	var p: CharacterBody3D = arena.player
	p.shift_classified.connect(func(outcome): outcomes.append(outcome))
	await frames(12)
	key(KEY_W,true)
	await frames(6)
	p.position.y = .55
	p.velocity.y = 0.0
	p.move_and_slide()
	tap()
	check(not p.pending_dodge.is_zero_approx() and p.dodge_charges==2,"valid off-floor tap queues")
	await frames(4)
	check(not p.pending_dodge.is_zero_approx() and p.dodge_charges==2 and not p.is_on_floor(),"request waits across several airborne physics ticks")
	tap()
	check(outcomes == [&"busy"] and p.dodge_charges==2,"second tap cannot duplicate queued charge")
	p.velocity.y = -30.0
	await frames(4)
	check(outcomes == [&"busy",&"dodge"] and p.dodge_charges==1 and p.pending_dodge.is_zero_approx(),"first confirmed landing fires exactly once")
	key(KEY_W,false)
	arena.reset_fight(0)
	await frames(12)
	p.position.y = 4
	p.move_and_slide()
	tap()
	await frames(13)
	check(p.pending_dodge.is_zero_approx() and p.dodge_charges==2 and outcomes.back()==&"busy","true airborne timeout consumes no charge")
	arena.reset_fight(0)
	await frames(12)
	p.position.y = .7
	p.move_and_slide()
	p.dodge_charges = 0
	tap()
	check(p.pending_dodge.is_zero_approx() and outcomes.back()==&"recharging","empty charges cannot queue")
	p.dodge_charges = 2
	p.request_attack()
	tap()
	check(p.pending_dodge.is_zero_approx() and outcomes.back()==&"busy","attack lock cannot queue")
	print("STAGE1843 DODGE errors ",failures)
	quit(failures)
