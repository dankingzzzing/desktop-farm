extends "res://combat/melee_monster.gd"

func _ready() -> void:
	model_scene = preload("res://combat/topdown_prototype/assets/orc/visual.tscn")
	var clips := {"idle":"Idle","patrol":"Walk","alert":"Idle","chase":"Run","windup":"Punch","attack":"Punch","hit":"HitReact","defeated":"Death"}
	for key in clips:
		animation_names[StringName(key)] = StringName("CharacterArmature|" + clips[key])
	super._ready()
	for name in ["Idle","Walk","Run"]:
		visual._animations.get_animation("CharacterArmature|" + name).loop_mode = Animation.LOOP_LINEAR

func _change(next: State, duration: float = 0.0) -> void:
	var continuation := state == State.WINDUP and next == State.ATTACK
	var animation: AnimationPlayer = visual._animations
	var offset := animation.current_animation_position if continuation else 0.0
	super._change(next,duration)
	animation.speed_scale = 0.77 if next in [State.WINDUP,State.ATTACK] else 1.0
	if continuation:
		animation.seek(offset,true)

signal impact_sample(clip_seconds: float, damage_amount: int)

func perform_attack(distance: float) -> void:
	var before: int = player.health
	var sample: float = visual._animations.current_animation_position
	super.perform_attack(distance)
	if before > player.health:
		impact_sample.emit(sample,before-player.health)
