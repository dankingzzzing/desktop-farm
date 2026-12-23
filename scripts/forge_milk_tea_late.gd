extends RefCounted
## Art-only milk tea evolution, local X rises from the guard; camera faces local +Z.
const CREAM = Color("fff0c4")
const MILK = Color("ffe1a0")
const HONEY = Color("ffb443")
const AMBER = Color("c85c0e")
const PEARL = Color("41201e")
const LILAC = Color("b94de7")
const PINK = Color("ff83e3")

class Ornament extends Node3D:
	var age: float = 0.0
	var rest: Vector3
	var rate: float = 1.0
	var travel: float = 0.0
	var twirl: float = 0.0
	var phase: float = 0.0

	func _ready() -> void:
		rest = position

	func _process(delta: float) -> void:
		age += delta
		rotation.z += twirl * delta
		var wave: float = age * rate + phase
		position = rest + Vector3(sin(wave) * travel, cos(wave) * travel * 0.65, 0.0)

static func build(root: Node3D, level: int) -> void:
	match level:
		21:
			_funnel(root)
		24:
			_eddy(root)
		27:
			_atom(root)
		_:
			_void(root)

static func _material(c: Color, shine: float = 0.0) -> StandardMaterial3D:
	var mat := StandardMaterial3D.new()
	mat.albedo_color = c
	mat.roughness = 0.43
	mat.metallic_specular = 0.29
	mat.cull_mode = BaseMaterial3D.CULL_DISABLED
	if shine > 0.0:
		mat.emission_enabled = true
		mat.emission = c
		mat.emission_energy_multiplier = shine
	return mat

static func _mesh(root: Node3D, geometry: Mesh, label: String, pos: Vector3, mat: Material) -> MeshInstance3D:
	var inst := MeshInstance3D.new()
	inst.name = label
	inst.mesh = geometry
	inst.material_override = mat
	inst.position = pos
	inst.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	root.add_child(inst)
	return inst

static func _mover(root: Node3D, at: Vector3, spin: float, bob: float, phase: float = 0.0) -> Ornament:
	var o := Ornament.new()
	o.position = at
	o.twirl = spin
	o.travel = bob
	o.phase = phase
	root.add_child(o)
	return o

static func _ribbon(root: Node3D, path: PackedVector3Array, widths: PackedFloat32Array, color: Color, light: float = 0.0) -> void:
	var mat := _material(Color("e0cbbf"), light)
	mat.vertex_color_use_as_albedo = true
	mat.vertex_color_is_srgb = true
	if light > 0.0:
		mat.emission = color
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	st.set_smooth_group(-1)
	var rows: Array[PackedVector3Array] = []
	for i in range(path.size()):
		var tangent: Vector3 = path[mini(i + 1, path.size() - 1)] - path[maxi(i - 1, 0)]
		var side: Vector3 = Vector3(-tangent.y, tangent.x, 0.0).normalized()
		if side.length_squared() < 0.01:
			side = Vector3.RIGHT
		var w: float = widths[i]
		rows.append(PackedVector3Array([path[i] - side * w, path[i] + Vector3(0, 0, w * 0.32), path[i] + side * w,
			path[i] - Vector3(0, 0, w * 0.27)]))
	for i in range(rows.size() - 1):
		for s in range(4):
			var k: int = (s + 1) % 4
			var tint: Color = color.lerp(Color.WHITE, 0.14 if s == 0 else 0.0)
			if s > 1:
				tint = tint.darkened(0.19)
			if (i % 3) == 1:
				tint = tint.lightened(0.08)
			_tri(st, rows[i][s], rows[i + 1][s], rows[i + 1][k], tint)
			_tri(st, rows[i][s], rows[i + 1][k], rows[i][k], tint.darkened(0.065))
	st.generate_normals()
	_mesh(root, st.commit(), "FacetedTeaRibbon", Vector3.ZERO, mat)

static func _tri(st: SurfaceTool, a: Vector3, b: Vector3, c: Vector3, tint: Color) -> void:
	st.set_color(tint)
	st.add_vertex(a)
	st.add_vertex(b)
	st.add_vertex(c)

static func _orb(root: Node3D, at: Vector3, radius: float, color: Color = PEARL, shine: float = 0.0) -> MeshInstance3D:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	st.set_smooth_group(-1)
	for i in range(6):
		var a: float = PI * float(i) / 6.0
		var b: float = PI * float(i + 1) / 6.0
		for j in range(12):
			var u: float = TAU * float(j) / 12.0
			var v: float = TAU * float(j + 1) / 12.0
			var shift: float = TAU / 24.0 if i % 2 else 0.0
			var other: float = TAU / 24.0 - shift
			var p0: Vector3 = _sphere_point(radius, a, u + shift)
			var p1: Vector3 = _sphere_point(radius, a, v + shift)
			var p2: Vector3 = _sphere_point(radius, b, u + other)
			var p3: Vector3 = _sphere_point(radius, b, v + other)
			var tint: Color = color.lightened(0.037 * pow(sin(float(i * 13 + j * 35)), 2.0))
			tint = color if color.r < 0.05 else tint
			if i > 0:
				_tri(st, p0, p1, p2, tint)
			if i < 5:
				_tri(st, p1, p3, p2, tint.darkened(0.06))
	st.generate_normals()
	var mat := _material(Color.WHITE, shine)
	mat.vertex_color_use_as_albedo = true
	mat.vertex_color_is_srgb = true
	return _mesh(root, st.commit(), "TeaPearl", at, mat)

static func _sphere_point(r: float, latitude: float, longitude: float) -> Vector3:
	return Vector3(cos(latitude), sin(latitude) * cos(longitude), sin(latitude) * sin(longitude)) * r

static func _chin(root: Node3D, to: Vector3, w: float = 0.08) -> void:
	var p := PackedVector3Array()
	var ws := PackedFloat32Array()
	for j in range(14):
		var f: float = float(j) / 13.0
		p.append(to * f + Vector3(0.0, sin(f * PI) * 0.055, 0.0))
		ws.append(0.022 + w * sin(f * PI * 0.75))
	_ribbon(root, p, ws, AMBER)
	for j in range(p.size()):
		p[j] += Vector3(0.0, -0.019, 0.024)
		ws[j] *= 0.57
	_ribbon(root, p, ws, CREAM)

static func _straw(root: Node3D, at: Vector3, length: float, tilt: float) -> void:
	var anchor := Node3D.new()
	anchor.position = at
	anchor.rotation.z = tilt
	root.add_child(anchor)
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	st.set_smooth_group(-1)
	const SIDES: int = 10
	const BANDS: int = 7
	var r: float = length * 0.125
	for band in range(BANDS):
		for step in range(SIDES):
			var a: float = TAU * float(step) / SIDES
			var b: float = TAU * float(step + 1) / SIDES
			var t0: float = length * (float(band) / BANDS - 0.5)
			var t1: float = t0 + length / BANDS
			var offset: float = sin(a) * length * 0.055 * sin(PI * float(band) / BANDS)
			var next: float = sin(b) * length * 0.055 * sin(PI * float(band) / BANDS)
			var offset1: float = sin(a) * length * 0.055 * sin(PI * float(band + 1) / BANDS)
			var next1: float = sin(b) * length * 0.055 * sin(PI * float(band + 1) / BANDS)
			var v0 := Vector3(t0 + offset, cos(a) * r, sin(a) * r)
			var v1 := Vector3(t0 + next, cos(b) * r, sin(b) * r)
			var v2 := Vector3(t1 + offset1, cos(a) * r, sin(a) * r)
			var v3 := Vector3(t1 + next1, cos(b) * r, sin(b) * r)
			var c := Color("197962") if band % 2 == 0 else Color("e9e0a5")
			_tri(st, v0, v1, v2, c)
			_tri(st, v1, v3, v2, c)
			if band == BANDS - 1:
				var u0 := Vector3(v2.x, v2.y * 0.68, v2.z * 0.68)
				var u1 := Vector3(v3.x, v3.y * 0.68, v3.z * 0.68)
				_tri(st, v2, v3, u0, Color("89baa0"))
				_tri(st, v3, u1, u0, Color("89baa0"))
				_tri(st, u0, u1, Vector3(t1 - r * 0.4, 0, 0), Color("183d2c"))
	st.generate_normals()
	var mat := _material(Color.WHITE)
	mat.vertex_color_use_as_albedo = true
	mat.vertex_color_is_srgb = true
	_mesh(anchor, st.commit(), "MintPaperStraw", Vector3.ZERO, mat)

static func _drop(root: Node3D, at: Vector3, size: float, color: Color, tilt: float = 0.0) -> void:
	var obj: MeshInstance3D = _orb(root, at, size, color)
	obj.scale = Vector3(1.56, 0.73, 0.60)
	obj.rotation.z = tilt

static func _tea_float(root: Node3D, center: Vector3, rx: float, ry: float, phase: float, n: int, pearl_scale: float) -> void:
	for i in range(n):
		var a: float = phase + TAU * float(i) / float(n)
		var jitter: float = 1.0 + 0.075 * sin(i * 9.2)
		var spot := center + Vector3(rx * cos(a) * jitter, ry * sin(a) * jitter, 0.07 + 0.11 * sin(a * 1.7))
		var motor: Ornament = _mover(root, spot, -0.10, 0.014, a)
		if i % 3 == 0:
			_orb(motor, Vector3.ZERO, (0.026 + 0.011 * pow(sin(i * 1.9), 2.0)) * pearl_scale)
		else:
			_drop(motor, Vector3.ZERO, 0.017 + 0.008 * pow(sin(i * 2.9), 2.0), HONEY if i % 2 else CREAM, a + 1.57)

static func _funnel(root: Node3D) -> void:
	var form: Ornament = _mover(root, Vector3.ZERO, 0.0, 0.008)
	for band in range(3):
		var path := PackedVector3Array()
		var widths := PackedFloat32Array()
		for i in range(67):
			var f: float = float(i) / 66.0
			var a: float = f * TAU * 3.10 + TAU * float(band) / 3.0
			var r: float = 0.025 + pow(f, 1.35) * 0.53
			path.append(Vector3(0.02 + 1.03 * f + r * 0.25 * sin(a), r * cos(a), r * sin(a) * 0.57))
			widths.append((0.016 + 0.061 * pow(f, 0.72)) * (0.48 + 0.52 * sin(f * PI * 0.75)))
		_ribbon(form, path, widths, [CREAM, HONEY, AMBER][band])
	_straw(form, Vector3(1.088, -0.26, 0.376), 0.45, -0.37)
	_orb(form, Vector3(1.065, 0.075, 0.303), 0.077)
	_orb(form, Vector3(0.77, -0.22, 0.23), 0.063)
	_orb(form, Vector3(0.53, 0.115, 0.135), 0.045)
	_tea_float(root, Vector3(0.70, 0.0, 0.05), 0.51, 0.56, 0.20, 17, 1.15)

static func _eddy(root: Node3D) -> void:
	var center := Vector3(0.72, 0, 0)
	_chin(root, Vector3(0.33, 0, 0), 0.081)
	var wheel: Ornament = _mover(root, center, 0.16, 0.005)
	for j in range(6):
		var path := PackedVector3Array()
		var widths := PackedFloat32Array()
		for i in range(32):
			var f: float = float(i) / 31.0
			var a: float = f * 3.3 + TAU * float(j) / 6.0
			var r: float = 0.13 + 0.47 * pow(f, 0.92)
			path.append(Vector3(cos(a) * r, sin(a) * r, 0.13 * (1.0 - f) + 0.048 * sin(f * PI) - 0.07 * f))
			widths.append(0.012 + 0.073 * pow(sin(f * PI), 0.65))
		_ribbon(wheel, path, widths, [CREAM, HONEY, MILK, AMBER, CREAM, HONEY][j])
	_orb(wheel, Vector3(0, 0, 0.164), 0.183)
	for j in range(7):
		var a: float = TAU * j / 7.0 + 0.22
		_orb(wheel, Vector3(cos(a) * 0.50, sin(a) * 0.50, 0.057), 0.047 + 0.008 * sin(j * 3.3))
	_tea_float(root, center, 0.635, 0.63, 0.36, 14, 0.95)

static func _ring(root: Node3D, radius: float, shallow: float, angle: float, breadth: float, col: Color, glow: float = 0.0, raise_z: float = 0.0) -> void:
	var path := PackedVector3Array()
	var widths := PackedFloat32Array()
	for j in range(53):
		var a: float = TAU * j / 52.0
		var v := Vector2(cos(a) * radius, sin(a) * radius * shallow).rotated(angle)
		path.append(Vector3(v.x, v.y, sin(a) * radius * 0.58 + raise_z))
		widths.append(breadth * (0.92 + 0.08 * sin(2.0 * a)))
	_ribbon(root, path, widths, col, glow)

static func _atom(root: Node3D) -> void:
	var center := Vector3(0.76, 0, 0.02)
	_chin(root, Vector3(0.44, 0, -0.13), 0.051)
	var atom: Ornament = _mover(root, center, -0.095, 0.012)
	for i in range(3):
		var ang: float = float(i) * PI / 3.0 + 0.06
		_ring(atom, 0.547, 0.34, ang, 0.035, HONEY)
		_ring(atom, 0.527, 0.335, ang, 0.011, CREAM, 0.10, 0.025)
	for i in range(3):
		var ang: float = TAU * float(i) / 3.0 + 0.14
		var pos := Vector3(cos(ang) * 0.47, sin(ang) * 0.46, 0.16 + 0.045 * sin(ang))
		var node: Ornament = _mover(atom, pos, 0.25, 0.009, ang)
		_orb(node, Vector3.ZERO, 0.158 if i else 0.176)
		_straw(atom, Vector3(cos(ang + 0.7) * 0.55, sin(ang + 0.7) * 0.51, 0.18), 0.175, 0.87 + ang)
	_spark(atom, Vector3(0.275, 0.27, 0.24), 0.052)
	_spark(atom, Vector3(-0.165, -0.18, 0.28), 0.044)
	_spark(atom, Vector3(-0.24, 0.46, 0.145), 0.033)
	_tea_float(root, center, 0.63, 0.62, 0.07, 13, 0.55)

static func _spark(root: Node3D, at: Vector3, height: float) -> void:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var tips := PackedVector3Array([Vector3(height, 0, 0), Vector3(0.15, 0.15, 0) * height,
		Vector3(0, height * 0.58, 0), Vector3(-0.15, 0.15, 0) * height,
		Vector3(-height, 0, 0), Vector3(-0.15, -0.15, 0) * height,
		Vector3(0, -height * 0.58, 0), Vector3(0.15, -0.15, 0) * height])
	for i in range(8):
		_tri(st, Vector3.ZERO, tips[i], tips[(i + 1) % 8], Color.WHITE)
	st.generate_normals()
	_mesh(root, st.commit(), "SugarNova", at, _material(PINK, 0.4))

static func _void(root: Node3D) -> void:
	var core := Vector3(0.77, 0.015, 0.0)
	_chin(root, Vector3(0.37, 0.0, -0.055), 0.09)
	var rift: Ornament = _mover(root, core, 0.12, 0.007)
	var disk: MeshInstance3D = _orb(rift, Vector3.ZERO, 0.425, Color("08030c"))
	disk.scale.z = 0.61
	disk.material_override.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	for n in range(6):
		var path := PackedVector3Array()
		var widths := PackedFloat32Array()
		for j in range(40):
			var f: float = float(j) / 39.0
			var a: float = n * TAU / 6.0 + f * 3.78
			var r: float = 0.408 + 0.19 * f
			path.append(Vector3(cos(a) * r, sin(a) * r, 0.035 - 0.125 * f))
			widths.append(0.013 + sin(f * PI) * (0.053 + 0.005 * n))
		_ribbon(rift, path, widths, LILAC if n % 2 == 0 else Color("622880"), 0.17)
	_ring(rift, 0.418, 1.0, 0.0, 0.019, PINK, 0.27, 0.004)
	var belt := Node3D.new()
	belt.position = core
	root.add_child(belt)
	# The disk is thick in depth, but the outer broad ellipse stays readable in the bench camera.
	_ring(belt, 0.728, 0.46, -1.05, 0.055, AMBER, 0.19, 0.02)
	_ring(belt, 0.716, 0.43, -1.05, 0.027, HONEY, 0.33, 0.04)
	_ring(belt, 0.756, 0.40, -1.05, 0.011, CREAM, 0.36, 0.05)
	_ring(belt, 0.686, 0.43, -1.05, 0.012, PINK, 0.32, 0.035)
	var snack: Ornament = _mover(root, Vector3(0.39, -0.46, 0.25), 0.0, 0.029, 0.94)
	snack.rotation.z = 0.50
	var tea := CylinderMesh.new()
	tea.height = 0.18
	tea.top_radius = 0.068
	tea.bottom_radius = 0.048
	tea.radial_segments = 11
	var cup := _mesh(snack, tea, "PocketBubbleTea", Vector3.ZERO, _material(HONEY))
	cup.rotate_z(-PI * 0.5)
	var lip := TorusMesh.new()
	lip.inner_radius = 0.059
	lip.outer_radius = 0.075
	lip.rings = 12
	lip.ring_segments = 6
	var lid := _mesh(snack, lip, "PocketCupLid", Vector3(0.09, 0, 0), _material(CREAM))
	lid.rotate_z(-PI * 0.5)
	_straw(snack, Vector3(0.132, -0.018, 0.0), 0.111, -0.14)
	for i in range(4):
		_orb(snack, Vector3(-0.056 + 0.024 * (i % 2), -0.033 + 0.022 * i, 0.047), 0.013)
	for i in range(7):
		var a: float = TAU * float(i) / 7.0 + 0.55
		_spark(rift, Vector3(cos(a) * 0.59, sin(a) * 0.55, 0.10), 0.020 + 0.018 * (i % 3))
	_tea_float(root, core, 0.635, 0.72, 0.14, 19, 1.02)

