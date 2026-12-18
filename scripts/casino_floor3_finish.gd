extends RefCounted
## Optional decorative layer in the observatory only. All dimensions are metres.
## The wheel, chip tray and printed betting cloth are a still life, not a round result.
## Sky-window profiles, table joinery and instrument are original procedural geometry.

const WHEEL := Vector3(-0.26, 0, 0)
const POCKETS := 37
const STEPS := 74
const WHEEL_ORDER := [0,32,15,19,4,21,2,25,17,34,6,27,13,36,11,30,8,23,10,5,24,16,33,1,20,14,31,9,22,18,29,7,28,12,35,3,26]
# Original engraved single-stroke numerals on a five-by-five drafting grid.
const DIGITS := [
	[1,3,9,19,23,21,15,5,1],[5,2,22,-1,20,24],[5,1,3,9,13,20,24],[0,3,9,13,11,-1,13,19,23,21,15],
	[3,15,19,-1,3,23],[4,0,10,13,19,23,20],[3,1,5,15,21,23,19,14,13,10],[0,4,12,21],
	[1,3,9,13,11,5,1,-1,11,15,21,23,19,13],[14,11,5,1,3,9,19,23,21]]

static func build(a: Node3D) -> void:
	_window_lenses(a)
	_horizon_cradle(a)
	_turn_wheel(a)
	_betting_cloth(a)
	_derby_tack(a)

static func _window_lenses(a: Node3D) -> void:
	# Three wide structural heads, not seven more picture frames. The centre
	# remains open to the constellation; inner copper reveals catch grazing light.
	for bay in [Vector3(-10.365, 4.105, 1.33), Vector3(0, 6.22, 1.72), Vector3(10.365, 4.105, 1.33)]:
		var x: float = bay.x
		var half_width: float = bay.y
		for i in 16:
			var t := PI * i / 16.0
			var next := PI * (i + 1) / 16.0
			var p := Vector3(x + half_width * cos(t), 4.38 + bay.z * sin(t), -17.14)
			var q := Vector3(x + half_width * cos(next), 4.38 + bay.z * sin(next), -17.14)
			_profile_bar(a, p, q, 0.21, 0.38, "ink")
			_profile_bar(a, p + Vector3(0,-0.082,0.20), q + Vector3(0,-0.082,0.20), 0.035, 0.035, "gold")
	for x: float in [-14.47, -6.22, 6.22, 14.47]:
		a._box(Vector3(x, 2.76, -17.14), Vector3(0.26, 3.34, 0.38), "ink")
		a._box(Vector3(x, 4.34, -17.13), Vector3(0.39, 0.16, 0.44), "slate")
		a._box(Vector3(x, 1.19, -17.14), Vector3(0.38, 0.19, 0.44), "slate")
		a._box(Vector3(x, 2.74, -16.939), Vector3(0.046, 3.05, 0.021), "copper")
	# Continuous matching sill and kicker. No openings, doors or games on the rear wall.
	a._box(Vector3(0, 1.028, -17.13), Vector3(29.44, 0.14, 0.52), "slate")
	a._box(Vector3(0, 0.66, -17.20), Vector3(29.32, 0.64, 0.32), "night")
	a._collision(Vector3(0, 0.54, -17.39), Vector3(29.44, 1.08, 0.98), "GalleryWindowSill")

static func _profile_bar(a: Node3D, p: Vector3, q: Vector3, width: float, depth: float, color: String) -> void:
	var d := q - p
	a._draw("box", color, (p + q) * 0.5, Vector3(width, d.length() + 0.008, depth), Basis(Quaternion(Vector3.UP, d.normalized())))

static func _horizon_cradle(a: Node3D) -> void:
	# The existing rotating meridian rings sit in a stationary horizon collar on
	# four bowed feet. Only the four cardinal index plates are picked out in brass.
	var center := Vector3(-6.2, 2.27, -4.4)
	var hoop := TorusMesh.new()
	hoop.inner_radius = 1.254
	hoop.outer_radius = 1.335
	hoop.rings = 48
	hoop.ring_segments = 8
	var rim := MeshInstance3D.new()
	rim.name = "MeridianHorizon"
	rim.mesh = hoop
	rim.position = center
	rim.material_override = a._material("gold")
	a._stage.add_child(rim)
	for i in 4:
		var angle := i * PI * 0.5 + PI * 0.25
		var out := Vector3(sin(angle), 0, cos(angle))
		var ankle := center + out * 0.44 - Vector3.UP * 1.1
		var knee := center + out * 1.04 - Vector3.UP * 0.85
		var shoulder := center + out * 1.255 - Vector3.UP * 0.36
		var cup := center + out * 1.29
		a._beam(ankle, knee, 0.093, "wood")
		a._beam(knee, shoulder, 0.083, "wood")
		a._beam(shoulder, cup, 0.073, "wood")
		a._round(cup, Vector3(0.142,0.127,0.142), "gilt", "oct")
		a._round(ankle, Vector3(0.16,0.078,0.16), "gold", "oct")

static func _turn_wheel(a: Node3D) -> void:
	# Turned cross-section: inner cone, sloping ball track, rolled lip, skirt and
	# bead. The thin single-zero wedges are true sectors and cannot intersect.
	var finish := StandardMaterial3D.new()
	finish.vertex_color_use_as_albedo = true
	finish.roughness = 0.40
	finish.metallic = 0.20
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	st.set_material(finish)
	# (radius, height), inside out; profile normals follow that same order.
	var profile := [
		Vector2(0.078,1.465), Vector2(0.13,1.461), Vector2(0.15,1.448),
		Vector2(0.31,1.427), Vector2(0.35,1.417), Vector2(0.462,1.382),
		Vector2(0.471,1.382), Vector2(0.478,1.378)]
	var coat := ["b8925b","485867","293841","9c805c","3b4b55","b29672","4a473f"]
	_lathe(st, profile, coat)
	for j in POCKETS:
		var tint := Color("408873") if j == 0 else (Color("9f4546") if j % 2 == 1 else Color("293641"))
		var angle := j * TAU / POCKETS
		var half := PI / POCKETS
		_strip(st, Vector2(0.478,1.379), Vector2(0.716,1.384), angle - half, angle - half + 0.010, Color("ad9066"))
		_strip(st, Vector2(0.478,1.379), Vector2(0.716,1.384), angle - half + 0.010, angle, tint)
		_strip(st, Vector2(0.478,1.379), Vector2(0.716,1.384), angle, angle + half, tint)
		_pocket_number(st, WHEEL_ORDER[j], angle)
	# At standing eye height a high cylindrical shell hides the pockets. A lower
	# rolled lip and contracting base expose the dial without tilting the table.
	_lathe(st, [Vector2(0.716,1.384),Vector2(0.731,1.394),Vector2(0.746,1.391),
			Vector2(0.798,1.398),Vector2(0.832,1.405),Vector2(0.852,1.409),
			Vector2(0.868,1.403),Vector2(0.877,1.390),Vector2(0.866,1.338),
			Vector2(0.858,1.333),Vector2(0.853,1.325),Vector2(0.849,1.321),
			Vector2(0.819,1.207),Vector2(0.815,1.195),Vector2(0.797,1.186),
			Vector2(0.789,1.181),Vector2(0.779,1.145)],
			["806e5b","ad976c","526070","384955","baa578","aa8d65","7b624e",
			"654a45","886553","ad926d","795e4e","594443","876c53","ae9468","6e594c","433a38"])
	a._round(WHEEL + Vector3.UP * 1.146, Vector3(1.56,0.010,1.56), "ink")
	st.index()
	var turned := MeshInstance3D.new()
	turned.name = "TurnedSingleZeroWheel"
	turned.mesh = st.commit()
	turned.position = WHEEL
	a._stage.add_child(turned)
	# Two balanced spindle arms and four turned handles, fixed to the original hub.
	for j in 4:
		var dir := Vector3(sin(j*PI/2.0+0.35), 0, cos(j*PI/2.0+0.35))
		var stem := WHEEL + Vector3.UP * 1.478
		a._beam(stem + dir*0.041, stem + dir*0.138, 0.036, "gold")
		a._round(stem+dir*0.134, Vector3.ONE*0.053, "gilt", "orb")

static func _pocket_number(st: SurfaceTool, number: int, angle: float) -> void:
	var outward := Vector3(sin(angle), 0, cos(angle))
	var across := Vector3(cos(angle), 0, -sin(angle))
	var center := outward * 0.626 + Vector3.UP * 1.386
	var label := str(number)
	st.set_color(Color("d9cdb7").srgb_to_linear())
	st.set_normal(Vector3.UP)
	for i in label.length():
		var cursor := -1
		var anchor := center + across * (i - (label.length()-1)*0.5) * 0.036
		for index: int in DIGITS[int(label[i])]:
			if index != -1 and cursor != -1:
				var p := anchor + across * ((cursor % 5)-2)*0.0062 + outward * (floori(cursor/5.0)-2)*0.013
				var q := anchor + across * ((index % 5)-2)*0.0062 + outward * (floori(index/5.0)-2)*0.013
				var side := Vector3(-(q-p).z,0,(q-p).x).normalized() * 0.0028
				for v in [p-side,q-side,q+side,p-side,q+side,p+side]:
					st.add_vertex(v)
			cursor = index

static func _lathe(st: SurfaceTool, profile: Array, colors: Array) -> void:
	for j in colors.size():
		var tint := Color(String(colors[j]))
		for i in STEPS:
			_strip(st, profile[j], profile[j+1], TAU*i/STEPS, TAU*(i+1)/STEPS, tint)

static func _strip(st: SurfaceTool, inside: Vector2, outside: Vector2, t0: float, t1: float, tint: Color) -> void:
	var edge := outside - inside
	var d0 := Vector3(sin(t0), 0, cos(t0))
	var d1 := Vector3(sin(t1), 0, cos(t1))
	var radial_normal := Vector2(-edge.y, edge.x).normalized()
	var n0 := d0 * radial_normal.x + Vector3.UP * radial_normal.y
	var n1 := d1 * radial_normal.x + Vector3.UP * radial_normal.y
	var i0 := d0 * inside.x + Vector3.UP * inside.y
	var i1 := d1 * inside.x + Vector3.UP * inside.y
	var o0 := d0 * outside.x + Vector3.UP * outside.y
	var o1 := d1 * outside.x + Vector3.UP * outside.y
	# Godot's front faces are clockwise; smooth radially, hard across turned shoulders.
	st.set_color(tint.srgb_to_linear())
	st.set_normal(n0); st.add_vertex(i0)
	st.set_normal(n1); st.add_vertex(i1)
	st.set_normal(n1); st.add_vertex(o1)
	st.set_normal(n0); st.add_vertex(i0)
	st.set_normal(n1); st.add_vertex(o1)
	st.set_normal(n0); st.add_vertex(o0)

static func _betting_cloth(a: Node3D) -> void:
	# One fixed navy work surface: the three red/black/zero inlays echo actual
	# legal choices. The ivory return ball is parked in a tray, not in a pocket.
	var middle := Vector3(1.14, 1.153, 0.11)
	a._box(middle, Vector3(0.90,0.013,0.71), "slate")
	for s: float in [-1.0,1.0]:
		a._box(middle + Vector3(s*0.447,0.011,0), Vector3(0.016,0.008,0.72), "gold")
		a._box(middle + Vector3(0,0.011,s*0.35), Vector3(0.90,0.008,0.015), "gold")
	for j in 3:
		var c := middle + Vector3((j-1)*0.281, 0.015, 0.026)
		var field: String = ["red","ink","jade"][j]
		a._box(c, Vector3(0.224,0.009,0.457), field)
		if j < 2:
			a._box(c + Vector3.UP*0.007, Vector3(0.092,0.006,0.092), "paper", PI/4)
		else:
			a._round(c + Vector3.UP*0.007, Vector3(0.10,0.008,0.14), "paper")
			a._round(c + Vector3.UP*0.014, Vector3(0.062,0.006,0.101), "jade")
	var rest := Vector3(0.64, 1.162, -0.62)
	a._box(rest, Vector3(0.28,0.040,0.17), "wood")
	a._box(rest+Vector3.UP*0.018, Vector3(0.23,0.012,0.122), "night")
	a._round(rest + Vector3(0.060,0.053,0), Vector3.ONE*0.065, "ivory", "orb")

static func _derby_tack(a: Node3D) -> void:
	# All three remain their authored lane colours. The cut of a saddle and the
	# silhouette of a mane read at eye height before any miniature details do.
	for lane in 3:
		var c := Vector3(6.5-0.97+lane*0.76, 1.19, -3.0-0.48+lane*0.48)
		var leather: String = ["wood", "deepwine", "wood"][lane]
		var cloth: String = ["mint", "rose", "stone"][lane]
		a._round(c + Vector3(-0.017,0.334,0), Vector3(0.167,0.035,0.156), cloth, "orb")
		a._round(c + Vector3(-0.021,0.353,0), Vector3(0.132,0.050,0.125), leather, "orb")
		a._beam(c+Vector3(0.032,0.316,0),c+Vector3(0.083,0.394,0),0.049,leather)
		a._beam(c+Vector3(0.083,0.394,0),c+Vector3(0.131,0.449,0),0.052,leather)
		a._beam(c+Vector3(0.131,0.449,0),c+Vector3(0.188,0.453,0),0.049,leather)
		# A fitted strap, not a second coplanar muzzle: its polygon stays outside
		# the head even at the midpoints when seen at a low, grazing view angle.
		var nose_center := c+Vector3(0.266,0.410,0)
		for j in 12:
			var p0 := nose_center + Vector3(0,cos(j*TAU/12.0),sin(j*TAU/12.0))*0.051
			var p1 := nose_center + Vector3(0,cos((j+1)*TAU/12.0),sin((j+1)*TAU/12.0))*0.051
			a._beam(p0,p1,0.010,leather)
		for s: float in [-1.0, 1.0]:
			a._box(c+Vector3(-0.020,0.306,s*0.066),Vector3(0.127,0.058,0.014),cloth)
			var hand := c+Vector3(0.036,0.343,s*0.057)
			var low := c+Vector3(0.143,0.324,s*0.054)
			var bit := c+Vector3(0.261,0.400,s*0.046)
			a._beam(hand,low,0.010,leather)
			a._beam(low,bit,0.010,leather)
			a._round(bit, Vector3.ONE*0.016, "gold", "orb")