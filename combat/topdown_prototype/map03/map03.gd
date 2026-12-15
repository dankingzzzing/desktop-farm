extends "res://combat/topdown_prototype/arena.gd"

const ShrineCameraSite := preload("res://combat/topdown_prototype/map03/shrine_camera_site.gd")
const Layout := preload("res://combat/topdown_prototype/map03/ruins_layout.gd")
const GHOST := preload("res://combat/topdown_prototype/map03/ghost.tres")
const DEMON := preload("res://combat/topdown_prototype/map03/demon.tres")
const PARK := Vector3(0, 0, 45)
const SEAL := Vector3(0, .8, -43)
const SPAWNS: Array[Vector3] = [
	Vector3(-18, .04, 29), Vector3(18, .04, 29), Vector3(-27, .04, 22),
	Vector3(27, .04, 22), Vector3(-18, .04, 11), Vector3(18, .04, 11),
	Vector3(-27, .04, 0), Vector3(27, .04, 0), Vector3(-8, .04, 3),
	Vector3(8, .04, -5), Vector3(-17, .04, -15), Vector3(17, .04, -15),
	Vector3(-27, .04, -23), Vector3(28.8, .04, -24.5), Vector3(-9, .04, -28),
	Vector3(9, .04, -28), Vector3(-18, .84, -42), Vector3(18, .84, -42)
]

func _ready() -> void:
	spawn = Vector3(2.5, .04, 43.5)
	matchup.assign([&"Ghost", &"Demon"])
	super._ready()

func build_map() -> void:
	site.set_script(ShrineCameraSite)
	site.build("map03")
	site.camera.far = 165.0
	site.visible_ground_bounds = Rect2(-44, -65, 88, 123)
	site.view_floor_y = -.55
	site.camera.environment.background_color = Color("#79948a")
	site.camera.environment.fog_light_color = Color("#a8b7a6")
	site.camera.environment.fog_density = .001
	site.camera.environment.ambient_light_color = Color("#d6e0d7")
	site.camera.environment.ambient_light_energy = .53
	var sun := site.get_child(0) as DirectionalLight3D
	sun.light_color = Color("#ffedd1")
	sun.light_energy = 1.05
	sun.light_angular_distance = 1.3
	sun.directional_shadow_max_distance = 66
	var layout := Layout.new()
	layout.name = "Moonshadow"
	site.add_child(layout)
	layout.build(self)

func navigation_radius() -> float:
	return .75

func entrance_position() -> Vector3:
	return PARK

func portal_position() -> Vector3:
	return SEAL

func initial_spawns() -> Array[Vector3]:
	return [SPAWNS[0], SPAWNS[1], SPAWNS[8]]

func make_reinforcements() -> Node:
	var director := super.make_reinforcements()
	director.spawn_points = SPAWNS.duplicate()
	director.max_range = 25.0
	director.interval = 6.5
	return director

func enemy_profile(species: StringName) -> Profile:
	return DEMON if species == &"Demon" else GHOST

func _unhandled_key_input(event: InputEvent) -> void:
	if event is InputEventKey and event.physical_keycode not in [KEY_F1, KEY_F2, KEY_F3, KEY_F4]:
		super._unhandled_key_input(event)

func world_point(point: Vector2) -> Vector3:
	return Vector3(point.x, clampf((-point.y - 30.0) * .2, 0.0, .8), point.y)


