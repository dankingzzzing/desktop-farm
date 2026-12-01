extends StaticBody3D

signal health_changed(current: int, maximum: int)

@export_range(1, 100) var max_health: int = 3

## A visual-only Node3D scene. Keep combat collision on this target body.
@export var model_scene: PackedScene
@export var idle_animation: StringName = &"idle"
@export var hit_animation: StringName = &"hit"
@export var defeated_animation: StringName = &"defeated"

@onready var model_mount: Node3D = $ModelMount
@onready var placeholder: MeshInstance3D = $ModelMount/Placeholder

var animation_managed_externally := false
var health: int
var _animations: AnimationPlayer
var _placeholder_material: StandardMaterial3D

func _ready() -> void:
	_placeholder_material = placeholder.material_override.duplicate() as StandardMaterial3D
	placeholder.material_override = _placeholder_material
	if model_scene:
		var model := model_scene.instantiate()
		if model is Node3D:
			model_mount.add_child(model)
			placeholder.hide()
			var players := model.find_children("*", "AnimationPlayer", true, false)
			if not players.is_empty():
				_animations = players[0] as AnimationPlayer
				if not animation_managed_externally:
					_animations.animation_finished.connect(_on_animation_finished)
		else:
			model.free()
			push_warning("Target model must have a Node3D root.")
	reset_health()

func reset_health() -> void:
	health = max_health
	if _animations:
		_animations.stop()
	if not animation_managed_externally:
		play_animation(idle_animation)
	_update_feedback()

func apply_damage(amount: int) -> bool:
	if amount <= 0 or health == 0:
		return false
	health = maxi(0, health - amount)
	if animation_managed_externally:
		_update_feedback()
		return true
	if health == 0:
		if _animations:
			_animations.stop()
		play_animation(defeated_animation)
	else:
		play_animation(hit_animation)
	_update_feedback()
	return true

func _update_feedback() -> void:
	_placeholder_material.albedo_color = Color("438785").lerp(
		Color("d69763"), 1.0 - float(health) / max_health
	)
	placeholder.rotation.z = -0.22 if health == 0 else 0.0
	health_changed.emit(health, max_health)

func play_animation(animation: StringName) -> void:
	if not _animations:
		return
	if animation_managed_externally:
		_animations.stop()
	if _animations.has_animation(animation):
		_animations.play(animation)

func _on_animation_finished(animation: StringName) -> void:
	if health > 0 and animation == hit_animation:
		play_animation(idle_animation)


