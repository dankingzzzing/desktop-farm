extends Node

var player: CharacterBody3D
var reset: Callable
var owns_pause := false
var interact: Callable
var use_supply: Callable
signal pause_changed(paused: bool)

func setup(actor: CharacterBody3D, reset_action: Callable) -> void:
	player = actor
	reset = reset_action
	process_mode = Node.PROCESS_MODE_ALWAYS
	get_window().focus_exited.connect(release_pointer)

func release_pointer() -> void:
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	if is_instance_valid(player):
		player.release_controls(false)

func set_paused(value: bool) -> void:
	if value == owns_pause:
		return
	if value and get_tree().paused:
		return
	owns_pause = value
	get_tree().paused = value
	pause_changed.emit(value)
	release_pointer()

func _exit_tree() -> void:
	if owns_pause:
		get_tree().paused = false

func _unhandled_input(event: InputEvent) -> void:
	if not is_instance_valid(player):
		return
	if event is InputEventKey and not event.echo:
		var key: Key = event.physical_keycode if event.physical_keycode != 0 else event.keycode
		if event.pressed and key in [KEY_1, KEY_2, KEY_3] and use_supply.is_valid() and not get_tree().paused:
			use_supply.call(int(key) - int(KEY_1))
			get_viewport().set_input_as_handled()
			return
		if event.pressed and key == KEY_ESCAPE and player.health > 0:
			set_paused(not owns_pause)
			get_viewport().set_input_as_handled()
			return
		if event.pressed and key in [KEY_1, KEY_2, KEY_3] and use_supply.is_valid() and not get_tree().paused:
			use_supply.call(int(key) - int(KEY_1))
			get_viewport().set_input_as_handled()
			return
		if event.pressed and key == KEY_E and interact.is_valid() and not get_tree().paused:
			interact.call()
			get_viewport().set_input_as_handled()
			return
		if event.pressed and key == KEY_R and reset.is_valid():
			set_paused(false)
			reset.call()
			get_viewport().set_input_as_handled()
			return
	if get_tree().paused or player.health <= 0 or not player.is_physics_processing():
		return
	if Input.mouse_mode != Input.MOUSE_MODE_CAPTURED:
		if event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT and event.pressed:
			Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
			get_viewport().set_input_as_handled()
		return
	if event is InputEventKey and not event.echo and event.pressed and (event.physical_keycode == KEY_SPACE or event.keycode == KEY_SPACE):
		player.request_jump()
	elif event is InputEventKey and not event.echo and (event.physical_keycode == KEY_SHIFT or event.keycode == KEY_SHIFT):
		if event.pressed:
			player.begin_shift()
		else:
			player.end_shift(player.movement_axis())
	elif event is InputEventMouseButton and event.pressed and event.button_index in [MOUSE_BUTTON_WHEEL_UP, MOUSE_BUTTON_WHEEL_DOWN]:
		player.switch_weapon()
	elif event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT and event.pressed:
		player.request_attack()
	elif event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_RIGHT:
		if event.pressed:
			player.begin_heavy_input()
		else:
			player.finish_heavy_input()
	elif event is InputEventMouseMotion:
		player.look_relative(event.screen_relative)
	else:
		return
	get_viewport().set_input_as_handled()
