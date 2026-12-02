extends Node3D

var velocity := Vector3.ZERO
var life := 2.5
var actor: CharacterBody3D
var damage := 1

func _physics_process(delta: float) -> void:
	if not is_instance_valid(actor) or actor.health <= 0 or not actor.is_physics_processing():
		queue_free()
		return
	life -= delta
	var finish := global_position + velocity * delta
	var query := PhysicsRayQueryParameters3D.create(global_position, finish, 3)
	query.hit_from_inside = true
	var hit := get_world_3d().direct_space_state.intersect_ray(query)
	if not hit.is_empty():
		if hit.collider == actor:
			actor.take_damage(damage, global_position)
		queue_free()
	elif life <= 0:
		queue_free()
	else:
		global_position = finish
