extends RefCounted
## F2's enclosed card salon: a suspended timber-and-cloth ceiling inside the
## common shell. Only overhead fittings; original table, lift and routes stay put.

const WALNUT := Color("38272d")
const POLISHED := Color("65434a")
const BRASS := Color("b8865b")
const BRASS_LIGHT := Color("e4b584")
const VELVET := Color("74404e")
const VELVET_EDGE := Color("532d40")
const IVORY := Color("f7d8ab")

static func build(root: Node3D) -> void:
	var suite := Node3D.new()
	suite.name = "VelvetCardSuite"
	root.add_child(suite)

	# Stepped closed end sections and side wings bound an actual pocket of space.
	# The aperture reveals the original light and leaves its path to the table open.
	var fabric := _surface(0.91, 0.0)
	var wood := _surface(0.68, 0.0)
	var metal := _surface(0.51, 0.45)
	_barrel(fabric, 0.0, 4.42, 2.78, 1.73, 2.64, 4.062, -8, 8, VELVET)
	_barrel(fabric, 0.0, 4.42, 2.78, 1.73, -3.93, -2.00, -8, 8, VELVET)
	_barrel(fabric, 0.0, 4.42, 2.78, 1.73, -2.00, 2.64, -8, -4, VELVET)
	_barrel(fabric, 0.0, 4.42, 2.78, 1.73, -2.00, 2.64, 4, 8, VELVET)
	for z: float in [4.062, 2.64, -2.00, -3.93]:
		_rib(wood, metal, 0.0, 4.42, 2.78, 1.73, z, 0.12 if z == 4.062 else 0.092)
	for end: float in [-1.0, 1.0]:
		var side_x := end * 4.42
		_beam(wood, Vector3(side_x, 2.80, -3.93), Vector3(side_x, 2.80, 4.062), 0.20, WALNUT)
		_beam(metal, Vector3(side_x, 2.68, -3.88), Vector3(side_x, 2.68, 4.020), 0.030, BRASS)
		var lip := _barrel_point(0.0, 4.42, 2.78, 1.73, int(end * 4.0), 0.0)
		_beam(wood, lip + Vector3(0, 0, -2.0), lip + Vector3(0, 0, 2.64), 0.115, WALNUT)
		_beam(metal, lip + Vector3(0, -0.066, -1.99), lip + Vector3(0, -0.066, 2.63), 0.025, BRASS)
		for z: float in [3.73, -3.55]:
			_beam(metal, Vector3(side_x, 2.87, z), Vector3(side_x, 6.73, z), 0.052, BRASS)
			_mount(wood, metal, Vector3(side_x, 3.02, z), 0.25)
			_mount(wood, metal, Vector3(side_x, 6.64, z), 0.26)

	# The narrower bay is a shallow cloth canopy set back under the existing beam,
	# not an extra facade across the side-game entrance. Its eaves meet the side posts.
	var tea_color := Color("995e65")
	_barrel(fabric, 6.48, 2.52, 2.74, 0.42, -5.70, -1.02, -8, 8, tea_color)
	for z: float in [-1.02, -3.28, -5.70]:
		_rib(wood, metal, 6.48, 2.52, 2.74, 0.42, z, 0.071)
	for side: float in [-1.0, 1.0]:
		_beam(wood, Vector3(6.48 + side * 2.52, 2.74, -5.70), Vector3(6.48 + side * 2.52, 2.74, -0.82), 0.10, WALNUT)
		_beam(metal, Vector3(6.48 + side * 2.52, 2.67, -5.65), Vector3(6.48 + side * 2.52, 2.67, -1.03), 0.021, BRASS)
		_beam(wood, Vector3(6.48 + side * 2.52, 2.74, -5.70), Vector3(6.48 + side * 2.52, 3.41, -5.70), 0.07, WALNUT)
		# Twin furniture-scale milk-glass lamps illuminate the cups, not the whole hall.
		_fixture(suite, Vector3(6.48 + side * 1.22, 2.80, -2.10))

	# A small west-wing proscenium frames the existing piano without a new path
	# obstruction. Unlike the continuous card canopy this one has an open facade.
	_barrel(fabric, -6.85, 2.78, 3.77, 0.53, -7.68, -4.65, -8, 8, VELVET_EDGE)
	for z: float in [-4.65, -7.68]:
		_rib(wood, metal, -6.85, 2.78, 3.77, 0.53, z, 0.102)
	for side: float in [-1.0, 1.0]:
		var x := -6.85 + side * 2.78
		_beam(wood, Vector3(x, 3.77, -7.68), Vector3(x, 3.77, -4.65), 0.13, WALNUT)
		_beam(metal, Vector3(x, 3.85, -4.65), Vector3(x, 6.71, -4.65), 0.043, BRASS)
		_mount(wood, metal, Vector3(x, 6.62, -4.65), 0.19)
	_commit(suite, fabric, "PleatedCanopies")
	_commit(suite, wood, "SuspendedWalnutRibs")
	_commit(suite, metal, "BrassInlaysAndTies")

static func _surface(roughness: float, metallic: float) -> SurfaceTool:
	var result := SurfaceTool.new()
	result.begin(Mesh.PRIMITIVE_TRIANGLES)
	var mat := StandardMaterial3D.new()
	mat.vertex_color_use_as_albedo = true
	mat.vertex_color_is_srgb = true
	mat.roughness = roughness
	mat.metallic = metallic
	# The frame and textile must read when viewed from the adjoining rooms too.
	mat.cull_mode = BaseMaterial3D.CULL_DISABLED
	result.set_material(mat)
	return result

static func _commit(parent: Node3D, builder: SurfaceTool, label: String) -> void:
	var mesh := MeshInstance3D.new()
	mesh.name = label
	mesh.mesh = builder.commit()
	# The existing table key is deliberately aimed through the centre opening.
	# Avoid casting a hard lower roof shadow from the fake directional fill.
	mesh.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	parent.add_child(mesh)

static func _quad(builder: SurfaceTool, a: Vector3, b: Vector3, c: Vector3, d: Vector3, normal: Vector3, tint: Color) -> void:
	for p: Vector3 in [a, c, b, a, d, c]:
		builder.set_color(tint)
		builder.set_normal(normal)
		builder.add_vertex(p)

static func _barrel_point(center: float, width: float, spring: float, rise: float, i: int, z: float) -> Vector3:
	var phi := float(i) * PI / 16.0
	return Vector3(center + sin(phi) * width, spring + cos(phi) * rise, z)

static func _barrel(builder: SurfaceTool, center: float, width: float, spring: float, rise: float, z0: float, z1: float, lo: int, hi: int, tint: Color) -> void:
	for i in range(lo,hi):
		var a := _barrel_point(center, width, spring, rise, i, z0)
		var b := _barrel_point(center, width, spring, rise, i + 1, z0)
		var c := Vector3(b.x, b.y, z1)
		var d := Vector3(a.x, a.y, z1)
		var normal := Vector3(b.y - a.y, a.x - b.x, 0).normalized()
		var facet_color := tint.lerp(VELVET_EDGE, 0.18 if i % 2 == 0 else 0.03)
		_quad(builder, a, b, c, d, normal, facet_color)

static func _rib(wood: SurfaceTool, metal: SurfaceTool, center: float, width: float, spring: float, rise: float, z: float, thick: float) -> void:
	for i in range(-8, 8):
		var a := _barrel_point(center, width, spring, rise, i, z)
		var b := _barrel_point(center, width, spring, rise, i + 1, z)
		_beam(wood, a, b, thick, POLISHED)
		_beam(metal, a + Vector3(0, -0.63 * thick, 0.18 * thick), b + Vector3(0, -0.63 * thick, 0.18 * thick), thick * 0.17, BRASS)

static func _beam(builder: SurfaceTool, origin: Vector3, target: Vector3, width: float, color: Color) -> void:
	var along := target - origin
	var direction := along.normalized()
	var up := Vector3.UP if absf(direction.dot(Vector3.UP)) < 0.95 else Vector3.BACK
	var u := direction.cross(up).normalized() * width * 0.5
	var v := u.cross(direction).normalized() * width * 0.5
	var offsets: Array[Vector3] = [u+v, -u+v, -u-v, u-v]
	for i in 4:
		var j := (i + 1) % 4
		var norm := (offsets[i] + offsets[j]).normalized()
		_quad(builder, origin+offsets[i], origin+offsets[j], target+offsets[j], target+offsets[i], norm, color)
	_quad(builder, origin+offsets[3], origin+offsets[2], origin+offsets[1], origin+offsets[0], -direction, color)
	_quad(builder, target+offsets[0], target+offsets[1], target+offsets[2], target+offsets[3], direction, color)

static func _mount(wood: SurfaceTool, metal: SurfaceTool, at: Vector3, width: float) -> void:
	_beam(wood, at - Vector3.UP * 0.049, at + Vector3.UP * 0.049, width, WALNUT)
	_beam(metal, at - Vector3.UP * 0.066, at - Vector3.UP * 0.049, width * 0.78, BRASS_LIGHT)

static func _fixture(parent: Node3D, at: Vector3) -> void:
	var shade := MeshInstance3D.new()
	shade.name = "MilkGlassDrop"
	var shape := CylinderMesh.new()
	shape.radial_segments = 10
	shape.top_radius = 0.085
	shape.bottom_radius = 0.16
	shape.height = 0.19
	shade.mesh = shape
	var glass := StandardMaterial3D.new()
	glass.albedo_color = IVORY
	glass.emission_enabled = true
	glass.emission = IVORY
	glass.emission_energy_multiplier = 0.49
	glass.roughness = 0.83
	shade.material_override = glass
	shade.position = at
	shade.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	parent.add_child(shade)
	var light := OmniLight3D.new()
	light.name = "TeaTaskLight"
	light.position = at - Vector3.UP * 0.14
	light.light_color = Color("ffceac")
	light.light_energy = 0.53
	light.omni_range = 2.82
	light.omni_attenuation = 1.68
	parent.add_child(light)
