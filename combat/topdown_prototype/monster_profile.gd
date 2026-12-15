extends Resource

const Settings = preload("res://combat/combat_settings.gd")

@export var title: StringName = &"Orc"
@export var model: PackedScene
@export var clips: Dictionary[StringName, StringName] = {}
@export var settings: Settings
@export var body_height := 1.85
@export var body_radius := 0.47
@export var hurt_radius := 0.43
@export var hurt_height := 1.7
@export var hurt_center := 0.95
@export var contact := 0.488
@export var fixed_attack_rate := 0.0
