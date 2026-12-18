extends RefCounted
## Metric, static details for two already playable table stations. Nothing in
## this layer handles input, scores, collision, or station placement.

const PORCELAIN_PROFILE := [
	Vector2(.000, 0.), Vector2(.068, 0.), Vector2(.078, .008),
	Vector2(.078, .016), Vector2(.067, .022), Vector2(.043, .025),
	Vector2(.040, .036), Vector2(.052, .049), Vector2(.051, .060),
	Vector2(.036, .073), Vector2(.012, .078), Vector2(.000, .078),
]
const PORCELAIN_GLAZES := [
	"bfae88", "dad0af", "d2bc82", "e0d5b7", "dbd1b1",
	"e7d7b2", "eae2ce", "eee4ca", "e8dbbf", "e5d8bb", "e4d4ab",
]
const DRUM_PROFILE := [
	Vector2(.000, 0.), Vector2(.068, 0.), Vector2(.082, .012),
	Vector2(.081, .036), Vector2(.069, .049), Vector2(.067, .062),
	Vector2(.057, .067), Vector2(.049, .059), Vector2(.000, .059),
]
const DRUM_FINISH := [
	"4e4140", "59483f", "785a42", "9d774b", "675342", "d3af72",
	"ad8656", "353c46",
]

static func build(a: Node3D, floor_number: int) -> void:
	match floor_number:
		2: _porcelain_grips(a)
		3: _derby_gantry(a)

static func _porcelain_grips(a: Node3D) -> void:
	# Matching small white ceramic grips, not unique tells in the shell game.
	# Ground height sits on each existing 0.19 m blue collar; all three use
	# exactly the same model, orientation and materials.
	var mesh := _turn_profile(PORCELAIN_PROFILE, PORCELAIN_GLAZES, 20, .43, .04)
	var caps := MultiMesh.new()
	caps.transform_format = MultiMesh.TRANSFORM_3D
	caps.mesh = mesh
	caps.instance_count = 3
	for j in caps.instance_count:
		caps.set_instance_transform(j, Transform3D(Basis.IDENTITY, Vector3(5.83 + .67 * j, 1.580, -2.97)))
	var renderer := MultiMeshInstance3D.new()
	renderer.name = "PorcelainGripCaps"
	renderer.multimesh = caps
	a._stage.add_child(renderer)

static func _derby_gantry(a: Node3D) -> void:
	# Scale finish scaffold, with the feet on the existing hardwood case.
	# The three tracks and original checker flags remain open under the arch.
	var p := Vector3(7.64, 1.177, -3.0)
	for side: float in [-1., 1.]:
		var end := p + Vector3(0, 0, side * .738)
		a._box(end + Vector3(.031, .016, 0), Vector3(.235, .032, .102), "wood")
		a._box(end + Vector3(.031, .041, 0), Vector3(.177, .023, .080), "gold")
		for x: float in [-.025, .084]:
			a._beam(end + Vector3(x, .043, 0), end + Vector3(x, .487, 0), .037, "copper", "box")
			a._round(end + Vector3(x, .055, 0), Vector3(.065, .028, .065), "gilt", "oct")
			a._beam(end + Vector3(x, .295, 0), end + Vector3(x, .433, -side * .251), .022, "gold", "box")
		a._beam(end + Vector3(-.025, .295, .009), end + Vector3(.084, .440, .009), .023, "wood", "box")
	for b in 12:
		var u0 := -1.0 + 2.0 * b / 12.0
		var u1 := -1.0 + 2.0 * (b + 1) / 12.0
		var lo := _arc(p, u0)
		var hi := _arc(p, u1)
		for x: float in [-.025, .084]:
			var off := Vector3.RIGHT * x
			a._beam(lo + off, hi + off, .031, "copper", "box")
			a._beam(lo + off + Vector3.UP * .055, hi + off + Vector3.UP * .055, .021, "gilt", "box")
		if b % 2 == 0:
			a._beam(lo + Vector3(-.025, .054, 0), lo + Vector3(.084, .052, 0), .021, "gold", "box")
			a._beam(lo + Vector3(.084, .053, 0), hi + Vector3(.084, 0, 0), .014, "gold", "box")
	var stem := p + Vector3(.092, .430, .720)
	a._beam(stem + Vector3(-.073, -.035, 0), stem + Vector3(.014, .029, 0), .031, "gold", "box")
	var front := stem + Vector3(.042, .068, .015)
	var drum := MeshInstance3D.new()
	drum.name = "DerbyTimingDrum"
	drum.mesh = _turn_profile(DRUM_PROFILE, DRUM_FINISH, 24, .34, .48)
	drum.transform = Transform3D(Basis(Vector3.RIGHT, PI * .5), front)
	a._stage.add_child(drum)
	# Fixed hand and graduation marks are built in, never a live score/readout.
	var clock := front + Vector3.BACK * .061
	for i in 8:
		var d := Vector3(cos(i * TAU / 8.0), sin(i * TAU / 8.0), 0)
		a._beam(clock + d * .045, clock + d * .051, .0049, "stone", "box")
	a._beam(clock, clock + Vector3(-.016, .027, 0), .0058, "gilt", "box")
	a._round(clock + Vector3.BACK * .003, Vector3(.015, .015, .009), "gilt", "orb")

static func _arc(p: Vector3, u: float) -> Vector3:
	return p + Vector3(0, .430 + .184 * sqrt(maxf(0.0, 1.0 - u*u)), u * .738)

static func _turn_profile(profile: Array, finishes: Array, cuts: int, roughness: float, metallic: float) -> ArrayMesh:
	# Clockwise winding as in Godot's mesh convention. Each bevel keeps its
	# normal and color; a single material preserves the original room lighting.
	var skin := StandardMaterial3D.new()
	skin.vertex_color_use_as_albedo = true
	skin.roughness = roughness
	skin.metallic = metallic
	var tool := SurfaceTool.new()
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	tool.set_material(skin)
	for ring in range(profile.size() - 1):
		var paint := Color(String(finishes[ring]))
		for cut in cuts:
			var angle0 := TAU * float(cut) / float(cuts)
			var angle1 := TAU * float(cut + 1) / float(cuts)
			var a := _turn_point(profile[ring], angle0)
			var b := _turn_point(profile[ring], angle1)
			var c := _turn_point(profile[ring + 1], angle1)
			var d := _turn_point(profile[ring + 1], angle0)
			_add_triangle(tool, a, b, c, paint)
			_add_triangle(tool, a, c, d, paint)
	return tool.commit()

static func _turn_point(profile_point: Vector2, angle: float) -> Vector3:
	return Vector3(profile_point.x * cos(angle), profile_point.y, profile_point.x * sin(angle))

static func _add_triangle(tool: SurfaceTool, a: Vector3, b: Vector3, c: Vector3, paint: Color) -> void:
	var face := (c - a).cross(b - a)
	if face.length_squared() < 0.000000000001:
		return
	for p in [a, b, c]:
		tool.set_normal(face.normalized())
		tool.set_color(paint)
		tool.add_vertex(p)
