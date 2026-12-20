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
	"arcade_cement":"98988b", "cement_seam":"777b71", "arcade_plaster":"bfbda7",
	"block_mortar":"a39f91", "block_a":"b4afa0", "block_b":"a8a697", "utility_trim":"53605a",
	"parlor_wall":"b89b83", "oak_dark":"674935", "oak_mid":"805c42", "oak_light":"906a4e",
	"parlor_rug":"693949", "rug_stitch":"b88871", "limestone":"c5c0b3",
	"limestone_b":"b0b0aa", "stone_joint":"8c989e", "stone_border":"424d61",
	"blue_marquina":"4b5260", "plum_marquina":"4e4855", "baize_jade":"477c6a", "baize_wine":"7d4659", "baize_navy":"354861"
}
const LABELS := ["青玉骰厅", "绯绒牌厅", "星穹轮盘"]
const ROMAN := ["I", "II", "III"]
const STOREY := 6.8
const WIDTH := 30.4
const DEPTH := 36.4
const EXTERIOR_FRONT := 4.19
const EXTERIOR_BACK := EXTERIOR_FRONT - DEPTH
const BACK_WINDOW_COLUMNS := [-14.47,-6.22,6.22,14.47]
const CLOTHS := ["baize_jade", "baize_wine", "baize_navy"]
const ARCADE_FELT_TOP := 1.150
var _cloth_texture: ImageTexture
var _finish_textures: Dictionary = {}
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

func _floor_finish(key: String) -> ImageTexture:
	if _finish_textures.has(key):
		return _finish_textures[key]
	# Subtle seamless relief in albedo only. Arch and furniture silhouettes do
	# the differentiation; this keeps the materials legible when looking down.
	var img := Image.create_empty(128,128,true,Image.FORMAT_RGB8)
	for py in 128:
		for px in 128:
			var u := TAU*float(px)/128.
			var v := TAU*float(py)/128.
			var noise := float((px*37+py*67+px*py*13)%127)/126.
			var value := .951 + .031*noise
			if key == "stone":
				var cloud := .5+.5*(sin(u+1.5*sin(v))*cos(v+.46*sin(2.*u)))
				var grain := .5+.5*cos(2.*u+3.*v+sin(2.*v))*sin(3.*u-v)
				value -= .021*cloud+.011*grain
			else:
				value -= .041*(.5+.5*sin(2.*u+v)*cos(u-2.*v))
			img.set_pixel(px,py,Color(value,value,value))
	img.generate_mipmaps()
	var texture := ImageTexture.create_from_image(img)
	_finish_textures[key] = texture
	return texture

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
		if key in ["arcade_cement","limestone","limestone_b","blue_marquina","plum_marquina"]:
			var is_cement := key == "arcade_cement"
			mat.albedo_texture = _floor_finish("cement" if is_cement else "stone")
			mat.uv1_triplanar = true
			mat.uv1_world_triplanar = true
			mat.uv1_scale = Vector3.ONE*(1.18 if is_cement else .83)
			mat.roughness = .97 if is_cement else (.42 if key.ends_with("_marquina") else .67)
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

func _wash(at: Vector3, tint: Color, energy: float, reach: float, fixture: StringName = &"") -> void:
	var light := OmniLight3D.new()
	if fixture != &"":
		light.name = fixture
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
	_box(Vector3(0,20.62,2.94),Vector3(4.0,0.35,4.0),"stone")
	_box(Vector3(0,21.16,2.94),Vector3(2.58,0.92,2.58),"glass")
	for sx in [-1,1]:
		for sz in [-1,1]:
			_box(Vector3(sx*1.33,21.17,2.94+sz*1.33),Vector3(0.14,1.12,0.14),"gilt")
	_round(Vector3(0,21.82,2.94),Vector3(3.95,0.69,3.95),"navy","cone")
	_round(Vector3(0,22.24,2.94),Vector3(0.22,0.37,0.22),"gilt","orb")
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
		var z := -38.0-cos(j*1.7)*2.2
		var h := 2.8+0.67*((j*7)%5)
		_round(Vector3(x,h*0.50,z),Vector3(3.1,h,3.1),"hedge" if j%2 else "leaf","cone")

func _estate_structure() -> void:
	# The 30.4 × 36.4 meter envelope now matches all three interior shells.
	# A solid perimeter, a real open portal, and separate continuous floor bands.
	var front := EXTERIOR_FRONT
	var rear := EXTERIOR_BACK
	var mid := (front+rear)*.5
	var total := STOREY*3.
	for side: float in [-1.,1.]:
		_wall(Vector3(side*8.83,3.4,front),Vector3(12.74,6.8,.48),"stone","ExteriorFrontBayL" if side<0. else "ExteriorFrontBayR")
		_wall(Vector3(side*15.,total*.5,mid),Vector3(.4,total,DEPTH),"stone","ExteriorSideWall")
		_box(Vector3(side*2.54,2.0,front+.36),Vector3(.34,4.0,.88),"ivory")
		_box(Vector3(side*2.77,2.03,front+.51),Vector3(.16,4.23,.47),"gilt")
		# Open leaves tuck along the jamb rather than crossing the player path.
		_box(Vector3(side*2.20,1.50,front-.74),Vector3(.13,3.0,1.58),"ink")
		_box(Vector3(side*2.125,1.52,front-.67),Vector3(.035,2.53,1.16),"glass")
		for j in 5:
			var z:=front-4.3-j*6.72
			_box(Vector3(side*15.23,10.22,z),Vector3(.31,total,.44),"ivory")
			for k in 3:
				var h:=2.80+STOREY*k
				_box(Vector3(side*15.27,h,z-2.61),Vector3(.19,2.84,3.1),"ink")
				_box(Vector3(side*15.395,h,z-2.61),Vector3(.08,2.56,2.82),"glass" if k!=2 else "navy")
	_wall(Vector3(0,5.41,front),Vector3(5.01,2.78,.52),"ivory","ExteriorPortalHeader")
	_wall(Vector3(0,13.60,front),Vector3(WIDTH,13.60,.54),"stone","ExteriorUpperFacade")
	# A projecting entrance pavilion and two subordinate balcony bays express
	# a single venue hierarchy rather than three lines of identical windows.
	_box(Vector3(0,12.43,front+.49),Vector3(6.42,15.65,.80),"limestone")
	_box(Vector3(0,18.93,front+.918),Vector3(5.85,1.1,.09),"stone_border")
	for side: float in [-1.,1.]:
		var x:=side*3.12
		_box(Vector3(x,12.61,front+1.02),Vector3(.42,15.19,.36),"ivory")
		_box(Vector3(x,5.13,front+1.11),Vector3(.55,.56,.47),"limestone_b")
		for y: float in [7.18,13.72,20.15]:
			_box(Vector3(x,y,front+1.08),Vector3(.57,.28,.48),"ivory")
		var bay_x:=side*9.20
		_box(Vector3(bay_x,7.17,front+.87),Vector3(6.78,.38,1.74),"ivory")
		_box(Vector3(bay_x,7.39,front+1.06),Vector3(6.55,.11,1.48),"marble")
		_box(Vector3(bay_x,8.18,front+1.73),Vector3(6.62,.090,.12),"copper")
		for j in 11:
			var slot:=bay_x+(j-5)*.636
			_box(Vector3(slot,7.81,front+1.73),Vector3(.058,.75,.053),"ink")
		for j in 5:
			_box(Vector3(bay_x+(j-2)*1.43,6.91,front+.34),Vector3(.34,.32,.68),"limestone_b")
		_box(Vector3(bay_x,19.34,front+.53),Vector3(6.74,.39,.68),"stone_border")
		for j in 7:
			var slot:=bay_x+(j-3)*.91
			_box(Vector3(slot,19.41,front+.911),Vector3(.155,.183,.046),"copper")
	for y:float in [7.08,13.82,20.11]:
		_box(Vector3(0,y,front+.94),Vector3(6.65,.28,.36),"stone_border")
	_box(Vector3(0,20.33,front+.81),Vector3(7.08,.21,1.16),"ivory")
	_box(Vector3(0,20.49,front+.23),Vector3(6.78,.18,2.31),"copper")
	# Back fenestration matches the real upper window openings inside.
	_wall(Vector3(0,6.8,rear),Vector3(WIDTH,13.6,.42),"stone","ExteriorBackWall")
	var sill_top:=13.60+1.14
	_wall(Vector3(0,13.60+.57,rear),Vector3(WIDTH,1.14,.42),"ivory","ExteriorPanoramaSill")
	_wall(Vector3(0,20.17,rear),Vector3(WIDTH,.46,.43),"ivory","ExteriorPanoramaHeader")
	for x: float in BACK_WINDOW_COLUMNS:
		_wall(Vector3(x,17.40,rear),Vector3(.85,5.36,.43),"stone","ExteriorPanoramaPier")
	for j in BACK_WINDOW_COLUMNS.size()-1:
		var x1: float=BACK_WINDOW_COLUMNS[j]
		var x2: float=BACK_WINDOW_COLUMNS[j+1]
		var x:=(x1+x2)*.5
		_box(Vector3(x,17.33,rear+.05),Vector3(x2-x1-.84,5.24,.105),"navy")
		_box(Vector3(x,17.33,rear+.13),Vector3(.105,5.18,.10),"copper")
	# A player can enter the short vestibule up to its inner threshold.
	_wall(Vector3(0,1.85,-.40),Vector3(4.44,3.7,.31),"ink","ExteriorVestibuleDoor")
	_box(Vector3(0,1.65,-.22),Vector3(3.45,2.95,.08),"glass")
	_box(Vector3(0,.017,1.90),Vector3(4.44,.033,4.72),"arcade_cement")
	for side: float in [-1.,1.]:
		_wall(Vector3(side*2.32,1.90,1.9),Vector3(.38,3.8,4.16),"ivory","ExteriorVestibuleJamb")
		_box(Vector3(side*2.04,1.73,1.38),Vector3(.18,.34,.30),"lamp")
	_box(Vector3(0,3.85,1.86),Vector3(4.65,.21,4.25),"wood")
	_box(Vector3(0,3.70,2.25),Vector3(.68,.09,.31),"lamp")
	_wash(Vector3(0,2.95,1.4),Color("ffdab0"),1.80,5.6)
	for k in 3:
		var deck:=STOREY*k
		_box(Vector3(0,deck+.19,front+.225),Vector3(WIDTH+.15,.27,.40),"ivory")
		_box(Vector3(0,deck+6.63,front+.22),Vector3(WIDTH+.48,.27,.54),"ivory")
		for side: float in [-1.,1.]:
			for xx: float in [4.70,8.78,12.75]:
				_facade_bay(side*xx,deck+3.4,front+.25,2.52)
			_box(Vector3(side*15.14,deck+6.57,mid),Vector3(.52,.32,DEPTH+.26),"ivory")
		for x: float in [-1.63,0.,1.63]:
			if k>0:_facade_bay(x,deck+3.32,front+.94,1.22)
	_box(Vector3(0,20.43,mid),Vector3(WIDTH+.65,.31,DEPTH+.51),"ink")
	_box(Vector3(0,20.62,mid),Vector3(WIDTH-.51,.16,DEPTH-.41),"navy")
	for side: float in [-1.,1.]:
		_box(Vector3(side*14.64,20.89,mid),Vector3(.40,.52,DEPTH-.17),"stone")
	_box(Vector3(0,20.86,front),Vector3(WIDTH-.09,.46,.42),"stone")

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
		_column(sx*4.25,10.6,4.0,0.65,false)
		_column(sx*4.25,5.55,4.0,0.65,false)
		for z in [7.5,17.8]:
			_tree(sx*(6.1 if z<10 else 8.0),z,1.29)
		for i in 4:
			var xx: float = sx*(9.1+i*1.68)
			_round(Vector3(xx,0.60,8.0),Vector3(2.3,1.23,1.7),"hedge","orb")
	_estate_structure()
	_box(Vector3(0,4.12,8.0),Vector3(9.8,0.29,6.7),"ink")
	_box(Vector3(0,4.31,8.0),Vector3(9.5,0.10,6.5),"gold")
	_box(Vector3(0,4.52,8.0),Vector3(8.8,0.30,6.15),"jade")
	for j in 12:
		_round(Vector3(-4.16+j*0.76,3.97,11.21),Vector3(0.14,0.13,0.14),"lamp","orb")
	_box(Vector3(0,5.13,10.35),Vector3(5.83,1.12,0.23),"ink")
	_text("G O L D E N   S H E A F",Vector3(0,5.13,10.50),0.40)
	_estate_crown()
	preload("res://scripts/casino_model_exterior_detail.gd").apply(self)
	_atmosphere(true)
	_wash(Vector3(0,3.2,8),Color("ffe2b2"),2.0,14.0)
	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-34,-33,0)
	sun.light_color = Color("becceb")
	sun.light_energy = 0.55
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
	if tag=="LOBBY":
		_text("↓  1F",Vector3(x,3.02,z+0.35),0.22,"paper")
	_box(Vector3(x,0.036,9.19),Vector3(2.6,0.03,1.45),accent)

func _lift_door(n: int, accent: String) -> void:
	# The enclosed service core joins the east wall. The door and call panel
	# sit on its front face, not freestanding in the center of the hall.
	var wall_color: String=["block_a","parlor_wall","slate"][n-1]
	var footing: String=["block_mortar","oak_dark","stone_border"][n-1]
	var trim: String=["utility_trim","oak_mid","limestone_b"][n-1]
	_wall(Vector3(11.01,3.39,6.83),Vector3(7.60,6.78,1.66),wall_color,"LiftServiceCore")
	_box(Vector3(12.89,.51,7.676),Vector3(3.87,.98,.108),footing)
	_box(Vector3(12.89,1.02,7.742),Vector3(3.87,.094,.12),trim)
	_box(Vector3(12.89,6.28,7.765),Vector3(3.87,.235,.19),trim)
	_box(Vector3(7.44,.51,7.676),Vector3(.51,.98,.106),footing)
	for y: float in [3.49,3.61]:
		_box(Vector3(9.00,y,7.744),Vector3(3.33,.088,.14),trim)
	# Sliding leaves and a deep reveal, distinct from glazed lobby doors.
	var at:=Vector3(9,0,7.66)
	_wall(at+Vector3.UP*1.60,Vector3(3.15,3.2,.25),"ink","LIFTBack")
	_box(at+Vector3(0,1.67,.16),Vector3(2.96,3.17,.10),"black")
	for side: float in [-1.,1.]:
		_box(at+Vector3(side*1.49,1.68,.255),Vector3(.18,3.36,.24),"stone_border")
		var leaf:=at+Vector3(side*.647,1.63,.235)
		_box(leaf,Vector3(1.25,2.96,.115),"limestone_b")
		_box(leaf+Vector3(0,0,.062),Vector3(1.23,2.81,.045),"slate")
		for j in 8:
			_box(leaf+Vector3((j-3.5)*.14,0,.088),Vector3(.027,2.71,.011),"limestone_b")
		_box(at+Vector3(side*1.10,1.64,.348),Vector3(.075,2.91,.048),"copper")
	_box(at+Vector3(0,3.23,.235),Vector3(3.17,.28,.27),"stone_border")
	_box(at+Vector3(0,3.252,.377),Vector3(1.48,.165,.037),"ink")
	# The landing already has a directional sign; keep an inlaid door glyph.
	for side: float in [-1.,1.]:
		var dot_center := at+Vector3(side*.104,3.25,.403)
		_box(dot_center,Vector3(.022,.078,.014),"paper")
		_box(dot_center+Vector3(side*.022,side*.029,0),Vector3(.034,.022,.014),"paper")
	_box(at+Vector3(0,.037,1.25),Vector3(2.62,.03,1.24),accent)
	# Mount the control on a real side pier, not a floating plaque.
	_wall(Vector3(10.92,1.66,7.82),Vector3(.67,3.32,.43),"stone_border","LiftControlPier")
	_box(Vector3(10.92,.15,7.92),Vector3(.80,.25,.55),"limestone_b")
	_box(Vector3(10.92,3.14,7.92),Vector3(.80,.21,.55),"limestone_b")

	_landing_relief(n)

func _landing_relief(n: int) -> void:
	# Shallow fittings backed by the actual lift core. Leave the door, controls,
	# guard silhouette and the cross-foyer free; decorations never own a hit.
	var x := 13.05
	match n:
		1:
			# A folded steel exhaust hood over five pitched louvers. From the
			# aisle there is a dark reveal between slats instead of painted stripes.
			var c := Vector3(x,3.13,7.72)
			_box(c,Vector3(2.57,1.19,.13),"utility_trim")
			_box(c+Vector3(0,-.01,.075),Vector3(2.38,1.00,.065),"ink")
			for j in 5:
				_draw("box","block_b",c+Vector3(0,-.39+.195*j,.15),
					Vector3(2.24,.119,.135),Basis(Vector3.RIGHT,-.37))
			for side: float in [-1.,1.]:
				_box(c+Vector3(1.22*side,.008,.120),Vector3(.085,1.09,.14),"utility_trim")
			_draw("box","block_mortar",c+Vector3(0,.608,.112),
				Vector3(2.69,.085,.258),Basis(Vector3.RIGHT,.12))
		2:
			# A joiner's fanlight: the radial timber muntins spring from one
			# carved boss. The deeper sill and compound arch catch different edges.
			var c := Vector3(x,2.40,7.735)
			var segments := 12
			for j in segments:
				var a := PI*float(j)/segments
				var b := PI*float(j+1)/segments
				var v := Vector3(cos(a),sin(a),0)
				var w := Vector3(cos(b),sin(b),0)
				_beam(c+v*1.265,c+w*1.265,.137,"oak_dark","box")
				if j%2==0 and j>0:
					_beam(c+v*.19,c+v*1.24,.060,"oak_mid","box")
			_box(c+Vector3(0,-.038,.025),Vector3(2.70,.14,.22),"oak_dark")
			_box(c+Vector3(0,-.142,.02),Vector3(2.56,.069,.196),"oak_mid")
			_draw("disc","copper",c+Vector3(0,.035,.069),Vector3(.38,.091,.31),Basis(Vector3.RIGHT,PI*.5))
		3:
			# Celestial lunette: an elliptical bronze armillary cuts across a
			# dark enamel disc. It is architecture, not a clock or status display.
			var c := Vector3(x,3.16,7.78)
			var face := Basis(Vector3.RIGHT,PI*.5)
			_draw("disc","stone_border",c+Vector3(0,0,-.036),Vector3(2.08,.242,2.08),face)
			_draw("disc","copper",c+Vector3(0,0,.080),Vector3(1.94,.043,1.94),face)
			_draw("disc","night",c+Vector3(0,0,.107),Vector3(1.83,.037,1.83),face)
			var oblique := Basis(Vector3.BACK,-.42)
			for j in 16:
				var a := TAU*float(j)/16.
				var b := TAU*float(j+1)/16.
				var v := oblique*Vector3(cos(a)*1.15,sin(a)*.42,.148)
				var w := oblique*Vector3(cos(b)*1.15,sin(b)*.42,.148)
				_beam(c+v,c+w,.064,"gold","box")
			_draw("disc","limestone_b",c+Vector3(.02,0,.138),Vector3(.51,.026,.51),face)
			_draw("disc","gilt",c+oblique*Vector3(1.15,0,.155),Vector3(.155,.037,.155),face)

func _lift_wayfinding(n: int) -> void:
	# The portal is outside the straight-ahead entry camera; a suspended plate
	# is visible from the landing without putting a freestanding prop in the route.
	var at:=Vector3(2.04,2.57,9.67)
	var rim: String=["wood","copper","gilt"][n-1]
	var ceiling := 6.69
	for side: float in [-1.,1.]:
		_beam(at+Vector3(side*.43,.13,0),Vector3(at.x+side*.43,ceiling,at.z),.024,rim,"box")
	_box(at,Vector3(1.47,.28,.073),rim)
	_box(at+Vector3.BACK*.042,Vector3(1.38,.22,.022),"ink")
	_text("电梯  →",at+Vector3.BACK*.060,.122,"paper")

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

func _lounge(x: float, z: float, skin: String) -> void:
	_wall(Vector3(x,0.35,z),Vector3(3.60,0.70,1.26),"wood","Banquette")
	_box(Vector3(x,0.70,z+0.07),Vector3(3.58,0.27,1.19),skin)
	_box(Vector3(x,1.02,z-0.46),Vector3(3.65,0.78,0.28),skin)
	for s in [-1,1]:
		_box(Vector3(x+s*1.83,0.73,z+0.01),Vector3(0.22,0.54,1.32),"gold")

func _table_profile(n: int) -> void:
	match n:
		1:
			# An old joiner's trestle converted to a game bench: straight edge, no gilt lip.
			for side: float in [-1.0,1.0]:
				for z: float in [-0.71,0.71]:
					_box(Vector3(side*1.73,0.47,z),Vector3(0.24,0.90,0.25),"oak_dark")
					_box(Vector3(side*1.73,0.07,z),Vector3(0.26,0.12,0.27),"utility_trim")
				_beam(Vector3(side*1.73,0.26,-0.73),Vector3(side*1.73,0.79,0.73),0.115,"oak_dark","box")
			_box(Vector3(0,0.33,0),Vector3(3.67,0.10,0.18),"oak_dark")
			_box(Vector3(0,0.97,0),Vector3(4.23,0.24,2.34),"oak_dark")
			_box(Vector3(0,1.105,0),Vector3(4.32,0.075,2.42),"oak_mid")
			for side: float in [-1.0,1.0]:
				_box(Vector3(side*2.146,1.095,0),Vector3(0.05,0.091,2.42),"oak_dark")
				for x: float in [-1.55,1.55]:
					_round(Vector3(x,1.146,side*1.135),Vector3(0.043,0.008,0.043),"utility_trim","oct")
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
			_round(Vector3(0,0.88,0),Vector3(4.61,0.24,2.83),"navy","oct")
			_round(Vector3(0,1.005,0),Vector3(4.64,0.043,2.85),"gilt","oct")
			_round(Vector3(0,1.073,0),Vector3(4.71,0.09,2.90),"ink","oct")
			_round(Vector3(0,1.116,0),Vector3(4.73,.018,2.92),"gold","oct")
			_round(Vector3(0,1.124,0),Vector3(4.52,.008,2.71),"navy","oct")
			for corner in 8:
				var a := TAU*corner/8.0
				var p := Vector3(sin(a)*2.305,.978,cos(a)*1.415)
				_round(p,Vector3(.069,.069,.069),"gold","orb")

	if n==1:
		_box(Vector3(0,ARCADE_FELT_TOP-.006,0),Vector3(3.93,0.012,2.05),CLOTHS[0])
	elif n==2:
		_round(Vector3(0,1.146,0),Vector3(4.02,0.02,2.35),CLOTHS[1])
	else:
		_round(Vector3(0,1.132,0),Vector3(4.28,0.02,2.48),CLOTHS[2],"oct")


func _table(n: int, felt: String) -> void:
	# Stools stop short of +Z: players coming from the lobby have a free approach.
	_table_profile(n)
	_collision(Vector3(0,0.56,0),Vector3(4.28,1.12,2.39) if n==1 else (Vector3(4.21,1.12,2.49) if n==3 else Vector3(3.76,1.12,2.15)),"Table")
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
	if n==3:
		_round(Vector3(-0.26,1.388,0.0),Vector3(0.58,0.052,0.58),"navy","oct")
		_round(Vector3(-0.26,1.424,0.0),Vector3(0.24,0.112,0.24),"gilt","oct")
		_round(Vector3(-0.26,1.500,0.0),Vector3(0.103,0.075,0.103),"gilt","orb")



func _atmosphere(outdoors: bool, n := 1) -> void:
	var backdrop := WorldEnvironment.new()
	backdrop.name = "AtriumLight"
	var e := Environment.new()
	e.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	e.ambient_light_color = Color("9aaecf") if outdoors else Color(["c9d3ca","e4c8bf","a8bedb"][n-1])
	# The interior keeps a legible unlit floor; focus comes from local pools, not camera exposure.
	e.ambient_light_energy = 0.49 if outdoors else [0.30,0.27,0.24][n-1]
	e.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	if outdoors:
		var sky_mat := ProceduralSkyMaterial.new()
		sky_mat.sky_top_color = Color("293a5a")
		sky_mat.sky_horizon_color = Color("ac8d91")
		sky_mat.ground_horizon_color = Color("867988")
		sky_mat.ground_bottom_color = Color("394258")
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
	# A fixed coin-stack badge and the actual tray identify the counter.
	for tier in 3:
		_box(Vector3(x,.575+tier*.067,z+.596),Vector3(.23-tier*.023,.029,.027),"gilt")
	for j in 4:
		for k in 3+j:
			_round(Vector3(x-0.48+0.19*j,1.12+0.026*k,z),Vector3(0.16,0.032,0.16),"ivory" if k%3==0 else "jade","oct")
	_round(Vector3(x+0.73,1.15,z+0.20),Vector3(0.30,0.14,0.30),"gold","orb")

func _venue_set(n: int, accent: String) -> void:
	# The principal table keeps its axial sightline. The west half silhouettes
	# a garden, a chamber-music stage or a star gallery before the text is legible.
	match n:
		1: pass # The former conservatory becomes a proper service canopy in the fit-out.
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

func _tea_counter(p: Vector3) -> void:
	_round(p+Vector3.UP*1.05,Vector3(2.65,0.15,1.75),"gold","oct")
	_round(p+Vector3.UP*1.14,Vector3(2.57,0.07,1.69),"deepwine","oct")
	_round(p+Vector3.UP*1.18,Vector3(2.33,0.05,1.42),"rose","oct")
	_round(p+Vector3.UP*1.212,Vector3(2.25,0.035,1.34),"deepwine","oct")
	for j in 3:
		var cup:=p+Vector3(-0.67+j*0.67,1.24,0.03)
		_round(cup,Vector3(0.57,0.06,0.57),"gold")

func _derby_case(p: Vector3) -> void:
	_box(p+Vector3.UP*1.04,Vector3(2.96,0.16,1.73),"gold")
	_box(p+Vector3.UP*1.14,Vector3(2.84,0.07,1.61),"navy")
	for k in 4:
		_beam(p+Vector3(-1.33,1.20,-0.73+k*0.48),p+Vector3(1.33,1.20,-0.73+k*0.48),0.033,"gilt")
	for k in 3:
		# The finish line is always visible; the timed pennant lives on the gantry
		# and is raised only for the lane in the persisted result.
		for j in 5:
			_box(p+Vector3(1.10,1.187,-0.68+k*0.48+j*0.09),Vector3(0.09,0.013,0.09),"paper" if j%2 else "ink")


func _arrival_arcade(n: int) -> void:
	# A room, not a sign stuck in a box: the compressed threshold leads to the
	# taller hall. Its jambs continue into the same pilaster/cornice vocabulary
	# as the perimeter. The transverse foyer leaves cashier and lift accessible.
	var at:=Vector3(0,0,10.20)
	var pier: String=["wood","oak_dark","limestone"][n-1]
	var top: String=["arcade_plaster","parlor_wall","stone_border"][n-1]
	var trim: String=["utility_trim","oak_mid","copper"][n-1]
	for side: float in [-1.,1.]:
		var x:=side*2.91
		_wall(at+Vector3(x,1.58,0),Vector3(.80,3.16,.56),pier,"ArrivalJambLeft" if side<0. else "ArrivalJambRight")
		_box(at+Vector3(x,.25,0),Vector3(.97,.33,.66),trim)
		_box(at+Vector3(x,2.92,0),Vector3(.94,.19,.71),trim)
		_box(at+Vector3(x,3.34,0),Vector3(.65,.72,.42),pier)
		_box(at+Vector3(x,4.89,0),Vector3(.43,3.4,.35),pier)
		# Foil at large scale, human scale switch plates remain in the real lift.
		_box(at+Vector3(side*7.2,2.90,3.66),Vector3(8.5,.23,6.5),pier)
		_box(at+Vector3(side*7.12,2.76,2.91),Vector3(8.12,.08,5.6),top)
		for z: float in [12.2,15.86]:
			_box(Vector3(side*6.30,2.68,z),Vector3(.65,.09,.29),"lamp")
			_wash(Vector3(side*6.30,2.55,z),Color("ecd4ab"),.44,4.2)
	_wall(at+Vector3(0,3.14,0),Vector3(6.60,.38,.66),pier,"ArrivalPortalHeader")
	_box(at+Vector3(0,3.435,0),Vector3(6.40,.25,.84),trim)
	_box(at+Vector3(0,3.44,3.26),Vector3(5.94,.22,6.40),top)
	_box(Vector3(0,.030,12.67),Vector3(4.81,.021,3.70),trim)
	_box(Vector3(0,.045,12.67),Vector3(4.71,.014,3.60),top)
	# Actual routes remain a straight entrance axis plus transverse foyer.
	_wash(Vector3(0,3.23,12.55),Color("f2d6ab"),.64,5.4)

func _secondary_bay(n: int) -> void:
	var z:=-.78
	var pier: String=["utility_trim","oak_dark","limestone"][n-1]
	var skin: String=["arcade_plaster","parlor_wall","stone_border"][n-1]
	var crown: String=["oak_mid","copper","gilt"][n-1]
	for side: float in [-1.,1.]:
		var x:=6.48+side*2.73
		_wall(Vector3(x,1.49,z),Vector3(.33,2.98,.43),pier,"SecondaryBayPostLeft" if side<0. else "SecondaryBayPostRight")
		_box(Vector3(x,.18,z),Vector3(.43,.28,.53),skin)
		_box(Vector3(x,2.87,z),Vector3(.46,.27,.60),crown)
		_box(Vector3(x,3.16,-3.22),Vector3(.38,.27,5.22),pier)
	_box(Vector3(6.48,3.11,z),Vector3(5.75,.31,.43),pier)
	_box(Vector3(6.48,3.44,-3.36),Vector3(5.73,.25,5.59),skin)
	_box(Vector3(6.48,3.30,-3.36),Vector3(4.77,.078,4.96),pier)
	for x: float in [5.37,7.59]:
		_box(Vector3(x,3.21,-3.04),Vector3(.79,.10,.29),"lamp")
	if n==1:
		# Reuse the arcade bay canopy to light the machine and its controls.
		var task:=SpotLight3D.new()
		task.name="PegCanopyTaskLight"
		task.light_color=Color("ffe6c4")
		task.light_energy=1.42
		task.spot_angle=36.
		task.spot_range=4.10
		task.spot_attenuation=1.25
		task.shadow_enabled=false
		var source:=Vector3(6.47,3.13,-2.82)
		var target:=Vector3(6.49,1.22,-2.42)
		task.transform=Transform3D(Basis.looking_at(target-source,Vector3.UP),source)
		_stage.add_child(task)
	elif n==3:
		# The derby already has its own shielded task light and front fill. Put
		# this redundant wash inside the hanging lamp, not against its horse sign.
		_wash(Vector3(-1.52,4.76,1.54),Color("ffd18f"),1.08,4.2,&"ArmillaryFilament")
	else:
		_wash(Vector3(6.47,3.13,-2.47),Color("ffe4bf"),.82,4.1)
	# The long transverse wall returns to the actual east perimeter. Rooms
	# are zones of one building, not separate booths scattered over the floor.
	var west: float=4.30 if n==1 else 4.65 if n==2 else 8.23
	var east:=14.80
	var span:=east-west
	var wall_x:=(east+west)*.5
	var h: float=2.15 if n==1 else 2.31 if n==2 else 1.11
	_wall(Vector3(wall_x,h*.5,-6.30),Vector3(span,h,.24),skin,"ServiceWingReturn")
	_box(Vector3(wall_x,h+.047,-6.30),Vector3(span+.06,.115,.34),crown)
	_box(Vector3(wall_x,.18,-6.16),Vector3(span,.33,.07),pier)
	_beam(Vector3(9.16,3.15,-.78),Vector3(14.76,3.15,-.78),.25,pier,"box")
	if n==2:
		for k in 5:
			var xx: float=west+(k+.5)*span/5.
			_box(Vector3(xx,1.03,-6.153),Vector3(span/5.-.189,1.37,.066),"oak_dark")
			_box(Vector3(xx,1.04,-6.109),Vector3(span/5.-.385,1.12,.056),"oak_mid")
	elif n==3:
		for k in 4:
			_box(Vector3(west+(k+.5)*span/4.,.60,-6.139),Vector3(.89,.76,.071),"limestone_b")
	# The primary approach stays open and the aisle continues round the west end.
	_box(Vector3(6.48,.016,-3.04),Vector3(5.80,.012,5.0),skin)

func _approach_floor(n: int) -> void:
	match n:
		1:
			_arcade_fixture(Vector3(-7.5,0,6.6),"ArcadeStation")
			_arcade_bench(Vector3(4.55,0,6.8))
		2:
			# Two separate mats and a curtained threshold, not a full axial runway.
			_box(Vector3(0,.032,9.55),Vector3(3.62,.016,2.30),"deepwine")
			_box(Vector3(0,.043,9.55),Vector3(3.28,.010,1.98),"rug_stitch")
			_box(Vector3(0,.050,9.55),Vector3(3.17,.008,1.87),"parlor_rug")
			for x: float in [-1.45,1.45]:
				for z: float in [8.72,10.38]:
					_box(Vector3(x,.058,z),Vector3(.116,.006,.116),"rug_stitch",PI/4.0)
			for s: float in [-1.0,1.0]:
				var arch:=Vector3(s*5.13,0,4.22)
				_wall(arch+Vector3.UP*1.92,Vector3(0.35,3.84,0.54),"oak_dark","ParlorPost")
				_box(arch+Vector3.UP*0.19,Vector3(0.59,0.36,0.67),"oak_mid")
				_box(arch+Vector3.UP*3.61,Vector3(0.59,0.25,0.67),"oak_mid")
			_box(Vector3(0,3.86,4.22),Vector3(10.75,0.28,0.62),"deepwine")
			_salon_booth(Vector3(10.8,0,4.26),1.0)
		3:
			for s: float in [-1.0,1.0]:
				var p:=Vector3(s*7.10,0,7.18)
				_round(p+Vector3.UP*0.16,Vector3(0.77,0.30,0.77),"ink","oct")
				_round(p+Vector3.UP*0.77,Vector3(0.13,1.46,0.13),"copper","oct")
				_round(p+Vector3.UP*1.50,Vector3(0.39,0.12,0.39),"gilt","oct")
				_round(p+Vector3.UP*1.69,Vector3(0.27,0.36,0.27),"lamp","orb")
				_collision(p+Vector3.UP*0.74,Vector3(0.58,1.48,0.58),"ObservatoryGuide")

func _salon_shell(n: int) -> void:
	var skin: String = ["arcade_plaster","parlor_wall","slate"][n-1]
	var floor_skin: String = ["arcade_cement","oak_dark","ink"][n-1]
	var roof_skin: String = ["arcade_plaster","parlor_wall","night"][n-1]
	_wall(Vector3(0,-.20,0),Vector3(30.4,.40,36.4),floor_skin,"Ground")
	if n==3:
		_wall(Vector3(0,.575,-18),Vector3(WIDTH,1.15,.40),"limestone","PanoramaSill")
		_wall(Vector3(0,6.41,-18),Vector3(WIDTH,.78,.4),"limestone","PanoramaHeader")
		for x: float in BACK_WINDOW_COLUMNS:
			_wall(Vector3(x,3.54,-18),Vector3(.85,4.78,.4),"limestone","PanoramaWindowPier")
		# The view lies beyond glass, with a physical stop for the visitor.
		_collision(Vector3(0,3.57,-18.06),Vector3(WIDTH,4.85,.11),"PanoramaSafetyGlass")
		_wall(Vector3(0,5.2,-47.0),Vector3(109.,16.8,.42),"night","PanoramaNightBackdrop")
	else:
		_wall(Vector3(0,3.40,-18),Vector3(WIDTH,6.8,.4),skin,"Rear")
	_wall(Vector3(0,3.40,18),Vector3(30.4,6.8,.4),skin,"Front")
	_box(Vector3(0,6.82,0),Vector3(30.4,.29,36.4),roof_skin)
	for side: float in [-1.,1.]:
		_wall(Vector3(side*15,3.40,0),Vector3(.4,6.8,36.4),skin,"Side")
		match n:
			1:
				for row in 3:
					for j in 27:
						var z := -17.15+j*1.30+(row%2)*.28
						_box(Vector3(side*14.77,.19+row*.36,z),Vector3(.11,.343,1.268),"block_a" if (j+row*3)%7 else "block_b")
				_box(Vector3(side*14.78,1.14,0),Vector3(.13,.11,35.7),"block_mortar")
				for z: float in [-10.5,-4.2,8.1]:
					_box(Vector3(side*14.74,4.48,z),Vector3(.11,1.23,3.25),"utility_trim")
					for j in 4:
						_box(Vector3(side*14.67,4.48,z+(j-1.5)*.73),Vector3(.05,.93,.68),"glass")
			2:
				_box(Vector3(side*14.75,.73,0),Vector3(.12,1.44,35.5),"oak_dark")
				for j in 12:
					var z := -16.35+j*2.97
					_box(Vector3(side*14.67,.75,z),Vector3(.09,1.20,2.75),"oak_mid")
					_box(Vector3(side*14.61,.73,z),Vector3(.05,.88,2.33),"oak_dark")
					_box(Vector3(side*14.57,.73,z),Vector3(.04,.74,2.17),"oak_mid")
				for y: float in [.17,1.45,1.55]:
					_box(Vector3(side*14.60,y,0),Vector3(.18,.08,35.7),"oak_dark")
				# Stepped soffit lowers the edges without interfering with the chandelier.
				_box(Vector3(side*11.8,5.97,0),Vector3(6.2,.28,35.48),"oak_dark")
				_box(Vector3(side*11.85,5.80,0),Vector3(5.81,.11,35.4),"parlor_wall")
				_box(Vector3(side*8.71,5.76,0),Vector3(.16,.18,35.4),"oak_mid")
				_lounge(side*8.62,-14.55,"wine")
			3:
				_box(Vector3(side*14.67,.64,0),Vector3(.24,1.25,35.7),"stone_border")
				for y: float in [.14,1.22,1.34]:
					_box(Vector3(side*14.47,y,0),Vector3(.26,.09,35.7),"limestone_b")
				for j in 6:
					var z := -14.8+5.72*j
					_box(Vector3(side*14.62,3.76,z),Vector3(.22,4.52,.52),"limestone")
					_box(Vector3(side*14.50,3.86,z),Vector3(.10,4.15,.27),"limestone_b")
				_box(Vector3(side*14.09,6.30,0),Vector3(1.20,.36,35.7),"limestone")
				_box(Vector3(side*13.59,6.04,0),Vector3(.23,.18,35.7),"copper")
	_stone_and_rugs(n)

func _stone_and_rugs(n: int) -> void:
	match n:
		1:
			for z: float in [-13.40,-6.60,1.25,7.88,14.57]:
				_box(Vector3(0,.006,z),Vector3(29.48,.009,.025),"cement_seam")
			_box(Vector3(-10.6,.006,-.20),Vector3(.023,.009,34.4),"cement_seam")
			# A repaired rectangle and floor joint turn up under the queue bench.
			_box(Vector3(4.61,.004,6.61),Vector3(3.98,.007,2.26),"block_mortar")
			_box(Vector3(4.61,.010,6.61),Vector3(3.93,.006,2.21),"block_b")
			for z: float in [5.52,7.70]:
				_box(Vector3(4.61,.017,z),Vector3(3.82,.005,.022),"cement_seam")
			# Service strip rather than a carpet: short marks at the loading threshold.
			for j in 5:
				_box(Vector3(-8.76+j*.29,.014,-.32),Vector3(.083,.011,1.28),"block_mortar",-.45)
		2:
			for row in 12:
				for col in 10:
					var at:=Vector3((col-4.5)*2.97,.011,(row-5.5)*2.96)
					for strip in 3:
						var along:=float(strip-1)*.976
						var rotate: bool = (col+row)%2==0
						var grain: String = ["oak_dark","oak_mid","oak_light"][(col*7+row*11+strip*2)%3]
						_box(at+(Vector3(along,0,0) if rotate else Vector3(0,0,along)),Vector3(.965,.018,2.944) if rotate else Vector3(2.944,.018,.965),grain)
			_round(Vector3(0,.038,-.13),Vector3(8.20,.012,6.62),"rug_stitch")
			_round(Vector3(0,.048,-.13),Vector3(7.98,.012,6.40),"parlor_rug")
			_round(Vector3(0,.057,-.13),Vector3(7.46,.009,5.88),"deepwine")
		3:
			# Cut stone with darker perimeter border; the center remains free for the vault's inset.
			for row in 14:
				for col in 12:
					var key := "stone_border"
					if col not in [0,11] and row not in [0,13]:
						# Cut midnight marble in alternate book-matched fields. The pale
						# stone compass remains the centrepiece; brass is reserved for it.
						key="blue_marquina" if (col/2+row/2)%2==0 else "plum_marquina"
					_box(Vector3((col-5.5)*2.48,.010,(row-6.5)*2.54),Vector3(2.456,.018,2.516),key)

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
			preload("res://scripts/casino_observatory_glass.gd").hang(_stage, y)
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
		# The city model lives beyond the glass; mullions stay at the actual opening.
		_box(c+Vector3(-2.02,0,0.16),Vector3(0.083,4.82,0.11),"gold")
		_box(c+Vector3(2.02,0,0.16),Vector3(0.083,4.82,0.11),"gold")
		for y: float in [-2.36,2.36]:
			_box(c+Vector3(0,y,0.16),Vector3(4.10,0.085,0.14),"gold")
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
	var origin := Vector3(-1.02, 3.42, 1.75) if n == 1 else Vector3(-1.35, 4.62, 2.60)
	var target := Vector3(0., .83, .10)
	if n==3:
		# Aim the existing shadow source from the visitor-side armillary. Its
		# amber pool has a physical origin; the room and night windows stay cool.
		origin=Vector3(-1.54,4.82,1.54)
		target=Vector3(0.,1.03,-.15)
	key.transform = Transform3D(Basis.looking_at(target - origin, Vector3.UP), origin)
	key.light_color = Color(["fff4dc", "ffd7b8", "ffda9f"][n - 1])
	key.light_energy = [3.30, 3.84, 4.35][n - 1]
	key.spot_range = 9.0
	key.spot_angle = [34.0, 31.0, 31.0][n - 1]
	key.spot_attenuation = 1.25
	key.shadow_enabled = true
	_stage.add_child(key)

func _live_games(floor_number: int) -> void:
	var main_kind: String = ["dice","cards","wheel"][floor_number-1]
	var side_kind: String = ["peg","cup","race"][floor_number-1]
	var main_script := load("res://scripts/casino_world_main.gd") as Script
	var side_script := load("res://scripts/casino_world_side.gd") as Script
	if main_script==null or side_script==null:
		push_error("Missing world casino models")
		return
	var main_actor: Node3D = main_script.build(main_kind)
	var side_actor: Node3D = side_script.build(side_kind)
	main_actor.name="CasinoLiveTable"
	main_actor.set_meta("game_kind",main_kind)
	main_actor.position=Vector3(0.,[1.150,1.157,1.150][floor_number-1],0.)
	_stage.add_child(main_actor)
	side_actor.name="CasinoLiveSecondary"
	side_actor.set_meta("game_kind",side_kind)
	side_actor.position=Vector3(6.5,[1.24,1.24,1.19][floor_number-1],-3.0)
	_stage.add_child(side_actor)


func build_floor(floor_number: int) -> Node3D:
	var n := clampi(floor_number,1,3)
	var accent: String = ["jade","wine","navy"][n-1]
	_begin("Salon" + str(n))
	_salon_shell(n)
	_arrival_arcade(n)
	_approach_floor(n)
	preload("res://scripts/casino_depth_portal.gd").build(self,n)
	_secondary_bay(n)
	_door(-9.0,"wood","CASH" if n==1 else "LOBBY")
	_lift_door(n,accent)
	_lift_wayfinding(n)
	_stage.add_child(preload("res://scripts/casino_lift_control.gd").new().build())
	if n==3:
		_upper_panorama()
	_pendants(n)
	_table(n,accent)
	_venue_set(n,accent)
	preload("res://scripts/casino_model_props_detail.gd").build(self, n)
	_atmosphere(false,n)
	if n==1:
		_exchange_desk()
	if n==3:
		for j in 37:
			var x:float = cos(j*2.40)*sqrt(float(j))*1.80
			var z:float = sin(j*2.40)*sqrt(float(j))*2.12
			_round(Vector3(x,6.59,z),Vector3(0.045 if j%3 else 0.081,0.025,0.065),"lamp","orb")
	# Aisle pools overlap to guide the visitor, but don't wash the whole foyer and apron.
	_wash(Vector3(0,2.95,2.9),Color("ffe7c3"),.48,5.9,&"ApronWash")
	_wash(Vector3(0,3.45,10.6),Color("fff0da"),.88,6.2,&"EntranceWash")
	_wash(Vector3(9.0,2.64,9.1),Color("f7dab5"),.70,4.5,&"LiftWash")
	_wash(Vector3(-6.5,2.94,-5.4),Color(["e0f3cb","ffc19b","a9ceff"][n-1]),1.24,5.3,&"BackLoungeWash")
	if n==3:
		# Lower the surviving fill below the cameo to illuminate the working
		# cloth instead of blasting the raised face with two overlapping omnis.
		_wash(Vector3(6.26,2.31,-2.14),Color("ffdea9"),1.52,4.2,&"SecondaryTableWash")
	else:
		_wash(Vector3(6.4,2.87,-2.3),Color(["ffe6b8","ffd8b9"][n-1]),1.90,4.9,&"SecondaryTableWash")
	# Gentle direction across the jambs and individual sill profiles, not a second sun.
	var fill := DirectionalLight3D.new()
	fill.name = "InteriorBounce"
	fill.rotation_degrees = Vector3(-50,28,0)
	fill.light_color = Color("d2ddf5")
	fill.light_energy = [0.29,0.26,0.23][n-1]
	_focus_table(n)
	_stage.add_child(fill)
	match n:
		1:
			preload("res://scripts/casino_floor1_finish.gd").build(self)
			preload("res://scripts/casino_style_floor1.gd").build(_stage)
		2:
			preload("res://scripts/casino_floor2_finish.gd").build(self)
			preload("res://scripts/casino_style_floor2.gd").build(_stage)
		3:
			preload("res://scripts/casino_floor3_finish.gd").build(self)
			preload("res://scripts/casino_style_floor3.gd").build(_stage)
	# Only interiors instantiate staff; exterior remains light. Fail on a missing
	# rig or script at build time instead of silently depicting an empty room.
	_stage.add_child(preload("res://scripts/casino_staff.gd").new().build(n))
	_stage.add_child(preload("res://scripts/casino_guests.gd").new().build(n))
	_stage.add_child(preload("res://scripts/casino_gatekeeper.gd").new().build(n))
	_live_games(n)
	return _end()
