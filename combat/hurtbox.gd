extends Area3D

@export var radius := 0.43
@export var height := 1.70
@export var center_height := 0.95

@onready var recipient: Node3D = get_parent()
@onready var collider: CollisionShape3D = $CollisionShape3D

func _ready() -> void:
	var capsule := CapsuleShape3D.new()
	capsule.radius = maxf(0.05, radius)
	capsule.height = maxf(height, capsule.radius * 2.0)
	collider.shape = capsule
	collider.position.y = center_height

func contact_points(origin: Vector3) -> Array[Vector3]:
	var capsule := collider.shape as CapsuleShape3D
	var center := collider.global_position
	var stem := maxf(0.0, capsule.height * 0.5 - capsule.radius)
	var axis := collider.global_basis.y.normalized()
	var along := clampf(axis.dot(origin - center), -stem, stem)
	var spine := center + axis * along
	var closest := spine.move_toward(origin, capsule.radius * 0.98)
	return [closest, center, center + axis * stem, center - axis * stem]

func set_active(active: bool) -> void:
	collider.set_deferred("disabled", not active)
