extends "res://combat/topdown_prototype/arena.gd"

const Layout = preload("res://combat/topdown_prototype/map01/layout.gd")
const INDUSTRIAL := {
	&"Crab": preload("res://combat/topdown_prototype/map01/profiles/crab.tres"),
	&"Alien": preload("res://combat/topdown_prototype/map01/profiles/alien.tres"),
	&"Alien_Tall": preload("res://combat/topdown_prototype/map01/profiles/alien_tall.tres")
}
const WEIGHTED_POOL: Array[StringName] = [&"Crab",&"Crab",&"Crab",&"Alien",&"Alien",&"Alien",&"Alien_Tall",&"Alien_Tall"]
const PICKUP := Vector3(-3.5,0,4.0)
const PORTAL_PAD := Vector3(0,1.8,-115.2)
const INITIAL: Array[Vector2] = [Vector2(-5,-18),Vector2(6.8,-24),Vector2(0,-33)]
const SPAWN_AREAS: Array[Vector2] = [
	Vector2(-11,-11),Vector2(12,-11),Vector2(-15,-23),Vector2(6,-32),
	Vector2(11,-40),Vector2(-12,-46),Vector2(0,-46),Vector2(9,-56),
	Vector2(-16,-63),Vector2(11,-70),Vector2(-11,-74),Vector2(0,-78),
	Vector2(12,-94),Vector2(-13,-100),Vector2(-10,-109),Vector2(8,-113)
]
@export var reinforcement_interval := 7.0
@export var reinforcement_limit := 5

func _ready() -> void:
	spawn = Vector3(0,0.04,5.5)
	matchup.assign([&"Crab",&"Alien",&"Alien_Tall"])
	super._ready()

func build_map() -> void:
	site.build("industrial")
	site.terrain_height = Layout.elevation
	site.follow_bounds = Rect2(-18,-119,36,125)
	site.camera.far = 220.0
	site.add_child(Layout.new())

func world_point(at: Vector2) -> Vector3:
	return Vector3(at.x,Layout.elevation(at.y),at.y)

func initial_spawns() -> Array[Vector3]:
	var result: Array[Vector3] = []
	for at in INITIAL:
		result.append(world_point(at) + Vector3.UP*0.04)
	return result

func make_reinforcements() -> Node:
	var director := Reinforcements.new()
	director.interval = reinforcement_interval
	director.limit = reinforcement_limit
	director.max_range = 24.0
	director.spawn_points.clear()
	for at in SPAWN_AREAS:
		director.spawn_points.append(world_point(at))
	return director

func navigation_radius() -> float:
	# Reserve clearance for the widest capsule and for rasterization at corners.
	return 0.75

func enemy_controller() -> Script:
	return preload("res://combat/topdown_prototype/map01/industrial_monster.gd")

func enemy_profile(species: StringName) -> Profile:
	return INDUSTRIAL[species]

func reinforcement_species(_cursor: int) -> StringName:
	return WEIGHTED_POOL.pick_random()

func portal_position() -> Vector3:
	return PORTAL_PAD

func entrance_position() -> Vector3:
	return PICKUP

func _unhandled_key_input(event: InputEvent) -> void:
	if event.physical_keycode not in [KEY_F1,KEY_F2,KEY_F3,KEY_F4]:
		super._unhandled_key_input(event)


