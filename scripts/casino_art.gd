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
	"black":"342f33", "berry":"ad5149", "sky":"607e94",
	"baize_jade":"477c6a", "baize_wine":"7d4659", "baize_navy":"354861"
}
const LABELS := ["青玉骰厅", "绯绒牌厅", "星穹轮盘"]
const ROMAN := ["I", "II", "III"]
const CLOTHS := ["baize_jade", "baize_wine", "baize_navy"]
var _cloth_texture: ImageTexture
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

func _cloth_swatches() -> ImageTexture:
	if _cloth_texture != null:
		return _cloth_texture
	# Small seamless swatch; repeated in world space on the three tops only.
	var image := Image.create_empty(64, 64, true, Image.FORMAT_RGB8)
	for v in 64:
		for u in 64:
			var band := float((u + (v >> 1)) % 4 < 2)
			var strand := float((v + (u >> 1)) % 4 < 2)
			var fleck := float((u * 13 + v * 17 + u * v * 7) % 11) / 10.
			var level := .944 + .020 * band + .017 * strand + .019 * fleck
			image.set_pixel(u, v, Color(level, level, level))
	image.generate_mipmaps()
	_cloth_texture = ImageTexture.create_from_image(image)
	return _cloth_texture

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
		if key in CLOTHS:
			mat.roughness = .96
			mat.metallic_specular = .23
			mat.albedo_texture = _cloth_swatches()
			mat.uv1_triplanar = true
			mat.uv1_world_triplanar = true
			mat.uv1_scale = Vector3.ONE * 3.5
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
			c.top_radius = 0.0 if kind == "cone" else (0.30 if kind == "teacup" else 0.5)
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
		_round(at+Vector3(offset.x,0.1556,offset.y),Vector3(0.062,0.0035,0.062),"ink","oct")
	_round(at+Vector3(0.0,0,0.1556),Vector3(0.064,0.064,0.0035),"ink","orb")

func _table_profile(n: int) -> void:
	match n:
		1:
			for side: float in [-1.0,1.0]:
				var p:=Vector3(side*1.13,0.0,0)
				_box(p+Vector3.UP*0.18,Vector3(0.78,0.20,0.86),"wood")
				_box(p+Vector3.UP*0.44,Vector3(0.50,0.89,0.53),"wood")
				_box(p+Vector3(0,0.41,0.276),Vector3(0.08,0.63,0.014),"gold")
			_box(Vector3(0,0.38,0),Vector3(2.62,0.11,0.16),"wood")
			_round(Vector3(0,0.88,0),Vector3(4.48,0.23,2.77),"wood")
			_round(Vector3(0,1.00,0),Vector3(4.43,0.075,2.72),"gold")
			_round(Vector3(0,1.073,0),Vector3(4.33,0.09,2.62),"wood")
		2:
			for side: float in [-1.0,1.0]:
				var p:=Vector3(side*1.13,0.0,0)
				_round(p+Vector3.UP*0.16,Vector3(0.74,0.31,0.74),"deepwine","oct")
				_round(p+Vector3.UP*0.51,Vector3(0.42,0.79,0.42),"wood","oct")
				_round(p+Vector3.UP*0.26,Vector3(0.54,0.10,0.54),"gold","oct")
			_round(Vector3(0,0.88,0),Vector3(4.49,0.22,2.77),"deepwine")
			_round(Vector3(0,1.0,0),Vector3(4.44,0.051,2.74),"gold")
			_round(Vector3(0,1.084,0),Vector3(4.38,0.108,2.67),"wine")
			for j in 16:
				var a:=PI*j/15.0
				_round(Vector3(cos(a)*2.228,1.072,sin(a)*1.354),Vector3(0.047,0.052,0.044),"gilt","orb")
		3:
			# Inset bronze lyre base: filigree lives inside the existing solid footprint.
			_round(Vector3(0,0.08,0),Vector3(3.51,0.14,1.74),"ink","oct")
			_round(Vector3(0,0.155,0),Vector3(3.36,0.047,1.66),"gilt","oct")
			for side: float in [-1.0,1.0]:
				for j in 4:
					var spread:=(j-1.5)*0.10
					var a:=Vector3(side*(1.32+spread),0.16,0)
					var b:=Vector3(side*(0.68+spread*0.83),0.82,0)
					var m:=a.lerp(b,0.55)+Vector3(side*0.15,0,0)
					_beam(a,m,0.067,"gold")
					_beam(m,b,0.067,"gilt")
				_round(Vector3(side*0.75,0.47,0),Vector3(0.31,0.62,0.34),"ink","oct")
			_round(Vector3(0,0.88,0),Vector3(4.46,0.24,2.72),"navy")
			_round(Vector3(0,1.005,0),Vector3(4.48,0.043,2.74),"gilt")
			_round(Vector3(0,1.073,0),Vector3(4.55,0.09,2.80),"ink")
			for j in 8:
				var a:=PI*(j+0.5)/8.0
				_box(Vector3(cos(a)*2.24,0.927,sin(a)*1.347),Vector3(0.11,0.04,0.024),"gold",PI*0.5-a)
	_round(Vector3(0,1.146 if n==2 else 1.132,0),Vector3(4.02,0.02,2.35),CLOTHS[n-1])


func _table(n: int, felt: String) -> void:
	# Stools stop short of +Z: players coming from the lobby have a free approach.
	_table_profile(n)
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
	elif n==3:
		_round(Vector3(-0.26,1.388,0.0),Vector3(0.58,0.052,0.58),"navy","oct")
		_round(Vector3(-0.26,1.424,0.0),Vector3(0.24,0.112,0.24),"gilt","oct")
		_round(Vector3(-0.26,1.500,0.0),Vector3(0.103,0.075,0.103),"gilt","orb")



func _atmosphere(outdoors: bool, n := 1) -> void:
	var backdrop := WorldEnvironment.new()
	backdrop.name = "AtriumLight"
	var e := Environment.new()
	e.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	e.ambient_light_color = Color("c1cbd4") if outdoors else Color(["b6d3ba","e8b8ab","a4b7d7"][n-1])
	e.ambient_light_energy = 0.62 if outdoors else [0.49,0.39,0.37][n-1]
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
	# Edge band, painted ceiling panels and inlaid table shadow keep surfaces grounded.
	var shadow_color: String=["deepjade","deepwine","night"][n-1]
	_round(Vector3(0,0.078,0.08),Vector3(5.26,0.012,3.37),shadow_color)
	for x: float in [-6.0,6.0]:
		for z: float in [-8.8,3.0]:
			_box(Vector3(x,6.60,z),Vector3(5.25,0.045,4.10),"gold")
			_box(Vector3(x,6.56,z),Vector3(5.12,0.048,3.97),shadow_color if n==3 else "wood")
			_box(Vector3(x,6.52,z),Vector3(4.88,0.036,3.73),pale if n==1 else accent)


func _venue_set(n: int, accent: String) -> void:
	# The principal table keeps its axial sightline. The west half silhouettes
	# a garden, a chamber-music stage or a star gallery before the text is legible.
	match n:
		1: _winter_garden()
		2: _salon_stage()
		3: _night_gallery()
	var rug_color: String = ["deepjade","deepwine","night"][n-1]
	var at := Vector3(6.5,0,-3.0)
	_box(at+Vector3.UP*0.052,Vector3(4.4,0.018,3.36),"gold")
	_box(at+Vector3.UP*0.067,Vector3(4.34,0.018,3.30),rug_color)
	# Only a solid cabinet body; its whole +Z side remains approachable.
	var width: float = [1.94,2.30,2.78][n-1]
	_collision(at+Vector3.UP*0.58,Vector3(width,1.16,1.33),"SideTableCabinet")
	for s: float in [-1.0,1.0]:
		for z: float in [-0.49,0.49]:
			_round(at+Vector3(s*(width*0.43),0.39,z),Vector3(0.13,0.73,0.13),"wood","oct")
			_round(at+Vector3(s*(width*0.43),0.10,z),Vector3(0.20,0.08,0.20),"gold","oct")
	_box(at+Vector3.UP*0.81,Vector3(width,0.42,1.41),"wood")
	_box(at+Vector3(0,0.83,0.71),Vector3(width-0.17,0.24,0.05),accent)
	for s: float in [-1.0,1.0]:
		_box(at+Vector3(s*(width*0.5-0.07),0.81,0.73),Vector3(0.06,0.38,0.06),"gold")
	match n:
		1: _peg_cabinet(at)
		2: _tea_counter(at)
		3: _derby_case(at)

func _winter_garden() -> void:
	# A strip of arched greenhouse ribs, not a wall across the route.
	for z: float in [-10.0,-6.0,-2.0]:
		var c := Vector3(-7.75,2.8,z)
		for s: float in [-1.0,1.0]:
			var foot:=Vector3(c.x+s*2.85,0,z)
			_collision(foot+Vector3.UP*1.65,Vector3(0.20,3.30,0.20),"GardenPost")
			_beam(foot+Vector3.UP*0.13,foot+Vector3.UP*2.80,0.13,"jade")
			_round(foot+Vector3.UP*0.17,Vector3(0.32,0.24,0.32),"stone","oct")
		for j in 12:
			var a:=PI*j/12.0
			var b:=PI*(j+1)/12.0
			_beam(c+Vector3(2.85*cos(a),1.62*sin(a),0),c+Vector3(2.85*cos(b),1.62*sin(b),0),0.092,"gilt")
	for j in 5:
		var a:=PI*(j+1)/6.0
		var top:=Vector3(-7.75+2.85*cos(a),2.8+1.62*sin(a),-10.0)
		_beam(top,top+Vector3.BACK*8.0,0.055,"jade")
	for j in 2:
		var pot:=Vector3(-9.95,0,-7.9+j*3.9)
		_round(pot+Vector3.UP*0.38,Vector3(0.95,0.68,0.95),"stone","oct")
		_round(pot+Vector3.UP*0.71,Vector3(1.00,0.13,1.00),"gilt","oct")
		_collision(pot+Vector3.UP*0.60,Vector3(0.88,1.2,0.88),"GardenUrn")
		for k in 9:
			var a:=TAU*k/9.0
			var v:=Vector3(cos(a),0,sin(a))
			var p:=pot+Vector3.UP*0.72
			var tip:=p+v*(0.30+0.10*(k%3))+Vector3.UP*(1.06+0.29*sin(k*2.8))
			_beam(p,tip,0.034,"hedge")
			for h in 4:
				var mid:=p.lerp(tip,0.38+0.13*h)
				var d:=v.rotated(Vector3.UP,0.74 if h%2 else -0.74)
				_beam(mid,mid+d*(0.27-0.036*h)+Vector3.UP*0.17,0.08,"leaf" if k%3 else "mint")

func _salon_stage() -> void:
	var c := Vector3(-6.85,0,-6.2)
	_round(c+Vector3.UP*0.13,Vector3(5.70,0.26,3.36),"wood")
	_round(c+Vector3.UP*0.25,Vector3(5.66,0.09,3.32),"gold")
	_round(c+Vector3.UP*0.32,Vector3(5.59,0.10,3.28),"deepwine")
	# Two stepped collision volumes roughly follow the elliptical stage.
	_collision(c+Vector3.UP*0.18,Vector3(5.10,0.36,1.95),"RecitalDais")
	_collision(c+Vector3.UP*0.18,Vector3(3.62,0.36,2.90),"RecitalDais")
	# Left and right velour wings frame but never cover the piano and keys.
	var rail:=c+Vector3(0,3.92,-1.5)
	_beam(rail-Vector3.RIGHT*2.69,rail+Vector3.RIGHT*2.69,0.13,"gold")
	for s: float in [-1.0,1.0]:
		for j in 5:
			var x:=s*(2.52-0.14*j)
			var h:=3.43-0.23*j
			_round(c+Vector3(x,3.84-h*0.5,-1.50+(j%2)*0.10),Vector3(0.31,h,0.26),"wine" if j%2 else "deepwine","oct")
		_beam(c+Vector3(s*2.53,0.34,-1.50),c+Vector3(s*2.53,3.96,-1.50),0.12,"gold")
		_collision(c+Vector3(s*2.42,1.98,-1.47),Vector3(0.63,3.36,0.32),"VelvetWing")
	for j in 9:
		var a:=PI*(j+1)/10.0
		_round(c+Vector3(cos(a)*2.58,0.37,sin(a)*1.53),Vector3(0.12,0.12,0.12),"lamp","orb")
	var p:=c+Vector3(0,0.35,-0.05)
	for foot in [Vector3(-0.63,0,0.42),Vector3(0.71,0,0.40),Vector3(0.37,0,-0.71)]:
		_round(p+foot+Vector3.UP*0.46,Vector3(0.15,0.91,0.15),"black","oct")
		_round(p+foot+Vector3.UP*0.08,Vector3(0.22,0.14,0.22),"gold","orb")
	_round(p+Vector3(0.16,0.98,-0.24),Vector3(1.56,0.45,1.80),"black")
	_box(p+Vector3(0,0.94,0.33),Vector3(1.85,0.46,0.68),"black")
	_box(p+Vector3(0,0.85,0.69),Vector3(1.87,0.16,0.37),"wood")
	_box(p+Vector3(0,0.95,0.72),Vector3(1.65,0.07,0.25),"paper")
	for j in 21:
		var x:=-0.78+j*0.078
		_box(p+Vector3(x,0.99,0.73),Vector3(0.008,0.009,0.25),"wood")
		if j%7 in [0,1,3,4,5]:
			_box(p+Vector3(x,1.018,0.67),Vector3(0.034,0.055,0.15),"black")
	_draw("disc","black",p+Vector3(0.12,1.56,-0.24),Vector3(1.64,0.08,1.80),Basis(Vector3.BACK,-0.40))
	_beam(p+Vector3(-0.48,1.14,0.17),p+Vector3(-0.56,1.82,0.11),0.048,"gold")
	_collision(p+Vector3(0,0.76,-0.04),Vector3(1.80,1.48,1.62),"SalonPiano")

func _night_gallery() -> void:
	# Brass meridian sphere on a solid, near-field observatory plinth.
	var p:=Vector3(-6.2,1.58,-4.4)
	_round(Vector3(p.x,0.16,p.z),Vector3(2.82,0.28,2.82),"night","oct")
	_round(Vector3(p.x,0.34,p.z),Vector3(2.32,0.13,2.32),"gold","oct")
	_round(Vector3(p.x,0.75,p.z),Vector3(0.65,0.81,0.65),"navy","oct")
	_round(Vector3(p.x,1.10,p.z),Vector3(1.47,0.16,1.47),"gilt","oct")
	_collision(Vector3(p.x,0.93,p.z),Vector3(2.20,1.86,2.20),"MeridianGlobe")
	var center:=p+Vector3.UP*0.80
	var tilted:=Basis(Vector3.BACK,-0.41)
	for band in 3:
		var b:=tilted*Basis(Vector3.UP,band*PI/3.0)
		var span:=0.97+0.12*band
		for k in 28:
			var a:=TAU*k/28.0
			var next:=TAU*(k+1)/28.0
			_beam(center+b*Vector3(cos(a),sin(a),0)*span,center+b*Vector3(cos(next),sin(next),0)*span,0.05,"gilt" if band==1 else "copper")
	_beam(center-tilted*Vector3.UP*1.38,center+tilted*Vector3.UP*1.38,0.08,"gold")
	_round(center,Vector3.ONE*0.51,"blue","orb")

func _peg_cabinet(p: Vector3) -> void:
	var tilt:=Basis(Vector3.RIGHT,0.46)
	var c:=p+Vector3(0,1.24,-0.05)
	_draw("box","gold",c,Vector3(1.98,0.17,1.60),tilt)
	_draw("box","deepjade",c+tilt*Vector3.UP*0.11,Vector3(1.82,0.09,1.46),tilt)
	for s: float in [-1.0,1.0]:
		_draw("box","wood",c+tilt*Vector3(s*0.96,0.20,0),Vector3(0.095,0.22,1.6),tilt)
	# Match the four left/right deflections in Peg, widening to seven slots.
	for row in 4:
		for column in 3 + row:
			var x := (float(column) - .5 * float(2 + row)) * .243
			_draw("oct","gilt",c+tilt*Vector3(x,0.20,-.42+float(row)*.22),Vector3(0.043,0.105,0.043),tilt)
	for j in 8:
		_draw("box","gold",c+tilt*Vector3(-0.85+j*0.243,0.20,0.51),Vector3(0.028,0.09,0.28),tilt)
	for j in 3:
		_draw("box","mint",c+tilt*Vector3(-0.243+0.243*j,0.17,-0.66),Vector3(0.14,0.025,0.08),tilt)
	_round(c+tilt*Vector3(-0.243,0.265,-0.58),Vector3.ONE*0.13,"paper","orb")

func _tea_counter(p: Vector3) -> void:
	_round(p+Vector3.UP*1.05,Vector3(2.65,0.15,1.75),"gold","oct")
	_round(p+Vector3.UP*1.14,Vector3(2.57,0.07,1.69),"deepwine","oct")
	_round(p+Vector3.UP*1.18,Vector3(2.33,0.05,1.42),"rose","oct")
	_round(p+Vector3.UP*1.212,Vector3(2.25,0.035,1.34),"deepwine","oct")
	for j in 3:
		var cup:=p+Vector3(-0.67+j*0.67,1.24,0.03)
		_round(cup,Vector3(0.57,0.06,0.57),"gold")
		_round(cup+Vector3.UP*0.17,Vector3(0.48,0.28,0.48),"paper","teacup")
		_round(cup+Vector3.UP*0.049,Vector3(0.482,0.023,0.482),"navy")
		_round(cup+Vector3.UP*0.319,Vector3(0.25,0.028,0.25),"ivory")
		_round(cup+Vector3.UP*0.336,Vector3(0.19,0.012,0.19),"blue")
		for side:float in [-1.0,1.0]:
			_draw("orb","navy",cup+Vector3(side*0.057,0.17,0.185),Vector3(0.082,0.031,0.021),Basis(Vector3.BACK,side*0.57))
	var flower:=p+Vector3(0.72,1.25,0.43)
	for k in 5:
		var a:=k*TAU/5.
		_round(flower+Vector3(cos(a)*0.06,0,sin(a)*0.06),Vector3(0.085,0.04,0.085),"gilt","orb")
	_round(flower+Vector3.UP*0.025,Vector3.ONE*0.05,"rose","orb")

func _derby_case(p: Vector3) -> void:
	_box(p+Vector3.UP*1.04,Vector3(2.96,0.16,1.73),"gold")
	_box(p+Vector3.UP*1.14,Vector3(2.84,0.07,1.61),"navy")
	for k in 4:
		_beam(p+Vector3(-1.33,1.20,-0.73+k*0.48),p+Vector3(1.33,1.20,-0.73+k*0.48),0.033,"gilt")
	for k in 3:
		var tint:String=["jade","rose","gilt"][k]
		var c:=p+Vector3(-0.97+k*0.76,1.19,-0.48+k*0.48)
		_beam(c+Vector3(-0.29,0,0),c+Vector3(0.29,0,0),0.065,tint)
		_draw("orb",tint,c+Vector3(0,0.25,0),Vector3(0.42,0.19,0.15))
		_beam(c+Vector3(0.10,0.24,0),c+Vector3(0.18,0.41,0),0.12,tint)
		_round(c+Vector3(0.23,0.41,0),Vector3(0.20,0.10,0.10),tint,"orb")
		for side: float in [-1.0,1.0]:
			_round(c+Vector3(0.17,0.477,side*0.041),Vector3(0.052,0.092,0.045),tint,"cone")
			_round(c+Vector3(0.229,0.43,side*0.050),Vector3.ONE*0.024,"black","orb")
		_beam(c+Vector3(0.112,0.32,0),c+Vector3(0.161,0.424,0),0.084,"wood")
		for j in 5:
			_box(p+Vector3(1.10,1.187,-0.68+k*0.48+j*0.09),Vector3(0.09,0.013,0.09),"paper" if j%2 else "ink")
		for s: float in [-1.0,1.0]:
			_beam(c+Vector3(s*0.14,0.20,-0.04),c+Vector3(s*0.18,0.05,-0.04),0.044,tint)
			_beam(c+Vector3(s*0.11,0.21,0.05),c+Vector3(s*0.061,0.04,0.06),0.042,tint)
		_beam(c+Vector3(-0.15,0.31,0),c+Vector3(-0.27,0.21,0.03),0.062,"wood")
		var end:=p+Vector3(1.22,1.19,-0.48+k*0.48)
		_box(end+Vector3.UP*0.10,Vector3(0.038,0.22,0.035),"gold")
		_box(end+Vector3(-0.075,0.20,0),Vector3(0.15,0.081,0.03),tint)


func _approach_floor(n: int) -> void:
	var center := Vector3(0,0.071,6.45)
	match n:
		1:
			# A low, matte arcade runway: a visual route, never a raised threshold.
			_box(center,Vector3(5.10,0.026,12.40),"deepjade")
			for s: float in [-1.0,1.0]:
				_box(center+Vector3(s*2.47,0.015,0),Vector3(0.10,0.014,12.30),"gold")
				for j in 6:
					_box(center+Vector3(s*2.16,0.013,(-5.15+j*2.05)),Vector3(0.33,0.013,0.44),"mint",PI/4.0)
				var p:=Vector3(s*7.5,0,6.6)
				if s<0.0:_arcade_fixture(p, "ArcadeStation")
				else:_arcade_bench(p)
		2:
			_box(center,Vector3(4.70,0.028,12.20),"deepwine")
			for s: float in [-1.0,1.0]:
				_box(center+Vector3(s*2.13,0.018,0),Vector3(0.035,0.013,12.0),"gilt")
				_box(center+Vector3(s*2.27,0.018,0),Vector3(0.085,0.013,12.0),"rose")
				# The opening is 9.5 m wide, above the walk path.
				var arch:=Vector3(s*5.13,0,4.22)
				_wall(arch+Vector3.UP*1.92,Vector3(0.35,3.84,0.54),"wood","ParlorPost")
				_box(arch+Vector3.UP*0.19,Vector3(0.59,0.36,0.67),"gold")
				_box(arch+Vector3.UP*3.61,Vector3(0.59,0.25,0.67),"gold")
				for j in 5:
					var off:=s*(0.20+0.16*j)
					_round(arch+Vector3(off,2.13+0.067*j,0),Vector3(0.27,3.42-0.17*j,0.28),"wine" if j%2 else "deepwine","oct")
				_salon_booth(Vector3(s*10.8,0,4.26),s)
			_box(Vector3(0,3.86,4.22),Vector3(10.75,0.28,0.62),"deepwine")
			_box(Vector3(0,3.72,4.56),Vector3(10.75,0.071,0.07),"gold")
		3:
			_box(center,Vector3(4.90,0.026,12.30),"night")
			for s: float in [-1.0,1.0]:
				_box(center+Vector3(s*2.33,0.014,0),Vector3(0.043,0.010,12.13),"gold")
				_box(center+Vector3(s*2.16,0.010,0),Vector3(0.045,0.010,12.13),"blue")
				var p:=Vector3(s*7.10,0,7.18)
				_round(p+Vector3.UP*0.16,Vector3(0.77,0.30,0.77),"ink","oct")
				_round(p+Vector3.UP*0.77,Vector3(0.13,1.46,0.13),"copper","oct")
				_round(p+Vector3.UP*1.50,Vector3(0.39,0.12,0.39),"gilt","oct")
				_round(p+Vector3.UP*1.69,Vector3(0.27,0.36,0.27),"lamp","orb")
				_collision(p+Vector3.UP*0.74,Vector3(0.58,1.48,0.58),"ObservatoryGuide")
			for j in 5:
				var c:=center+Vector3(0,0.021,j*2.17-4.2)
				for k in 8:
					var a:=TAU*k/8.0
					var v:=Vector3(cos(a),0,sin(a))
					_beam(c+v*0.08,c+v*(0.36 if k%2 else 0.51),0.025,"gilt")
				_round(c,Vector3(0.16,0.016,0.16),"blue")
	# Keep the original direction diamonds visible above the runner.
	if n != 3:
		for i in 4:
			var z:=3.8+i*2.38
			_box(Vector3(0,0.101,z),Vector3(0.32,0.013,0.32),"gilt",PI/4.0)
			_box(Vector3(0,0.111,z),Vector3(0.21,0.009,0.21),"deepwine" if n==2 else "deepjade",PI/4.0)

func _arcade_fixture(p: Vector3, label: String) -> void:
	# Token shelf/receipt counter, deliberately decorative. Low game-board
	# silhouettes leave the first floor open in contrast with the card salon.
	_wall(p+Vector3.UP*0.40,Vector3(2.23,0.79,0.99),"wood",label)
	_box(p+Vector3.UP*0.86,Vector3(2.46,0.14,1.17),"gold")
	_box(p+Vector3.UP*0.95,Vector3(2.32,0.066,1.10),"jade")
	_box(p+Vector3(0,0.39,0.51),Vector3(1.86,0.59,0.055),"deepjade")
	for j in 3:
		var x:=-0.70+j*0.70
		_box(p+Vector3(x,1.03,-0.1),Vector3(0.51,0.10,0.64),"wood")
		_box(p+Vector3(x,1.10,-0.1),Vector3(0.43,0.04,0.53),"mint")
		for k in 4:
			_round(p+Vector3(x-0.13+k*0.085,1.13,-0.03),Vector3(0.062,0.03,0.062),"paper","oct")
	for side: float in [-1.0,1.0]:
		_box(p+Vector3(side*0.93,1.24,-0.48),Vector3(0.10,0.60,0.10),"gold")
	_box(p+Vector3(0,1.59,-0.48),Vector3(2.16,0.20,0.17),"wood")
	for side:float in [-1.0,1.0]:
		_round(p+Vector3(side*0.74,1.43,-0.428),Vector3(0.14,0.15,0.14),"lamp","orb")

func _arcade_bench(p: Vector3) -> void:
	_wall(p+Vector3.UP*0.24,Vector3(2.45,0.48,0.81),"wood","ArcadeBench")
	_box(p+Vector3.UP*0.54,Vector3(2.70,0.14,0.93),"jade")
	for side:float in [-1.0,1.0]:
		var x:=side*1.03
		_box(p+Vector3(x,0.16,0.02),Vector3(0.14,0.30,0.94),"gilt")
		_round(p+Vector3(x,0.72,-0.21),Vector3(0.18,0.27,0.18),"wood","oct")
	_box(p+Vector3(0,0.93,-0.24),Vector3(2.64,0.25,0.13),"mint")

func _salon_booth(p: Vector3, side: float) -> void:
	# Offset from the walkway and elevator approach so the table seats read
	# at eye level without blocking the user's input loops.
	_wall(p+Vector3.UP*0.37,Vector3(2.80,0.72,1.06),"wood","ParlorBooth")
	_box(p+Vector3.UP*0.71,Vector3(2.98,0.23,1.11),"wine")
	for j in 7:
		var x:=-1.27+j*0.42
		_box(p+Vector3(x,1.11,-0.49),Vector3(0.415,0.88,0.31),"wine" if j%2 else "deepwine")
		_round(p+Vector3(x,1.16,-0.31),Vector3(0.055,0.055,0.03),"gold","orb")
	for s: float in [-1.0,1.0]:
		_box(p+Vector3(s*1.46,0.77,0.02),Vector3(0.16,0.41,1.13),"gold")
	var table:=p+Vector3(-0.20*side,0,1.02)
	_round(table+Vector3.UP*0.30,Vector3(0.16,0.60,0.16),"gold","oct")
	_round(table+Vector3.UP*0.61,Vector3(0.98,0.11,0.82),"wood","oct")
	_round(table+Vector3.UP*0.68,Vector3(0.90,0.038,0.76),"gold","oct")
	_round(table+Vector3.UP*0.82,Vector3(0.094,0.27,0.094),"copper","oct")
	_round(table+Vector3.UP*0.98,Vector3(0.31,0.22,0.31),"lamp","cone")
	_collision(table+Vector3.UP*0.35,Vector3(0.88,0.70,0.76),"ParlorSideTable")

func _pendants(n: int) -> void:
	var y:=4.70
	match n:
		1:
			# Three honest pendant shades instead of the formal parlor fixture.
			for j in 3:
				var x:=(j-1)*1.12
				_beam(Vector3(x,6.75,0),Vector3(x,y+0.28,0),0.047,"wood")
				_round(Vector3(x,y,0),Vector3(0.72,0.43,0.72),"jade","cone")
				_round(Vector3(x,y-0.22,0),Vector3(0.75,0.047,0.75),"gold")
				_round(Vector3(x,y-0.27,0),Vector3(0.57,0.11,0.57),"lamp","orb")
		2:
			_chandelier(y,4.35,"rose")
			for k in 9:
				var a:=TAU*k/9.0
				var d:=Vector3(cos(a),0,sin(a))
				var p:=Vector3(0,y+0.78,0)+d*1.39
				_beam(p,p-Vector3.UP*0.33,0.075,"gold")
				_round(p-Vector3.UP*0.48,Vector3(0.16,0.36,0.16),"lamp","orb")
		3:
			# Floating armillary double ring in place of a stock chandelier.
			_round(Vector3(0,6.47,0),Vector3(0.41,0.27,0.41),"gilt","oct")
			for j in 3:
				var a:=TAU*j/3.0
				_beam(Vector3(cos(a)*0.12,6.34,sin(a)*0.12),Vector3(cos(a)*1.72,4.99,sin(a)*1.72),0.029,"gold")
			for j in 2:
				var c:=Vector3(0,y+0.29+j*0.55,0)
				var tilt:=Basis(Vector3.BACK,-0.11 if j else 0.17)
				var radius:=2.18-j*0.47
				for k in 40:
					var a:=TAU*k/40.0
					var b:=TAU*(k+1)/40.0
					var p:=c+tilt*Vector3(cos(a),0,sin(a))*radius
					var q:=c+tilt*Vector3(cos(b),0,sin(b))*radius
					_beam(p,q,0.061,"gold")
					_beam(p-Vector3.UP*0.048,q-Vector3.UP*0.048,0.025,"lamp")
					if k%5==0:_round(p-Vector3.UP*0.12,Vector3(0.095,0.24,0.095),"gilt","orb")
			_round(Vector3(0,4.98,0),Vector3(0.47,0.47,0.47),"blue","orb")
			_make_observatory_clock()

func _make_observatory_clock() -> void:
	# Only the suspended dial animates. Autoplay follows room lifetime and
	# never drives gameplay, audio or saved state.
	var hanger:=Node3D.new()
	hanger.name="SiderealDial"
	hanger.position=Vector3(0,4.98,0)
	_stage.add_child(hanger)
	var rim:=MeshInstance3D.new()
	var mesh:=TorusMesh.new()
	mesh.inner_radius=0.64
	mesh.outer_radius=0.68
	mesh.rings=36
	mesh.ring_segments=10
	rim.mesh=mesh
	rim.rotation.z=0.63
	rim.material_override=_material("gilt")
	hanger.add_child(rim)
	var clock:=AnimationPlayer.new()
	hanger.add_child(clock)
	var turn:=Animation.new()
	turn.length=84.0
	turn.loop_mode=Animation.LOOP_LINEAR
	var track:=turn.add_track(Animation.TYPE_VALUE)
	turn.track_set_path(track,NodePath(".:rotation:y"))
	turn.track_insert_key(track,0.0,0.0)
	turn.track_insert_key(track,84.0,TAU)
	var clips:=AnimationLibrary.new()
	clips.add_animation(&"sidereal_turn",turn)
	clock.add_animation_library(&"",clips)
	clock.autoplay="sidereal_turn"

func _upper_panorama() -> void:
	# Continuous framed glass. One low skyline and a sparse fixed constellation
	# avoid using identical flat windows on all sides of the hotel.
	for j in 7:
		var x:=-12.45+4.15*j
		var c:=Vector3(x,3.55,-17.52)
		_box(c,Vector3(4.02,4.78,0.19),"night")
		_box(c+Vector3(-2.02,0,0.16),Vector3(0.083,4.82,0.11),"gold")
		_box(c+Vector3(2.02,0,0.16),Vector3(0.083,4.82,0.11),"gold")
		for y: float in [-2.36,2.36]:
			_box(c+Vector3(0,y,0.16),Vector3(4.10,0.085,0.14),"gold")
		for k in 8:
			var xx:=-1.77+0.50*k
			var h:=0.31+0.091*((k*17+j*13)%16)
			_box(c+Vector3(xx,-2.21+h*0.5,0.13),Vector3(0.44,h,0.07),"navy" if k%3 else "glass")
			if (k+j)%3==0:
				_box(c+Vector3(xx+0.05,-2.12+h*0.61,0.18),Vector3(0.071,0.097,0.022),"lamp")
			var star:=c+Vector3(xx,0.14+1.50*sin(j*2.5+k*1.43),0.15)
			_round(star,Vector3.ONE*(0.115 if k%4==0 else 0.065),"lamp","orb")
	var points:=[Vector3(-4.3,4.60,-17.29),Vector3(-2.73,5.42,-17.29),Vector3(-1.14,4.80,-17.29),Vector3(0.42,5.19,-17.29),Vector3(2.12,4.90,-17.29),Vector3(3.55,5.45,-17.29)]
	for j in points.size():
		var p:Vector3=points[j]
		_round(p,Vector3.ONE*0.16,"lamp","orb")
		if j>0:_beam(points[j-1],p,0.023,"gold")
	_box(Vector3(0,1.11,-17.25),Vector3(29.24,0.14,0.32),"gilt")
	_box(Vector3(0,0.89,-17.31),Vector3(29.24,0.26,0.24),"wood")


func _focus_table(n: int) -> void:
	# A single local key gives models contact shadows and material highlights.
	# Fill and navigation remain readable when this cone is behind the visitor.
	var key := SpotLight3D.new()
	key.name = "TableKey"
	var origin := Vector3(-1.35, 4.62, 2.60)
	var target := Vector3(0., .83, .10)
	key.transform = Transform3D(Basis.looking_at(target - origin, Vector3.UP), origin)
	key.light_color = Color(["fff4dc", "ffd7b8", "ffe3af"][n - 1])
	key.light_energy = [2.25, 2.55, 2.75][n - 1]
	key.spot_range = 9.0
	key.spot_angle = [40.0, 36.0, 34.0][n - 1]
	key.spot_attenuation = 1.25
	key.shadow_enabled = true
	_stage.add_child(key)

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
	_approach_floor(n)
	_door(-9.0,"wood","CASH" if n==1 else "LOBBY")
	_door(9.0,accent,"LIFT")
	if n==3:
		_upper_panorama()
	else:
		_mural(n,accent,pale)
	_pendants(n)
	_table(n,accent)
	_room_identity(n,accent,pale)
	_venue_set(n,accent)
	_atmosphere(false,n)
	if n==1:
		_exchange_desk()
	if n==3:
		for j in 37:
			var x:float = cos(j*2.40)*sqrt(float(j))*1.80
			var z:float = sin(j*2.40)*sqrt(float(j))*2.12
			_round(Vector3(x,6.59,z),Vector3(0.045 if j%3 else 0.081,0.025,0.065),"lamp","orb")
	_wash(Vector3(0,4.2,1.3),Color("ffe7c3"),1.48,17.0)
	_wash(Vector3(0,3.9,10.6),Color("fff0da"),1.20,12.2)
	_wash(Vector3(-6.5,3.4,-5.4),Color(["e0f3cb","ffc19b","a9ceff"][n-1]),2.05,9.2)
	_wash(Vector3(6.4,3.0,-2.3),Color(["ffe6b8","ffd8b9","ffe2a4"][n-1]),1.45,6.8)
	# Unshaded ambient fallback is not needed: standalone world has a soft directional fill.
	var fill := DirectionalLight3D.new()
	fill.rotation_degrees = Vector3(-50,28,0)
	fill.light_color = Color("f9f0df")
	fill.light_energy = [0.63,0.48,0.43][n-1]
	_focus_table(n)
	_stage.add_child(fill)
	match n:
		1: preload("res://scripts/casino_floor1_finish.gd").build(self)
		2: preload("res://scripts/casino_floor2_finish.gd").build(self)
		3: preload("res://scripts/casino_floor3_finish.gd").build(self)
	return _end()
