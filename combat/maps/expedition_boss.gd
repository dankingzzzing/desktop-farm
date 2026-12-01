extends "res://combat/melee_monster.gd"

@export var max_poise := 6.0
@export var stun_seconds := 3.0
@export var stun_damage_bonus := 0.30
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
			_change(State.HURT, stun_seconds)
	return true

func _physics_process(delta: float) -> void:
	if stunned and health > 0 and _timer <= delta:
		poise = max_poise
		stunned = false
	super._physics_process(delta)

func animation_for_state(label: StringName) -> StringName:
	if stunned and label == &"hit":
		return animation_names.get(&"stunned", super.animation_for_state(label))
	return super.animation_for_state(label)
