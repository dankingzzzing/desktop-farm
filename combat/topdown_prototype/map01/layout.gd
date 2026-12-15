extends "res://combat/maps/checkpoint_layout.gd"

const LENGTH_SCALE := 1.44
const EDGE := 20.0
const SOUTH := 9.0
const NORTH := -120.96
const ASPHALT := Color("#59686b")
const CONCRETE := Color("#929589")
const VERGE := Color("#77896f")
const OCHRE := Color("#e5ba71")
const TEAL := Color("#46686b")
const BUILDING := preload("res://combat/topdown_prototype/map01/assets/building-a.glb")
const CONTAINER := preload("res://combat/topdown_prototype/map01/assets/shipping-container-a.glb")
const TOWER := preload("res://combat/topdown_prototype/map01/assets/water-tower.glb")
const MACHINE := preload("res://combat/topdown_prototype/map01/assets/machine.glb")
const ROCK := preload("res://combat/topdown_prototype/map01/assets/Rock_Medium_1.gltf")
const BUSH := preload("res://combat/topdown_prototype/map01/assets/Bush_Common.gltf")

static func elevation(z: float) -> float:
	return ground_height(z / LENGTH_SCALE if z < 0 else z)

func _ready() -> void:
	name = "IndustrialCheckpoint"
	for i in PROFILE.size() - 1:
		var begin: Vector2 = PROFILE[i]
		var end: Vector2 = PROFILE[i+1]
		begin.x = SOUTH if i == 0 else begin.x * LENGTH_SCALE
		end.x *= LENGTH_SCALE
		_strip(-EDGE,-15,begin,end,VERGE)
		_strip(-15,-4.8,begin,end,CONCRETE)
		_strip(-4.8,4.8,begin,end,ASPHALT)
		_strip(4.8,15,begin,end,CONCRETE)
		_strip(15,EDGE,begin,end,VERGE)
	for x in [-EDGE, EDGE]:
		_box(Vector3(x,1.55,-56.25),Vector3(0.45,3.1,130.5),TEAL)
		for z in range(6,-121,-7):
			fixture(Vector2(x * 0.974,z),Vector3(0.54,1.7,0.56),CONCRETE)
	for z in [SOUTH, NORTH]:
		_box(Vector3(0,elevation(z)+0.8,z),Vector3(EDGE*2,1.6,0.55),TEAL)
	for z in range(5,-114,-5):
		for x in [-4.46, 0.0, 4.46]:
			fixture(Vector2(x,z),Vector3(0.13,0.02,2.2),OCHRE,false)

	parking()
	for point in [Vector2(-11,-26),Vector2(12.5,-32),Vector2(-11.2,-64),Vector2(11.8,-85)]:
		prop(BUILDING,point,Vector2(8,10),PI * 0.5 if point.x > 0 else 0.0)
	for point in [Vector2(11,-15),Vector2(-7.3,-40),Vector2(8.5,-49),Vector2(-8,-80),Vector2(8.3,-101)]:
		prop(CONTAINER,point,Vector2(3,5.8),PI * 0.5 if point.x < 0 else 0.0)
	for point in [Vector2(-15,-16),Vector2(15,-63),Vector2(-15,-105)]:
		prop(TOWER,point,Vector2(3.6,3.6))
	for point in [Vector2(-2.5,-54),Vector2(2.6,-71),Vector2(-10,-94),Vector2(13,-107)]:
		prop(MACHINE,point,Vector2(2.4,2.6),PI * .5)
	for point in [Vector2(-17,-13),Vector2(17,-20),Vector2(-17,-54),Vector2(17,-79),Vector2(16,-111)]:
		prop(ROCK,point,Vector2(2.5,2),0.0)
		prop(BUSH,point+Vector2(0,3),Vector2(1.45,1.0),0.0,false)
	for z in [-21.0,-44.0,-90.0,-110.0]:
		for x in [-6.0,6.0]:
			fixture(Vector2(x,z),Vector3(2.4,0.66,0.55),TEAL)
			fixture(Vector2(x,z),Vector3(2.36,0.045,0.52),OCHRE,false,0.66)
	for bay in [Vector2(-11,-16),Vector2(11,-42),Vector2(-10,-57),Vector2(11,-77),Vector2(11,-98)]:
		fixture(bay,Vector3(6.5,0.025,5.5),Color("#7a8987"),false)
		for stripe in [-2.95,2.95]:
			fixture(bay+Vector2(stripe,0),Vector3(0.12,0.026,5.2),OCHRE,false)
		for post in [-2.9,2.9]:
			fixture(bay+Vector2(post,2.5),Vector3(0.2,0.72,0.2),TEAL)
			fixture(bay+Vector2(post,2.5),Vector3(0.22,0.11,0.22),OCHRE,false,0.6)
	sign_at("货运检查站",Vector2(0,-15))
	sign_at("中央装卸场",Vector2(0,-48))
	sign_at("两侧绕行",Vector2(-8,-72))
	sign_at("传送设施",Vector2(0,-109))
	for x in [-4.8,4.8]:
		fixture(Vector2(x,-118.4),Vector3(0.65,2.1,0.65),TEAL)
		fixture(Vector2(x,-118.4),Vector3(0.69,0.08,0.69),OCHRE,false,2.1)
	_box(Vector3(0,elevation(-115.2)+0.035,-115.2),Vector3(8.8,0.035,6.1),TEAL,false)

func parking() -> void:
	fixture(Vector2(-6.0,4.0),Vector3(2.6,0.72,4.9),TEAL)
	fixture(Vector2(-6.0,3.0),Vector3(2.22,0.92,1.85),Color("#bea174"),false,0.72)
	fixture(Vector2(-6.0,2.89),Vector3(2.23,0.40,1.35),Color("#627e85"),false,1.12)
	for x in [-7.24,-4.76]:
		for z in [2.2,5.65]:
			var tire := MeshInstance3D.new()
			var cylinder := CylinderMesh.new()
			cylinder.height = 0.44
			cylinder.top_radius = 0.46
			cylinder.bottom_radius = 0.46
			cylinder.radial_segments = 10
			cylinder.material = _material(ASPHALT)
			tire.mesh = cylinder
			tire.position = Vector3(x,0.43,z)
			tire.rotation.z = PI * 0.5
			add_child(tire)
	sign_at("皮卡 · 出发／撤离",Vector2(-3.5,5))

func fixture(at: Vector2, size: Vector3, paint: Color, blocking := true, base := 0.0) -> void:
	_box(Vector3(at.x,elevation(at.y)+base+size.y*0.5,at.y),size,paint,blocking)

func sign_at(label: String, at: Vector2) -> void:
	var caption := Label3D.new()
	caption.text = label
	caption.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	caption.font_size = 60
	caption.pixel_size = 0.007
	caption.outline_size = 10
	caption.modulate = Color("#ffe3aa")
	caption.position = Vector3(at.x,elevation(at.y)+1.35,at.y)
	add_child(caption)

func prop(scene: PackedScene, at: Vector2, footprint: Vector2, yaw := 0.0, blocking := true) -> void:
	var visual := scene.instantiate() as Node3D
	visual.rotation.y = yaw
	add_child(visual)
	var bounds := AABB()
	var first := true
	for part: MeshInstance3D in visual.find_children("*","MeshInstance3D",true,false):
		var box: AABB = global_transform.affine_inverse() * part.global_transform * part.get_aabb()
		bounds = box if first else bounds.merge(box)
		first = false
	var factor := minf(footprint.x/maxf(bounds.size.x,0.001),footprint.y/maxf(bounds.size.z,0.001))
	visual.scale *= factor
	visual.position = Vector3(at.x,elevation(at.y),at.y) - Vector3(bounds.get_center().x,bounds.position.y,bounds.get_center().z)*factor
	if blocking:
		var collider := BoxShape3D.new()
		collider.size = bounds.size * factor
		_collide(Vector3(at.x,elevation(at.y)+collider.size.y*0.5,at.y),collider)

