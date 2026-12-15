extends CharacterBody3D

signal attack_resolved(outcome: StringName)

signal health_changed(current: int, maximum: int)
signal defeated
signal defense_feedback(outcome: StringName)
var dodge_charges: int
var dodge_recharge_left := 0.0
var single_weapon_loadout := false
var weapon_slot := 0
var combo_step := 0
var _combo_left := 0.0
var _light_buffered := false
var _shift_elapsed := -1.0
var _sprinting := false
var _dodge_left := 0.0
var _dodge_elapsed := 0.0
var _dodge_direction := Vector3.ZERO
var _feedback: Feedback
var _feedback_pause := 0.0
var _kick := 0.0
var _bob_phase := 0.0
var _weapon_rest: Transform3D
var _camera_rest: Vector3

func request_dodge(direction: Vector2) -> bool:
	if consuming_supply or health <= 0 or _control_left > 0.0 or not is_on_floor() or _charge_time >= 0.0 or _swing_left > 0.0 or _dodge_left > 0.0 or dodge_charges <= 0:
		return false
	dodge_charges -= 1
	if dodge_recharge_left <= 0.0:
		dodge_recharge_left = settings.dodge_recharge
	var axis := direction.normalized() if not direction.is_zero_approx() else Vector2(0, 1)
	_dodge_direction = global_basis * Vector3(axis.x, 0, axis.y)
	_dodge_left = settings.dodge_time
	_dodge_elapsed = 0.0
	defense_feedback.emit(&"dodge")
	return true

var scripted_movement: Callable
var consuming_supply := false
var supply_attack := 1.0
var supply_speed := 1.0
var _swing_supply_attack := 1.0

func recover_health(amount: int) -> void:
	if health > 0 and amount > 0:
		health = mini(health + amount, settings.player_health)
		health_changed.emit(health, settings.player_health)

func movement_axis() -> Vector2:
	if scripted_movement.is_valid():
		return Vector2(scripted_movement.call()).limit_length()
	return Vector2(
		float(Input.is_physical_key_pressed(KEY_D)) - float(Input.is_physical_key_pressed(KEY_A)),
		float(Input.is_physical_key_pressed(KEY_S)) - float(Input.is_physical_key_pressed(KEY_W))
	).limit_length()

const WeaponProfile = preload("res://combat/weapon_profile.gd")
const Hurtbox = preload("res://combat/hurtbox.gd")
const Feedback = preload("res://combat/combat_feedback.gd")
const Settings = preload("res://combat/combat_settings.gd")
@export var settings: Settings = preload("res://combat/test_settings.tres")
var health: int
var _jump_requested := false
var _control_left := 0.0
var _knockback := Vector3.ZERO

func _ready() -> void:
	_weapon_rest = weapon.transform
	_camera_rest = camera.position
	_feedback = Feedback.new()
	add_child(_feedback)
	_feedback.configure(settings)
	health = settings.player_health
	dodge_charges = settings.dodge_capacity
	_weapons[1] = test_secondary_weapon.duplicate() as WeaponProfile if test_secondary_weapon else null

func take_damage(amount: int, source: Variant = null, control_seconds := 0.0, knockback_speed := 0.0) -> bool:
	if amount <= 0 or health <= 0:
		return false
	if _dodge_left > 0.0 and _dodge_elapsed < settings.dodge_iframes:
		defense_feedback.emit(&"evaded")
		return false
	health = maxi(0, health - amount)
	if health > 0:
		_control_left = maxf(_control_left, control_seconds)
		if knockback_speed > 0.0 and source is Vector3:
			var direction: Vector3 = global_position - source
			direction.y = 0.0
			_knockback = direction.normalized() * knockback_speed
	health_changed.emit(health, settings.player_health)
	if health == 0:
		release_controls()
		defeated.emit()
	return true

func request_jump() -> void:
	_jump_requested = health > 0 and _dodge_left <= 0.0 and is_on_floor()
const WORLD_MASK := 1
const TARGET_MASK := 4
const SWING_TIME := 0.42
const IMPACT_AT := 0.13

@export_range(0.5, 10.0) var walk_speed: float = 4.0
@export_range(0.5, 5.0) var attack_reach: float = 2.35
@export_range(1, 100) var damage: int = 1

@onready var pitch_pivot: Node3D = $Pitch
@onready var camera: Camera3D = $Pitch/Camera
@onready var weapon: Node3D = $Pitch/Camera/Weapon

var _swing_left: float = 0.0
@export var test_secondary_weapon: WeaponProfile = preload("res://combat/test_secondary_weapon.tres")
var _weapons: Array[WeaponProfile] = [null, null]
var _equipped: WeaponProfile
var _swing_weapon: WeaponProfile
var _swing_duration := SWING_TIME
var _impact_time := IMPACT_AT
var _heavy := false
var _charge_time := -1.0
var _slash_shape := SphereShape3D.new()

func begin_heavy_input() -> bool:
	if not _can_attack():
		return false
	_charge_time = 0.0
	return true

func finish_heavy_input() -> bool:
	if _charge_time < 0.0:
		return false
	var charged := _charge_time >= settings.charge_threshold
	_charge_time = -1.0
	return charged and request_attack(true)

func _can_attack() -> bool:
	return not consuming_supply and _control_left <= 0.0 and _swing_left <= 0.0 and _charge_time < 0.0 and health > 0 and _dodge_left <= 0.0

func look_relative(motion: Vector2) -> void:
	rotate_y(-motion.x * 0.0025)
	pitch_pivot.rotation.x = clampf(pitch_pivot.rotation.x - motion.y * 0.0025, -1.48, 1.48)

func equip(profile: WeaponProfile) -> bool:
	if not _can_attack() or (profile and not profile.is_valid_profile()):
		return false
	_equipped = profile.duplicate() as WeaponProfile if profile else null
	_weapons[weapon_slot] = _equipped
	return true

func switch_weapon() -> void:
	if health <= 0 or single_weapon_loadout:
		return
	weapon_slot = 1 - weapon_slot
	_equipped = _weapons[weapon_slot]

func current_weapon_name() -> String:
	return _equipped.weapon_name if _equipped else "训练剑"

func weapon_name_at(index: int) -> String:
	if single_weapon_loadout and index != weapon_slot:
		return "未装备"
	var profile_data: WeaponProfile = _weapons[index]
	return profile_data.weapon_name if profile_data else ("训练剑" if index == weapon_slot else "未装备")

func poise_for_attack() -> float:
	var base := _swing_weapon.poise_damage if _swing_weapon else 1.0
	var multiplier := settings.heavy_poise_multiplier if _heavy else settings.light_poise_multipliers[clampi(combo_step - 1, 0, 2)]
	return base * multiplier

func begin_shift() -> void:
	if _shift_elapsed < 0.0 and health > 0:
		_shift_elapsed = 0.0

func end_shift(direction: Vector2) -> bool:
	var short_press := _shift_elapsed >= 0.0 and _shift_elapsed < settings.shift_hold_threshold
	_shift_elapsed = -1.0
	_sprinting = false
	return short_press and request_dodge(direction)

func step_shift(delta: float) -> void:
	if _shift_elapsed >= 0.0 and not _sprinting:
		_shift_elapsed += delta
		_sprinting = _shift_elapsed >= settings.shift_hold_threshold

func step_dodge_recharge(delta: float) -> void:
	if dodge_charges >= settings.dodge_capacity:
		return
	dodge_recharge_left -= delta
	while dodge_recharge_left <= 0.0 and dodge_charges < settings.dodge_capacity:
		dodge_charges += 1
		dodge_recharge_left += settings.dodge_recharge
	if dodge_charges == settings.dodge_capacity:
		dodge_recharge_left = 0.0

func request_attack(heavy: bool = false) -> bool:
	if consuming_supply or _control_left > 0.0:
		return false
	if not heavy and _swing_left > 0.0 and not _heavy and _charge_time < 0.0 and health > 0:
		_light_buffered = true
		return true
	if not _can_attack():
		return false
	_heavy = heavy
	combo_step = 0 if heavy else ((combo_step % 3) + 1 if _combo_left > 0.0 else 1)
	_swing_weapon = _equipped
	_swing_supply_attack = supply_attack
	var speed := _swing_weapon.swing_speed if _swing_weapon else 1.0
	_swing_duration = maxf(0.1, settings.heavy_duration if heavy else settings.light_duration) / speed
	_impact_time = clampf((settings.heavy_impact if heavy else settings.light_impact) / speed, 0.01, _swing_duration - 0.01)
	_swing_left = _swing_duration
	_combo_left = _swing_duration + settings.combo_reset_time
	return true

func release_controls(cancel_attack := true) -> void:
	if cancel_attack:
		_swing_left = 0.0
		_combo_left = 0.0
		combo_step = 0
		_dodge_left = 0.0
		_control_left = 0.0
		_knockback = Vector3.ZERO
	_charge_time = -1.0
	_shift_elapsed = -1.0
	_sprinting = false
	_light_buffered = false
	weapon.transform = _weapon_rest
	camera.position = _camera_rest
	_feedback_pause = 0.0
	_kick = 0.0
	_jump_requested = false

func reset_at(spawn: Transform3D) -> void:
	global_transform = spawn
	pitch_pivot.rotation.x = 0.0
	velocity = Vector3.ZERO
	health = settings.player_health
	dodge_charges = settings.dodge_capacity
	dodge_recharge_left = 0.0
	weapon_slot = 0
	_equipped = _weapons[0]
	health_changed.emit(health, settings.player_health)
	release_controls()

func _physics_process(delta: float) -> void:
	var input := Vector2.ZERO
	if health > 0 and (scripted_movement.is_valid() or (Input.mouse_mode == Input.MOUSE_MODE_CAPTURED and get_window().has_focus())):
		input = movement_axis()
	if health > 0:
		step_shift(delta)
		step_dodge_recharge(delta)
	step_movement(delta, input, _sprinting and _dodge_left <= 0.0)
	if _dodge_left > 0.0:
		_dodge_elapsed += delta
		_dodge_left = maxf(0.0, _dodge_left - delta)

	_update_view(delta)
	if _feedback_pause > 0.0:
		_feedback_pause = maxf(0.0, _feedback_pause - delta)
		return
	if _charge_time >= 0.0:
		_charge_time += delta
	_combo_left = maxf(0.0, _combo_left - delta)
	if _swing_left <= 0.0:
		if _combo_left == 0.0:
			combo_step = 0
		return
	var before := _swing_left
	_swing_left = maxf(0.0, _swing_left - delta)
	var impact_remaining := _swing_duration - _impact_time
	if before > impact_remaining and _swing_left <= impact_remaining:
		_resolve_hit()
	if _swing_left == 0.0 and _light_buffered:
		_light_buffered = false
		request_attack()

func step_movement(delta: float, direction: Vector2, sprint: bool) -> void:
	var speed := (settings.sprint_speed if sprint else walk_speed) * supply_speed
	var axis := direction.limit_length() if _control_left <= 0.0 else Vector2.ZERO
	var movement := global_basis * Vector3(axis.x, 0.0, axis.y) * speed
	velocity.x = move_toward(velocity.x, movement.x, settings.acceleration * delta)
	velocity.z = move_toward(velocity.z, movement.z, settings.acceleration * delta)
	if _dodge_left > 0.0:
		velocity.x = _dodge_direction.x * settings.dodge_speed
		velocity.z = _dodge_direction.z * settings.dodge_speed
	if _control_left > 0.0:
		_control_left = maxf(0.0, _control_left - delta)
		velocity.x = 0.0
		velocity.z = 0.0
	if not _knockback.is_zero_approx():
		velocity.x = _knockback.x
		velocity.z = _knockback.z
		_knockback = _knockback.move_toward(Vector3.ZERO, settings.player_knockback_deceleration * delta)
	if _jump_requested and _control_left <= 0.0 and is_on_floor():
		velocity.y = settings.jump_speed
	elif not is_on_floor():
		velocity += get_gravity() * delta
	_jump_requested = false
	move_and_slide()


func _update_view(delta: float) -> void:
	var moving := minf(1.0, Vector2(velocity.x, velocity.z).length() / walk_speed) if is_on_floor() else 0.0
	_bob_phase = fposmod(_bob_phase + delta * (8.0 + moving * 5.0), TAU)
	_kick = move_toward(_kick, 0.0, delta * 0.5)
	camera.position = _camera_rest + Vector3(0.0, sin(_bob_phase) * settings.movement_bob * moving, _kick)
	var swing := sin(PI * _swing_left / _swing_duration)
	var pose := Vector3(-0.9 * swing, 0.35 * swing, -0.4 * swing)
	if _charge_time >= 0.0:
		pose.x = -0.27 * minf(1.0, _charge_time / maxf(0.01, settings.charge_threshold))
	weapon.rotation = weapon.rotation.lerp(pose, minf(1.0, delta * 20.0))
	weapon.position = _weapon_rest.origin + Vector3(0.0, cos(_bob_phase) * settings.movement_bob * moving, 0.0)

func _resolve_hit() -> void:
	var origin := pitch_pivot.to_global(_camera_rest)
	var forward := -camera.global_basis.z
	var reach := (_swing_weapon.reach if _swing_weapon else attack_reach) * (1.1 if _heavy else 1.0)
	_slash_shape.radius = reach
	var query := PhysicsShapeQueryParameters3D.new()
	query.shape = _slash_shape
	query.transform.origin = origin
	query.collision_mask = TARGET_MASK
	query.collide_with_areas = true
	var space := get_world_3d().direct_space_state
	var cone := cos(deg_to_rad((_swing_weapon.swing_arc if _swing_weapon else settings.slash_arc_degrees) * 0.5))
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
			var sample_offset := sample - origin
			if sample_offset.length_squared() > reach * reach or forward.dot(sample_offset.normalized()) < cone:
				continue
			if space.intersect_ray(PhysicsRayQueryParameters3D.create(origin, sample, WORLD_MASK)).is_empty():
				point = sample
				break
			blocked = true
		if not point.is_finite():
			continue
		visited[target] = true
		var offset := point - origin
		var strength := roundi((_swing_weapon.damage if _swing_weapon else damage) * (settings.heavy_damage_multiplier if _heavy else 1.0) * _swing_supply_attack)
		var success: bool
		if target.has_method("receive_strike"):
			var stagger := settings.heavy_stagger if _heavy else settings.light_stagger
			if _swing_weapon:
				stagger = _swing_weapon.heavy_stagger if _heavy else _swing_weapon.light_stagger
			var push := Vector3(offset.x, 0, offset.z).normalized() * (settings.heavy_knockback if _heavy else 0.0)
			success = target.receive_strike(strength, stagger, push, _heavy, poise_for_attack())
		else:
			success = target.apply_damage(strength)
		if success:
			_feedback.spark(point, settings.impact_lifetime)
		connected = connected or success
		defeated_target = defeated_target or not success
	if not connected and not blocked:
		blocked = not space.intersect_ray(PhysicsRayQueryParameters3D.create(origin, origin + forward * reach, WORLD_MASK)).is_empty()
	if connected:
		_feedback_pause = settings.hit_pause
		_kick = settings.camera_kick * (1.6 if _heavy else 1.0)
		_feedback.play_contact()
	attack_resolved.emit(&"hit" if connected else (&"blocked" if blocked else (&"defeated" if defeated_target else &"miss")))
