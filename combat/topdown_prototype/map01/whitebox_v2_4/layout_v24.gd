extends "res://combat/topdown_prototype/map01/whitebox_v2_2/layout_v22.gd"

const GROUND := preload("res://combat/topdown_prototype/map01/whitebox_v2_4/campus_surface.gdshader")
const CITY := preload("res://combat/topdown_prototype/map01/assets/building-a.glb")
const TOWER := preload("res://combat/topdown_prototype/map01/assets/water-tower.glb")
const STONE_ASSET := preload("res://combat/topdown_prototype/map01/assets/Rock_Medium_1.gltf")
const BUSH := preload("res://combat/topdown_prototype/map01/assets/Bush_Common.gltf")
const TREE := preload("res://assets/environment/oak_2.glb")
const FLOWERS := preload("res://assets/environment/woodland_flowers.glb")
const CRATE := preload("res://assets/environment/farm_crate.glb")
const TOOLS := preload("res://assets/environment/farm_tools.glb")
const COAL := Color("#394949")
const BLUE_GREY := Color("#5d7481")
const GOLD := Color("#dfad52")
const CYAN_TINT := Color("#71d7cc")
const CEMENT := Color("#c2b6a0")
const WOOD := Color("#937451")
var palette: Dictionary = {}

func _ready() -> void:
	name = "IndustrialDetailV24"

func decorate(site: Node3D) -> void:
	refinish(site)
	inspection()
	loading()
	containers()
	service_bay()
	storage()
	control()
	power()
	perimeter()

func refinish(site: Node3D) -> void:
	for mesh: MeshInstance3D in site.find_children("*","MeshInstance3D",true,false):
		var previous := mesh.material_override as ShaderMaterial
		if previous == null or previous.shader != CONCRETE_SHADER:
			continue
		if not palette.has(previous):
			var tint: Color = previous.get_shader_parameter("tint")
			var size: float = previous.get_shader_parameter("panel_size")
			var mat := ShaderMaterial.new()
			mat.shader = GROUND
			mat.set_shader_parameter("tint",tint.lerp(CEMENT,.31) if size < 4.0 else tint.darkened(.19))
			mat.set_shader_parameter("panel_size",size)
			mat.set_shader_parameter("wear",.69)
			palette[previous] = mat
		mesh.material_override = palette[previous]
	# The outer block silhouettes are replaced by framed City buildings.
	for branch in site.get_children():
		if branch == self or branch.name == "TransportYardV23":
			continue
		for mesh: MeshInstance3D in branch.find_children("*","MeshInstance3D",false,false):
			var at := mesh.position
			if at.y > 2 and (absf(at.x)>39 or at.z < -42):
				mesh.hide()

func inspection() -> void:
	for x: float in [-4.0,4.0]:
		var z := 36.2
		detail(Vector3(x,1.28,z),Vector3(.46,2.42,.50),BLUE_GREY)
		detail(Vector3(x,2.53,z),Vector3(.61,.18,.60),CREAM)
		cylinder(Vector3(x,2.74,z),.17,.24,GOLD)
		detail(Vector3(x,1.76,z-.25),Vector3(.30,.12,.07),GOLD)
	detail(Vector3(0,2.61,36.2),Vector3(7.8,.22,.30),COAL)
	detail(Vector3(0,2.19,36.22),Vector3(3.8,.49,.16),BLUE_GREY)
	sign_plate("A-01  检查站",Vector3(0,2.23,36.32),0.0)
	asset(CITY,Vector3(9,0,27),Vector3(2.83,2.65,3.22))
	detail(Vector3(9,1.52,28.7),Vector3(1.23,.50,.08),COAL)
	detail(Vector3(9,1.54,28.75),Vector3(1.12,.36,.05),Color("#9aafae"))
	for x: float in [8.62,9.36]:
		detail(Vector3(x,1.53,28.79),Vector3(.045,.39,.045),COAL)
	sign_plate("运输登记",Vector3(9,2.05,28.77),0.0)
	dock_mark(Vector2(0,33.1),4.8)
	pallet_stack(Vector3(13,.79,25),.8)

func loading() -> void:
	outline(Vector2(1.6,6.2),Vector2(8.2,9.2),GOLD)
	stencil("A  /  LOADING",Vector3(1.55,.086,7.7),-PI*.5,.012)
	for z: float in [-1.4,2.4,6.2]:
		cylinder(Vector3(5.7,.041,z),.34,.027,COAL)
		for offset: float in [-.16,0.0,.16]:
			detail(Vector3(5.7+offset,.061,z),Vector3(.026,.012,.39),BLUE_GREY)
	pallet_stack(Vector3(8.2,.72,11.7),.85)
	asset(CRATE,Vector3(-4.8,1.55,10.95),Vector3(.64,.61,.62))
	detail(Vector3(8,.78,-3),Vector3(1.21,.19,1.55),GOLD)
	for x: float in [7.57,8.43]:
		detail(Vector3(x,1.27,-3.05),Vector3(.10,.94,.11),COAL)
	detail(Vector3(8,1.76,-3.02),Vector3(.99,.14,.81),GOLD)

func containers() -> void:
	for point in [Vector3(-24,0,11),Vector3(-22,0,2),Vector3(-27,0,-5)]:
		asset(CARGO_MODEL,point+Vector3.UP*1.34,Vector3(2.55,1.15,1.72),PI*.5,Color("#647e8a"))
	for row in [[-17.,9.,1],[-24.,11.,2],[-22.,2.,3],[-27.,-5.,4]]:
		var x: float = row[0]
		var z: float = row[1]
		var height := 2.65 if row[2] > 1 else 1.21
		stencil("CT-%02d" % row[2],Vector3(x,height,z),-PI*.5,.007)
	for at in [Vector3(-8.3,.72,11),Vector3(-14.2,.57,-12.2),Vector3(-19.0,.22,-4.9)]:
		pallet_stack(at,.72)

func service_bay() -> void:
	var at := Vector3(-25.7,0,-17.8)
	for x: float in [-.50,.50]:
		detail(at+Vector3(x,1.20,.35),Vector3(.095,2.4,.11),COAL)
	detail(at+Vector3(0,2.44,.0),Vector3(1.43,.16,1.34),BLUE_GREY)
	for z: float in [-.55,-.27,0,.27,.55]:
		detail(at+Vector3(0,2.55,z),Vector3(1.47,.047,.08),STEEL_MATTE)
	asset(TOOLS,Vector3(-16,1.06,-21.37),Vector3(1.51,.30,.66))
	for x: float in [-16.9,-15.1]:
		cylinder(Vector3(x,1.23,-21.80),.14,.28,RUST)
		cylinder(Vector3(x,1.35,-21.80),.143,.026,GOLD)
	sign_plate("维修台  /  02",at+Vector3(0,2.25,.68),0.0)
	stencil("SERVICE BAY",Vector3(-19.8,.083,-15.5),-PI*.5,.010)
	for i in 5:
		floor_mark(Vector2(-18.9+i*.39,-22.19),Vector2(.17,.51),INK,.068)

func storage() -> void:
	for x: float in [18.5,24.0]:
		for z: float in [-2.5,2.45,7.35]:
			for edge: float in [-.53,.53]:
				detail(Vector3(x+edge,1.82,z),Vector3(.11,.17,2.46),BLUE_GREY)
			for offset: float in [-.71,.62]:
				asset(CRATE,Vector3(x,1.83,z+offset),Vector3(.57,.56,.74))
		sign_plate("货架",Vector3(x,2.07,11.2),0.0)
	for x: float in [15.8,26.0]:
		for n in 5:
			detail(Vector3(x-1.6+.8*n,2.78,-6),Vector3(.085,.07,.79),COAL)
	stencil("WAREHOUSE",Vector3(21,.09,13.4),-PI*.5,.011)

func control() -> void:
	for x: float in [15.0,24.5]:
		var at := Vector3(x,0,-22.0)
		detail(at+Vector3(0,2.42,0),Vector3(3.99,.13,2.55),BLUE_GREY)
		for rib in 6:
			detail(at+Vector3(-1.66+rib*.65,2.52,0),Vector3(.065,.085,2.61),STEEL_MATTE)
		for slot in 4:
			var dx := -1.21 + slot*.80
			detail(at+Vector3(dx,1.14,1.51),Vector3(.63,.61,.09),COAL)
			detail(at+Vector3(dx,1.23,1.57),Vector3(.41,.16,.024),CYAN_TINT.darkened(.19))
			for lamp_index in 3:
				cylinder(at+Vector3(dx-.11+lamp_index*.11,1.03,1.58),.025,.022,GOLD,Vector3(PI*.5,0,0))
		cylinder(at+Vector3(1.01,2.71,-.69),.27,.34,STEEL_MATTE)
		cylinder(at+Vector3(1.01,3.23,-.69),.037,.91,COAL)
		detail(at+Vector3(1.01,3.52,-.69),Vector3(.88,.045,.05),COAL)
	sign_plate("防御系统  /  A-01",Vector3(24.5,1.84,-20.47),0.0)
	stencil("CONTROL",Vector3(21,.094,-13.3),-PI*.5,.010)

func power() -> void:
	var hub := Vector3(0,0,-33)
	cylinder(hub+Vector3.UP*.071,1.89,.08,COAL)
	cylinder(hub+Vector3.UP*.128,1.71,.055,STEEL_MATTE)
	cylinder(hub+Vector3.UP*.164,1.55,.024,DARK)
	var halo := MeshInstance3D.new()
	var ring := TorusMesh.new()
	ring.inner_radius = 1.37
	ring.outer_radius = 1.48
	halo.mesh = ring
	var luminous := StandardMaterial3D.new()
	luminous.albedo_color = CYAN_TINT
	luminous.emission_enabled = true
	luminous.emission = CYAN_TINT
	luminous.emission_energy_multiplier = .52
	halo.material_override = luminous
	halo.position = hub+Vector3.UP*.19
	halo.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(halo)
	for index in 12:
		var angle := TAU*index/12.0
		var offset := Vector3(sin(angle),0,cos(angle))
		var plate := MeshInstance3D.new()
		plate.mesh = block_mesh(Vector3(.29,.028,.42),true)
		plate.material_override = luminous if index%3 == 0 else _material(GOLD)
		plate.position = hub + offset*2.05 + Vector3.UP*.085
		plate.rotation.y = angle
		add_child(plate)
	for side: float in [-1,1]:
		var start := Vector3(side*2.28,.13,-33)
		var end := Vector3(side*7.35,.17,-33.95)
		tube(start,end,.11,COAL)
		tube(start+Vector3(0,.13,.23),end+Vector3(0,.13,.23),.063,CYAN_TINT)
		for x: float in [side*3.95,side*5.84]:
			detail(Vector3(x,.10,-33.45),Vector3(.48,.20,.66),STEEL_MATTE)
	dock_mark(Vector2(0,-36.0),4.75)

func perimeter() -> void:
	for side: float in [-1,1]:
		for z: float in [-28,-9,12,26]:
			var x := side*44
			asset(CITY,Vector3(x,0,z),Vector3(8.8,6.3,10.5),side*PI*.5)
			var front := x-side*4.35
			for offset: float in [-3.15,0,3.15]:
				asset(BUSH,Vector3(front,0,z+offset),Vector3(1.71,1.24,1.26),z*.17)
				asset(FLOWERS,Vector3(front-side*.69,0,z+offset+.53),Vector3(.91,.34,.88))
			asset(TREE,Vector3(x+side*6.4,0,z+2.4),Vector3(7.8,7.8,7.8),z*.18)
			asset(STONE_ASSET,Vector3(front,0,z+5.9),Vector3(1.9,1.15,1.9),z*.23)
		for z: float in [-33,-18,-1,18,32]:
			asset(TREE,Vector3(side*39,0,z),Vector3(5.3,5.9,5.3),z*.07)
	for x: float in [-20,-9,11,22]:
		asset(CITY,Vector3(x,0,-44.7),Vector3(8.2,6.25,7.1))
		asset(TREE,Vector3(x+2,0,-51),Vector3(7.2,8,7.2),x*.29)
		asset(BUSH,Vector3(x-1.4,0,-40),Vector3(2.3,1.2,1.8))
	for x: float in [-29,-17,16,28]:
		asset(TREE,Vector3(x,0,42),Vector3(7.2,7.1,7.2),x*.13)
		asset(BUSH,Vector3(x+3,0,39),Vector3(2.45,1.29,1.59))
	asset(TOWER,Vector3(-29,0,-44),Vector3(4.4,7.0,4.4))

func pallet_stack(at: Vector3, width: float) -> void:
	for lane in 4:
		detail(at+Vector3(0,.044,-width*.33+lane*width*.22),Vector3(width,.088,.11),WOOD)
	asset(CRATE,at+Vector3.UP*.088,Vector3(width*.73,.53,width*.73))

func dock_mark(at: Vector2,width: float) -> void:
	for i in 8:
		var mark := MeshInstance3D.new()
		mark.mesh = block_mesh(Vector3(.094,.008,.49),false)
		mark.material_override = _material(GOLD)
		mark.position = Vector3(at.x+(i-3.5)*width/8.0,.087,at.y)
		mark.rotation.y = -.62
		mark.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(mark)

func tube(start: Vector3, finish: Vector3, radius: float, tint: Color) -> void:
	var joint := MeshInstance3D.new()
	var pipe_mesh := CylinderMesh.new()
	pipe_mesh.top_radius = radius
	pipe_mesh.bottom_radius = radius
	pipe_mesh.height = start.distance_to(finish)
	pipe_mesh.radial_segments = 12
	joint.mesh = pipe_mesh
	joint.material_override = _material(tint)
	joint.position = (start+finish)*.5
	joint.basis = Basis(Quaternion(Vector3.UP,(finish-start).normalized()))
	add_child(joint)

func sign_plate(caption: String, point: Vector3, yaw: float) -> void:
	var label := Label3D.new()
	label.text = caption
	label.font_size = 40
	label.pixel_size = .009
	label.outline_size = 6
	label.outline_modulate = COAL
	label.modulate = Color("#fff0c9")
	label.position = point
	label.rotation.y = yaw
	add_child(label)

func asset(scene: PackedScene, point: Vector3, limit: Vector3, yaw := 0.0, paint := Color.TRANSPARENT) -> void:
	var model := scene.instantiate() as Node3D
	model.rotation.y = yaw
	add_child(model)
	var bounds := AABB()
	var first := true
	for mesh: MeshInstance3D in model.find_children("*","MeshInstance3D",true,false):
		var part: AABB = mesh.global_transform * mesh.get_aabb()
		bounds = part if first else bounds.merge(part)
		first = false
		if paint != Color.TRANSPARENT:
			for slot in mesh.mesh.get_surface_count():
				mesh.set_surface_override_material(slot,_material(paint))
	if first:
		return
	var fit := minf(limit.x/maxf(.001,bounds.size.x),minf(limit.y/maxf(.001,bounds.size.y),limit.z/maxf(.001,bounds.size.z)))
	model.scale *= fit
	model.position = point - Vector3(bounds.get_center().x,bounds.position.y,bounds.get_center().z)*fit
