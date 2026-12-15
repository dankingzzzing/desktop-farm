extends Node3D

# Whitebox terrain is shared by the visible surfaces, collision and navigation bake.
const PROFILE := [Vector2(8, 0), Vector2(-22, 0), Vector2(-32, 0.8), Vector2(-46, 0.8), Vector2(-56, 1.8), Vector2(-84, 1.8)]
const ROAD := Color("#61716d")
const DIRT := Color("#879078")
const WALL := Color("#6d847f")
const METAL := Color("#647a89")
const CARGO := Color("#a17c54")
const TRIM := Color("#cfaa68")
const STONE := Color("#72856a")

var _materials: Dictionary = {}

func _ready() -> void:
	var edge := 24.0 if get_parent().get_parent().has_method("alert_level") else 18.0
	for index in PROFILE.size() - 1:
		var near_edge: Vector2 = PROFILE[index]
		var far_edge: Vector2 = PROFILE[index + 1]
		_strip(-edge, -4, near_edge, far_edge, DIRT)
		_strip(-4, 4, near_edge, far_edge, ROAD)
		_strip(4, edge, near_edge, far_edge, DIRT)
	for side in [-1.0, 1.0]:
		_box(Vector3(side * edge, 1.4, -38), Vector3(0.5, 5.6, 92), STONE)
	_box(Vector3(0, 1.2, 8), Vector3(edge * 2, 3.0, 0.45), STONE)
	_box(Vector3(0, 2.9, -84), Vector3(edge * 2, 3.0, 0.45), WALL)
	_build_parking()
	_build_road()
	_build_checkpost()
	_build_warehouse()
	_build_woodland()
	_build_fort()
	_build_elite()
	if edge > 18.0:
		_build_freight_yard()
	_sign("08  撤离点", Vector3(0, 0, -81), Color("#b4e6af"))
	for x in [-3.8, 3.8]:
		_prop(x, -80, Vector3(0.25, 2.4, 0.25), TRIM)
	_box(Vector3(0, 1.835, -80), Vector3(7.5, 0.045, 3.4), Color("#6c9375"), false)

static func ground_height(z: float) -> float:
	for index in PROFILE.size() - 1:
		var from: Vector2 = PROFILE[index]
		var to: Vector2 = PROFILE[index + 1]
		if z >= to.x:
			return lerpf(from.y, to.y, clampf(inverse_lerp(from.x, to.x, z), 0.0, 1.0))
	return PROFILE.back().y

func _build_parking() -> void:
	_sign("01  皮卡停靠区", Vector3(0, 0, -2), Color("#ffe6b6"))
	_prop(-7, 2.0, Vector3(2.2, 0.8, 4.2), METAL)
	_box(Vector3(-7, 1.18, 1.25), Vector3(1.95, 1.02, 1.8), WALL, false)
	for x in [-8.05, -5.95]:
		for z in [0.55, 3.25]:
			_box(Vector3(x, 0.35, z), Vector3(0.42, 0.74, 0.82), ROAD, false)
	for x in [7.5, 10.0, 12.5]:
		_box(Vector3(x, 0.022, 1.4), Vector3(0.12, 0.04, 5), TRIM, false)

func _build_road() -> void:
	_sign("02  荒废公路", Vector3(-3.5, 0, -7), Color("#ffe6b6"))
	for x in [-6.5, 5.6]:
		_prop(x, -11, Vector3(2.0, 0.8, 2.6), WALL)
	for z in [-6, -10, -14, -20]:
		_box(Vector3(0, ground_height(z) + 0.032, z), Vector3(0.12, 0.04, 1.7), TRIM, false)

func _build_checkpost() -> void:
	_sign("03  废弃检查站", Vector3(0, 0, -19.5), Color("#ffe6b6"))
	for side in [-1.0, 1.0]:
		_prop(side * 9, -22, Vector3(5.0, 3.2, 5.0), WALL)
		_box(Vector3(side * 9, 1.95, -19.48), Vector3(2.8, 0.85, 0.08), Color("#afbdad"), false)
		_prop(side * 3.9, -26, Vector3(1.5, 1.15, 2.2), CARGO)
		_prop(side * 7.2, -27.5, Vector3(2.0, 0.62, 0.56), METAL)

func _build_warehouse() -> void:
	_sign("04  旧货运仓库", Vector3(0, 0, -33), Color("#ffe6b6"))
	for x in [-9.7, 8.8]:
		_prop(x, -37.5, Vector3(0.6, 3.8, 9.0), METAL)
		_prop(x, -44.0, Vector3(0.6, 3.8, 2.4), METAL)
	for data in [Vector3(-4.9, 0, -38), Vector3(4.8, 0, -41), Vector3(-5.1, 0, -44)]:
		_prop(data.x, data.z, Vector3(3.7, 1.65, 2.0), CARGO)
	for x in [-8.2, 7.4]:
		for z in [-34.3, -43.4]:
			_prop(x, z, Vector3(0.45, 4.4, 0.45), TRIM)

func _build_woodland() -> void:
	_sign("05  林间支路 · 可选", Vector3(13.0, 0, -33.5), Color("#d5eca6"))
	for point in [Vector2(15.8,-31), Vector2(16.1,-37), Vector2(11.7,-39.4), Vector2(15.7,-43), Vector2(16.1,-46), Vector2(-15.8,-33), Vector2(-13.2,-37)]:
		_tree(point.x, point.y)
	_prop(12.0, -45, Vector3(1.15, 0.65, 1.3), STONE)

func _build_fort() -> void:
	_sign("06  古代防御设施", Vector3(0, 0, -50.1), Color("#ffe6b6"))
	for side in [-1.0, 1.0]:
		_prop(side * 7.5, -52.5, Vector3(4.5, 2.2, 2.4), WALL)
		_prop(side * 3.8, -58.6, Vector3(2.1, 1.7, 2.1), METAL)
		_prop(side * 11.6, -60.0, Vector3(3.8, 2.8, 3.2), WALL)
		_prop(side * 10.0, -54.7, Vector3(1.0, 1.1, 1.6), CARGO)
		_prop(side * 15.2, -55.5, Vector3(0.8, 3.9, 5.2), STONE)

func _build_elite() -> void:
	_sign("07  精英战区", Vector3(0, 0, -66), Color("#ffe6b6"))
	for side in [-1.0, 1.0]:
		_prop(side * 6.7, -70.7, Vector3(1.8, 2.7, 1.8), WALL)
		_prop(side * 11, -75, Vector3(4.0, 2.7, 2.4), STONE)
		_prop(side * 9.8, -67, Vector3(3.7, 1.45, 1.2), METAL)

func _tree(x: float, z: float) -> void:
	_prop(x, z, Vector3(0.65, 2.45, 0.65), CARGO)
	var top := MeshInstance3D.new()
	var foliage := CylinderMesh.new()
	foliage.radial_segments = 6
	foliage.top_radius = 0.1
	foliage.bottom_radius = 1.72
	foliage.height = 3.6
	top.mesh = foliage
	top.material_override = _material(Color("#567367"))
	top.position = Vector3(x, ground_height(z) + 3.27, z)
	add_child(top)

func _sign(caption: String, point: Vector3, ink: Color) -> void:
	var plaque := Label3D.new()
	plaque.text = caption
	plaque.font_size = 76
	plaque.outline_size = 14
	plaque.pixel_size = 0.007
	plaque.modulate = ink
	plaque.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	plaque.position = Vector3(point.x, ground_height(point.z) + 3.1, point.z)
	add_child(plaque)

func _prop(x: float, z: float, size: Vector3, paint: Color) -> void:
	_box(Vector3(x, ground_height(z) + size.y * 0.5 - 0.08, z), size, paint)

func _box(point: Vector3, size: Vector3, paint: Color, collides := true) -> void:
	var visual := MeshInstance3D.new()
	var cube := BoxMesh.new()
	cube.size = size
	visual.mesh = cube
	visual.material_override = _material(paint)
	visual.position = point
	add_child(visual)
	if collides:
		var collider := BoxShape3D.new()
		collider.size = size
		_collide(point, collider)

func _gateway(x: float, z: float, span: float, clearance: float, paint: Color) -> void:
	var ground := ground_height(z)
	for side in [-1.0, 1.0]:
		_box(Vector3(x + side * (span * 0.5 + 0.4), ground + clearance * 0.5, z),
			Vector3(0.8, clearance, 1.15), paint)
	_box(Vector3(x, ground + clearance + 0.32, z), Vector3(span + 1.6, 0.64, 1.3), paint)
	_box(Vector3(x, ground + clearance + 0.72, z), Vector3(1.15, 0.22, 1.45), TRIM, false)

# The same surfaces feed rendering, collision and the runtime navigation bake.
func _through_platform(x: float, z: float, width: float, length: float, rise: float, ramp: float, paint: Color) -> void:
	var near := z + length * 0.5
	var far := z - length * 0.5
	var left := x - width * 0.5
	var right := x + width * 0.5
	var top := ground_height(z) + rise
	_strip(left, right, Vector2(near + ramp, ground_height(near + ramp)), Vector2(near, top), paint)
	_strip(left, right, Vector2(near, top), Vector2(far, top), paint)
	_strip(left, right, Vector2(far, top), Vector2(far - ramp, ground_height(far - ramp)), paint)

func _strip(left: float, right: float, near_edge: Vector2, far_edge: Vector2, paint: Color) -> void:
	var a := Vector3(left, far_edge.y, far_edge.x)
	var b := Vector3(right, far_edge.y, far_edge.x)
	var c := Vector3(right, near_edge.y, near_edge.x)
	var d := Vector3(left, near_edge.y, near_edge.x)
	var builder := SurfaceTool.new()
	builder.begin(Mesh.PRIMITIVE_TRIANGLES)
	for vertex in [a, b, c, a, c, d]:
		builder.add_vertex(vertex)
	builder.generate_normals()
	var mesh := builder.commit()
	var visual := MeshInstance3D.new()
	visual.mesh = mesh
	visual.add_to_group(&"walkable_surface")
	visual.material_override = _material(paint)
	add_child(visual)
	_collide(Vector3.ZERO, mesh.create_trimesh_shape())

func _collide(point: Vector3, shape: Shape3D) -> void:
	var body := StaticBody3D.new()
	body.collision_mask = 0
	body.position = point
	var collider := CollisionShape3D.new()
	collider.shape = shape
	body.add_child(collider)
	add_child(body)

func _material(color: Color) -> StandardMaterial3D:
	if not _materials.has(color):
		var mat := StandardMaterial3D.new()
		mat.albedo_color = color
		mat.roughness = 0.89
		_materials[color] = mat
	return _materials[color]

func _build_freight_yard() -> void:
	for side in [-1.0, 1.0]:
		for z in [-15.0, -34.0, -54.0]:
			_cargo_unit(side * 20.0, z)
		for z in [-11.0, -31.0, -49.0, -65.0]:
			_box(Vector3(side * 21.8, ground_height(z) + 0.04, z), Vector3(0.17, 0.04, 2.1), TRIM, false)

func _cargo_unit(x: float, z: float) -> void:
	_prop(x, z, Vector3(2.8, 2.6, 5.0), CARGO)
	for offset in [-2.05, -1.05, 0.0, 1.05, 2.05]:
		_box(Vector3(x, ground_height(z) + 1.25, z + offset), Vector3(2.88, 2.38, 0.10), METAL, false)
