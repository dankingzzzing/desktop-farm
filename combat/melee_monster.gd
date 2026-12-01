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
var state := State.IDLE
var health: int:
	get:
		return visual.health
var visual: Visual
var _home: Transform3D
var _strike_heading := Vector3.BACK
var _patrol_end := false
var _timer := 0.8
var _goal := Vector3.INF

func _ready() -> void:
	_home = global_transform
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
	_goal = Vector3.INF
	_patrol_end = false
	visual.reset_health()
	_change(State.IDLE, 0.8)

func apply_damage(amount: int) -> bool:
	if not visual.apply_damage(amount):
		return false
	if health == 0:
		velocity = Vector3.ZERO
		$CollisionShape3D.set_deferred("disabled", true)
	_change(State.DEFEATED if health == 0 else State.HURT, settings.stagger_time)
	return true

func _physics_process(delta: float) -> void:
	if not is_instance_valid(player) or state == State.DEFEATED:
		return
	_timer -= delta
	velocity.x = 0
	velocity.z = 0
	var distance := global_position.distance_to(player.global_position)
	var alive := player.health > 0
	match state:
		State.IDLE, State.PATROL:
			if alive and distance <= settings.notice_distance and _visible_player():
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
			if not alive or distance > settings.lose_distance:
				_change(State.PATROL)
			elif _can_strike(distance):
				var aim := player.global_position - global_position
				aim.y = 0.0
				_strike_heading = aim.normalized() if not aim.is_zero_approx() else global_basis.z.normalized()
				rotation.y = atan2(_strike_heading.x, _strike_heading.z)
				_change(State.WINDUP, settings.windup_time)
			else:
				_follow(player.global_position, settings.chase_speed)
		State.WINDUP:
			if _timer <= 0:
				_change(State.ATTACK, settings.recovery_time)
				if alive and _can_strike(distance) and _inside_strike_arc():
					player.take_damage(settings.monster_damage)
		State.ATTACK:
			if _timer <= 0:
				_change(State.CHASE)
	if not is_on_floor():
		velocity += get_gravity() * delta
	move_and_slide()

func _follow(destination: Vector3, speed: float) -> bool:
	if NavigationServer3D.map_get_iteration_id(agent.get_navigation_map()) == 0:
		return false
	if _goal.distance_squared_to(destination) > 0.09:
		_goal = destination
		agent.target_position = destination
	var next := agent.get_next_path_position()
	if agent.is_navigation_finished():
		return true
	var direction := next - global_position
	direction.y = 0
	direction = direction.normalized()
	velocity.x = direction.x * speed
	velocity.z = direction.z * speed
	if not direction.is_zero_approx():
		rotation.y = atan2(direction.x, direction.z)
	return false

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
	state = next
	_timer = duration
	var label: StringName = NAMES[state]
	cue.text = "!" if state == State.WINDUP else ("?" if state == State.ALERT else "")
	visual.play_animation(animation_names.get(label, label))
	state_changed.emit(label)


