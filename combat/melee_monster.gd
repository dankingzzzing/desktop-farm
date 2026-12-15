extends CharacterBody3D

signal state_changed(state: StringName)

const Player = preload("res://combat/first_person.gd")
const Settings = preload("res://combat/combat_settings.gd")
const Visual = preload("res://combat/training_target.gd")
const TargetScene = preload("res://combat/training_target.tscn")

enum State { IDLE, PATROL, ALERT, CHASE, WINDUP, ATTACK, HURT, DEFEATED }
const NAMES := [&"idle", &"patrol", &"alert", &"chase", &"windup", &"attack", &"hit", &"defeated"]

@export var settings: Settings = preload("res://combat/test_settings.tres")
@export var model_scene: PackedScene
@export var animation_names: Dictionary[StringName, StringName] = {}
@export var patrol_offset := Vector3(2.2, 0.0, 0.0)

@onready var agent: NavigationAgent3D = $NavigationAgent3D
@onready var cue: Label3D = $Cue

var player: Player
var expedition_pursuit := false
var first_attack_delay := 0.0
var _first_attack_left := 0.0
var pursuit_bounds := AABB()
var navigation_target_interval := 0.0
var coordinator: Node
var _safe_velocity := Vector3.ZERO
var _last_avoidance_intent := Vector3.INF
var _notice_poll := 0.0
var state := State.IDLE
var health: int:
	get:
		return visual.health
var visual: Visual
var _home: Transform3D
var _strike_heading := Vector3.BACK
var _patrol_end := false
var _timer := 0.8
var _push := Vector3.ZERO
var _goal := Vector3.INF
var _repath := 0.0
var _stuck_time := 0.0
var _stuck_turn := 1.0
var _path_progress := Vector3.ZERO
var _has_path_intent := false
var recovery_attempts := 0
var _fallback_goal := Vector3.INF

func body_radius() -> float:
	return ($CollisionShape3D.shape as CapsuleShape3D).radius

func _ready() -> void:
	_home = global_transform
	agent.velocity_computed.connect(_on_safe_velocity)
	visual = TargetScene.instantiate() as Visual
	visual.collision_layer = 0
	visual.animation_managed_externally = true
	visual.max_health = settings.monster_health
	visual.model_scene = model_scene
	visual.idle_animation = animation_names.get(&"idle", &"idle")
	visual.hit_animation = animation_names.get(&"hit", &"hit")
	visual.defeated_animation = animation_names.get(&"defeated", &"defeated")
	add_child(visual)
	reset_monster()

func reset_monster() -> void:
	global_transform = _home
	_strike_heading = global_basis.z.normalized()
	$CollisionShape3D.set_deferred("disabled", false)
	velocity = Vector3.ZERO
	_first_attack_left = first_attack_delay
	_push = Vector3.ZERO
	_safe_velocity = Vector3.ZERO
	_last_avoidance_intent = Vector3.INF
	_notice_poll = fposmod(float(get_instance_id() % 97) * 0.003, maxf(0.01, settings.notice_poll_interval))
	agent.avoidance_enabled = expedition_pursuit or is_instance_valid(coordinator)
	_goal = Vector3.INF
	_patrol_end = false
	visual.model_mount.rotation.x = 0.0
	_repath = 0.0
	_stuck_time = 0.0
	recovery_attempts = 0
	_has_path_intent = false
	_path_progress = global_position
	_fallback_goal = Vector3.INF
	$Hurtbox.set_active(true)
	visual.reset_health()
	_change(State.CHASE if expedition_pursuit else State.IDLE, 0.8)

func apply_damage(amount: int) -> bool:
	return receive_strike(amount, 1.0, Vector3.ZERO)

func receive_strike(amount: int, stagger: float, push: Vector3, _heavy: bool = false, _poise_damage := 0.0) -> bool:
	if not visual.apply_damage(amount):
		return false
	if health == 0:
		velocity = Vector3.ZERO
		$CollisionShape3D.set_deferred("disabled", true)
		agent.avoidance_enabled = false
		$Hurtbox.set_active(false)
		_change(State.DEFEATED)
	elif stagger > 0.0:
		_push = push
		_change(State.HURT, settings.stagger_time * stagger)
	return true

func _physics_process(delta: float) -> void:
	if not is_instance_valid(player) or state == State.DEFEATED:
		return
	_timer -= delta
	_first_attack_left = maxf(0.0, _first_attack_left - delta)
	_repath -= delta
	if not model_scene:
		_update_pose(delta)
	velocity.x = 0
	velocity.z = 0
	_has_path_intent = false
	var distance := global_position.distance_to(player.global_position)
	var alive := player.health > 0 and (not pursuit_bounds.has_volume() or pursuit_bounds.has_point(player.global_position))
	match state:
		State.IDLE, State.PATROL:
			if alive and distance <= settings.notice_distance and _poll_visible(delta):
				_change(State.ALERT, 0.35)
			elif state == State.IDLE and _timer <= 0:
				_patrol_end = not _patrol_end
				_change(State.PATROL)
			elif state == State.PATROL:
				var destination := _home.origin + (patrol_offset if _patrol_end else Vector3.ZERO)
				if _follow(destination, settings.patrol_speed):
					_change(State.IDLE, 0.8)
		State.ALERT, State.HURT:
			if _timer <= 0:
				_change(State.CHASE)
		State.CHASE:
			if not alive or (not expedition_pursuit and distance > settings.lose_distance):
				_change(State.PATROL)
			elif _first_attack_left <= 0.00001 and _can_strike(distance) and (not coordinator or coordinator.claim_attack(self)):
				var aim := player.global_position - global_position
				aim.y = 0.0
				_strike_heading = aim.normalized() if not aim.is_zero_approx() else global_basis.z.normalized()
				rotation.y = atan2(_strike_heading.x, _strike_heading.z)
				start_attack()
			else:
				var destination: Vector3 = coordinator.chase_destination(self, player.global_position) if coordinator else player.global_position
				_follow(destination, settings.chase_speed)
		State.WINDUP:
			if _timer <= 0:
				_change(State.ATTACK, settings.recovery_time)
				if alive:
					perform_attack(distance)
		State.ATTACK:
			if _timer <= 0:
				_change(State.CHASE)
	if not is_on_floor():
		velocity += get_gravity() * delta
	if agent.avoidance_enabled:
		var intent := Vector3(velocity.x, 0.0, velocity.z)
		if not _last_avoidance_intent.is_finite() or _last_avoidance_intent.distance_squared_to(intent) > 0.0001:
			_last_avoidance_intent = intent
			agent.velocity = intent
		if not intent.is_zero_approx():
			velocity.x = _safe_velocity.x
			velocity.z = _safe_velocity.z
	velocity += _push
	_push = _push.move_toward(Vector3.ZERO, delta * 12.0)
	if pursuit_bounds.has_volume():
		var limit := Vector3(body_radius(), 0.0, body_radius())
		var next_position := global_position + velocity * delta
		next_position = next_position.clamp(pursuit_bounds.position + limit, pursuit_bounds.end - limit)
		velocity.x = (next_position.x - global_position.x) / delta
		velocity.z = (next_position.z - global_position.z) / delta
	move_and_slide()
	if not _has_path_intent or global_position.distance_squared_to(_path_progress) > 0.08:
		_path_progress = global_position
		_stuck_time = 0.0
	else:
		_stuck_time += delta

func _follow(destination: Vector3, speed: float) -> bool:
	if pursuit_bounds.has_volume():
		var inset := Vector3(body_radius(), 0.0, body_radius())
		destination = destination.clamp(pursuit_bounds.position + inset, pursuit_bounds.end - inset)
	if NavigationServer3D.map_get_iteration_id(agent.get_navigation_map()) == 0:
		return false
	if _stuck_time > settings.stuck_repath_seconds:
		_stuck_time = 0.0
		_path_progress = global_position
		recovery_attempts += 1
		_stuck_turn = -_stuck_turn
		var toward := (destination - global_position).slide(Vector3.UP).normalized()
		_fallback_goal = _find_recovery_goal(toward)
		agent.target_position = _fallback_goal
		_repath = 0.40
	elif _repath <= 0.0 and (_fallback_goal.is_finite() or not _goal.is_finite() or _goal.distance_squared_to(destination) > 0.16):
		_repath = navigation_target_interval if navigation_target_interval > 0.0 else settings.navigation_refresh
		_repath += float(get_instance_id() % 5) * 0.01
		_fallback_goal = Vector3.INF
		_goal = destination
		agent.target_position = NavigationServer3D.map_get_closest_point(agent.get_navigation_map(), destination)
	var next := agent.get_next_path_position()
	if agent.is_navigation_finished():
		return true
	_has_path_intent = true
	var direction := next - global_position
	direction.y = 0
	direction = direction.normalized()
	velocity.x = direction.x * speed
	velocity.z = direction.z * speed
	if not direction.is_zero_approx():
		rotation.y = atan2(direction.x, direction.z)
	return false

func _find_recovery_goal(toward: Vector3) -> Vector3:
	var nav := agent.get_navigation_map()
	var side := toward.cross(Vector3.UP) * _stuck_turn
	for direction: Vector3 in [side, -side, -toward]:
		var goal := NavigationServer3D.map_get_closest_point(nav, global_position + direction * 1.2)
		var motion := (goal - global_position).slide(Vector3.UP)
		if motion.length_squared() < 0.36 or motion.dot(direction) <= 0.0:
			continue
		if test_move(global_transform, motion):
			continue
		var path := NavigationServer3D.map_get_path(nav, global_position, goal, true)
		if path.size() >= 2 and path[-1].distance_squared_to(goal) < 0.16:
			return goal
	return NavigationServer3D.map_get_closest_point(nav, _goal if _goal.is_finite() else global_position + toward * 1.2)

func _update_pose(delta: float) -> void:
	var tilt := 0.0
	if state == State.WINDUP:
		tilt = -0.22 + 0.04 * sin(_timer * 28.0)
	elif state == State.ATTACK:
		tilt = 0.25 * clampf(_timer / maxf(0.01, settings.recovery_time), 0.0, 1.0)
	elif state == State.HURT:
		tilt = -0.18
	visual.model_mount.rotation.x = lerpf(visual.model_mount.rotation.x, tilt, minf(1.0, delta * 18.0))

func _poll_visible(delta: float) -> bool:
	_notice_poll -= delta
	if _notice_poll > 0.0:
		return false
	_notice_poll = maxf(0.01, settings.notice_poll_interval)
	return _visible_player()

func _visible_player() -> bool:
	var eye := global_position + Vector3.UP
	var aim := player.global_position + Vector3.UP
	var ray := PhysicsRayQueryParameters3D.create(eye, aim, 1)
	return get_world_3d().direct_space_state.intersect_ray(ray).is_empty()

func _can_strike(distance: float) -> bool:
	return distance <= settings.strike_distance and absf(player.global_position.y - global_position.y) < 0.9 and _visible_player()

func _inside_strike_arc() -> bool:
	var offset := player.global_position - global_position
	offset.y = 0.0
	return offset.is_zero_approx() or _strike_heading.dot(offset.normalized()) >= cos(deg_to_rad(settings.strike_arc_degrees * 0.5))

func _change(next: State, duration: float = 0.0) -> void:
	if coordinator and state in [State.WINDUP, State.ATTACK] and next not in [State.WINDUP, State.ATTACK]:
		coordinator.release_attack(self)
	state = next
	_timer = duration
	var label: StringName = NAMES[state]
	cue.text = "!" if state == State.WINDUP else ("?" if state == State.ALERT else "")
	visual.play_animation(animation_for_state(label))
	state_changed.emit(label)







func _on_safe_velocity(safe_velocity: Vector3) -> void:
	_safe_velocity = safe_velocity

func animation_for_state(label: StringName) -> StringName:
	return animation_names.get(label, label)

func attack_threatens() -> bool:
	return state == State.WINDUP and is_instance_valid(player) and player.health > 0 and _can_strike(global_position.distance_to(player.global_position)) and _inside_strike_arc()

func start_attack() -> void:
	if _first_attack_left <= 0.00001:
		_change(State.WINDUP, settings.windup_time)

func perform_attack(distance: float) -> void:
	if _can_strike(distance) and _inside_strike_arc():
		player.take_damage(settings.monster_damage, global_position, settings.special_hit_control, settings.special_hit_knockback)
