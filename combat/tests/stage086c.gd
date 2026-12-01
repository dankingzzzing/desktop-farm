extends SceneTree

const Room = preload("res://combat/prototype_room.tscn")
const Monster = preload("res://combat/melee_monster.tscn")
const Hurtbox = preload("res://combat/hurtbox.gd")
var failures := 0

class Target extends Node3D:
	var hits := 0
	var total := 0
	func apply_damage(amount: int) -> bool:
		hits += 1
		total += amount
		return true

func _initialize() -> void:
	call_deferred("_run")

func check(value: bool, description: String) -> void:
	print("CHECK ", description, " ", "PASS" if value else "FAIL")
	if not value:
		failures += 1

func add_hurtbox(actor: Target) -> void:
	var box := Hurtbox.new()
	box.collision_layer = 4
	box.collision_mask = 0
	var shape := CollisionShape3D.new()
	shape.name = "CollisionShape3D"
	box.add_child(shape)
	actor.add_child(box)

func target_at(parent: Node3D, position: Vector3, count: int) -> Target:
	var actor := Target.new()
	actor.position = position
	for index in count:
		add_hurtbox(actor)
	parent.add_child(actor)
	return actor

func _run() -> void:
	var room := Room.instantiate()
	root.add_child(room)
	var p = room.player
	var targets: Array[Target] = []
	for index in 80:
		targets.append(target_at(room, p.position + Vector3(-0.36, 0, -1.55), 2))
	var too_far := target_at(room, p.position + Vector3(0, 0, -5), 1)
	var hidden := target_at(room, p.position + Vector3(0.8, 0, -1.7), 1)
	var cover := StaticBody3D.new()
	cover.position = p.position + Vector3(0.57, 0.9, -0.85)
	var collider := CollisionShape3D.new()
	var wall := BoxShape3D.new()
	wall.size = Vector3(0.47, 2.0, 0.12)
	collider.shape = wall
	cover.add_child(collider)
	room.add_child(cover)
	for index in 8:
		await physics_frame
	check(p.request_attack(), "default profile swing starts")
	for index in 22:
		await physics_frame
	check(targets.all(func(actor): return actor.hits == 1 and actor.total == p.damage), "80 targets and 160 hurtboxes receive full damage exactly once")
	check(too_far.hits == 0, "out of reach")
	check(hidden.hits == 0, "wall occludes")
	check(p.poise_for_attack() > 0.0, "weapon poise interface")
	var m = Monster.instantiate()
	m.position = Vector3(8, 0, 0)
	room.add_child(m)
	m.set_physics_process(false)
	check(m.receive_strike(1, 1.0, Vector3.ZERO) and m.state == m.State.HURT, "ordinary target is staggerable")
	check(m.receive_strike(1, 1.0, Vector3.ZERO) and m.state == m.State.HURT, "no ordinary repeat protection")
	var start: int = p.health
	check(p.take_damage(1, p.global_position - Vector3.RIGHT) and p._control_left == 0.0 and p._knockback.is_zero_approx(), "normal player hit only changes HP")
	check(p.take_damage(1, p.global_position - Vector3.RIGHT, 0.3, 3.0), "second same-frame special hit applies")
	check(p.health == start - 2 and p._control_left > 0.0 and p._knockback.x == 3.0, "special-only player control and knockback")
	check(not p.request_attack() and not p.begin_heavy_input() and not p.request_dodge(Vector2.RIGHT), "special control blocks new attacks and dodges")
	room.reset_room()
	check(p._control_left == 0.0 and p._knockback.is_zero_approx(), "reset clears control")
	print("STAGE086C errors ", failures)
	quit(failures)
