extends SceneTree

func _initialize() -> void:
	call_deferred("run")

func ticks(count: int) -> void:
	for index in count:
		await physics_frame

func button(at: Vector2, index: MouseButton, down: bool) -> void:
	var e := InputEventMouseButton.new()
	e.position = at
	e.button_index = index
	e.pressed = down
	root.push_input(e,true)

func shift(down: bool) -> void:
	var e := InputEventKey.new()
	e.physical_keycode = KEY_SHIFT
	e.keycode = KEY_SHIFT
	e.pressed = down
	root.push_input(e,true)

func run() -> void:
	var arena = load("res://combat/topdown_prototype/arena.tscn").instantiate()
	arena.enemy_count = 0
	root.add_child(arena)
	var p = arena.player
	await ticks(12)
	p.input_active = true
	p.input_armed = true
	var aim: Vector2 = arena.site.camera.unproject_position(p.global_position+Vector3.FORWARD*2)
	button(aim,MOUSE_BUTTON_RIGHT,true)
	await ticks(ceili(p.settings.charge_threshold*60)+4)
	button(aim,MOUSE_BUTTON_RIGHT,false)
	var heavy: bool = p._heavy and p._swing_left > 0.0 and p.attack_direction.dot(Vector2.UP)>0.95
	print("CHECK window right charge/release ", "PASS" if heavy else "FAIL")
	await ticks(80)
	shift(true)
	await ticks(ceili(p.settings.shift_hold_threshold*60)+4)
	var sprint: bool = p._sprinting
	var charges: int = p.dodge_charges
	shift(false)
	sprint = sprint and not p._sprinting and p.dodge_charges==charges
	print("CHECK window Shift hold/release ", "PASS" if sprint else "FAIL")
	shift(true)
	shift(false)
	var dodge: bool = p._dodge_left>0.0 and p.dodge_charges==charges-1
	print("CHECK window Shift tap ", "PASS" if dodge else "FAIL")
	var errors := int(not heavy)+int(not sprint)+int(not dodge)
	print("WINDOW INPUT errors ",errors)
	quit(errors)
