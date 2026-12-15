extends "res://combat/topdown_prototype/map01/whitebox_v2_1/layout_v21.gd"

const CONCRETE_SHADER := preload("res://combat/topdown_prototype/map01/whitebox_v2_2/concrete.gdshader")
const INK := Color("#44575b")
const CREAM := Color("#e4d8b7")
const RUST := Color("#a9684f")
const JADE := Color("#5b8277")
const DARK := Color("#34484b")
const SHALE := Color("#86928a")
const LEAF := Color("#82906c")
const LIGHT := Color("#a3d8c3")
const STEEL_MATTE := Color("#72858b")
var panels := {}
var beveled := {}

func _ready() -> void:
	super._ready()
	scenery()

func softened(tint: Color) -> Color:
	return tint.lerp(Color("#a19982"),0.16)

func _material(tint: Color) -> StandardMaterial3D:
	return super._material(softened(tint))

func paving(tint: Color) -> ShaderMaterial:
	if not panels.has(tint):
		var material := ShaderMaterial.new()
		material.shader = CONCRETE_SHADER
		material.set_shader_parameter("tint",softened(tint))
		material.set_shader_parameter("panel_size",5.7 if tint==ROAD_V2 else 2.65)
		panels[tint] = material
	return panels[tint]

func _strip(left: float,right: float,near_edge: Vector2,far_edge: Vector2,tint: Color) -> void:
	var before := get_child_count()
	super._strip(left,right,near_edge,far_edge,tint)
	var surface := get_child(before) as MeshInstance3D
	surface.material_override = paving(tint)

func _box(point: Vector3,size: Vector3,tint: Color,collides := true) -> void:
	var ground := size.y < .08
	var part := MeshInstance3D.new()
	part.position = point
	part.mesh = block_mesh(size, not ground)
	part.material_override = (paving(tint) as Material) if ground and minf(size.x,size.z)>6.0 else _material(tint)
	if ground:
		part.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(part)
	if collides:
		var body := BoxShape3D.new()
		body.size = size
		_collide(point,body)

func block_mesh(size: Vector3,rounded: bool) -> Mesh:
	var key := Vector4(size.x,size.y,size.z,float(rounded))
	if beveled.has(key):
		return beveled[key]
	if not rounded:
		var box := BoxMesh.new()
		box.size = size
		beveled[key] = box
		return box
	var half := size*.5
	var radius := minf(.11,minf(half.x,minf(half.y,half.z))*.36)
	var inner := half-Vector3.ONE*radius
	var build := SurfaceTool.new()
	build.begin(Mesh.PRIMITIVE_TRIANGLES)
	for face in 6:
		var axis := int(face/2.0)
		var u_axis := (axis+1)%3
		var v_axis := (axis+2)%3
		var sign_value := -1.0 if face%2 else 1.0
		var u_split := [-half[u_axis],-inner[u_axis],inner[u_axis],half[u_axis]]
		var v_split := [-half[v_axis],-inner[v_axis],inner[v_axis],half[v_axis]]
		var winding := [0,2,1,0,3,2] if sign_value>0 else [0,1,2,0,2,3]
		for row in 3:
			for col in 3:
				var corners := [[col,row],[col+1,row],[col+1,row+1],[col,row+1]]
				for corner in winding:
					var q := Vector3.ZERO
					q[axis] = half[axis]*sign_value
					q[u_axis] = u_split[corners[corner][0]]
					q[v_axis] = v_split[corners[corner][1]]
					var core := q.clamp(-inner,inner)
					var normal := (q-core).normalized()
					build.set_normal(normal)
					build.add_vertex(core+normal*radius)
	var mesh := build.commit()
	beveled[key] = mesh
	return mesh

func detail(point: Vector3,size: Vector3,tint: Color) -> void:
	_box(point,size,tint,false)

func cylinder(point: Vector3,radius: float,height: float,tint: Color,tilt := Vector3.ZERO) -> void:
	var node := MeshInstance3D.new()
	var shape := CylinderMesh.new()
	shape.radial_segments = 12
	shape.rings = 0
	shape.top_radius = radius
	shape.bottom_radius = radius
	shape.height = height
	node.mesh = shape
	node.material_override = _material(tint)
	node.position = point
	node.rotation = tilt
	add_child(node)

func stencil(text: String,point: Vector3,angle := -PI*.5, size := .007) -> void:
	var label := Label3D.new()
	label.text = text
	label.font_size = 57
	label.outline_size = 0
	label.pixel_size = size
	label.modulate = CREAM
	label.rotation.x = angle
	label.position = point
	add_child(label)

func parking() -> void:
	super.parking()
	detail(Vector3(9,2.47,27),Vector3(3.12,.26,3.52),INK)
	detail(Vector3(9,1.56,25.27),Vector3(2.18,.62,.075),JADE)
	detail(Vector3(9,1.18,25.19),Vector3(2.34,.095,.21),CREAM)
	stencil("01  /  TRANSIT",Vector3(-11,.052,34))
	lamp(Vector2(13,26))
	lamp(Vector2(-13,26))
	for x in [-10.7,-3.6]:
		detail(Vector3(x,.11,33.4),Vector3(.32,.22,3.1),CREAM)

func apron() -> void:
	super.apron()
	stencil("04   /   CARGO",Vector3(-8.6,.061,5.5))
	stencil("05   /   LOAD",Vector3(7.4,.061,-1))
	for x in [-10.8,10.8]:
		grate(Vector2(x,1.2),3.4)
	for at in [Vector2(1.4,13.6),Vector2(-3.4,-9.4)]:
		cylinder(Vector3(at.x,.024,at.y),.34,.038,DARK)
		for z in [-.13,0.0,.13]:
			floor_mark(at+Vector2(0,z),Vector2(.42,.026),SHALE,.048)
	lamp(Vector2(-8.3,11))
	lamp(Vector2(8.2,10.9))

func container_yard() -> void:
	super.container_yard()
	for row in [[-17,9,2.15,4.9],[-24,11,5.5,2.15],[-28,4,2.1,4.8],[-22,2,5.0,1.95],[-16.5,-2,2.15,3.9],[-27,-5,5.35,1.95]]:
		stencil("CARGO  %02d" % (int(absf(row[0]+row[1]))),Vector3(row[0],.061,row[1]+row[3]*.5+.44),-PI*.5,.0043)
	grate(Vector2(-30.8,-5),2.9)

func warehouse() -> void:
	super.warehouse()
	# Roof omissions keep shelves and fight lanes readable from the game camera.
	for x in [15.8,26.0]:
		for z in [-6,15]:
			detail(Vector3(x,2.62,z),Vector3(5.04,.23,.68),INK)
			for dx in [-2.1,2.1]:
				detail(Vector3(x+dx,1.30,z+.3),Vector3(.22,2.38,.15),SHALE)
			for dx in [-1.1,0.0,1.1]:
				detail(Vector3(x+dx,2.06,z+.29),Vector3(.7,.27,.055),JADE)
	for x in [12.8,29.8]:
		for z in [-3,12]:
			detail(Vector3(x,2.62,z),Vector3(.65,.20,5.34),INK)
			for offset in [-1.95,1.95]:
				detail(Vector3(x,1.46,z+offset),Vector3(.63,2.71,.26),STEEL_MATTE)
	lamp(Vector2(17.4,-2.5))
	lamp(Vector2(25.5,6.8))
	stencil("A   /   01",Vector3(14.85,.058,-.35))
	stencil("B   /   02",Vector3(21,.058,-.35))
	stencil("C   /   03",Vector3(28,.058,-.35))

func shelf(point: Vector2) -> void:
	super.shelf(point)
	for y in [.49,1.26]:
		for z in [-.91,.81]:
			detail(Vector3(point.x+.635,y+.11,point.y+z),Vector3(.025,.15,.30),CREAM)
			detail(Vector3(point.x,y+.29,point.y+z),Vector3(.15,.02,.96),SHALE)
	for z in [-1.62,1.62]:
		detail(Vector3(point.x,1.83,point.y+z),Vector3(1.66,.1,.09),INK)

func workshop() -> void:
	super.workshop()
	lamp(Vector2(-16,-21.4))
	stencil("02  /  SERVICE",Vector3(-20,.058,-14.6))
	for x in [-17.1,-16.3,-15.5]:
		detail(Vector3(x,1.1,-21.4),Vector3(.36,.095,.28),CREAM if x < -16 else RUST)
	detail(Vector3(-25.7,1.18,-17.23),Vector3(.82,.12,.12),INK)
	detail(Vector3(-25.7,.65,-17.23),Vector3(.82,.12,.12),INK)
	grate(Vector2(-24.7,-11.5),2.0)

func control_station() -> void:
	super.control_station()
	for x in [15.0,24.5]:
		detail(Vector3(x,2.28,-22),Vector3(4.2,.22,3.01),DARK)
		for i in 5:
			detail(Vector3(x-1.28+i*.63,1.18,-20.54),Vector3(.39,.57,.065),SHALE)
		detail(Vector3(x,1.74,-20.49),Vector3(2.6,.18,.11),CREAM)
	for i in 4:
		detail(Vector3(24.0+i*.4,1.28,-18.45),Vector3(.23,.09,.22),LIGHT)
	stencil("06  /  CONTROL",Vector3(22.9,.058,-12.2))
	lamp(Vector2(28,-20.5))
	for z in [-24,-22,-20,-18]:
		floor_mark(Vector2(21,z),Vector2(.18,1.4),JADE,.041)

func energy_station() -> void:
	super.energy_station()
	for x in [-8,8]:
		detail(Vector3(x,2.61,-34),Vector3(2.34,.24,2.90),DARK)
		for y in [.63,1.09,1.55]:
			detail(Vector3(x,y,-32.57),Vector3(1.40,.18,.12),JADE)
		lamp(Vector2(x,-34))
	# Thin, non-blocking markings stay below the existing portal actor.
	for side: int in [-1,1]:
		floor_mark(Vector2(3.8*side,-33),Vector2(3.8,.17),JADE,.049)
		floor_mark(Vector2(3.8*side,-32.54),Vector2(3.8,.065),LIGHT,.051)
		detail(Vector3(side*3.45,.11,-36.2),Vector3(1.55,.22,.95),INK)
	cylinder(Vector3(0,.017,-33),1.64,.025,INK)
	cylinder(Vector3(0,.032,-33),1.53,.018,JADE)

func industrial(scene: PackedScene,point: Vector2,footprint: Vector2,yaw := 0.0) -> void:
	var start := get_child_count()
	super.industrial(scene,point,footprint,yaw)
	var asset := get_child(start)
	for node: MeshInstance3D in asset.find_children("*","MeshInstance3D",true,false):
		for slot in node.mesh.get_surface_count():
			var original := node.get_active_material(slot)
			if original is StandardMaterial3D:
				var paint := original.duplicate() as StandardMaterial3D
				paint.albedo_color *= Color("#d0c7ae")
				paint.roughness = .87
				paint.metallic = .03
				node.set_surface_override_material(slot,paint)
	if scene == CARGO_MODEL:
		var body := get_child(start+1).get_child(0) as CollisionShape3D
		var size: Vector3 = body.shape.size
		container_fittings(point,size,yaw)

func container_fittings(point: Vector2,size: Vector3,yaw: float) -> void:
	var along_x := absf(yaw)>0.1
	var end := Vector2(size.x*.50,0) if along_x else Vector2(0,size.z*.50)
	var lane := Vector2(0,size.z*.25) if along_x else Vector2(size.x*.25,0)
	var beam := Vector3(.08,size.y*.82,.09)
	for side: int in [-1,1]:
		var at := point+end+lane*side
		detail(Vector3(at.x,size.y*.49,at.y),beam,STEEL_MATTE)
		for lift in [.28,.71]:
			detail(Vector3(at.x,size.y*lift,at.y),Vector3(.16,.07,.16),CREAM)
		var frame := point+end+lane*side*1.82
		detail(Vector3(frame.x,size.y*.5,frame.y),Vector3(.10,size.y,.10),INK)
	var top := point+end
	detail(Vector3(top.x,size.y*.95,top.y),Vector3(.115 if along_x else size.x,.10,size.z if along_x else .115),STEEL_MATTE)

func pipe(point: Vector2,length: float,height: float) -> void:
	var body := BoxShape3D.new()
	body.size = Vector3(.45,height,length)
	_collide(Vector3(point.x,height*.5,point.y),body)
	cylinder(Vector3(point.x,height*.75,point.y),.195,length,JADE,Vector3(PI*.5,0,0))
	for z in [-length*.39,length*.39]:
		detail(Vector3(point.x,height*.33,point.y+z),Vector3(.38,height*.66,.24),INK)
		cylinder(Vector3(point.x,height*.75,point.y+z),.215,.17,CREAM,Vector3(PI*.5,0,0))

func grate(point: Vector2,length: float) -> void:
	floor_mark(point,Vector2(.24,length),INK,.051)
	for i in int(length/.19):
		floor_mark(point+Vector2(0,-length*.5+.09+i*.19),Vector2(.175,.054),SHALE,.057)

func lamp(point: Vector2) -> void:
	detail(Vector3(point.x,2.0,point.y),Vector3(.11,3.95,.11),INK)
	detail(Vector3(point.x,3.94,point.y+.24),Vector3(.52,.17,.53),DARK)
	detail(Vector3(point.x,3.85,point.y+.24),Vector3(.43,.058,.44),CREAM)

	var light := OmniLight3D.new()
	light.light_color = Color("#ffdfae")
	light.light_energy = .16
	light.omni_range = 4.8
	light.shadow_enabled = false
	light.position = Vector3(point.x,3.52,point.y+.24)
	add_child(light)

func scenery() -> void:
	# Outside the playable envelope. All objects are visual-only.
	detail(Vector3(0,-.27,-1),Vector3(122,.24,119),SHALE)
	for x in [-45,44]:
		for z in [-28,-9,12,26]:
			detail(Vector3(x,2.4,z),Vector3(8.2,4.9,11.4),SHALE)
			detail(Vector3(x,5.03,z),Vector3(8.65,.46,11.9),INK)
			detail(Vector3(x*.907,3.78,z),Vector3(.13,.54,8.4),JADE)
	for x in [-20,-9,11,22]:
		detail(Vector3(x,2.8,-44.5),Vector3(7.6,5.6,6.0),SHALE)
		detail(Vector3(x,5.6,-44.5),Vector3(7.9,.49,6.29),INK)
	for x in [-39,39]:
		for z in [-32,-18,0,17,30]:
			cylinder(Vector3(x,.69,z),.70,1.38,LEAF)
			cylinder(Vector3(x+.48,.43,z+.29),.53,.86,JADE)
