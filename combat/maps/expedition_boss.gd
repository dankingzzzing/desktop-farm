extends "res://combat/melee_monster.gd"

@export var max_poise := 6.0
@export var stun_seconds := 3.0
@export var stun_damage_bonus := 0.30
@export var expanded_attacks := false
var attack_index := 0
var attack_cue: MeshInstance3D
var dash_hit_pending := false
var poise := 0.0
var stunned := false

func reset_monster() -> void:
	poise = max_poise
	stunned = false
	super.reset_monster()

func receive_strike(amount: int, _stagger: float, _push_force: Vector3, heavy: bool = false, poise_damage := 0.0) -> bool:
	var damage := maxi(1, roundi(amount * (1.0 + stun_damage_bonus))) if stunned and amount > 0 else amount
	if not super.receive_strike(damage, 0.0, Vector3.ZERO, heavy, poise_damage):
		return false
	if health > 0 and not stunned:
		poise = maxf(0.0, poise - maxf(0.0, poise_damage))
		if poise == 0.0:
			stunned = true
			_push = Vector3.ZERO
			_change(State.HURT, stun_seconds)
	return true

func _physics_process(delta: float) -> void:
	if stunned and health > 0 and _timer <= delta:
		poise = max_poise
		stunned = false
	if dash_hit_pending and state == State.ATTACK and _timer <= settings.recovery_time - 0.20:
		dash_hit_pending = false
		_hit_pattern(2.05, 1, true)
	super._physics_process(delta)

func animation_for_state(label: StringName) -> StringName:
	if stunned and label == &"hit":
		return animation_names.get(&"stunned", super.animation_for_state(label))
	return super.animation_for_state(label)

@export var patterns: Array[Dictionary] = [
	{"range": 1.5, "windup": 1.1, "damage": 1, "type": "melee"},
	{"range": 2.8, "windup": 1.35, "damage": 2, "type": "heavy"},
	{"range": 3.1, "windup": 1.0, "damage": 1, "type": "dash"},
	{"range": 3.6, "windup": 1.5, "damage": 1, "type": "area"},
]

func _can_strike(distance: float) -> bool:
	return super._can_strike(distance) if not expanded_attacks or patterns.is_empty() else distance <= patterns[attack_index].range and _visible_player()

func attack_threatens() -> bool:
	if not expanded_attacks or patterns.is_empty():
		return super.attack_threatens()
	if state != State.WINDUP or not is_instance_valid(player) or player.health <= 0:
		return false
	var pattern: Dictionary = patterns[attack_index]
	return _can_strike(global_position.distance_to(player.global_position)) and (pattern.type in ["heavy", "area"] or _inside_strike_arc())

func start_attack() -> void:
	if _first_attack_left > 0.00001:
		return
	if not expanded_attacks or patterns.is_empty():
		super.start_attack()
		return
	var pattern: Dictionary = patterns[attack_index]
	_change(State.WINDUP, pattern.windup)
	if pattern.type in ["heavy", "area"]:
		var geometry := CylinderMesh.new()
		geometry.top_radius = pattern.range
		geometry.bottom_radius = pattern.range
		geometry.height = 0.018
		var paint := StandardMaterial3D.new()
		paint.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		paint.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		paint.albedo_color = Color(1.0, 0.27, 0.09, 0.24)
		attack_cue = MeshInstance3D.new()
		attack_cue.mesh = geometry
		attack_cue.material_override = paint
		attack_cue.position.y = 0.06
		add_child(attack_cue)

func _change(next: State, duration: float = 0.0) -> void:
	if next != State.WINDUP and is_instance_valid(attack_cue):
		attack_cue.queue_free()
		attack_cue = null
	if next != State.ATTACK:
		dash_hit_pending = false
	super._change(next, duration)

func perform_attack(distance: float) -> void:
	if not expanded_attacks or patterns.is_empty():
		super.perform_attack(distance)
		return
	var pattern: Dictionary = patterns[attack_index]
	attack_index = (attack_index + 1) % patterns.size()
	if pattern.type == "dash":
		_push = _strike_heading * 6.0
		dash_hit_pending = true
		return
	_hit_pattern(pattern.range, pattern.damage, pattern.type == "melee")

func _hit_pattern(reach: float, amount: int, oriented: bool) -> void:
	if is_instance_valid(player) and player.global_position.distance_to(global_position) <= reach and _visible_player() and (not oriented or _inside_strike_arc()):
		player.take_damage(amount, global_position, settings.special_hit_control, settings.special_hit_knockback)
