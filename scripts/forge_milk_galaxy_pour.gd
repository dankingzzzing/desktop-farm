extends RefCounted
## The little bottle supplies one unbroken stream, in the blade's own coordinates.
## The hilt/blade may turn sideways on the forge; do not use world gravity or particles.

class MilkFlux extends Node3D:
	var points := PackedVector3Array()
	var beads: Array[MeshInstance3D] = []
	var clock := 0.0
	const BEND := .73

	func center(t: float) -> Vector3:
		if points.size() == 7:
			if t < BEND:
				return points[0].bezier_interpolate(points[1],points[2],points[3],t/BEND)
			return points[3].bezier_interpolate(points[4],points[5],points[6],(t-BEND)/(1.0-BEND))
		return points[0].bezier_interpolate(points[1],points[2],points[3],t)

	func flow_direction(t: float) -> Vector3:
		if points.size() == 7:
			if t < BEND:
				return points[0].bezier_derivative(points[1],points[2],points[3],t/BEND).normalized()
			return points[3].bezier_derivative(points[4],points[5],points[6],(t-BEND)/(1.0-BEND)).normalized()
		return points[0].bezier_derivative(points[1],points[2],points[3],t).normalized()

	func _process(delta: float) -> void:
		clock = fmod(clock + delta, 4.0)
		for i in beads.size():
			var t := fposmod(clock * .75 + float(i) / float(beads.size()), 1.0)
			# Avoid an abrupt reset at either end; stretch flowing droplets to the curve.
			var at := center(t)
			var d := flow_direction(t)
			var normal := d.cross(Vector3.BACK).normalized()
			var bulb := beads[i]
			var fade := .05 + .95 * smoothstep(0.0, .13, minf(t, 1.0-t))
			bulb.position = at + normal * .011 + Vector3.BACK * .007
			var right := d.cross(Vector3.BACK).normalized()
			bulb.basis = Basis(right, d, right.cross(d)).scaled_local(Vector3(.011, .028, .011) * fade)

static var _flow_material: ShaderMaterial
static var _shared_drop: SphereMesh

static func _colored(tone: Color, rough: float, transparent := false) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = tone
	m.roughness = rough
	if transparent:
		m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		m.cull_mode = BaseMaterial3D.CULL_BACK
	return m

static func _flow() -> ShaderMaterial:
	if _flow_material != null:
		return _flow_material
	var shader := Shader.new()
	shader.code = """shader_type spatial;
render_mode cull_disabled;
void fragment(){
	float phase = UV.y*3.0 - TIME*1.3;
	float ripple = .5+.5*cos(phase*6.2831853 + .32*sin(UV.x*6.2831853));
	float side = .5+.5*cos((UV.x+UV.y*.18)*6.2831853);
	float ridge = smoothstep(.64,1.0,ripple)*(.38+.62*side);
	ALBEDO = mix(vec3(.83,.66,.45),vec3(.99,.91,.74),.40+.25*side+.35*ridge);
	ROUGHNESS = .30; SPECULAR = .3;
}"""
	_flow_material = ShaderMaterial.new()
	_flow_material.shader = shader
	return _flow_material

static func _mount(parent: Node3D, label: String, mesh: Mesh, material: Material) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	mi.name = label
	mi.set_meta("forge_visual_only", true)
	mi.mesh = mesh
	mi.material_override = material
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	parent.add_child(mi)
	return mi

# Revolve a (height,radius) profile. Both sides of the actual mouth are present.
static func _turn(parent: Node3D, label: String, profile: Array, mat: Material) -> void:
	const SIDES := 10
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for k in range(profile.size()-1):
		var lo: Vector2 = profile[k]
		var hi: Vector2 = profile[k+1]
		for j in SIDES:
			var a := TAU*(float(j)+.5)/float(SIDES)
			var b := TAU*(float(j)+1.5)/float(SIDES)
			var radial := Vector3(cos((a+b)*.5),0,sin((a+b)*.5))
			var nr := (radial*(hi.x-lo.x) + Vector3.UP*(lo.y-hi.y)).normalized()
			var pa := Vector3(cos(a)*lo.y,lo.x,sin(a)*lo.y)
			var pb := Vector3(cos(b)*lo.y,lo.x,sin(b)*lo.y)
			var pc := Vector3(cos(b)*hi.y,hi.x,sin(b)*hi.y)
			var pd := Vector3(cos(a)*hi.y,hi.x,sin(a)*hi.y)
			for v: Vector3 in [pa,pb,pc,pa,pc,pd]:
				st.set_normal(nr)
				st.add_vertex(v)
	_mount(parent, label, st.commit(), mat)

static func _stream(rig: MilkFlux) -> void:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	const RINGS := 23
	const SIDES := 8
	for k in range(RINGS):
		var pairs: Array[Vector3] = []
		var normals: Array[Vector3] = []
		for i in 2:
			var t := float(k+i)/float(RINGS)
			var at := rig.center(t)
			var d := rig.flow_direction(t)
			var across := d.cross(Vector3.BACK).normalized()
			var normal := across.cross(d).normalized()
			var radius := lerpf(.020,.014,smoothstep(0.0,.55,t))
			radius *= sqrt(maxf(0.0,1.0-smoothstep(.88,1.0,t)))
			for j in range(SIDES+1):
				var a := TAU*float(j)/float(SIDES)
				var n := across*cos(a)+normal*sin(a)
				pairs.append(at+n*radius)
				normals.append(n)
		for j in SIDES:
			var stride := SIDES+1
			for idx: int in [j,j+stride,j+stride+1,j,j+stride+1,j+1]:
				st.set_normal(normals[idx])
				st.set_uv(Vector2(float(idx%stride)/float(SIDES),float(k+(1 if idx>=stride else 0))/float(RINGS)))
				st.add_vertex(pairs[idx])
	_mount(rig,"UnbrokenPourStream",st.commit(),_flow())

static func build(root: Node3D, level: int) -> void:
	if level<15:
		return
	var rig := MilkFlux.new()
	rig.name = "ContinuousMilkPour"
	root.add_child(rig)
	# The concept positions the bottle lower beside the final galactic disc.
	var y := .89
	if level == 18: y = .94
	elif level == 21: y = .98
	elif level == 24: y = .94
	elif level == 27: y = .92
	elif level == 30: y = .70
	var x := -.26 if level < 24 else -.32
	if level == 30: x = -.37
	var lip := Vector3(x,y,.056)
	var bottle := Node3D.new()
	bottle.name = "TiltedMilkBottle"
	bottle.position = lip
	bottle.rotation.z = deg_to_rad(-115.0)
	rig.add_child(bottle)
	var glass := _colored(Color(.79,.88,.96,.31),.20,true)
	var edges := _colored(Color(.70,.76,.77,.69),.22,true)
	var lipmat := _colored(Color("b9ada0"),.30)
	var porcelain := _colored(Color("f2dcb5"),.38)
	_turn(bottle,"ClearFacetedGlass",[
		Vector2(-.274,.0),Vector2(-.273,.059),Vector2(-.259,.077),
		Vector2(-.151,.078),Vector2(-.118,.074),Vector2(-.088,.061),
		Vector2(-.062,.039),Vector2(-.050,.029),Vector2(-.015,.029),Vector2(-.014,.025)
	],glass)
	_turn(bottle,"MilkInsideGlass",[
		Vector2(-.200,0),Vector2(-.20,.067),Vector2(-.154,.070),Vector2(-.124,.065),
		Vector2(-.088,.051),Vector2(-.063,.033),Vector2(-.051,.025),Vector2(.001,.019),Vector2(.001,0)
	],porcelain)
	_turn(bottle,"BeveledBottleHeel",[
		Vector2(-.274,.051),Vector2(-.274,.06),Vector2(-.260,.077),Vector2(-.256,.076)
	],edges)
	_turn(bottle,"HollowPouringLip",[
		Vector2(-.022,.028),Vector2(-.021,.035),Vector2(-.006,.036),Vector2(0,.034),
		Vector2(0,.024),Vector2(-.013,.024)
	],lipmat)
	if level >= 27:
		# Follow the silhouette, then turn inward beneath the galaxy. A common
		# tangent at the bend keeps the route unbroken from side views as well.
		var bend := Vector3(-.249 if level == 27 else -.265,.255,.054)
		var tangent := Vector3(.045,-.154,-.027)
		rig.points = PackedVector3Array([
			lip,lip+Vector3(.120,-.056,0),bend-tangent,bend,
			bend+tangent*.37,Vector3(-.133,.044,.007),Vector3(-.020,.053,.004)
		])
	else:
		rig.points = PackedVector3Array([lip,lip+Vector3(.19,-.08,.008),Vector3(-.095,.39,.104),Vector3(-.008,.084,.050)])
	_stream(rig)
	if _shared_drop == null:
		_shared_drop = SphereMesh.new()
		_shared_drop.radius = 1.0
		_shared_drop.height = 2.0
		_shared_drop.radial_segments = 8
		_shared_drop.rings = 3
	var highlight := _colored(Color("fff1d5"),.26)
	for i in 4:
		rig.beads.append(_mount(rig,"FlowPearl%02d"%i,_shared_drop,highlight))
	rig._process(0.0)

