extends RefCounted
## Milk-to-galaxy branch. +Y upright, +Z front; no gameplay state or collision.
## Orbits use actual inclined elliptical paths rather than spinning a screen sprite.
class OrbitClock extends Node3D:
	var elapsed := 0.0
	var movers: Array[Node3D] = []
	var axes: Array[Vector2] = []
	var phases: Array[float] = []
	var rates: Array[float] = []
	var spinners: Array[Node3D] = []
	func add_mover(n: Node3D, a: Vector2, phase: float, rate: float) -> void:
		movers.append(n)
		axes.append(a)
		phases.append(phase)
		rates.append(rate)
	func pose(t: float) -> void:
		for i in movers.size():
			var theta := phases[i] + t * rates[i]
			movers[i].position = Vector3(axes[i].x*cos(theta),0.0,axes[i].y*sin(theta))
		for i in spinners.size():
			spinners[i].rotation.y = 0.37 + t*(0.43 + 0.12*i)
	func _process(delta: float) -> void:
		elapsed += delta
		pose(elapsed)

static func build(root: Node3D, level: int) -> void:
	if level not in [21,24,30]:
		return
	var rig := OrbitClock.new()
	rig.name = "MilkCelestialOrbitRig"
	rig.set_meta("forge_visual_only",true)
	root.add_child(rig)
	if level == 21 or level == 24:
		var globe := _planet(rig,"MilkBlueMarble",0.111 if level==21 else 0.104,0)
		globe.position = Vector3(0.0,0.40,0.0) if level==21 else Vector3(0.017,0.384,0.163)
		globe.rotation.z = -0.26
		rig.spinners.append(globe)
	if level == 24:
		var pump := _plane(rig,"CherryGoldTrack",0.390,21.0,14.0)
		var tide := _plane(rig,"TurquoiseGoldTrack",0.333,-16.0,-9.0)
		_orbit(rig,pump,"MilkRubyOrbiter",Vector2(0.302,0.207),0.062,1,2.70,0.68,0.0048)
		_orbit(rig,tide,"MilkTealOrbiter",Vector2(0.285,0.173),0.065,2,0.31,0.51,0.0055)
	if level == 30:
		var plane := _plane(rig,"SolarGoldTrack",0.317,23.0,5.0)
		var axis := Vector2(0.36,0.224)
		_tube(plane,"OuterOrbitBand",axis,0.0080,Color("e99b26"))
		_tube(plane,"OrbitInnerGlint",axis*0.967,0.0028,Color("ffd177"))
		var saturn := _planet(plane,"MilkRingedVioletOrbiter",0.062,3)
		# Keep the personal ring attached to the anchor, independent of surface spin.
		var ring := Node3D.new()
		ring.name = "VioletPersonalEcliptic"
		ring.rotation_degrees = Vector3(-7.0,0.0,11.0)
		saturn.add_child(ring)
		_tube(ring,"PaleSaturnRing",Vector2(0.086,0.086),0.0062,Color("f1bb75"))
		_tube(ring,"InnerSaturnRing",Vector2(0.077,0.077),0.0022,Color("af8aea"))
		rig.add_mover(saturn,axis,2.91,0.57)
		var blue := _planet(plane,"MilkTealOrbiter",0.059,2)
		rig.add_mover(blue,axis,2.91+PI,0.57)
		rig.spinners.append(blue)
	rig.pose(0.0)

static func _plane(p: Node3D,label: String,h: float,tilt: float,roll: float) -> Node3D:
	var n := Node3D.new()
	n.name = label
	n.position.y = h
	n.basis = Basis(Vector3.BACK,deg_to_rad(roll))*Basis(Vector3.RIGHT,deg_to_rad(tilt))
	p.add_child(n)
	return n

static func _orbit(rig: OrbitClock,p: Node3D,label: String,axis: Vector2,r: float,kind: int,phase: float,rate: float,wire: float) -> void:
	_tube(p,label+"Path",axis,wire,Color("e8a538"))
	var n := _planet(p,label,r,kind)
	rig.add_mover(n,axis,phase,rate)
	rig.spinners.append(n)

static func _material() -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.vertex_color_use_as_albedo = true
	m.vertex_color_is_srgb = true
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.cull_mode = BaseMaterial3D.CULL_DISABLED
	return m

static func _mesh(p: Node3D,label: String,s: SurfaceTool) -> MeshInstance3D:
	var n := MeshInstance3D.new()
	n.name = label
	n.mesh = s.commit()
	n.set_meta("forge_visual_only",true)
	n.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	p.add_child(n)
	return n

static func _face(st: SurfaceTool,a: Vector3,b: Vector3,c: Vector3,col: Color) -> void:
	for v: Vector3 in [a,b,c]:
		st.set_color(col)
		st.add_vertex(v)

static func _point(i: int,j: int,lats: int,lons: int) -> Vector3:
	var latitude := PI*float(i)/float(lats)-PI*0.5
	var longitude := TAU*(float(j)+0.36*float(i%2))/float(lons)
	return Vector3(cos(latitude)*cos(longitude),sin(latitude),cos(latitude)*sin(longitude))

static func _stone_color(direction: Vector3,normal: Vector3,kind: int) -> Color:
	var light := clampf(0.47+0.53*normal.dot(Vector3(-0.4,0.72,0.58).normalized()),0.0,1.0)
	var lon := atan2(direction.z,direction.x)
	var lat := direction.y
	var c: Color
	match kind:
		0:
			# Slanted, interrupted milk-white cloud banks in a cobalt ocean.
			c = Color("284897").lerp(Color("639cdf"),0.5+0.5*sin(2.0*lon+4.2*lat))
			var front := lat-0.22*sin(lon+0.4)-0.09*sin(3.0*lon-0.8)
			var bank := absf(front-0.22)<0.14 or (absf(front+0.40)<0.115 and cos(2.0*lon+0.5)>-0.52)
			if bank:
				c=Color("cadbea").lerp(Color("fff2d8"),0.45+0.35*sin(3.0*lon))
			elif absf(front-0.22)<0.21:
				c=Color("71c8df")
		1: c=Color("a43269").lerp(Color("ff8eaa"),0.5+0.5*sin(4.1*lat+1.2*cos(2.0*lon)))
		2: c=Color("156477").lerp(Color("61cfca"),0.5+0.5*sin(4.6*lat+0.8*sin(2.0*lon)))
		_: c=Color("634498").lerp(Color("bba6f5"),0.5+0.5*sin(8.0*lat+0.8*sin(lon)))
	c=c.darkened(0.26*(1.0-light)).lightened(0.10*light)
	if normal.dot(Vector3(-0.35,0.56,0.75).normalized())>0.954:
		c=c.lerp(Color("fff2dc"),0.44)
	return c

static func _stone_face(st: SurfaceTool,a: Vector3,b: Vector3,c: Vector3,rad: float,kind: int) -> void:
	var center := (a+b+c).normalized()
	var n := (b-a).cross(c-a).normalized()
	if n.dot(center)<0:
		n=-n
	_face(st,a*rad,b*rad,c*rad,_stone_color(center,n,kind))

static func _planet(p: Node3D,label: String,r: float,kind: int) -> MeshInstance3D:
	var s := SurfaceTool.new()
	s.begin(Mesh.PRIMITIVE_TRIANGLES)
	s.set_material(_material())
	var lats := 12 if kind==0 else 7
	var lons := 24 if kind==0 else 13
	for i in lats:
		for j in lons:
			var a := _point(i,j,lats,lons)
			var b := _point(i,j+1,lats,lons)
			var c := _point(i+1,j,lats,lons)
			var d := _point(i+1,j+1,lats,lons)
			if i>0:
				_stone_face(s,a,b,c,r,kind)
			if i<lats-1:
				_stone_face(s,b,d,c,r,kind)
	return _mesh(p,label,s)

static func _tube(p: Node3D,label: String,axis: Vector2,r: float,col: Color) -> void:
	var s := SurfaceTool.new()
	s.begin(Mesh.PRIMITIVE_TRIANGLES)
	s.set_material(_material())
	const SEGS := 72
	const SIDES := 5
	for i in SEGS:
		var a := TAU*i/SEGS
		var b := TAU*(i+1)/SEGS
		var pa := Vector3(cos(a)*axis.x,0.0,sin(a)*axis.y)
		var pb := Vector3(cos(b)*axis.x,0.0,sin(b)*axis.y)
		var na := Vector3(cos(a)/axis.x,0.0,sin(a)/axis.y).normalized()
		var nb := Vector3(cos(b)/axis.x,0.0,sin(b)/axis.y).normalized()
		for j in SIDES:
			var u := TAU*j/SIDES
			var v := TAU*(j+1)/SIDES
			var u1 := pa+r*(na*cos(u)+Vector3.UP*sin(u))
			var u2 := pb+r*(nb*cos(u)+Vector3.UP*sin(u))
			var v1 := pa+r*(na*cos(v)+Vector3.UP*sin(v))
			var v2 := pb+r*(nb*cos(v)+Vector3.UP*sin(v))
			var shade := 0.5+0.5*sin(0.5*(u+v))
			var paint := col.darkened((1.0-shade)*0.23).lightened(shade*0.18)
			_face(s,u1,u2,v2,paint)
			_face(s,u1,v2,v1,paint)
	_mesh(p,label,s)
