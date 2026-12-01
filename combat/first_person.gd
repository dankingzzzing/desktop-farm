extends CharacterBody3D

signal attack_resolved(outcome: StringName)

signal health_changed(current: int, maximum: int)
signal defeated

const Settings = preload("res://combat/combat_settings.gd")
@export var settings: Settings = preload("res://combat/test_settings.tres")
var health: int
var _hurt_left := 0.0
var _jump_requested := false

func _ready() -> void:
	health = settings.player_health

func take_damage(amount: int) -> bool:
	if amount <= 0 or health <= 0 or _hurt_left > 0.0:
		return false
	health = maxi(0, health - amount)
	_hurt_left = settings.hurt_cooldown
	health_changed.emit(health, settings.player_health)
	if health == 0:
		release_controls()
		defeated.emit()
	return true

func request_jump() -> void:
	_jump_requested = health > 0 and is_on_floor()
const HIT_MASK := 1 | 4
const SWING_TIME := 0.42
const IMPACT_AT := 0.13

@export_range(0.5, 10.0) var walk_speed: float = 4.0
@export_range(0.5, 5.0) var attack_reach: float = 2.35
@export_range(1, 100) var damage: int = 1

@onready var pitch_pivot: Node3D = $Pitch
@onready var camera: Camera3D = $Pitch/Camera
@onready var weapon: Node3D = $Pitch/Camera/Weapon

var _swing_left: float = 0.0

func look_relative(motion: Vector2) -> void:
	rotate_y(-motion.x * 0.0025)
	pitch_pivot.rotation.x = clampf(pitch_pivot.rotation.x - motion.y * 0.0025, -1.48, 1.48)

func request_attack() -> bool:
	if _swing_left > 0.0 or health <= 0:
		return false
	_swing_left = SWING_TIME
	return true

func release_controls() -> void:
	_swing_left = 0.0
	weapon.rotation.x = 0.0
	_jump_requested = false

func reset_at(spawn: Transform3D) -> void:
	global_transform = spawn
	pitch_pivot.rotation.x = 0.0
	velocity = Vector3.ZERO
	health = settings.player_health
	_hurt_left = 0.0
	health_changed.emit(health, settings.player_health)
	release_controls()

func _physics_process(delta: float) -> void:
	_hurt_left = maxf(0.0, _hurt_left - delta)
	var input := Vector2.ZERO
	if health > 0 and Input.mouse_mode == Input.MOUSE_MODE_CAPTURED and get_window().has_focus():
		input = Vector2(
			float(Input.is_physical_key_pressed(KEY_D)) - float(Input.is_physical_key_pressed(KEY_A)),
			float(Input.is_physical_key_pressed(KEY_S)) - float(Input.is_physical_key_pressed(KEY_W))
		).limit_length()
	step_movement(delta, input, Input.is_physical_key_pressed(KEY_SHIFT))

	if _swing_left <= 0.0:
		return
	var before := _swing_left
	_swing_left = maxf(0.0, _swing_left - delta)
	weapon.rotation.x = -0.73 * sin(PI * _swing_left / SWING_TIME)
	var impact_remaining := SWING_TIME - IMPACT_AT
	if before > impact_remaining and _swing_left <= impact_remaining:
		_resolve_hit()

func step_movement(delta: float, direction: Vector2, sprint: bool) -> void:
	var speed := settings.sprint_speed if sprint else walk_speed
	var axis := direction.limit_length()
	var movement := global_basis * Vector3(axis.x, 0.0, axis.y) * speed
	velocity.x = move_toward(velocity.x, movement.x, settings.acceleration * delta)
	velocity.z = move_toward(velocity.z, movement.z, settings.acceleration * delta)
	if _jump_requested and is_on_floor():
		velocity.y = settings.jump_speed
	elif not is_on_floor():
		velocity += get_gravity() * delta
	_jump_requested = false
	move_and_slide()


func _resolve_hit() -> void:
	var origin := camera.global_position
	var tip := origin - camera.global_basis.z * attack_reach
	var ray := PhysicsRayQueryParameters3D.create(origin, tip, HIT_MASK)
	var hit := get_world_3d().direct_space_state.intersect_ray(ray)
	if hit.is_empty():
		attack_resolved.emit(&"miss")
		return
	var target := hit.collider as Node
	if target == null or not target.has_method("apply_damage"):
		attack_resolved.emit(&"blocked")
		return
	attack_resolved.emit(&"hit" if target.apply_damage(damage) else &"defeated")

