extends Node3D

const WATER := preload("res://combat/topdown_prototype/map02/creek.gdshader")
const GROUND := preload("res://combat/topdown_prototype/map02/forest_ground.gdshader")
const SOIL_SHADER := preload("res://combat/topdown_prototype/map02/forest_soil.gdshader")
const FLOW := preload("res://assets/terrain/water_flow.png")
const CANOPY := preload("res://assets/environment/oak_2.glb")
const FLOWERS := preload("res://assets/environment/woodland_flowers.glb")
const SHRUB := preload("res://assets/environment/bush.glb")
const MILL_HOUSE := preload("res://assets/environment/cottage.glb")
const OAK := preload("res://assets/environment/oak_1.glb")
const ROCK := preload("res://assets/environment/rock_1.glb")
const STUMP := preload("res://assets/environment/forest_stump.glb")
const FERN := preload("res://assets/environment/woodland_fern.glb")
const REEDS := preload("res://assets/environment/bank_reeds.glb")
const LOG := preload("res://assets/environment/forest_log.glb")
const WHEEL := preload("res://assets/environment/stream_waterwheel.glb")
const SUPPORT := preload("res://assets/environment/waterwheel_support.glb")
const PICKUP := preload("res://assets/environment/farm_pickup.glb")
const CRATE := preload("res://assets/environment/farm_crate.glb")
const TOOLS := preload("res://assets/environment/farm_tools.glb")
const TIMBER := preload("res://assets/environment/firewood_stack.glb")
const LANTERN := preload("res://assets/environment/night_lantern.glb")
const COVER := preload("res://assets/environment/shelter_meadow.glb")
const WOOD := Color("#986e46")
const EDGE := Color("#c0a478")
const SOIL := Color("#c4975f")
const MOSS := Color("#769745")
const STONE := Color("#82908a")
const HALF_WIDTH := 36.0
const HALF_LENGTH := 38.0
const BANK := 3.0
const BRIDGES := [-26.0, -5.0, 18.0]

var arena: Node3D
var site: Node3D
var road_layer := 0
var asset_bounds: Dictionary[PackedScene, AABB] = {}
var ground_materials: Dictionary[Color, ShaderMaterial] = {}

func build(battle: Node3D, camera_site: Node3D) -> void:
	arena = battle
	site = camera_site
	terrain()
	roads()
	landmarks()
	plant_borders()
	grass_patches()
	grove_clearings()

func terrain() -> void:
	# Visual terrain continues beyond the fence and below the creek bed.
	var backdrop: MeshInstance3D = site.box(self,Vector3(0,-.95,0),Vector3(170,.4,170),MOSS)
	backdrop.material_override = ground(MOSS.darkened(.16))
	backdrop.add_to_group(&"walkable_surface")
	backdrop.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	for side: float in [-1.0,1.0]:
		var at := Vector3(side*(HALF_WIDTH+BANK)*.5,-.35,0)
		var size := Vector3(HALF_WIDTH-BANK,.70,HALF_LENGTH*2)
		var bank: MeshInstance3D = site.box(self,at,size,MOSS)
		bank.material_override = ground(MOSS)
		bank.add_to_group(&"walkable_surface")
		arena.solid(at,size)
		fence(side*HALF_WIDTH,-HALF_LENGTH,HALF_LENGTH)
		shoreline(side)
		var begin := -HALF_LENGTH
		for z: float in BRIDGES:
			fence(side*BANK,begin,z-3.0)
			begin = z+3.0
		fence(side*BANK,begin,HALF_LENGTH)
	for z: float in [-HALF_LENGTH, HALF_LENGTH]:
		arena.solid(Vector3(0,.7,z),Vector3(72,1.4,.22))
		for x: float in [-27.0,-12.0,12.0,27.0]:
			prop(OAK,Vector3(x,0,signf(z)*32.7),Vector3(7,5.8,6.5))
	var stream: MeshInstance3D = site.box(self,Vector3(0,-.46,0),Vector3(6.1,.06,78),STONE)
	var wet := ShaderMaterial.new()
	wet.shader = WATER
	stream.material_override = wet
	stream.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	for z: float in BRIDGES:
		bridge(z)

func shoreline(side: float) -> void:
	for step in range(30):
		var z := -35.0 + step*2.4
		if absf(z+26)<3.75 or absf(z+5)<3.75 or absf(z-18)<3.75:
			continue
		var offset := sin(step*1.61+side)
		prop(ROCK,Vector3(side*(2.85+offset*.25),-.43,z),Vector3(.78+absf(offset)*.62,.63,1.12),step*.83)
		if step%3 == 0:
			prop(REEDS,Vector3(side*2.49,-.43,z+.66),Vector3(.75,.62,.78),step*.56)

func fence(x: float, start: float, finish: float) -> void:
	var length := finish-start
	var mid := (start+finish)*.5
	arena.solid(Vector3(x,.46,mid),Vector3(.27,.92,length))
	for height: float in [.28,.72]:
		site.box(self,Vector3(x,height,mid),Vector3(.14,.13,length),WOOD)
	var posts := maxi(1,ceili(length/3.0))
	for index in range(posts+1):
		site.box(self,Vector3(x,.44,lerpf(start,finish,float(index)/posts)),Vector3(.22,.88,.24),EDGE)

func bridge(z: float) -> void:
	arena.solid(Vector3(0,-.24,z),Vector3(7.1,.48,6.0))
	var main_span := is_equal_approx(z,-5.0)
	for index in 20:
		var x := -3.54+index*.37
		var width := 5.88 + .085*sin(index*2.1+z)
		var stain := .08*sin(index*.9+z) + .06
		var plank: MeshInstance3D = site.box(self,Vector3(x,-.033,z),Vector3(.36,.072,width),WOOD.lightened(stain))
		plank.add_to_group(&"walkable_surface")
	for side: float in [-1.0,1.0]:
		var rail := Vector3(0,.54,z+side*2.94)
		arena.solid(rail,Vector3(6.6,1.08,.14))
		site.box(self,rail,Vector3(6.6,.13,.16),EDGE)
		for x: float in [-3.16,-1.6,0.0,1.6,3.16]:
			site.box(self,Vector3(x,.04,rail.z),Vector3(.19,1.42,.24),WOOD.darkened(.13))
			site.box(self,Vector3(x,.79,rail.z),Vector3(.24,.09,.26),EDGE)
		site.box(self,Vector3(0,-.24,rail.z),Vector3(6.95,.31,.22),WOOD.darkened(.25))
		if main_span:
			site.box(self,Vector3(0,.30,rail.z),Vector3(6.6,.095,.11),WOOD.darkened(.15))
		var apron: MeshInstance3D = site.box(self,Vector3(side*3.65,.001,z),Vector3(1.65,.016,5.45),SOIL)
		apron.material_override = ground(SOIL.darkened(.1))
		apron.add_to_group(&"walkable_surface")

func roads() -> void:
	ribbon([Vector2(-20,35),Vector2(-19,27),Vector2(-23,15),Vector2(-22,4),Vector2(-14,-5),Vector2(-3,-5)],5.1,SOIL)
	ribbon([Vector2(-19,19),Vector2(-3,18)],4.5,SOIL)
	ribbon([Vector2(3,18),Vector2(11,18),Vector2(17,10),Vector2(14,1),Vector2(9,-5),Vector2(3,-5)],5.0,SOIL.lightened(.06))
	ribbon([Vector2(-10,-5),Vector2(-17,-14),Vector2(-30,-17),Vector2(-29,-24),Vector2(-14,-26),Vector2(-3,-26)],5.2,SOIL)
	ribbon([Vector2(3,-26),Vector2(12,-26),Vector2(20,-30)],4.8,SOIL)
	ribbon([Vector2(10,-6),Vector2(19,-11),Vector2(26,-18),Vector2(24,-25),Vector2(20,-30)],4.8,SOIL.lightened(.06))
	ribbon([Vector2(13,1),Vector2(22,0),Vector2(26,-5),Vector2(20,-11)],3.5,SOIL.darkened(.07))

func ribbon(points: Array[Vector2], width: float, tint: Color) -> void:
	# Road intersections use separate render heights over one physical floor.
	var elevation := .023 + float(road_layer)*.012
	road_layer += 1
	var rounded: Array[Vector2] = [points[0]]
	for index in range(1, points.size()-1):
		var corner := points[index]
		var before := corner.lerp(points[index-1],.26)
		var after := corner.lerp(points[index+1],.26)
		for sample in range(7):
			var fraction := float(sample)/6.0
			rounded.append(before.lerp(corner,fraction).lerp(corner.lerp(after,fraction),fraction))
	rounded.append(points[-1])
	var strip := ImmediateMesh.new()
	strip.surface_begin(Mesh.PRIMITIVE_TRIANGLE_STRIP)
	var distance := 0.0
	for index in rounded.size():
		var prev := rounded[maxi(0,index-1)]
		var next := rounded[mini(rounded.size()-1,index+1)]
		distance += prev.distance_to(rounded[index])
		var tangent := (next-prev).normalized()
		var side := Vector2(-tangent.y,tangent.x) * width * .5
		for offset: Vector2 in [side, -side]:
			var spot := rounded[index]+offset
			strip.surface_set_uv(Vector2(distance,0 if offset==side else 1))
			strip.surface_add_vertex(Vector3(spot.x,elevation,spot.y))
	strip.surface_end()
	var path := MeshInstance3D.new()
	path.mesh = strip
	add_child(path)
	path.add_to_group(&"walkable_surface")
	path.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	path.material_override = ground(tint,true)

func ground(color: Color, road := false) -> ShaderMaterial:
	if not road and ground_materials.has(color):
		return ground_materials[color]
	var material := ShaderMaterial.new()
	material.shader = GROUND if road else SOIL_SHADER
	material.set_shader_parameter("tint",color)
	material.set_shader_parameter("grain",FLOW)
	if not road:
		ground_materials[color] = material
	return material

func landmarks() -> void:
	prop(PICKUP,Vector3(-24.8,0,31),Vector3(3.0,1.85,4.9))
	arena.solid(Vector3(-24.8,.7,31),Vector3(2.8,1.4,4.5))
	landmark_sign("林场旧路",Vector3(-19,.9,33))
	landmark_sign("运木主路",Vector3(-24,.9,16))
	landmark_sign("溪岸绕行",Vector3(11,.9,20))
	landmark_sign("废弃水车广场",Vector3(-10,1,-4))
	landmark_sign("旧堆木场",Vector3(-20,.9,-19))
	landmark_sign("检修支路",Vector3(25,.9,-4))
	landmark_sign("高地传送门",Vector3(20,.9,-33))
	var clearing := CylinderMesh.new()
	clearing.top_radius = 4.8
	clearing.bottom_radius = 4.8
	clearing.height = .018
	clearing.radial_segments = 24
	var plaza := MeshInstance3D.new()
	plaza.mesh = clearing
	plaza.position = Vector3(-8.1,.002,-5)
	plaza.scale.z = .83
	plaza.material_override = ground(SOIL)
	plaza.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(plaza)
	plaza.add_to_group(&"walkable_surface")
	prop(WHEEL,Vector3(-1.7,-.45,-9.5),Vector3(4.6,4.45,3.4),PI*.5)
	prop(MILL_HOUSE,Vector3(-7.1,0,-10.8),Vector3(5.8,4.5,4.8),.14)
	prop(SUPPORT,Vector3(-3.8,-.12,-9.6),Vector3(2.6,1.9,2.0))
	arena.solid(Vector3(-6.5,.72,-10.5),Vector3(3.4,1.44,2.5))
	for x: float in [-6.9,-5.8,-4.7]:
		var broken: MeshInstance3D = site.box(self,Vector3(x,.17,-7.85),Vector3(.58,.22,1.45),WOOD)
		broken.rotation.y = x*.6
	mill_fittings()
	yard_work_surface()
	pickup_loading_area()
	for x: float in [-25.5,-19.0,-11.0]:
		for row in 2:
			var at := Vector3(x,0,-20.5+row*2.4)
			prop(LOG,at,Vector3(3.4,.92,1.44))
			arena.solid(at+Vector3.UP*.43,Vector3(3.15,.86,1.32))
	prop(COVER,Vector3(29,0,-8),Vector3(4.8,3.4,4.8))
	arena.solid(Vector3(29,.8,-8),Vector3(3.1,1.6,2.0))
	for at in [Vector3(25,0,-8),Vector3(27,0,-9),Vector3(-12,0,-12),Vector3(-21,0,27)]:
		prop(CRATE,at,Vector3(1.0,.82,1.0))
	for at in [Vector3(-7,.037,-8),Vector3(-6,.04,-9),Vector3(26,.04,-9)]:
		var trace: MeshInstance3D = site.box(self,at,Vector3(.11,.005,1.4),Color("#b6e5ab"),true)
		trace.rotation.y = at.x*.29
	for index in 14:
		var angle := TAU*float(index)/14.0
		var tile_at := Vector3(20+cos(angle)*3.3,.025,-30+sin(angle)*3.3)
		var tile: MeshInstance3D = site.box(self,tile_at,Vector3(.94,.044,.72),STONE.lightened(.08*(index%3)))
		tile.rotation.y = -angle + .1
		if index % 2 == 0:
			var inner_at := Vector3(20+cos(angle)*2.64,.019,-30+sin(angle)*2.64)
			var chip: MeshInstance3D = site.box(self,inner_at,Vector3(.36,.031,.31),STONE.darkened(.12))
			chip.rotation.y = -angle-.23
			chip.add_to_group(&"walkable_surface")
		tile.add_to_group(&"walkable_surface")
	prop(COVER,Vector3(-29,0,30.5),Vector3(4.5,3.0,4.1))
	for at in [Vector3(-28,0,28.3),Vector3(-9,0,-8.4),Vector3(-23,0,-17.4)]:
		prop(CRATE,at,Vector3(.8,.72,.8))
	for x: float in [-26.2,-23.6,-13.2]:
		prop(LOG,Vector3(x,0,-23),Vector3(2.0,.57,.8),.15)

func mill_fittings() -> void:
	var axle := CylinderMesh.new()
	axle.top_radius = .12
	axle.bottom_radius = .12
	axle.height = 3.05
	axle.radial_segments = 12
	var shaft: MeshInstance3D = site._mesh(self,axle,Vector3(-1.7,1.69,-9.5),EDGE)
	shaft.rotation.x = PI*.5
	for z: float in [-11.12,-8.56]:
		site.box(self,Vector3(-2.1,-.14,z),Vector3(1.40,.50,.39),STONE)
		site.box(self,Vector3(-2.1,.60,z),Vector3(.34,1.40,.30),WOOD.darkened(.17))
		site.box(self,Vector3(-2.1,1.35,z),Vector3(.52,.20,.38),EDGE)
	var workbench := Vector3(-8.75,0,-8.8)
	site.box(self,workbench+Vector3.UP*.54,Vector3(1.45,.13,.59),WOOD)
	for side: float in [-.51,.51]:
		site.box(self,workbench+Vector3(side,.25,0),Vector3(.15,.49,.54),WOOD.darkened(.22))
	prop(TOOLS,workbench+Vector3.UP*.61,Vector3(.91,.28,.47))
	prop(TIMBER,Vector3(-9.8,0,-10.7),Vector3(1.12,.82,1.03))
	prop(LANTERN,Vector3(-7.9,.65,-8.8),Vector3(.34,.53,.34))

func yard_work_surface() -> void:
	var yard: MeshInstance3D = site.box(self,Vector3(-19.3,.002,-19.5),Vector3(16,.012,6.1),SOIL)
	yard.material_override = ground(SOIL.darkened(.16))
	yard.add_to_group(&"walkable_surface")
	for log_point in [Vector3(-25.5,0,-20.5),Vector3(-19,0,-18.1),Vector3(-11,0,-20.5)]:
		for rack: float in [-1.05,1.05]:
			site.box(self,log_point+Vector3(rack,.15,0),Vector3(.19,.30,1.58),WOOD.darkened(.19))
	for i in 5:
		var board: MeshInstance3D = site.box(self,Vector3(-19.4,.09+i*.09,-20.5),Vector3(2.65-i*.12,.08,.62),EDGE.darkened(i*.035))
		board.rotation.y = .08 + i*.018
	prop(TOOLS,Vector3(-23.7,0,-22.2),Vector3(.85,.36,.60))

func pickup_loading_area() -> void:
	var pad: MeshInstance3D = site.box(self,Vector3(-26.8,.002,31),Vector3(8,.013,6),SOIL)
	pad.material_override = ground(SOIL.darkened(.14))
	pad.add_to_group(&"walkable_surface")
	for x: float in [-30.6,-27.4]:
		site.box(self,Vector3(x,.9,29.2),Vector3(.16,1.8,.17),WOOD.darkened(.19))
	site.box(self,Vector3(-29.0,.14,30.4),Vector3(3.3,.25,2.25),WOOD.darkened(.21))
	prop(TIMBER,Vector3(-29.8,.27,30.9),Vector3(1.27,.84,.89))
	prop(CRATE,Vector3(-28.6,.27,31.3),Vector3(.85,.69,.88))
	prop(LANTERN,Vector3(-30.6,1.46,29.0),Vector3(.38,.53,.34))

func plant_borders() -> void:
	for side: float in [-1.0,1.0]:
		for z in range(-34,36,6):
			var vary := sin(z*.7+side)*1.8
			prop(FERN,Vector3(side*(30.7+vary),0,z+1),Vector3(1.4,.62,1.4))
			if absf(float(z)-18)>3.8 and absf(float(z)+5)>4 and absf(float(z)+26)>4:
				prop(REEDS,Vector3(side*2.7,-.43,z),Vector3(1,.72,1.35))
	# Stagger the edge trees in depth so their crowns leave views into the forest.
	for side: float in [-1.0,1.0]:
		var edge_positions := [Vector2(32.8,-31),Vector2(30.4,-23),Vector2(32.9,-14),
			Vector2(29.8,-6),Vector2(33.0,3),Vector2(30.7,12),Vector2(32.8,21),Vector2(30.2,31)]
		for index in edge_positions.size():
			var point: Vector2 = edge_positions[index]
			var z := point.y + (1.3 if side < 0 else 0.0) * sin(index*1.4)
			var width := 4.25 + .7 * sin(index*1.7+side)
			var model := CANOPY if index%3 == 0 else OAK
			prop(model,Vector3(side*point.x,0,z),Vector3(width,width*1.15,width),index*.72*side)

	# Bring smaller trees into open lawns while leaving dedicated combat lanes.
	for point in [Vector2(22,19),Vector2(24,29),Vector2(13,24),Vector2(25,-30),
			Vector2(16,-34),Vector2(-26,22),Vector2(-14,16),Vector2(-28,-1),Vector2(-23,-32)]:
		var at := Vector3(point.x,0,point.y)
		prop(CANOPY,at,Vector3(3.55,4.1,3.55),point.x*.17)
		arena.solid(at+Vector3.UP*.71,Vector3(.86,1.42,.86))
		prop(FERN,at+Vector3(.9,0,.48),Vector3(1.12,.63,1.05))
	for point in [Vector2(-27,10),Vector2(-12,11),Vector2(-27,-8),Vector2(-8,5),
			Vector2(25,11),Vector2(21,5),Vector2(9,8),Vector2(29,-17),Vector2(-12,-33),Vector2(8,-34)]:
		var at := Vector3(point.x,0,point.y)
		prop(OAK,at,Vector3(5.2,5.2,5.2))
		arena.solid(at+Vector3.UP*.8,Vector3(1.22,1.6,1.22))
		prop(FERN,at+Vector3(1.6,0,-.8),Vector3(1.5,.7,1.5))
		prop(ROCK,at+Vector3(-1.9,0,1.25),Vector3(1.8,1.08,1.6))
		arena.solid(at+Vector3(-1.9,.47,1.25),Vector3(1.45,.94,1.27))
		prop(SHRUB,at+Vector3(-.9,0,-.5),Vector3(1.6,.94,1.45),point.x*.12)
		prop(SHRUB,at+Vector3(.2,0,1.1),Vector3(1.15,.71,1.26),point.y*.2)
		prop(FLOWERS,at+Vector3(-1.3,0,1.8),Vector3(1.3,.42,1.1))
	for point in [Vector2(-15,-17),Vector2(20,-10),Vector2(-27,25)]:
		prop(STUMP,Vector3(point.x,0,point.y),Vector3(1.0,.68,1.0))

	for side: float in [-1.0,1.0]:
		for z in range(-35,37,4):
			var along := float(z)
			var shade := sin(along*.46)*1.8
			prop(SHRUB,Vector3(side*(31+shade),0,along+.75),Vector3(1.55,1.1,1.45),along*.2)
			prop(FLOWERS,Vector3(side*(29+shade),0,along+1.8),Vector3(1.25,.35,1.1))
			if absf(along-18)>3.6 and absf(along+5)>3.6 and absf(along+26)>3.6:
				prop(ROCK,Vector3(side*2.78,-.44,along),Vector3(.92,.75,1.7),along*.31)
	for at in [Vector3(-4.9,0,-2.1),Vector3(-9.6,0,-14.4),Vector3(-15,0,-21.8),
			Vector3(16,0,-31),Vector3(24,0,-28),Vector3(-18,0,25),Vector3(9,0,15)]:
		prop(FLOWERS,at,Vector3(1.65,.43,1.15))
		prop(FERN,at+Vector3(.8,0,-.7),Vector3(1.4,.64,1.3))

func grass_patches() -> void:
	var patches: Array[Vector2] = [
		Vector2(-29,13), Vector2(-11,9), Vector2(-29,-8), Vector2(-11,4),
		Vector2(-26,-23), Vector2(-12,-22), Vector2(10,14), Vector2(24,10),
		Vector2(27,-4), Vector2(24,-32), Vector2(15,-34), Vector2(-30,26)
	]
	var geometry := ImmediateMesh.new()
	var paint := StandardMaterial3D.new()
	paint.albedo_color = Color("#7c9c48")
	paint.roughness = .94
	paint.cull_mode = BaseMaterial3D.CULL_DISABLED
	geometry.surface_begin(Mesh.PRIMITIVE_TRIANGLES,paint)
	for index in 5:
		var angle := index * TAU/5.0
		var center := Vector3(cos(angle),0,sin(angle))*.09
		var side := Vector3(-sin(angle),0,cos(angle))*.027
		geometry.surface_add_vertex(center-side)
		geometry.surface_add_vertex(center+side)
		geometry.surface_add_vertex(center*1.65+Vector3.UP*(.16 + index*.022))
	geometry.surface_end()
	var instances := MultiMesh.new()
	instances.transform_format = MultiMesh.TRANSFORM_3D
	instances.mesh = geometry
	instances.instance_count = patches.size()*24
	var random := RandomNumberGenerator.new()
	random.seed = 20471
	var cursor := 0
	for patch in patches:
		for _instance in 24:
			var offset := Vector2.from_angle(random.randf_range(0,TAU))*sqrt(random.randf())*1.4
			var size := random.randf_range(.72,1.38)
			var plant_basis := Basis(Vector3.UP,random.randf_range(0,TAU)).scaled(Vector3.ONE*size)
			instances.set_instance_transform(cursor,Transform3D(plant_basis,Vector3(patch.x+offset.x,.017,patch.y+offset.y)))
			cursor += 1
	var grass := MultiMeshInstance3D.new()
	grass.name = "LowGrassPatches"
	grass.multimesh = instances
	grass.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(grass)

func grove_clearings() -> void:
	for point in [Vector2(-29,23),Vector2(-15,3),Vector2(25,25),
			Vector2(25,-24),Vector2(-21,-32),Vector2(15,27),Vector2(18,-16)]:
		var at := Vector3(point.x,0,point.y)
		prop(ROCK,at,Vector3(1.7,.82,1.28),point.x*.12)
		arena.solid(at+Vector3.UP*.30,Vector3(1.04,.60,.86))
		prop(STUMP,at+Vector3(1.25,0,.65),Vector3(.68,.49,.68))
		prop(SHRUB,at+Vector3(-1.02,0,-.46),Vector3(1.23,.67,1.15))
		prop(FLOWERS,at+Vector3(.67,0,1.12),Vector3(1.30,.33,1.1))
		prop(FERN,at+Vector3(-.72,0,1.1),Vector3(1.15,.54,1.02))

func prop(scene: PackedScene, at: Vector3, fit: Vector3, yaw := 0.0) -> void:
	var root := scene.instantiate() as Node3D
	add_child(root)
	if not asset_bounds.has(scene):
		var combined := AABB()
		var first := true
		var inverse := root.global_transform.affine_inverse()
		for mesh: MeshInstance3D in root.find_children("*","MeshInstance3D",true,false):
			var ext := inverse * mesh.global_transform * mesh.get_aabb()
			combined = ext if first else combined.merge(ext)
			first = false
		asset_bounds[scene] = combined
	var bounds: AABB = asset_bounds[scene]
	if bounds.size.length_squared() < .001:
		return
	root.rotation.y = yaw
	bounds = Transform3D(Basis(Vector3.UP,yaw),Vector3.ZERO) * bounds
	var factor := minf(fit.x/maxf(.01,bounds.size.x), minf(fit.y/maxf(.01,bounds.size.y),fit.z/maxf(.01,bounds.size.z)))
	root.scale *= factor
	var bottom := Vector3(bounds.get_center().x,bounds.position.y,bounds.get_center().z)
	var placement := at
	if scene == OAK or scene == CANOPY:
		var half := bounds.size * factor * .5
		placement.x = clampf(at.x,-HALF_WIDTH+half.x,HALF_WIDTH-half.x)
		placement.z = clampf(at.z,-HALF_LENGTH+half.z,HALF_LENGTH-half.z)
	root.position = placement-bottom*factor

func landmark_sign(title: String, at: Vector3) -> void:
	var placard := Label3D.new()
	placard.text = title
	placard.position = at
	placard.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	placard.font_size = 40
	placard.pixel_size = .010
	placard.modulate = Color("#fff1c5")
	placard.outline_modulate = Color("#314939")
	add_child(placard)











