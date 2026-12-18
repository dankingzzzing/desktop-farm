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
	_architecture(a)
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

# Statement pieces are authored for this room's eight unequal sightlines.
# The specular rim, faceted plaster shell and flush stone inlay are separate
# surfaces; the player should read the hierarchy even with saturation removed.
static func _architecture(a: Node3D) -> void:
	var shell := SurfaceTool.new()
	shell.begin(Mesh.PRIMITIVE_TRIANGLES)
	var palette := PackedColorArray([Color("39465c"),Color("52627a"),Color("62718a"),Color("233348")])
	var plaster := Color("d4c4ac")
	var bronze := Color("b29970")
	for i in 8:
		var t0 := TAU*(i+0.5)/8.0
		var t1 := TAU*(i+1.5)/8.0
		var p := _vault_anchor(t0)
		var q := _vault_anchor(t1)
		# Shaped architrave over an open lancet instead of a rectangular rail.
		var n := (Vector3(0,0,-1.8)-(p+q)*0.5).normalized()
		for j in 12:
			var u := float(j)/12.0
			var v := float(j+1)/12.0
			var lo := p.lerp(q,u)+Vector3.UP*_spring(u)
			var hi := p.lerp(q,v)+Vector3.UP*_spring(v)
			var top_a := p.lerp(q,u)+Vector3.UP*4.99
			var top_b := p.lerp(q,v)+Vector3.UP*4.99
			_panel(shell,lo,hi,top_b,top_a,palette[3],n)
			_panel(shell,lo+n*0.06,hi+n*0.06,hi+n*0.06+Vector3.UP*0.103,lo+n*0.06+Vector3.UP*0.103,plaster,n)
			_panel(shell,lo+n*0.065+Vector3.UP*0.133,hi+n*0.065+Vector3.UP*0.133,hi+n*0.065+Vector3.UP*0.168,lo+n*0.065+Vector3.UP*0.168,bronze,n)
			_panel(shell,lo-n*0.20,hi-n*0.20,hi+n*0.07,lo+n*0.07,plaster,Vector3.DOWN)
			# Outer face also reads from the grand entrance and private bay.
			_panel(shell,lo-n*0.20,hi-n*0.20,top_b-n*0.20,top_a-n*0.20,Color("817968"),-n)
			_panel(shell,lo-n*0.21,hi-n*0.21,hi-n*0.21+Vector3.UP*0.16,lo-n*0.21+Vector3.UP*0.16,plaster,-n)
		for j in 3:
			var k0 := [0.0,0.18,0.56][j] as float
			var k1 := [0.18,0.56,1.0][j] as float
			_panel(shell,_vault_panel(p,q,0,k0),_vault_panel(p,q,1,k0),_vault_panel(p,q,1,k1),_vault_panel(p,q,0,k1),palette[1 if j==1 else 0],Vector3.DOWN)
		# Large recesses of navy stone, each outlined in a narrow strip of plaster.
		for col in 3:
			var left := (col+0.095)/3.0
			var right := (col+0.905)/3.0
			var ua := _vault_panel(p,q,left,0.21)-Vector3.UP*0.025
			var ub := _vault_panel(p,q,right,0.21)-Vector3.UP*0.025
			var uc := _vault_panel(p,q,right,0.79)-Vector3.UP*0.025
			var ud := _vault_panel(p,q,left,0.79)-Vector3.UP*0.025
			var cent := (ua+ub+uc+ud)*0.25
			_panel(shell,ua,ub,uc,ud,bronze,Vector3.DOWN)
			_panel(shell,ua.lerp(cent,.065)-Vector3.UP*.012,ub.lerp(cent,.065)-Vector3.UP*.012,uc.lerp(cent,.065)-Vector3.UP*.012,ud.lerp(cent,.065)-Vector3.UP*.012,palette[2 if col==1 else 0],Vector3.DOWN)
		# The substantial springing piers and octagonal fan ribs cast a readable silhouette.
		a._round(p+Vector3.UP*0.16,Vector3(1.0,.32,1.0),"slate","oct")
		a._round(p+Vector3.UP*0.37,Vector3(.83,.12,.83),"marble","oct")
		a._round(p+Vector3.UP*1.63,Vector3(.52,2.46,.52),"marble","oct")
		a._round(p+Vector3.UP*2.84,Vector3(.69,.22,.69),"stone","oct")
		a._round(p+Vector3.UP*3.00,Vector3(.86,.16,.86),"slate","oct")
		a._round(p+Vector3.UP*3.11,Vector3(.77,.10,.77),"gold","oct")
		a._round(p+Vector3.UP*3.29,Vector3(.97,.26,.97),"marble","oct")
		a._collision(p+Vector3.UP*1.68,Vector3(.82,3.36,.82),"VaultPier%02d"%(i+1))
		for j in 6:
			var k0 := float(j)/6.
			var k1 := float(j+1)/6.
			var ra := _vault_panel(p,q,0,k0)-Vector3.UP*.105
			var rb := _vault_panel(p,q,0,k1)-Vector3.UP*.105
			a._beam(ra,rb,.185,"ivory")
			a._beam(ra-Vector3.UP*.09,rb-Vector3.UP*.09,.047,"gold")
		a._beam(_vault_panel(p,q,0,1)-Vector3.UP*.045,_vault_panel(p,q,1,1)-Vector3.UP*.045,.15,"gold")
		a._beam(p+Vector3.UP*4.99,q+Vector3.UP*4.99,.16,"ivory")
	_emit_surface(a,shell,"MeridianFanVault",.72,.13)
	_inlaid_compass(a)
	_private_gallery(a)
	_chart_stand(a)

static func _vault_anchor(angle: float) -> Vector3:
	return Vector3(10.15*cos(angle),0,-1.80+10.10*sin(angle))

static func _spring(u: float) -> float:
	# Elliptical haunch; finite at either foot.
	return 3.31+1.28*sqrt(maxf(0.,1.-pow(2.*u-1.,2.)))

static func _vault_panel(p: Vector3,q: Vector3,u: float,v: float) -> Vector3:
	var c := Vector3(0,0,-1.80)
	return c+(p.lerp(q,u)-c)*lerpf(1.,.312,v)+Vector3.UP*(4.99+1.38*sin(PI*.5*v))

static func _tri(st: SurfaceTool,a: Vector3,b: Vector3,c: Vector3,col: Color,face: Vector3) -> void:
	var normal := (c-a).cross(b-a).normalized()
	if normal.length_squared()<.5:return
	st.set_color(col.srgb_to_linear())
	if normal.dot(face)<0.:
		st.set_normal(-normal)
		st.add_vertex(a);st.add_vertex(c);st.add_vertex(b)
	else:
		st.set_normal(normal)
		st.add_vertex(a);st.add_vertex(b);st.add_vertex(c)

static func _panel(st: SurfaceTool,a: Vector3,b: Vector3,c: Vector3,d: Vector3,col: Color,face: Vector3) -> void:
	_tri(st,a,b,c,col,face)
	_tri(st,a,c,d,col,face)

static func _emit_surface(a: Node3D,st: SurfaceTool,label: String,roughness: float,metal: float) -> void:
	var mat := StandardMaterial3D.new()
	mat.vertex_color_use_as_albedo=true
	mat.roughness=roughness
	mat.metallic=metal
	st.set_material(mat)
	st.index()
	var obj := MeshInstance3D.new()
	obj.name=label
	obj.mesh=st.commit()
	a._stage.add_child(obj)

static func _inlaid_compass(a: Node3D) -> void:
	# Pietra dura: broad alternating stone segments and two-tone tapered rays.
	# One flush mesh, no stepping surface and no collision added on the route.
	var st:=SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var ctr:=Vector3(0,.118,0)
	var dark:=Color("455360")
	var pale:=Color("d5c4a5")
	var line:=Color("977750")
	var grey:=Color("a39d91")
	for i in 64:
		var t:=TAU*i/64.
		var u:=TAU*(i+1)/64.
		var p:=Vector3(sin(t),0,cos(t))
		var q:=Vector3(sin(u),0,cos(u))
		_panel(st,ctr+p*4.94,ctr+q*4.94,ctr+q*5.07,ctr+p*5.07,dark,Vector3.UP)
		_panel(st,ctr+p*4.64,ctr+q*4.64,ctr+q*4.94,ctr+p*4.94,pale if int(i/4)%2==0 else grey,Vector3.UP)
		_panel(st,ctr+p*4.59,ctr+q*4.59,ctr+q*4.64,ctr+p*4.64,line,Vector3.UP)
		_panel(st,ctr+p*3.37,ctr+q*3.37,ctr+q*3.43,ctr+p*3.43,dark,Vector3.UP)
	for i in 16:
		var t:=TAU*i/16.
		var outward:=Vector3(sin(t),0,cos(t))
		var side:=Vector3(cos(t),0,-sin(t))
		var tip:=ctr+outward*(4.52 if i%4==0 else (4.23 if i%2==0 else 3.90))
		var root:=ctr+outward*3.48
		var heel:=ctr+outward*3.08
		var w:=.29 if i%2==0 else .17
		_tri(st,tip,heel,root-side*w,pale,Vector3.UP)
		_tri(st,heel,tip,root+side*w,dark,Vector3.UP)
	_emit_surface(a,st,"CompassPietraDura",.43,.05)

static func _private_gallery(a: Node3D) -> void:
	# A tall clock and horizontal map-library form different silhouettes, not
	# two mirrored sofas; lower cabinets include matching solid footprints.
	var c:=Vector3(-9.8,0,-13.75)
	a._box(c+Vector3.UP*.19,Vector3(1.32,.38,.88),"slate")
	a._box(c+Vector3.UP*1.67,Vector3(1.10,2.60,.70),"wood")
	a._box(c+Vector3(0,1.47,.37),Vector3(.74,1.69,.055),"night")
	a._box(c+Vector3(0,1.58,.41),Vector3(.035,1.19,.026),"gilt")
	var facing:=Basis(Vector3.RIGHT,PI/2)
	a._draw("disc","gold",c+Vector3(0,1.02,.435),Vector3(.36,.05,.36),facing)
	a._box(c+Vector3.UP*2.89,Vector3(1.38,.81,.84),"wood")
	a._draw("disc","ink",c+Vector3(0,2.91,.446),Vector3(.73,.08,.73),facing)
	a._draw("disc","marble",c+Vector3(0,2.91,.493),Vector3(.649,.022,.649),facing)
	for i in 12:
		var dir:=Vector3(sin(i*TAU/12.),cos(i*TAU/12.),0)
		a._beam(c+Vector3(0,2.91,.511)+dir*.245,c+Vector3(0,2.91,.511)+dir*.295,.020,"ink")
	a._beam(c+Vector3(0,2.91,.52),c+Vector3(.205,3.025,.52),.025,"ink")
	a._beam(c+Vector3(0,2.91,.53),c+Vector3(-.095,3.055,.53),.034,"ink")
	a._box(c+Vector3.UP*3.36,Vector3(1.55,.13,1.01),"marble")
	for s in [-1.,1.]:
		a._round(c+Vector3(s*.57,3.51,.10),Vector3(.145,.22,.145),"gold","orb")
	a._collision(c+Vector3.UP*1.69,Vector3(1.38,3.38,.92),"RegulatorShowcase")
	c=Vector3(9.8,0,-13.75)
	a._box(c+Vector3.UP*.54,Vector3(3.48,1.08,.92),"wood")
	a._box(c+Vector3.UP*1.12,Vector3(3.65,.13,1.02),"slate")
	a._box(c+Vector3(0,1.72,-.395),Vector3(3.48,1.35,.13),"wood")
	for s in [-1.,1.]:
		a._box(c+Vector3(s*1.69,1.69,0),Vector3(.12,1.18,.86),"wood")
	a._box(c+Vector3.UP*2.33,Vector3(3.64,.11,.95),"stone")
	for i in 13:
		var group:=0 if i<7 else 1
		var x:float=-1.43+i*.192+group*.26
		var h:float=.44+.061*((i*3)%5)+.029*((i*7)%4)
		var cover:String=["ink","wine","slate","deepjade"][i%4]
		a._box(c+Vector3(x,1.19+.5*h,.031),Vector3(.15,h,.50),cover)
		a._box(c+Vector3(x,1.28,.285),Vector3(.12,.020,.014),"gold")
	a._collision(c+Vector3.UP*1.16,Vector3(3.54,2.32,.95),"AtlasCredenza")

static func _chart_stand(a: Node3D) -> void:
	# A waist-height cataloguing stand, independent of the active wheel and its stools.
	var c:=Vector3(-3.76,0,-1.90)
	a._round(c+Vector3.UP*.13,Vector3(1.05,.26,.72),"slate","oct")
	a._round(c+Vector3.UP*.30,Vector3(.73,.14,.53),"marble","oct")
	a._round(c+Vector3.UP*.60,Vector3(.47,.56,.38),"wood","oct")
	for s in [-1.,1.]:
		a._beam(c+Vector3(s*.19,.47,0),c+Vector3(s*.63,.89,0),.073,"gold")
	a._box(c+Vector3.UP*.887,Vector3(1.64,.14,1.01),"wood")
	a._box(c+Vector3.UP*.972,Vector3(1.58,.062,.96),"marble")
	a._box(c+Vector3(.30,1.010,.01),Vector3(.77,.013,.77),"night")
	a._box(c+Vector3(-.47,1.015,.10),Vector3(.39,.022,.44),"deepjade",.11)
	a._box(c+Vector3(-.47,1.032,.10),Vector3(.363,.010,.415),"paper",.11)
	for i in 3:
		a._box(c+Vector3(-.47,1.040,.02+i*.05),Vector3(.217-.03*i,.005,.009),"slate",.11)
	a._collision(c+Vector3.UP*.5,Vector3(1.60,1.00,.97),"SextantChartStand")
	# CC0 catalogue asset; adapted scale, orientation and licensing recorded
	# in assets/casino_open. Three feet rest on the inlaid felt pad.
	var sextant:=preload("res://assets/casino_open/chart_sextant.tscn").instantiate() as Node3D
	sextant.name="CollectionSextant"
	sextant.position=c+Vector3(.30,1.017,.01)
	sextant.rotation.y=-.25
	a._stage.add_child(sextant)
