extends Node3D
## Procedural art for the three public rooms of the farm casino.
## build_* returns a detached, self-contained scene root in metric coordinates.
## Y=0 is walkable. No interaction triggers, money or save data live here.
## All small static details share MultiMeshes instead of independent scene nodes.

const C := {
	"ivory":"eee2c2", "stone":"c7ad8f", "marble":"e1d6c2", "slate":"323d4a",
	"copper":"9c674d", "gold":"cda570", "gilt":"efd391", "ink":"283343",
	"jade":"336d61", "mint":"91bbaa", "wine":"75384b", "rose":"c88991",
	"navy":"273c58", "blue":"7e9cb6", "deepjade":"22534d", "deepwine":"502b3c", "night":"182c41", "wood":"694e46",
	"glass":"517385", "lamp":"ffe3a5", "paper":"f8eacb", "red":"aa4f51",
	"hedge":"526f57", "leaf":"789576", "grass":"637755", "road":"565969",
	"black":"342f33", "berry":"ad5149", "sky":"607e94"
}
const LABELS := ["青玉骰厅", "绯绒牌厅", "星穹轮盘"]
const ROMAN := ["I", "II", "III"]
var _batches: Dictionary = {}
var _primitives: Dictionary = {}
var _materials: Dictionary = {}
var _shape_cache: Dictionary = {}
var _stage: Node3D
var _body: StaticBody3D

func _begin(label: String) -> void:
	_batches = {}
	_stage = Node3D.new()
	_stage.name = label
	_body = StaticBody3D.new()
	_body.name = "ArchitectureCollision"
	_stage.add_child(_body)

func _material(key: String) -> StandardMaterial3D:
	if not _materials.has(key):
		var mat := StandardMaterial3D.new()
		mat.albedo_color = Color(C.get(key, "dddddd"))
		mat.roughness = 0.79
		if key in ["gold", "gilt", "copper"]:
			mat.metallic = 0.32
			mat.roughness = 0.43
		if key in ["glass", "marble"]:
			mat.roughness = 0.48
		if key == "lamp":
			mat.emission_enabled = true
			mat.emission = Color("ffdb93")
			mat.emission_energy_multiplier = 0.55
		_materials[key] = mat
	return _materials[key]

func _mesh(kind: String) -> PrimitiveMesh:
	if not _primitives.has(kind):
		var m: PrimitiveMesh
		if kind == "box":
			m = BoxMesh.new()
		elif kind == "orb":
			var s := SphereMesh.new()
			s.radius = 0.5
			s.height = 1.0
			s.radial_segments = 12
			s.rings = 6
			m = s
		else:
			var c := CylinderMesh.new()
			c.radial_segments = 32 if kind == "disc" else (8 if kind == "oct" else 12)
			c.rings = 0
			c.height = 1
			c.bottom_radius = 0.5
			c.top_radius = 0.0 if kind == "cone" else 0.5
			m = c
		_primitives[kind] = m
	return _primitives[kind]

func _draw(kind: String, color: String, p: Vector3, size: Vector3, basis := Basis.IDENTITY) -> void:
	var key := kind + ":" + color
	if not _batches.has(key):
		_batches[key] = []
	_batches[key].append(Transform3D(basis.scaled_local(size), p))

func _box(p: Vector3, size: Vector3, color: String, rot := 0.0) -> void:
	_draw("box", color, p, size, Basis(Vector3.UP, rot))

func _round(p: Vector3, size: Vector3, color: String, kind := "disc") -> void:
	_draw(kind, color, p, size)

func _beam(a: Vector3, b: Vector3, width: float, color: String, kind := "oct") -> void:
	var d := b-a
	if d.length_squared() < 0.00001:
		return
	_draw(kind, color, (a+b)*0.5, Vector3(width,d.length(),width), Basis(Quaternion(Vector3.UP,d.normalized())))

func _collision(p: Vector3, size: Vector3, label: String) -> void:
	var key := str(size)
	if not _shape_cache.has(key):
		var form := BoxShape3D.new()
		form.size = size
		_shape_cache[key] = form
	var hit := CollisionShape3D.new()
	hit.name = label
	hit.position = p
	hit.shape = _shape_cache[key]
	_body.add_child(hit, true)

func _wall(p: Vector3, size: Vector3, color: String, label: String) -> void:
	_box(p,size,color)
	_collision(p,size,label)

func _text(value: String, at: Vector3, height: float, color := "gilt") -> void:
	var t := Label3D.new()
	t.text = value
	t.font_size = 64
	t.pixel_size = height / 64.0
	t.outline_size = 0
	t.modulate = Color(C[color])
	t.double_sided = false
	t.position = at
	_stage.add_child(t)

func _wash(at: Vector3, tint: Color, energy: float, reach: float) -> void:
	var light := OmniLight3D.new()
	light.position = at
	light.light_color = tint
	light.light_energy = energy
	light.omni_range = reach
	light.shadow_enabled = false
	_stage.add_child(light)

func _end() -> Node3D:
	for key: String in _batches:
		var bits := key.split(":")
		var trans: Array = _batches[key]
		var mm := MultiMesh.new()
		mm.transform_format = MultiMesh.TRANSFORM_3D
		mm.mesh = _mesh(bits[0])
		mm.instance_count = trans.size()
		for i in trans.size():
			mm.set_instance_transform(i, trans[i])
		var renderer := MultiMeshInstance3D.new()
		renderer.name = bits[0] + "_" + bits[1]
		renderer.material_override = _material(bits[1])
		renderer.multimesh = mm
		_stage.add_child(renderer)
	_batches.clear()
	var ready_root := _stage
	_stage = null
	_body = null
	return ready_root

func _tree(x: float, z: float, scale_factor := 1.0) -> void:
	var at := Vector3(x,0,z)
	_round(at+Vector3.UP*0.37, Vector3(1.03,0.74,1.03), "stone", "oct")
	_round(at+Vector3.UP*0.72, Vector3(1.16,0.14,1.16), "gold", "oct")
	_round(at+Vector3.UP*(0.76+0.45*scale_factor),Vector3(0.18,0.9*scale_factor,0.18),"wood","oct")
	_round(at+Vector3.UP*(0.86+1.05*scale_factor),Vector3(1.18,1.62,1.18)*scale_factor,"hedge","orb")
	_round(at+Vector3(-0.16,0.86+1.50*scale_factor,0.07),Vector3(0.86,1.0,0.86)*scale_factor,"leaf","orb")

func _column(x: float, z: float, h: float, width: float, interior: bool) -> void:
	_box(Vector3(x,0.19,z),Vector3(width*1.28,0.38,width*1.28),"stone")
	_round(Vector3(x,h*0.5,z),Vector3(width*0.79,h-0.48,width*0.79),"ivory" if not interior else "stone","oct")
	for band_y in [0.40,0.51,h-0.65,h-0.46]:
		_round(Vector3(x,band_y,z),Vector3(width*1.03,0.09,width*1.03),"gold","oct")
	_box(Vector3(x,h-0.20,z),Vector3(width*1.25,0.40,width*1.25),"ivory")
	_collision(Vector3(x,h*0.5,z),Vector3(width*0.85,h,width*0.85),"Column")

func _facade_bay(x: float, y: float, wall_z: float, wide: float) -> void:
	_box(Vector3(x,y,wall_z),Vector3(wide,2.62,0.14),"ink")
	_box(Vector3(x,y,wall_z+0.09),Vector3(wide-0.23,2.39,0.10),"glass")
	for sx in [-1,1]:
		_box(Vector3(x+sx*(wide*0.5+0.04),y,wall_z+0.14),Vector3(0.13,2.72,0.25),"ivory")
	_box(Vector3(x,y,wall_z+0.19),Vector3(0.08,2.48,0.08),"gold")
	_box(Vector3(x,y+0.70,wall_z+0.19),Vector3(wide-0.18,0.08,0.08),"gold")
	_box(Vector3(x,y-1.36,wall_z+0.16),Vector3(wide+0.46,0.15,0.40),"ivory")


func _estate_crown() -> void:
	# A lantern pavilion gives the tower a stepped silhouette, rather than a flat slab.
	_box(Vector3(0,12.96,-0.92),Vector3(4.0,0.35,4.0),"stone")
	_box(Vector3(0,13.50,-0.92),Vector3(2.58,0.92,2.58),"glass")
	for sx in [-1,1]:
		for sz in [-1,1]:
			_box(Vector3(sx*1.33,13.51,-0.92+sz*1.33),Vector3(0.14,1.12,0.14),"gilt")
	_round(Vector3(0,14.16,-0.92),Vector3(3.95,0.69,3.95),"navy","cone")
	_round(Vector3(0,14.58,-0.92),Vector3(0.22,0.37,0.22),"gilt","orb")
	# Native art-deco sunrise medallion, also legible in silhouette at night.
	var c := Vector3(0,8.53,4.47)
	_draw("disc","navy",c,Vector3(2.02,0.16,2.02),Basis(Vector3.RIGHT,PI/2))
	_draw("disc","gold",c+Vector3(0,0,0.10),Vector3(1.87,0.10,1.87),Basis(Vector3.RIGHT,PI/2))
	_draw("disc","jade",c+Vector3(0,0,0.17),Vector3(1.67,0.11,1.67),Basis(Vector3.RIGHT,PI/2))
	for k in 8:
		var a := TAU*k/8.0
		var dir := Vector3(cos(a),sin(a),0.0)
		_beam(c+dir*0.2+Vector3.BACK*0.26,c+dir*(0.68 if k%2==0 else 0.48)+Vector3.BACK*0.26,0.07,"gilt")
	for s in [-1,1]:
		for z in [16.5,25.8]:
			var x:float=s*9.15
			_round(Vector3(x,0.13,z),Vector3(0.66,0.26,0.66),"stone","oct")
			_round(Vector3(x,1.43,z),Vector3(0.12,2.62,0.12),"ink","oct")
			_round(Vector3(x,2.83,z),Vector3(0.62,0.32,0.62),"gilt","oct")
			_round(Vector3(x,3.20,z),Vector3(0.46,0.49,0.46),"lamp","orb")
			_round(Vector3(x,3.51,z),Vector3(0.69,0.22,0.69),"navy","cone")
	# Overlapping plantings screen the flat edge of the map without colliding with the drive.
	for j in 16:
		var x := (j-7.5)*3.7
		var z := -17.0-cos(j*1.7)*2.2
		var h := 2.8+0.67*((j*7)%5)
		_round(Vector3(x,h*0.50,z),Vector3(3.1,h,3.1),"hedge" if j%2 else "leaf","cone")

func build_exterior() -> Node3D:
	_begin("GrandArrival")
	# Keep the carriage lane and the walk to the doors flush: accessible without jumping.
	_wall(Vector3(0,-0.22,12),Vector3(80,0.44,104),"grass","Ground")
	_box(Vector3(0,0.012,21),Vector3(13,0.024,36),"road")
	_box(Vector3(0,0.035,8),Vector3(11.8,0.035,9.2),"marble")
	_box(Vector3(0,0.058,7.7),Vector3(3.6,0.024,6.5),"wine")
	for sx in [-1,1]:
		_box(Vector3(sx*1.83,0.073,7.7),Vector3(0.10,0.024,6.5),"gold")
		_box(Vector3(sx*6.78,0.05,24),Vector3(0.34,0.11,36),"stone")
		for z in [15,21,27,33]:
			_round(Vector3(sx*6.02,0.22,z),Vector3(0.20,0.44,0.20),"copper","oct")
			_round(Vector3(sx*6.02,0.48,z),Vector3(0.24,0.16,0.24),"lamp","orb")
		# Symmetric massing; roof setbacks and cornices silhouette the three storeys at a distance.
		_wall(Vector3(sx*8.6,4.55,-3.0),Vector3(11.2,9.1,12.2),"stone","Wing")
		_box(Vector3(sx*8.6,8.96,-3.0),Vector3(11.8,0.30,12.7),"ivory")
		_box(Vector3(sx*8.6,9.28,-3.0),Vector3(11.35,0.38,12.3),"navy")
		for y in [0.38,3.33,6.37]:
			_box(Vector3(sx*8.60,y,3.23),Vector3(11.4,0.18,0.52),"ivory")
		for xx in [5.6,8.85,12.1]:
			for y in [1.89,4.92,7.94]:
				_facade_bay(sx*xx,y,3.15,1.72)
		_column(sx*4.25,10.6,4.0,0.65,false)
		_column(sx*4.25,5.55,4.0,0.65,false)
		for z in [7.5,17.8]:
			_tree(sx*(6.1 if z<10 else 8.0),z,1.29)
		for i in 4:
			var xx: float = sx*(9.1+i*1.68)
			_round(Vector3(xx,0.60,8.0),Vector3(2.3,1.23,1.7),"hedge","orb")
	_wall(Vector3(0,5.83,-2.0),Vector3(6.9,11.66,12.0),"ivory","CentralTower")
	for i in 3:
		var w: float = 7.6-i*1.20
		_box(Vector3(0,11.65+i*0.42,-2.0),Vector3(w,0.46,9.3-i*1.1),"navy" if i!=1 else "gold")
	for x in [-1.60,0.0,1.60]:
		_box(Vector3(x,8.1,4.12),Vector3(0.36,6.8,0.38),"gold")
		_box(Vector3(x,9.2,4.28),Vector3(0.11,4.3,0.12),"gilt")
	_box(Vector3(0,2.05,4.19),Vector3(4.25,4.10,0.18),"ink")
	for sx in [-1,1]:
		_box(Vector3(sx*0.88,1.71,4.34),Vector3(1.63,3.35,0.12),"glass")
		_box(Vector3(sx*0.19,1.36,4.49),Vector3(0.065,0.60,0.10),"gilt")
	_box(Vector3(0,4.12,8.0),Vector3(9.8,0.29,6.7),"ink")
	_box(Vector3(0,4.31,8.0),Vector3(9.5,0.10,6.5),"gold")
	_box(Vector3(0,4.52,8.0),Vector3(8.8,0.30,6.15),"jade")
	for j in 12:
		_round(Vector3(-4.16+j*0.76,3.97,11.21),Vector3(0.14,0.13,0.14),"lamp","orb")
	_box(Vector3(0,5.13,10.35),Vector3(5.83,1.12,0.23),"ink")
	_text("G O L D E N   S H E A F",Vector3(0,5.13,10.50),0.40)
	_estate_crown()
	_atmosphere(true)
	_wash(Vector3(0,3.2,8),Color("ffe2b2"),2.0,14.0)
	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-44,-33,0)
	sun.light_color = Color("ffe7c7")
	sun.light_energy = 0.90
	sun.shadow_enabled = true
	sun.directional_shadow_max_distance = 44.0
	_stage.add_child(sun)
	return _end()

func _door(x: float, accent: String, tag: String) -> void:
	# Open portal immediately behind its trigger; only the back is solid.
	var z := 7.66
	_wall(Vector3(x,1.60,z),Vector3(3.15,3.2,0.25),"ink",tag+"Back")
	_box(Vector3(x,1.57,z+0.16),Vector3(2.65,2.83,0.12),accent)
	for s in [-1,1]:
		_box(Vector3(x+s*0.56,1.50,z+0.24),Vector3(1.04,2.55,0.09),"glass")
		_box(Vector3(x+s*1.48,1.70,z+0.23),Vector3(0.14,3.40,0.22),"gold")
	_box(Vector3(x,3.44,z+0.21),Vector3(3.12,0.20,0.24),"gilt")
	_text(tag,Vector3(x,3.02,z+0.35),0.22,"paper")
	_box(Vector3(x,0.036,9.19),Vector3(2.6,0.03,1.45),accent)

func _chandelier(y: float, diam: float, accent: String) -> void:
	_round(Vector3(0,(y+6.67)*0.5,0),Vector3(0.12,6.67-y,0.12),"copper","oct")
	_round(Vector3(0,y+0.12,0),Vector3(diam*0.35,0.22,diam*0.35),"gold","oct")
	var count := 12
	for j in count:
		var ang := TAU*j/count
		var v := Vector3(sin(ang),0,cos(ang))
		var next := Vector3(sin(ang+TAU/count),0,cos(ang+TAU/count))
		var center := Vector3(0,y,0)
		_beam(center+v*diam*0.17,center+v*diam*0.5,0.065,"gold")
		_beam(center+v*diam*0.5,center+next*diam*0.5,0.09,"gold")
		_round(center+v*diam*0.5+Vector3.DOWN*0.20,Vector3(0.15,0.38,0.15),"lamp","orb")
		if j%2 == 0:
			_round(center+v*diam*0.38+Vector3.DOWN*0.20,Vector3(0.20,0.39,0.20),accent,"oct")

func _tiles(accent: String) -> void:
	_box(Vector3(0,0.010,0),Vector3(21.2,0.018,30.4),accent)
	_box(Vector3(0,0.023,0),Vector3(20.88,0.016,30.08),"gilt")
	_box(Vector3(0,0.032,0),Vector3(20.74,0.012,29.94),accent)
	for s in [-1,1]:
		for i in 15:
			var z: float = -14+2.0*i
			_box(Vector3(s*9.79,0.043,z),Vector3(0.24,0.016,0.24),"gold",PI/4)
	for i in 4:
		_box(Vector3(0,0.045,3.8+i*2.38),Vector3(0.36,0.014,0.36),"gilt",PI/4)
		_box(Vector3(0,0.055,3.8+i*2.38),Vector3(0.21,0.012,0.21),accent,PI/4)
	_round(Vector3(0,0.047,0),Vector3(7.34,0.025,7.34),"gold")
	_round(Vector3(0,0.064,0),Vector3(7.18,0.016,7.18),accent)

func _mural(n: int, accent: String, pale: String) -> void:
	var z := -17.58
	_box(Vector3(0,3.65,z),Vector3(12.0,5.0,0.25),"gold")
	_box(Vector3(0,3.65,z+0.18),Vector3(11.78,4.79,0.16),accent)
	for j in 17:
		var a := j*PI/16.0
		var p := Vector3(0,1.85,z+0.30)
		var v := Vector3(cos(a),sin(a),0)
		_beam(p+v*1.44,p+v*(3.0 if j%2 else 3.65),0.035,"gold")
	if n==1:
		var c := Vector3(0,3.6,z+0.42)
		_draw("box","ivory",c,Vector3(1.40,1.4,0.18),Basis(Vector3.BACK,PI/4))
		for a in [-1,1]:
			_draw("orb",accent,c+Vector3(a*0.33,a*0.33,0.14),Vector3(0.19,0.19,0.08))
		_draw("orb",accent,c+Vector3(0,0,0.14),Vector3(0.19,0.19,0.08))
	elif n==2:
		for j in 3:
			var c := Vector3((j-1)*0.72,3.55,-17.12+(1-absi(j-1))*0.07)
			_draw("box","paper",c,Vector3(0.89,1.43,0.10),Basis(Vector3.BACK,(1-j)*0.28))
			_draw("box","wine",c+Vector3(0,0,0.08),Vector3(0.31,0.31,0.06),Basis(Vector3.BACK,PI/4))
	else:
		var c := Vector3(0,3.72,z+0.43)
		for j in 16:
			var a := j*TAU/16.0
			var b := (j+1)*TAU/16.0
			var va := Vector3(sin(a),cos(a),0)
			var vb := Vector3(sin(b),cos(b),0)
			_beam(c+va*1.07,c+vb*1.07,0.10,"gilt")
			_beam(c+va*0.35,c+va*(0.98 if j%2==0 else 0.80),0.052,"gilt" if j%2==0 else pale)
	_text(ROMAN[n-1],Vector3(0,1.85,z+0.44),0.39,"ivory")

func _lounge(x: float, z: float, skin: String) -> void:
	_wall(Vector3(x,0.35,z),Vector3(3.60,0.70,1.26),"wood","Banquette")
	_box(Vector3(x,0.70,z+0.07),Vector3(3.58,0.27,1.19),skin)
	_box(Vector3(x,1.02,z-0.46),Vector3(3.65,0.78,0.28),skin)
	for s in [-1,1]:
		_box(Vector3(x+s*1.83,0.73,z+0.01),Vector3(0.22,0.54,1.32),"gold")

func _cabinet(x: float, z: float, accent: String) -> void:
	_wall(Vector3(x,1.02,z),Vector3(1.37,2.04,0.78),"wood","DisplayCase")
	_box(Vector3(x,1.5,z+0.42),Vector3(1.15,0.93,0.09),accent)
	for j in 3:
		_round(Vector3(x,1.20+j*0.24,z+0.51),Vector3(0.61-j*0.14,0.12,0.13),"gold","oct")
	_box(Vector3(x,2.16,z),Vector3(1.58,0.21,0.87),"gold")
	_round(Vector3(x,2.42,z),Vector3(0.23,0.37,0.23),"lamp","orb")

func _die(at: Vector3, pips: int, tint: String) -> void:
	_box(at,Vector3(0.31,0.31,0.31),tint)
	for j in pips:
		var offset := Vector2.ZERO
		if j<4 and pips!=1:
			offset = Vector2(-0.079 if j%2==0 else 0.079,-0.079 if j<2 else 0.079)
		_round(at+Vector3(offset.x,0.160,offset.y),Vector3(0.062,0.015,0.062),"ink","oct")
	_round(at+Vector3(0.0,0,0.157),Vector3(0.064,0.064,0.012),"ink","orb")

func _table(n: int, felt: String) -> void:
	# Stools stop short of +Z: players coming from the lobby have a free approach.
	for sx in [-1,1]:
		_round(Vector3(sx*1.13,0.41,0),Vector3(0.53,0.82,0.53),"wood","oct")
		_round(Vector3(sx*1.13,0.12,0),Vector3(0.83,0.17,0.83),"gold","oct")
	_round(Vector3(0,0.88,0),Vector3(4.48,0.23,2.77),"wood")
	_round(Vector3(0,1.00,0),Vector3(4.43,0.075,2.72),"gold")
	_round(Vector3(0,1.073,0),Vector3(4.33,0.10,2.62),"black")
	_round(Vector3(0,1.132,0),Vector3(4.02,0.022,2.35),felt)
	_collision(Vector3(0,0.56,0),Vector3(3.76,1.12,2.15),"Table")
	for s in [-1,1]:
		for j in 3:
			var x: float = s*(0.95+0.21*j)
			for k in 3+j:
				_round(Vector3(x,1.151+k*0.022,-0.60),Vector3(0.17,0.024,0.17),"ivory" if k%3==1 else felt,"oct")
	for v in [Vector3(-2.45,0,0),Vector3(2.45,0,0),Vector3(-0.90,0,-1.64),Vector3(0.90,0,-1.64)]:
		var pos: Vector3 = v
		_round(pos+Vector3.UP*0.31,Vector3(0.105,0.62,0.105),"gold","oct")
		_round(pos+Vector3.UP*0.62,Vector3(0.67,0.15,0.67),felt)
		_round(pos+Vector3.UP*0.09,Vector3(0.50,0.09,0.50),"wood")
		_collision(pos+Vector3.UP*0.34,Vector3(0.54,0.69,0.54),"Stool")
	if n==1:
		_die(Vector3(-0.18,1.309,0.18),5,"paper")
		_die(Vector3(0.24,1.309,-0.14),4,"ivory")
	elif n==2:
		for j in 5:
			var x: float = -0.72+j*0.36
			var a: float = (j-2)*0.12
			_box(Vector3(x,1.16+0.004*j,0.16),Vector3(0.29,0.023,0.45),"paper",a)
			_box(Vector3(x,1.18+0.004*j,0.16),Vector3(0.10,0.016,0.10),"wine" if j%2==0 else "ink",PI/4+a)
	else:
		_round(Vector3(-0.26,1.23,0.0),Vector3(1.74,0.16,1.74),"gold")
		_round(Vector3(-0.26,1.32,0.0),Vector3(1.59,0.045,1.59),"wood")
		for j in 18:
			var a := j*TAU/18.0
			var pos := Vector3(sin(a)*0.62-0.26,1.355,cos(a)*0.62)
			_box(pos,Vector3(0.19,0.035,0.25),"jade" if j==0 else ("red" if j%2 else "ink"),a)
		_round(Vector3(-0.26,1.40,0.0),Vector3(0.24,0.17,0.24),"gilt","oct")



func _atmosphere(outdoors: bool, n := 1) -> void:
	var backdrop := WorldEnvironment.new()
	backdrop.name = "AtriumLight"
	var e := Environment.new()
	e.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	e.ambient_light_color = Color("c1cbd4") if outdoors else Color("d5d2de")
	e.ambient_light_energy = 0.62 if outdoors else (0.53 if n<3 else 0.58)
	e.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	if outdoors:
		var sky_mat := ProceduralSkyMaterial.new()
		sky_mat.sky_top_color = Color("7289a7")
		sky_mat.sky_horizon_color = Color("d9c7ae")
		sky_mat.ground_horizon_color = Color("c0bea7")
		sky_mat.ground_bottom_color = Color("726c65")
		sky_mat.sun_angle_max = 0.0
		var evening := Sky.new()
		evening.sky_material = sky_mat
		e.sky = evening
		e.background_mode = Environment.BG_SKY
	else:
		e.background_mode = Environment.BG_COLOR
		e.background_color = Color("1c2534")
	backdrop.environment = e
	_stage.add_child(backdrop)

func _exchange_desk() -> void:
	var x := -9.0
	var z := 1.93
	_wall(Vector3(x,0.49,z),Vector3(2.60,0.98,1.06),"wood","CashierDesk")
	_box(Vector3(x,1.03,z),Vector3(2.85,0.14,1.20),"ink")
	_box(Vector3(x,0.70,z+0.55),Vector3(2.30,0.42,0.05),"jade")
	_box(Vector3(x,0.92,z+0.60),Vector3(2.47,0.07,0.07),"gold")
	_text("C A I S S E",Vector3(x,0.66,z+0.60),0.19,"gilt")
	for j in 4:
		for k in 3+j:
			_round(Vector3(x-0.48+0.19*j,1.12+0.026*k,z),Vector3(0.16,0.032,0.16),"ivory" if k%3==0 else "jade","oct")
	_round(Vector3(x+0.73,1.15,z+0.20),Vector3(0.30,0.14,0.30),"gold","orb")

func _room_identity(n: int, accent: String, pale: String) -> void:
	# Fixtures frame the actual table; the entire front half remains open for circulation.
	for s in [-1,1]:
		for j in 3:
			var z := -12.6+6.3*j
			var p := Vector3(s*14.40,2.52,z)
			_beam(p,p+Vector3(-s*0.62,0.17,0),0.09,"gold")
			_round(p+Vector3(-s*0.60,0.41,0),Vector3(0.31,0.47,0.31),"lamp","orb")
		var x:float=s*8.30
		if n==1:
			# A curved brass garden trellis and two restrained sprays of flowers.
			var base := Vector3(x,0,-16.72)
			for j in 12:
				var a := j*PI/12.0
				var b := (j+1)*PI/12.0
				_beam(base+Vector3(cos(a)*2.0,2.2+sin(a)*1.90,0),base+Vector3(cos(b)*2.0,2.2+sin(b)*1.90,0),0.085,"gold")
			for q in [-1,1]:
				_beam(base+Vector3(q*2.0,0,0),base+Vector3(q*2.0,2.20,0),0.11,"gold")
				for j in 9:
					var leaf := base+Vector3(q*(1.65+sin(j*1.8)*0.25),1.0+j*0.28,0.14)
					_draw("orb","hedge" if j%2 else "leaf",leaf,Vector3(0.46,0.21,0.25),Basis(Vector3.BACK,q*(0.25+j%2*0.62)))
					if j%3==0:
						_round(leaf+Vector3(0.17,0.11,0.10),Vector3(0.18,0.18,0.16),"paper","orb")
		elif n==2:
			# Ruby theatre: pleated drapes and tiebacks around the rear card mural.
			for j in 8:
				var xx:float=s*(6.45+j*0.42)
				var h:=3.34+0.40*cos(j*0.70)
				_round(Vector3(xx,5.54-h*0.5,-16.92+(j%2)*0.12),Vector3(0.64,h,0.38),"wine" if j%2 else "red","oct")
			_beam(Vector3(s*6.17,5.66,-16.88),Vector3(s*9.97,5.66,-16.88),0.11,"gold")
			for j in 5:
				var xx:float=s*(6.60+j*0.65)
				_round(Vector3(xx,5.60,-16.68),Vector3(0.57,0.49,0.23),"rose","orb")
		else:
			# Backlit observatory windows give the upper floor a late-night skyline.
			_box(Vector3(x,3.60,-17.54),Vector3(5.15,3.70,0.21),"gold")
			_box(Vector3(x,3.60,-17.38),Vector3(4.92,3.49,0.15),"night")
			for j in 10:
				var xx:float=x-2.20+j*0.49
				var h:=0.24+float((j*41)%11)*0.11
				_box(Vector3(xx,1.89+h*0.5,-17.24),Vector3(0.43,h,0.12),"glass")
				if j%2==0:
					_box(Vector3(xx,2.00+h*0.38,-17.15),Vector3(0.09,0.09,0.04),"lamp")
				var py:=3.5+sin(j*2.4)*0.77
				_round(Vector3(xx,py,-17.23),Vector3(0.08,0.08,0.05),"gilt","orb")
	# Edge band, painted ceiling panels and inlaid table shadow keep surfaces grounded.
	var shadow_color: String=["deepjade","deepwine","night"][n-1]
	_round(Vector3(0,0.078,0.08),Vector3(5.26,0.012,3.37),shadow_color)
	for x: float in [-6.0,6.0]:
		for z: float in [-8.8,3.0]:
			_box(Vector3(x,6.60,z),Vector3(5.25,0.045,4.10),"gold")
			_box(Vector3(x,6.56,z),Vector3(5.12,0.048,3.97),shadow_color if n==3 else "wood")
			_box(Vector3(x,6.52,z),Vector3(4.88,0.036,3.73),pale if n==1 else accent)
	if n==3:
		var center:=Vector3(0,4.32,0)
		for j in 24:
			var a:=TAU*j/24.0
			var b:=TAU*(j+1)/24.0
			var aa:=Vector3(cos(a)*1.07,sin(a)*0.54,sin(a)*0.67)
			var bb:=Vector3(cos(b)*1.07,sin(b)*0.54,sin(b)*0.67)
			_beam(center+aa,center+bb,0.043,"gilt")
		_round(center,Vector3(0.49,0.49,0.49),"blue","orb")


func build_floor(floor_number: int) -> Node3D:
	var n := clampi(floor_number,1,3)
	var accent: String = ["jade","wine","navy"][n-1]
	var pale: String = ["mint","rose","blue"][n-1]
	_begin("Salon" + str(n))
	_wall(Vector3(0,-0.20,0),Vector3(30.4,0.40,36.4),"marble","Ground")
	_wall(Vector3(0,3.40,-18),Vector3(30.4,6.8,0.4),pale,"Rear")
	_wall(Vector3(0,3.40,18),Vector3(30.4,6.8,0.4),pale,"Front")
	for s in [-1,1]:
		_wall(Vector3(s*15,3.40,0),Vector3(0.4,6.8,36.4),pale,"Side")
		_box(Vector3(s*14.73,0.78,0),Vector3(0.18,1.56,35.6),"wood")
		_box(Vector3(s*14.62,1.52,0),Vector3(0.18,0.13,35.8),"gold")
		_box(Vector3(s*14.45,6.31,0),Vector3(0.75,0.22,35.7),"ivory")
		for z in [-13.8,-5.4,3.0,13.4]:
			_column(s*13.5,z,6.58,0.70,true)
			_box(Vector3(s*14.70,3.95,z-0.30),Vector3(0.15,3.42,2.55),"gold")
			_box(Vector3(s*14.56,3.95,z-0.30),Vector3(0.10,3.25,2.37),"glass")
			_box(Vector3(s*14.47,4.86,z-0.30),Vector3(0.08,0.09,2.40),"gilt")
		_tree(s*5.1,-15.5,1.11)
		_lounge(s*8.62,-14.55,accent)
		_cabinet(s*11.1,-2.45,accent)
	_box(Vector3(0,6.79,0),Vector3(30.4,0.29,36.4),"stone" if n<3 else "navy")
	for z in [-12.0,-6.0,0.0,6.0,12.0]:
		_box(Vector3(0,6.57,z),Vector3(29.8,0.26,0.38),"wood")
	_tiles(accent)
	_door(-9.0,"wood","CASH" if n==1 else "LOBBY")
	_door(9.0,accent,"LIFT")
	_mural(n,accent,pale)
	_chandelier(4.55,3.9+n*0.18,pale)
	_table(n,accent)
	_room_identity(n,accent,pale)
	_atmosphere(false,n)
	if n==1:
		_exchange_desk()
	if n==3:
		for j in 37:
			var x:float = cos(j*2.40)*sqrt(float(j))*1.80
			var z:float = sin(j*2.40)*sqrt(float(j))*2.12
			_round(Vector3(x,6.59,z),Vector3(0.045 if j%3 else 0.081,0.025,0.065),"lamp","orb")
	_wash(Vector3(0,4.2,1.3),Color("ffe7c3"),2.35,17.0)
	_wash(Vector3(0,3.9,10.6),Color("fff0da"),1.20,12.2)
	_wash(Vector3(0,3.4,-12.2),Color("ffdeac"),1.0,11.2)
	# Unshaded ambient fallback is not needed: standalone world has a soft directional fill.
	var fill := DirectionalLight3D.new()
	fill.rotation_degrees = Vector3(-50,28,0)
	fill.light_color = Color("f9f0df")
	fill.light_energy = 0.82
	_stage.add_child(fill)
	return _end()
