extends "res://combat/melee_monster.gd"

const Profile = preload("res://combat/topdown_prototype/monster_profile.gd")
var profile: Profile
var warning_sector: MeshInstance3D
var flank_sign := 1.0
var chase_seconds := 0.0
var burst_axis := Vector3.ZERO
var burst_left := 0.0
var burst_used := false
signal impact_sample(clip_seconds: float, damage_amount: int)

func _enter_tree() -> void:
	settings = profile.settings
	var collider: CollisionShape3D = $CollisionShape3D
	var capsule := collider.shape.duplicate() as CapsuleShape3D
	capsule.radius = profile.body_radius
	capsule.height = profile.body_height
	collider.shape = capsule
	collider.position.y = profile.body_height * 0.5
	$Hurtbox.radius = profile.hurt_radius
	$Hurtbox.height = profile.hurt_height
	$Hurtbox.center_height = profile.hurt_center
	$Cue.position.y = profile.body_height + 0.25

func _ready() -> void:
	model_scene = profile.model
	animation_names.assign(profile.clips)
	super._ready()
	for role in [&"idle", &"patrol", &"chase"]:
		visual._animations.get_animation(animation_names[role]).loop_mode = Animation.LOOP_LINEAR

func _change(next: State, duration: float = 0.0) -> void:
	if next != State.CHASE:
		chase_seconds = 0.0
		burst_left = 0.0
		burst_used = false
	if next == State.ATTACK:
		flank_sign *= -1.0
	var continuing := state == State.WINDUP and next == State.ATTACK
	var playback: AnimationPlayer = visual._animations
	var offset := playback.current_animation_position if continuing and playback.is_playing() else 0.0
	super._change(next, duration)
	playback.speed_scale = 1.0
	if profile.fixed_attack_rate > 0.0:
		if next in [State.WINDUP, State.ATTACK]:
			playback.speed_scale = profile.fixed_attack_rate
		if continuing:
			playback.seek(offset, true)
	elif next == State.WINDUP:
		playback.seek(0.0, true)
		playback.speed_scale = contact_time() / settings.windup_time
	elif continuing:
		var remaining := playback.get_animation(animation_names[&"attack"]).length - contact_time()
		playback.seek(contact_time(), true)
		playback.speed_scale = remaining / settings.recovery_time

func contact_time() -> float:
	return profile.contact

func perform_attack(distance: float) -> void:
	var before: int = player.health
	var sample: float = visual._animations.current_animation_position
	super.perform_attack(distance)
	if player.health < before:
		impact_sample.emit(sample, before - player.health)



func receive_strike(amount: int, stagger: float, push: Vector3, heavy := false, poise_damage := 0.0) -> bool:
	if profile.title == &"Crab" and state == State.CHASE and not heavy and is_instance_valid(player):
		var toward := (player.global_position - global_position).slide(Vector3.UP).normalized()
		if global_basis.z.dot(toward) > 0.65:
			stagger *= 0.4
	return super.receive_strike(amount, stagger, push, heavy, poise_damage)

func _physics_process(delta: float) -> void:
	if state == State.DEFEATED:return
	var start := global_position
	var prior_yaw := rotation.y
	if state == State.CHASE:
		chase_seconds += delta
		burst_left = maxf(0.0,burst_left-delta)
	super._physics_process(delta)
	if state == State.CHASE or state == State.PATROL:
		var actual := (global_position-start).slide(Vector3.UP)/maxf(.001,delta)
		rotation.y = prior_yaw
		if actual.length_squared() > .16:
			rotation.y = rotate_toward(prior_yaw,atan2(actual.x,actual.z),delta*10.0)
		var playback := visual._animations
		var rate := clampf(actual.length()/2.95,.10,1.62)
		playback.speed_scale = move_toward(playback.speed_scale,rate,delta*7.0)
	elif state == State.WINDUP and is_instance_valid(warning_sector):
		var t := 1.0-clampf(_timer/settings.windup_time,0.0,1.0)
		warning_sector.transparency = .42*(1.0-t)
		cue.modulate = Color("#ffe6a4").lerp(Color("#ff805d"),t)
	elif state == State.ATTACK and profile.title == &"Ghost" and _timer > settings.recovery_time-.18:
		# Brief, collision-constrained withdrawal after the bite.
		move_and_collide(-_strike_heading*delta*2.0)

func _follow(destination: Vector3, speed: float) -> bool:
	if state != State.CHASE or _fallback_goal.is_finite():
		return super._follow(destination,speed)
	var offset := (player.global_position-global_position).slide(Vector3.UP)
	var gap := offset.length()
	if gap <= minf(2.4,settings.strike_distance) and _can_strike(gap):
		return true
	if gap < 6.5 and gap > .01:
		match profile.title:
			&"Pig":
				if not burst_used and gap > 2.5 and gap < 4.6 and chase_seconds > .12 and _visible_player():
					burst_used = true
					burst_left = .27
					burst_axis = offset.normalized()
				if burst_left > 0 and not test_move(global_transform,burst_axis*.36):
					velocity.x = burst_axis.x*speed*1.4
					velocity.z = burst_axis.z*speed*1.4
					_has_path_intent = true
					return false
			&"Alien", &"Ghost":
				if gap > 2.35 and _visible_player() and chase_seconds < 1.1:
					var side := offset.normalized().cross(Vector3.UP)*flank_sign
					var flank := side*(.80 if profile.title == &"Alien" else .55)
					if not test_move(global_transform,offset+flank):
						destination = player.global_position+flank
			&"Demon":
				if gap < 3.2:speed *= 1.13
	return super._follow(destination,speed)
