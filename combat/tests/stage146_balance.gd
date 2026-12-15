extends SceneTree

const MapScene = preload("res://combat/maps/checkpoint_expedition.tscn")
const Variants := [
	preload("res://combat/melee_monster.tscn"),
	preload("res://combat/maps/enemy_agile.tscn"),
	preload("res://combat/maps/enemy_heavy.tscn"),
	preload("res://combat/maps/enemy_ranged.tscn"),
]

func _initialize() -> void:
	call_deferred("_run")

func _run() -> void:
	var candidate := "--expedition-candidate-balance" in OS.get_cmdline_user_args()
	var map := MapScene.instantiate()
	root.add_child(map)
	current_scene = map
	var expected := Vector3(3, 30, 12) if candidate else Vector3(5, 60, 15)
	var actual := Vector3(map.initial_enemies, map.alert_interval, map.charge_radius)
	var failures := int(actual != expected or not is_equal_approx(map.charge_duration, 15.0))
	print("BALANCE candidate=", candidate, " initial/interval/radius=", actual, " duration=", map.charge_duration)
	for index in Variants.size():
		var scene: PackedScene = Variants[index]
		var template := scene.instantiate()
		var original: float = template.settings.chase_speed
		var enemy = map._spawn(scene, Vector3(0, 0.1, -5 - index * 3))
		var wanted: float = [4.1, 7.2, 3.0, 3.5][index] if candidate else original
		failures += int(not is_equal_approx(enemy.settings.chase_speed, wanted))
		failures += int(not is_equal_approx(template.settings.chase_speed, original))
		print("SPEED ", scene.resource_path, " actual=", enemy.settings.chase_speed, " expected=", wanted)
		template.free()
	print("BALANCE errors ", failures)
	quit(int(failures > 0))
