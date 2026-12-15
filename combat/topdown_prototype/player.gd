extends "res://combat/first_person.gd"

const MELEE_ASSIST_RADIUS := 1.8
var melee_targets: Array[CharacterBody3D] = []

@export_range(.2, 5.0, .05) var topdown_dodge_recharge := 1.25
const CHAIN_DODGE_BUFFER := .17

var held_sword: Node3D
var sword_rest: Basis

const ForgeBlade = preload("res://scripts/forge_blade.gd")
const ForgeAdapter = preload("res://combat/smithy_combat_adapter.gd")
const Avatar = preload("res://scripts/field_avatar.gd")
const AttackProfile = preload("res://combat/topdown_prototype/topdown_attack_profile.gd")
const AttackPose = preload("res://combat/topdown_prototype/topdown_attack_pose.gd")
@export var attacks: AttackProfile = AttackProfile.new()
var heavy_boost_left := 0.0
var charge_boosted := false
var charge_stage := 0
var swing_power := 1.0
var weapon_charge_power := 1.0
var heavy_press_pending := false
var heavy_release_pending := false
var click_axis := Vector2.ZERO
var buffered_axis := Vector2.ZERO
var released_axis := Vector2.ZERO
var dodge_light_pending := false
var heavy_in_dodge := false
var quick_tap_eligible := false
var quick_release := false
var quick_swing := false
var heavy_pressed_at := 0
var right_held_seconds := 0.0
var impact_frame := -1
var right_released_in_dodge := false
var dodge_aim := Vector2.ZERO
var evade_left := 0.0
var evade_reported := false
var second_hit_landed := false
var deferred_finisher := false
signal swing_started(heavy: bool)
signal successful_dodge(source: Variant)
signal perfect_dodge
var hurt_pose_left := 0.0
signal dodge_charge_restored(available: int)
var lunge_left := 0.0
const AttackVFX = preload("res://combat/topdown_prototype/attack_vfx.gd")
var attack_vfx := AttackVFX.new()

var site: Node3D
var avatar: Node3D
var avatar_rest_scale := Vector3.ONE
var facing_direction := Vector2(0, 1)
var attack_direction := Vector2.DOWN
var input_active := true
var input_armed := true
var expedition_locked := false
var shift_pressed_at := 0
var shift_press_axis := Vector2.ZERO
var dodge_trace_press := 0
var dodge_trace_origin := Vector3.ZERO
var dodge_trace_heading := Vector3.ZERO
var dodge_trace_distance := 0.0
var dodge_trace_steps := 0
const DODGE_QUEUE_WINDOW := 0.16
var pending_dodge := Vector2.ZERO
var pending_dodge_left := 0.0
var pending_dodge_press := 0
var shift_trace := OS.is_debug_build() or "--dodge-diagnostics" in OS.get_cmdline_user_args()
signal shift_classified(outcome: StringName)


func _ready() -> void:
	settings = settings.duplicate()
	settings.dodge_recharge = topdown_dodge_recharge
	super._ready()
	add_child(attack_vfx)
	scripted_movement = read_world_axis
	camera.current = false
	$Pitch.hide()
	walk_speed = 3.85
	avatar = Avatar.new()
	add_child(avatar)
	avatar.build()
	var sword := ForgeBlade.new()
	sword.name = "HeldForgeSword"
	avatar.hands[1].add_child(sword)
	sword.rotation = Vector3(0.12, -0.60, 0.20)
	sword.scale = Vector3.ONE * 0.60
	# The workshop mesh points along +X, with the iron grip centered at X = -0.58.
	sword.position = -(sword.basis * Vector3(-0.58, 0, 0))
	sword.display("iron", 0, 0, Color("#e49362"))
	held_sword = sword
	sword_rest = sword.basis
	avatar_rest_scale = avatar.scale
	input_active = get_window().has_focus() or DisplayServer.get_name() == "headless"

func equip(profile: WeaponProfile) -> bool:
	if not super.equip(profile):
		return false
	if not is_instance_valid(held_sword):
		return true
	if profile is ForgeAdapter.ForgedProfile and not profile.record.is_empty():
		var record: Dictionary = profile.record
		held_sword.display(record.id, int(record.form), 0, profile.tint, false,
			int(record.hits), record.giant, int(record.mutation))
	else:
		held_sword.display("iron", 0, 0, Color("#e49362"))
	return true

func _notification(what: int) -> void:
	if what == NOTIFICATION_WM_WINDOW_FOCUS_OUT:
		input_active = false
		input_armed = false
		release_controls(false)
		velocity = Vector3.ZERO
	elif what == NOTIFICATION_WM_WINDOW_FOCUS_IN:
		input_active = true

func floor_height(point: Vector2) -> float:
	return site.ground_height_at(point) if is_instance_valid(site) else global_position.y

func keyboard_axis() -> Vector2:
	return Vector2(
		int(Input.is_physical_key_pressed(KEY_D)) - int(Input.is_physical_key_pressed(KEY_A)),
		int(Input.is_physical_key_pressed(KEY_S)) - int(Input.is_physical_key_pressed(KEY_W)))

func movement_world(axis: Vector2) -> Vector3:
	var camera_basis: Basis = site.camera.global_basis
	var right := Vector3(camera_basis.x.x, 0, camera_basis.x.z).normalized()
	var back := Vector3(camera_basis.z.x, 0, camera_basis.z.z).normalized()
	var limited := axis.limit_length()
	return right * limited.x + back * limited.y

func remember_facing(axis: Vector2) -> void:
	if not axis.is_zero_approx():
		facing_direction = axis.normalized()

func mouse_in_battle(point: Vector2) -> bool:
	return point.is_finite() and get_viewport().get_visible_rect().has_point(point) and get_viewport().gui_get_hovered_control() == null

func tick_motion(delta: float, axis: Vector2) -> void:
	var before := global_position
	var world := movement_world(axis)
	remember_facing(Vector2(world.x, world.z))
	var desired := world * walk_speed
	var planar := Vector3(velocity.x, 0, velocity.z)
	# Normalize acceleration as well as top speed before the existing collision step.
	var step := planar.move_toward(desired, settings.acceleration * delta)
	var direction := global_basis.inverse() * step / walk_speed
	super.step_movement(delta, Vector2(direction.x, direction.z), false)
	avatar.rotation.y = lerp_angle(avatar.rotation.y, atan2(facing_direction.x, facing_direction.y), 1.0 - exp(-delta * 19.0))
	avatar.animate(delta, global_position - before, false, "", 0.0, site)

func read_world_axis() -> Vector2:
	if not input_active or not input_armed:
		return Vector2.ZERO
	var direction := movement_world(keyboard_axis())
	return Vector2(direction.x, direction.z)

func _physics_process(delta: float) -> void:
	if health <= 0 or expedition_locked:
		return
	if input_active and not input_armed and keyboard_axis().is_zero_approx() and not Input.is_physical_key_pressed(KEY_SHIFT):
		input_armed = true
	if _shift_elapsed >= 0.0:
		capture_shift_axis()
	var before := global_position
	if quick_tap_eligible:
		right_held_seconds += delta
	var prior_charge := _charge_time
	var prior_charges := dodge_charges
	evade_left = maxf(0.0, evade_left - delta)
	hurt_pose_left = maxf(0.0, hurt_pose_left - delta)
	# Hold the third swing until a Shift tap already in progress can resolve.
	var reserve_finisher := combo_step == 2 and second_hit_landed and _light_buffered and (_shift_elapsed >= 0.0 and _shift_elapsed < settings.shift_hold_threshold)
	if reserve_finisher:
		_light_buffered = false
	var prior_boost := heavy_boost_left
	super._physics_process(delta)
	if dodge_charges > prior_charges:
		dodge_charge_restored.emit(dodge_charges)
	if reserve_finisher:
		if _swing_left > 0.0:
			_light_buffered = true
		else:
			deferred_finisher = true
	if _charge_time >= 0.0 and prior_charge >= 0.0 and charge_boosted and prior_boost > 0.0:
		_charge_time += (_charge_time-prior_charge)*(attacks.boost_charge_rate-1.0)
	if is_equal_approx(heavy_boost_left,prior_boost):
		heavy_boost_left = maxf(0.0,heavy_boost_left-delta)
	if _charge_time >= 0.0 and heavy_boost_left <= 0.0:
		charge_boosted = false
	if dodge_trace_press > 0 and _dodge_left <= 0.0:
		finish_dodge_trace("duration_elapsed")
	step_pending_dodge(delta)
	if deferred_finisher and (_shift_elapsed < 0.0 or _sprinting):
		deferred_finisher = false
		request_attack()
	step_attack_inputs()
	if _charge_time >= 0.0:
		var next_stage := heavy_charge_stage(_charge_time)
		for stage in range(charge_stage + 1, next_stage + 1):
			attack_vfx.charge_milestone(stage)
		charge_stage = next_stage
	attack_vfx.show_charge(charge_progress() if _charge_time >= 0.0 else -1.0, charge_boosted, charge_stage)
	var facing := facing_direction
	if _swing_left > 0.0:
		facing = attack_direction
	elif _dodge_left > 0.0:
		facing = Vector2(_dodge_direction.x, _dodge_direction.z)
	var desired_yaw := atan2(facing.x, facing.y)
	avatar.rotation.y = lerp_angle(avatar.rotation.y, desired_yaw, 1.0 - exp(-delta * 19.0))
	var gesture := ""
	var motion := (global_position - before).slide(Vector3.UP)
	var progress := 0.0
	if _swing_left > 0.0:
		var elapsed := _swing_duration - _swing_left
		progress = 0.5 * elapsed / _impact_time if elapsed <= _impact_time else 0.5 + 0.5 * (elapsed - _impact_time) / (_swing_duration - _impact_time)
	elif _dodge_left > 0.0:
		progress = clampf(_dodge_elapsed / settings.dodge_time, 0.0, 1.0)
		motion *= 0.22
	var travel := motion.normalized()
	if avatar.travel_heading.dot(travel) > 0.999:
		# Avoid unstable axis-angle interpolation between nearly parallel headings.
		avatar.travel_heading = travel
	avatar.animate(delta, motion, false, gesture, progress, site)
	var charging := _charge_time >= 0.0 and _swing_left <= 0.0
	var heavy_pose := _swing_left > 0.0 and _heavy
	if charging:
		progress = charge_progress()
	AttackPose.apply(avatar,combo_step if _swing_left>0 else 0,heavy_pose,charging,progress)
	update_sword_sweep(progress, desired_yaw)
	var low_pose := sin(progress * PI) if _dodge_left > 0.0 else 0.0
	avatar.rotation.x = (0.19*sin(progress*PI) if _swing_left>0 and not _heavy and combo_step==3 else 0.24*low_pose)
	var recoil := sin(PI * (1.0 - hurt_pose_left / .22))
	avatar.rotation.x -= .24 * recoil
	avatar.scale = avatar_rest_scale * Vector3(1.0 + .08 * recoil, 1.0 - .16 * low_pose - .12 * recoil, 1.0 + .09 * low_pose)

func swing_arc() -> float:
	return 360.0 if _heavy else (_swing_weapon.swing_arc if _swing_weapon else settings.slash_arc_degrees)

func swing_reach() -> float:
	return (_swing_weapon.reach if _swing_weapon else attack_reach) * (1.1 if _heavy else 1.0)

func update_sword_sweep(progress: float, yaw: float) -> void:
	var pose := sword_rest
	if _swing_left > 0.0:
		var sweep := smoothstep(.22, .78, progress)
		var handoff := smoothstep(0.0, .22, progress) * (1.0 - smoothstep(.78, 1.0, progress))
		var offset := deg_to_rad(swing_arc()) * (sweep - .5)
		if not _heavy and combo_step == 2:
			offset = -offset
		var blade_yaw := yaw + offset
		if _heavy:
			# Return from a completed turn at the equivalent facing angle.
			avatar.rotation.y = yaw + TAU * sweep
		var tip := Vector3(sin(blade_yaw), .04, cos(blade_yaw)).normalized()
		var hand := held_sword.get_parent() as Node3D
		var axis := (hand.global_basis.inverse() * tip).normalized()
		var up := (hand.global_basis.inverse() * Vector3.UP).slide(axis).normalized()
		var swept := Basis(axis, up, axis.cross(up))
		pose = sword_rest.orthonormalized().slerp(swept, handoff).scaled(sword_rest.get_scale())
		attack_vfx.update_slash(global_position, yaw, sweep, 1.0 - smoothstep(.74, 1.0, progress))
	else:
		attack_vfx.end_slash()
	held_sword.basis = pose
	held_sword.position = -(pose * Vector3(-.58, 0, 0))

func _update_view(_delta: float) -> void:
	pass

func mouse_aim(point: Vector2) -> Vector2:
	var view: Camera3D = site.camera
	var ray := view.project_ray_normal(point)
	if absf(ray.y) < .0001:
		return facing_direction
	var origin := view.project_ray_origin(point)
	var distance := (global_position.y-origin.y)/ray.y
	if distance < 0:
		return facing_direction
	var offset := origin+ray*distance-global_position
	var axis := Vector2(offset.x,offset.z)
	return axis.normalized() if axis.length_squared() > .0225 else facing_direction

func request_from_pointer(heavy: bool, axis: Vector2) -> bool:
	click_axis = axis
	var accepted := request_attack(heavy)
	click_axis = Vector2.ZERO
	return accepted

func request_attack(heavy: bool = false) -> bool:
	if health <= 0 or expedition_locked or (not heavy and (heavy_press_pending or heavy_release_pending)):
		return false
	if not heavy and _dodge_left > 0:
		if _dodge_left > attacks.dodge_light_buffer or _control_left > 0 or consuming_supply:
			return false
		dodge_light_pending = true
		buffered_axis = click_axis
		return true
	var prior := _swing_left
	if not super.request_attack(heavy):
		return false
	if prior > 0.0:
		buffered_axis = click_axis
		return true
	var aim := click_axis if not click_axis.is_zero_approx() else buffered_axis
	buffered_axis = Vector2.ZERO
	attack_direction = (assisted_attack_direction() if aim.is_zero_approx() else aim.normalized())
	avatar.rotation.y = atan2(attack_direction.x,attack_direction.y)
	var speed := _swing_weapon.swing_speed if _swing_weapon else 1.0
	quick_swing = heavy and quick_release
	if heavy:
		swing_power = weapon_charge_power
		if quick_swing:
			_swing_duration = attacks.quick_duration / speed
			_impact_time = clampf(attacks.quick_impact / speed, .01, _swing_duration - .01)
			_swing_left = _swing_duration
		elif charge_boosted:
			var corrected := _impact_time*attacks.boost_windup_scale
			_swing_duration -= _impact_time-corrected
			_impact_time = corrected
			_swing_left = _swing_duration
		heavy_boost_left = 0.0
		charge_boosted = false
		weapon_charge_power = 1.0
	else:
		second_hit_landed = false
		var step := combo_step-1
		_swing_duration = maxf(.1,attacks.light_duration[step])/speed
		_impact_time = clampf(attacks.light_impact[step]/speed,.01,_swing_duration-.01)
		_swing_left = _swing_duration
		_combo_left = _swing_duration+settings.combo_reset_time
		lunge_left = attacks.finisher_step if combo_step==3 else 0.0
		swing_power = 1.0
	attack_vfx.slash(swing_reach(), swing_arc(), _heavy, combo_step)
	swing_started.emit(_heavy)
	return true

func begin_heavy_input(aim := Vector2.ZERO) -> bool:
	if heavy_in_dodge or health <= 0 or expedition_locked or consuming_supply or _control_left > 0.0:
		return false
	if _dodge_left > 0.0:
		if _dodge_left > attacks.dodge_heavy_buffer:
			return false
		heavy_in_dodge = true
		dodge_aim = aim
		dodge_light_pending = false
		return true
	if expedition_locked or heavy_press_pending or heavy_release_pending or _charge_time>=0:
		return false
	if health<=0 or consuming_supply or _control_left>0 or _dodge_left>0 or (_swing_left>0 and _heavy):
		return false
	heavy_pressed_at = Time.get_ticks_usec()
	right_held_seconds = 0.0
	quick_tap_eligible = _swing_left > 0.0 and not _heavy
	_light_buffered = false
	deferred_finisher = false
	buffered_axis = Vector2.ZERO
	if swing_before_impact():
		heavy_press_pending = true
	else:
		start_charge()
	return true

func start_charge() -> void:
	heavy_press_pending = false
	_charge_time = 0.0
	charge_stage = 0
	charge_boosted = heavy_boost_left>0.0

func heavy_charge_stage(held: float) -> int:
	if held >= settings.charge_threshold + attacks.additional_charge_seconds:
		return 2
	return 1 if held >= settings.charge_threshold else 0

func charge_progress() -> float:
	if _charge_time < settings.charge_threshold:
		return .5 * clampf(_charge_time / maxf(.01, settings.charge_threshold), 0.0, 1.0)
	return .5 + .5 * clampf((_charge_time - settings.charge_threshold) / maxf(.01, attacks.additional_charge_seconds), 0.0, 1.0)

func finish_heavy_input() -> bool:
	if _charge_time < 0.0 and not heavy_press_pending:
		return false
	if heavy_press_pending:
		charge_boosted = heavy_boost_left > 0.0
	heavy_press_pending = false
	var released_stage := heavy_charge_stage(_charge_time)
	quick_release = quick_tap_eligible and maxf(right_held_seconds, (Time.get_ticks_usec() - heavy_pressed_at) * .000001) < attacks.quick_tap_seconds
	quick_tap_eligible = false
	_charge_time = -1.0
	charge_stage = 0
	match released_stage:
		1: weapon_charge_power = attacks.first_stage_damage_scale
		2: weapon_charge_power = maxf(attacks.first_stage_damage_scale, attacks.maximum_charge_damage_scale)
		_: weapon_charge_power = 1.0
	released_axis = click_axis
	if quick_release:
		weapon_charge_power = attacks.quick_damage_scale
		if not swing_before_impact() and Engine.get_physics_frames() != impact_frame:
			_swing_left = 0.0
	if _swing_left > 0:
		heavy_release_pending = true
		return true
	return release_heavy()

func release_heavy() -> bool:
	heavy_release_pending = false
	var accepted := request_from_pointer(true,released_axis)
	quick_release = false
	released_axis = Vector2.ZERO
	if not accepted:
		weapon_charge_power = 1.0
		charge_boosted = false
	return accepted

func step_attack_inputs() -> void:
	if _control_left>0.0 or consuming_supply:
		cancel_attack_inputs()
		return
	if heavy_press_pending and not swing_before_impact():
		start_charge()
	if heavy_release_pending and (_swing_left <= 0.0 or (quick_release and not swing_before_impact() and Engine.get_physics_frames() != impact_frame)):
		_swing_left = 0.0
		release_heavy()
	if heavy_in_dodge and _dodge_left <= 0.0:
		heavy_in_dodge = false
		if right_released_in_dodge:
			right_released_in_dodge = false
			released_axis = dodge_aim
			quick_release = true
			weapon_charge_power = attacks.quick_damage_scale
			release_heavy()
		else:
			start_charge()
	if dodge_light_pending and _dodge_left<=0:
		dodge_light_pending = false
		request_attack()

func cancel_attack_inputs() -> void:
	heavy_in_dodge = false
	right_released_in_dodge = false
	quick_tap_eligible = false
	quick_release = false
	deferred_finisher = false
	_light_buffered = false
	heavy_press_pending = false
	heavy_release_pending = false
	dodge_light_pending = false
	buffered_axis = Vector2.ZERO
	released_axis = Vector2.ZERO
	_charge_time = -1.0
	charge_stage = 0
	charge_boosted = false
	weapon_charge_power = 1.0

func assisted_attack_direction() -> Vector2:
	var best := MELEE_ASSIST_RADIUS * MELEE_ASSIST_RADIUS
	var direction := facing_direction
	var origin := global_position + Vector3.UP * 0.95
	var space := get_world_3d().direct_space_state
	for enemy in melee_targets:
		if not is_instance_valid(enemy) or not enemy.is_inside_tree() or enemy.health <= 0:
			continue
		var offset := enemy.global_position - global_position
		var horizontal := Vector2(offset.x, offset.z)
		var distance := horizontal.length_squared()
		if distance > MELEE_ASSIST_RADIUS * MELEE_ASSIST_RADIUS or distance < 0.000001:
			continue
		var candidate := horizontal.normalized()
		var tied := is_equal_approx(distance, best)
		if (distance > best and not tied) or (tied and candidate.dot(facing_direction) <= direction.dot(facing_direction) and best < MELEE_ASSIST_RADIUS * MELEE_ASSIST_RADIUS):
			continue
		var hurtbox := enemy.get_node("Hurtbox") as Hurtbox
		for point in hurtbox.contact_points(origin):
			if absf(point.y - origin.y) > 0.85:
				continue
			if space.intersect_ray(PhysicsRayQueryParameters3D.create(origin, point, WORLD_MASK)).is_empty():
				best = distance
				direction = candidate
				break
	return direction

func _unhandled_input(event: InputEvent) -> void:
	if not input_active or not input_armed or health <= 0 or expedition_locked:
		return
	if event is InputEventMouseButton:
		if not event.pressed or not mouse_in_battle(event.position):
			return
		remember_facing(read_world_axis())
		if event.button_index == MOUSE_BUTTON_LEFT:
			request_from_pointer(false,mouse_aim(event.position))
		if event.button_index == MOUSE_BUTTON_RIGHT and event.pressed:
			begin_heavy_input(mouse_aim(event.position))

func capture_shift_axis() -> void:
	var axis := read_world_axis()
	if shift_press_axis.is_zero_approx():
		shift_press_axis = axis
	elif Time.get_ticks_usec() - shift_pressed_at <= 18000 and not is_zero_approx(axis.x * axis.y):
		# Windows can dispatch the two keys of one diagonal on different frames.
		# Complete a same-direction chord only; an opposing leg is a new direction.
		var compatible := axis.x * shift_press_axis.x >= 0 and axis.y * shift_press_axis.y >= 0
		if compatible:
			shift_press_axis = axis

func _input(event: InputEvent) -> void:
	if event is InputEventKey and event.pressed and _shift_elapsed >= 0.0 and event.physical_keycode in [KEY_W, KEY_A, KEY_S, KEY_D]:
		capture_shift_axis()
	if event is InputEventKey and (event.physical_keycode == KEY_SHIFT or event.keycode == KEY_SHIFT):
		if input_active and input_armed and health > 0 and not expedition_locked and not event.echo:
			if event.pressed and _shift_elapsed < 0.0:
				shift_pressed_at = Time.get_ticks_usec()
				shift_press_axis = read_world_axis()
				begin_shift()
				trace_shift("press", shift_pressed_at, 0, shift_press_axis, "started")
			elif not event.pressed and _shift_elapsed >= 0.0:
				var released_at := Time.get_ticks_usec()
				var press := shift_pressed_at
				shift_pressed_at = 0
				var held := (released_at - press) / 1000000.0
				var short_press := held < settings.shift_hold_threshold
				_shift_elapsed = -1.0
				_sprinting = false
				if short_press:
					# Latch the press direction. When Shift arrives first in a chord,
					# the first physics tick with movement supplies its direction.
					var direction := shift_press_axis
					if direction.is_zero_approx():
						direction = read_world_axis()
					if direction.is_zero_approx():
						direction = facing_direction
					# Movement can change floor contact between input and the next slide.
					# A tap can wait for floor contact or the current swing's strike frame.
					var decision := "immediate"
					if not pending_dodge.is_zero_approx():
						decision = "already_queued"
					elif _dodge_left > 0.0 and _dodge_left <= CHAIN_DODGE_BUFFER and not dodge_request_blocked() and dodge_charges > 0:
						decision = "chain_queued"
					elif (not is_on_floor() or swing_before_impact() or Engine.get_physics_frames() == impact_frame) and not dodge_other_locked() and dodge_charges > 0:
						decision = "queued"
					trace_shift("release", press, released_at, direction, decision)
					if decision == "queued" or decision == "chain_queued":
						pending_dodge = direction.normalized()
						pending_dodge_left = DODGE_QUEUE_WINDOW + maxf(_dodge_left, time_until_impact())
						pending_dodge_press = press
					elif decision == "already_queued":
						shift_classified.emit(&"busy")
						trace_shift("result", press, released_at, direction, "already_queued")
					else:
						attempt_tap_dodge(direction, press)
				else:
					shift_classified.emit(&"sprint_released")
					trace_shift("release", press, released_at, read_world_axis(), "sprint_released")
			get_viewport().set_input_as_handled()
		else:
			var edge := "press_ignored" if event.pressed else "release_ignored"
			var reason := "focus_or_neutral" if not input_active or not input_armed else ("defeated" if health <= 0 else "repeat")
			trace_shift(edge, shift_pressed_at, 0, read_world_axis(), reason)
		return
	if event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_RIGHT and not event.pressed and heavy_in_dodge:
		right_released_in_dodge = true
		return
	if event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_RIGHT and not event.pressed and (_charge_time >= 0.0 or heavy_press_pending):
		if input_active and input_armed and mouse_in_battle(event.position):
			click_axis = mouse_aim(event.position)
			finish_heavy_input()
			click_axis = Vector2.ZERO
		else:
			cancel_attack_inputs()

func step_shift(delta: float) -> void:
	if shift_pressed_at > 0 and _shift_elapsed >= 0.0:
		_shift_elapsed = (Time.get_ticks_usec() - shift_pressed_at) / 1000000.0
		_sprinting = _shift_elapsed >= settings.shift_hold_threshold
	else:
		super.step_shift(delta)

func time_until_impact() -> float:
	return maxf(0.0, _swing_left - (_swing_duration - _impact_time)) if _swing_left > 0.0 else 0.0

func swing_before_impact() -> bool:
	return time_until_impact() > 0.0

func dodge_request_blocked() -> bool:
	return consuming_supply or _control_left > 0.0 or _charge_time >= 0.0 or heavy_press_pending or heavy_release_pending

func dodge_other_locked() -> bool:
	return dodge_request_blocked() or _dodge_left > 0.0

func dodge_locked() -> bool:
	return dodge_other_locked() or swing_before_impact() or Engine.get_physics_frames() == impact_frame or (_swing_left > 0.0 and combo_step == 2 and _light_buffered and not second_hit_landed)

func take_damage(amount: int, source: Variant = null, control_seconds := 0.0, knockback_speed := 0.0) -> bool:
	if amount > 0 and health > 0 and not expedition_locked and evade_left > 0.0:
		if not evade_reported:
			evade_reported = true
			defense_feedback.emit(&"evaded")
			successful_dodge.emit(source)
			var precise := _dodge_elapsed <= attacks.perfect_dodge_seconds
			attack_vfx.evade_pulse(precise)
			if precise:
				perfect_dodge.emit()
		return false
	if expedition_locked or not super.take_damage(amount, source, control_seconds, knockback_speed):
		return false
	if health > 0:
		hurt_pose_left = .22
		attack_vfx.hurt_pulse(global_position + Vector3.UP * .54)
	return true

func request_dodge(direction: Vector2) -> bool:
	if expedition_locked or dodge_locked():
		return false
	if _swing_left <= 0.0 and not deferred_finisher:
		return begin_dodge(direction)
	# Use the normal dodge checks. A rejected dodge must leave recovery intact.
	var recovery := _swing_left
	_swing_left = 0.0
	if not begin_dodge(direction):
		_swing_left = recovery
		return false
	_light_buffered = false
	buffered_axis = Vector2.ZERO
	lunge_left = 0.0
	_combo_left = 0.0
	combo_step = 0
	deferred_finisher = false
	return true

func begin_dodge(direction: Vector2) -> bool:
	if not super.request_dodge(direction):
		return false
	evade_left = settings.dodge_iframes
	evade_reported = false
	_knockback = Vector3.ZERO
	return true

func step_pending_dodge(delta: float) -> void:
	if pending_dodge.is_zero_approx():
		return
	pending_dodge_left -= delta
	var reason := ""
	if dodge_charges <= 0:
		reason = "recharging"
	elif dodge_request_blocked():
		reason = "action_locked"
	elif pending_dodge_left <= 0.0:
		reason = "landing_timeout"
	elif _dodge_left > 0.0 or not is_on_floor() or swing_before_impact() or Engine.get_physics_frames() == impact_frame:
		return
	var direction := pending_dodge
	var press := pending_dodge_press
	pending_dodge = Vector2.ZERO
	pending_dodge_left = 0.0
	if reason.is_empty():
		attempt_tap_dodge(direction, press)
	else:
		trace_shift("result", press, 0, direction, reason)
		shift_classified.emit(&"recharging" if reason == "recharging" else &"busy")

func trace_shift(event: String, press: int, released: int, direction: Vector2, result: String) -> void:
	if not shift_trace:
		return
	print("SHIFT ", JSON.stringify({
		"event": event, "press_us": press, "release_us": released,
		"held_us": released - press if released > 0 else -1,
		"tick_us": Time.get_ticks_usec(), "axis_x": direction.x, "axis_z": direction.y,
		"grounded": is_on_floor(), "charges": dodge_charges, "locked": dodge_locked(),
		"speed": Vector2(velocity.x, velocity.z).length(), "dodging": _dodge_left > 0.0,
		"sprint": _sprinting, "control": _control_left, "attack": _swing_left,
		"charging": _charge_time >= 0.0,
		"queued": result == "queued" or not pending_dodge.is_zero_approx(), "result": result,
	}))

func attempt_tap_dodge(direction: Vector2, press: int) -> void:
	var available := dodge_charges
	if request_dodge(direction.normalized()):
		# Residual velocity from an earlier strike must not steer a newly accepted dodge.
		# A new hit after the invulnerability window still uses the inherited damage rules.
		_knockback = Vector3.ZERO
		if shift_trace:
			dodge_trace_press = press
			dodge_trace_origin = global_position
			dodge_trace_heading = _dodge_direction
			dodge_trace_distance = 0.0
			dodge_trace_steps = 0
		shift_classified.emit(&"dodge")
		trace_shift("result", press, 0, direction, "dodge")
	else:
		shift_classified.emit(&"recharging" if available == 0 else &"busy")
		var reason := "recharging" if available == 0 else ("action_locked" if dodge_locked() else "not_grounded")
		trace_shift("result", press, 0, direction, reason)

func finish_dodge_trace(reason: String) -> void:
	if dodge_trace_press == 0:
		return
	print("DODGE_END ", JSON.stringify({
		"press_us": dodge_trace_press, "reason": reason, "steps": dodge_trace_steps,
		"traveled": dodge_trace_distance, "forward": (global_position - dodge_trace_origin).dot(dodge_trace_heading),
	}))
	dodge_trace_press = 0

func release_controls(cancel_attack := true) -> void:
	if cancel_attack:
		finish_dodge_trace("controls_cleared")
	if not pending_dodge.is_zero_approx():
		trace_shift("result", pending_dodge_press, 0, pending_dodge, "controls_cleared")
	elif _shift_elapsed >= 0.0:
		trace_shift("result", shift_pressed_at, 0, shift_press_axis, "press_cancelled")
	pending_dodge = Vector2.ZERO
	pending_dodge_left = 0.0
	shift_pressed_at = 0
	shift_press_axis = Vector2.ZERO
	super.release_controls(cancel_attack)
	cancel_attack_inputs()
	if cancel_attack:
		evade_left = 0.0
		hurt_pose_left = 0.0
		heavy_boost_left = 0.0
		lunge_left = 0.0
		attack_vfx.show_charge(-1.0,false)
	if cancel_attack and is_instance_valid(avatar):
		avatar.rotation.x = 0.0
		avatar.scale = avatar_rest_scale
	if health <= 0 or expedition_locked:
		velocity = Vector3.ZERO

# Normalized distance integral. Sampling its difference over each physics tick
# gives a grounded burst with a soft finish and preserves the open-path travel.
func dodge_distance_fraction(progress: float) -> float:
	return progress + 0.22 * sin(PI * progress) / PI - 0.30 * sin(TAU * progress) / TAU

func step_movement(delta: float, direction: Vector2, sprint: bool) -> void:
	if _dodge_left > 0.0:
		var origin := global_position
		var heading := _dodge_direction
		var duration := ceilf(settings.dodge_time / delta - 0.00001) * delta
		var from := clampf(_dodge_elapsed / duration, 0.0, 1.0)
		var to := clampf((_dodge_elapsed + delta) / duration, 0.0, 1.0)
		var speed_multiplier := (dodge_distance_fraction(to) - dodge_distance_fraction(from)) * duration / delta
		_dodge_direction = heading * speed_multiplier
		var requested := _dodge_direction * settings.dodge_speed
		var hit_override := _control_left > 0.0 or not _knockback.is_zero_approx()
		super.step_movement(delta, Vector2.ZERO, false)
		_dodge_direction = heading
		if dodge_trace_press > 0:
			var travel := global_position - origin
			dodge_trace_steps += 1
			dodge_trace_distance += Vector2(travel.x, travel.z).length()
			print("DODGE_STEP ", JSON.stringify({
				"press_us": dodge_trace_press, "step": dodge_trace_steps, "applied": not hit_override,
				"target_speed": requested.length(), "actual_speed": Vector2(velocity.x, velocity.z).length(),
				"forward": travel.dot(_dodge_direction), "collisions": get_slide_collision_count(),
				"reason": "hit_control" if hit_override else ("collision" if get_slide_collision_count() > 0 else "dodge_velocity"),
			}))
		return
	if lunge_left > 0.0 and swing_before_impact() and _control_left<=0.0 and is_on_floor():
		var stride := minf(lunge_left,attacks.finisher_step*delta/maxf(.01,_impact_time))
		var contact := move_and_collide(Vector3(attack_direction.x,0,attack_direction.y)*stride)
		lunge_left = 0.0 if contact else lunge_left-stride
	remember_facing(direction)
	var speed := settings.sprint_speed if sprint else walk_speed
	var planar := Vector3(velocity.x,0,velocity.z)
	var desired := Vector3(direction.x,0,direction.y).limit_length()*speed
	var braking := desired.is_zero_approx() or planar.dot(desired) < 0.0
	# The parent clamps acceleration per axis. Apply only the extra braking here.
	if braking and _control_left <= 0.0 and _knockback.is_zero_approx():
		planar = planar.move_toward(Vector3.ZERO,settings.acceleration*delta*.32)
		velocity.x = planar.x
		velocity.z = planar.z
	var next := planar.move_toward(desired,settings.acceleration*delta)/speed
	super.step_movement(delta,Vector2(next.x,next.z),sprint)

func _resolve_hit() -> void:
	impact_frame = Engine.get_physics_frames()
	var origin := global_position + Vector3.UP * 0.95
	var forward := Vector3(attack_direction.x,0,attack_direction.y)
	var reach := swing_reach()
	_slash_shape.radius = sqrt(reach*reach+0.85*0.85)
	var query := PhysicsShapeQueryParameters3D.new()
	query.shape = _slash_shape
	query.transform.origin = origin
	query.collision_mask = TARGET_MASK
	query.collide_with_areas = true
	var space := get_world_3d().direct_space_state
	var arc := swing_arc()
	lunge_left = 0.0
	if not _heavy:
		heavy_boost_left = attacks.boost_seconds
	var cone := cos(deg_to_rad(arc * 0.5))
	var visited: Dictionary = {}
	var connected := false
	var blocked := false
	var defeated_target := false
	var capacity := 64
	var hits := space.intersect_shape(query, capacity)
	# A full query may have truncated candidates. Expand until the complete set fits.
	while hits.size() == capacity:
		capacity *= 2
		hits = space.intersect_shape(query, capacity)
	for hit in hits:
		var collider := hit.collider as Node3D
		var target: Node3D = collider.recipient if collider is Hurtbox else collider
		if not target or not target.has_method("apply_damage") or visited.has(target):
			continue
		var samples: Array[Vector3] = [target.global_position + Vector3.UP * 1.15]
		if collider is Hurtbox:
			samples = collider.contact_points(origin)
		var point := Vector3.INF
		for sample in samples:
			var sample_offset := (sample - origin).slide(Vector3.UP)
			if absf(sample.y-origin.y) > 0.85 or sample_offset.length_squared() > reach * reach or (not _heavy and forward.dot(sample_offset.normalized()) < cone):
				continue
			if space.intersect_ray(PhysicsRayQueryParameters3D.create(origin, sample, WORLD_MASK)).is_empty():
				point = sample
				break
			blocked = true
		if not point.is_finite():
			continue
		visited[target] = true
		var strength := roundi((_swing_weapon.damage if _swing_weapon else damage) * (settings.heavy_damage_multiplier if _heavy else 1.0) * _swing_supply_attack * swing_power)
		var success: bool
		if target.has_method("receive_strike"):
			var stagger := settings.heavy_stagger if _heavy else settings.light_stagger
			if _swing_weapon:
				stagger = _swing_weapon.heavy_stagger if _heavy else _swing_weapon.light_stagger
			if not _heavy and combo_step == 3:
				stagger *= attacks.finisher_stagger_scale
			var away: Vector3 = (target.global_position - origin).slide(Vector3.UP).normalized()
			var push := away * (settings.heavy_knockback if _heavy else 0.0)
			success = target.receive_strike(strength, stagger, push, _heavy, poise_for_attack())
		else:
			success = target.apply_damage(strength)
		if success:
			attack_vfx.impact(point,_heavy)
			show_damage(point,strength)
		connected = connected or success
		defeated_target = defeated_target or not success
	if not connected and not blocked:
		blocked = not space.intersect_ray(PhysicsRayQueryParameters3D.create(origin, origin + forward * reach, WORLD_MASK)).is_empty()
	if connected:
		_feedback_pause = settings.hit_pause
		_kick = settings.camera_kick * (1.6 if _heavy else 1.0)
		_feedback.play_contact()
	if not _heavy and combo_step == 2:
		second_hit_landed = connected or defeated_target
	attack_resolved.emit(&"hit" if connected else (&"blocked" if blocked else (&"defeated" if defeated_target else &"miss")))

func reset_at(spawn: Transform3D) -> void:
	super.reset_at(spawn)
	facing_direction = Vector2.DOWN
	attack_direction = facing_direction
	avatar.rotation.y = 0.0

func clear_battle_feedback() -> void:
	attack_vfx.clear()
	for child in get_children():
		if child.has_meta(&"battle_damage"):
			child.queue_free()
	for effect in _feedback.get_children():
		if effect is MeshInstance3D:
			effect.queue_free()
		elif effect is AudioStreamPlayer:
			effect.stop()

func show_damage(point: Vector3, damage_amount: int) -> void:
	var label := Label3D.new()
	label.text = str(damage_amount)
	label.set_meta(&"battle_damage", true)
	label.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	label.modulate = Color("#ffdf91")
	label.font_size = 48
	add_child(label)
	label.top_level = true
	label.global_position = point + Vector3.UP * 0.8
	var tween := create_tween()
	tween.tween_property(label,"global_position:y",label.global_position.y+0.65,0.58)
	tween.tween_callback(label.queue_free)




