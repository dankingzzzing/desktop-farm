extends "res://combat/topdown_prototype/arena.gd"

const Forest := preload("res://combat/topdown_prototype/map02/forest_layout.gd")
const DEER := preload("res://combat/topdown_prototype/map02/deer.tres")
const TRUCK := Vector3(-23,0,31)
const PORTAL := Vector3(20,0,-30)
const SPAWN_POINTS: Array[Vector3] = [
	Vector3(-27,0,20), Vector3(-12,0,20), Vector3(12,0,20), Vector3(29,0,19),
	Vector3(-29,0,4), Vector3(-12,0,2), Vector3(11,0,4), Vector3(29,0,4),
	Vector3(-27,0,-11), Vector3(-12,0,-12), Vector3(11,0,-12), Vector3(28,0,-13),
	Vector3(-24,0,-27), Vector3(-10,0,-29), Vector3(11,0,-27), Vector3(29,0,-30)
]

func _ready() -> void:
	spawn = Vector3(-19,.04,30)
	matchup.assign([&"Pig", &"Mushroom", &"Deer"])
	super._ready()

func build_map() -> void:
	site.build("forest")
	site.visible_ground_bounds = Rect2(-Forest.HALF_WIDTH,-Forest.HALF_LENGTH,Forest.HALF_WIDTH*2,Forest.HALF_LENGTH*2)
	site.view_floor_y = -.46
	site.camera.far = 165
	var atmosphere: Environment = site.camera.environment
	atmosphere.background_color = Color("#a7b78c")
	atmosphere.fog_light_color = Color("#bdd0a9")
	atmosphere.fog_density = .0011
	atmosphere.ambient_light_color = Color("#dae2c2")
	atmosphere.ambient_light_energy = .50
	var sun := site.get_child(0) as DirectionalLight3D
	sun.light_energy = 1.02
	sun.light_angular_distance = 1.2
	sun.shadow_normal_bias = .22
	sun.light_color = Color("#ffedd4")
	sun.directional_shadow_max_distance = 74
	var forest := Forest.new()
	site.add_child(forest)
	forest.build(self, site)

func initial_spawns() -> Array[Vector3]:
	return [Vector3(-16,.04,13), Vector3(-12,.04,-2), Vector3(14,.04,12)]

func make_reinforcements() -> Node:
	var director := super.make_reinforcements()
	director.spawn_points = SPAWN_POINTS.duplicate()
	director.max_range = 25.0
	return director

func navigation_radius() -> float:
	return .75

func enemy_profile(species: StringName) -> Profile:
	if species == &"Deer":
		return DEER
	var base := super.enemy_profile(species)
	if species != &"Pig" and species != &"Mushroom":
		return base
	# Keep the shared training arena's resource and weapon tests unchanged.
	var forest_profile := base.duplicate() as Profile
	forest_profile.settings = base.settings.duplicate()
	forest_profile.settings.monster_health = 9 if species == &"Pig" else 11
	return forest_profile

func enemy_controller() -> Script:
	return preload("res://combat/topdown_prototype/map02/forest_monster.gd")

func entrance_position() -> Vector3:
	return TRUCK

func portal_position() -> Vector3:
	return PORTAL

func _unhandled_key_input(event: InputEvent) -> void:
	if event.physical_keycode not in [KEY_F1, KEY_F2, KEY_F3, KEY_F4]:
		super._unhandled_key_input(event)

func world_point(point: Vector2) -> Vector3:
	return Vector3(point.x,0,point.y)



