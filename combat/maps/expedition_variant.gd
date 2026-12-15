extends "res://combat/melee_monster.gd"

const Bolt = preload("res://combat/maps/expedition_projectile.gd")
@export_enum("agile","heavy","ranged") var kind := 0

func perform_attack(distance: float) -> void:
	if kind == 2:
		if not _can_strike(distance):
			return
		var bolt := Bolt.new()
		bolt.actor = player
		bolt.damage = settings.monster_damage
		var ball := MeshInstance3D.new()
		var shape := SphereMesh.new()
		shape.radius = 0.19
		shape.height = 0.38
		var paint := StandardMaterial3D.new()
		paint.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		paint.albedo_color = Color("#fac373")
		ball.mesh = shape
		ball.material_override = paint
		bolt.add_child(ball)
		add_child(bolt)
		bolt.top_level = true
		bolt.global_position = global_position + Vector3.UP * 1.05
		bolt.velocity = _strike_heading * 8.0
		return
	super.perform_attack(distance)
	if kind == 0:
		_push = _strike_heading * 4.5

func _change(next: State, duration: float = 0.0) -> void:
	if next == State.DEFEATED:
		for child in get_children():
			if child is Bolt:
				child.set_physics_process(false)
				child.queue_free()
	super._change(next, duration)
