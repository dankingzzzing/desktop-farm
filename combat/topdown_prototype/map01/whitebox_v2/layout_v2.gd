extends "res://combat/maps/checkpoint_layout.gd"

const ROAD_V2 := Color("#687077")
const PARK := Color("#8a8d87")
const APRON := Color("#adb0a5")
const MAZE := Color("#868680")
const WORKSHOP := Color("#a59684")
const WAREHOUSE := Color("#a1a5a9")
const CONTROL := Color("#7b9291")
const ENERGY := Color("#6d9695")
const STEEL_V2 := Color("#666f79")
const CONTAINER := Color("#474f5d")
const HAZARD := Color("#df9360")
const PICKUP_ASSET := preload("res://assets/environment/farm_pickup.glb")
# Near and far z, west and east x.
const BANDS := [
	Vector4(38,26,-22,23), Vector4(26,15,-35,34), Vector4(15,-12,-38,38),
	Vector4(-12,-30,-37,36), Vector4(-30,-39,-28,28)
]

func _ready() -> void:
	for i in BANDS.size():
		var band: Vector4 = BANDS[i]
		_strip(band.z,band.w,Vector2(band.x,0),Vector2(band.y,0),ROAD_V2)
		for x in [band.z,band.w]:
			wall_between(Vector2(x,band.x),Vector2(x,band.y))
		if i > 0:
			var previous: Vector4 = BANDS[i-1]
			wall_between(Vector2(previous.z,band.x),Vector2(band.z,band.x))
			wall_between(Vector2(previous.w,band.x),Vector2(band.w,band.x))
	wall_between(Vector2(-22,38),Vector2(23,38))
	wall_between(Vector2(-28,-39),Vector2(28,-39))

	parking()
	apron()
	container_yard()
	workshop()
	warehouse()
	control_station()
	energy_station()
	for z in range(-26,23,4):
		floor_mark(Vector2(-32,z),Vector2(.12,2.1),TRIM)
		floor_mark(Vector2(31,z),Vector2(.12,2.1),TRIM)
	for x in range(-30,32,4):
		floor_mark(Vector2(x,20),Vector2(2.1,.12),TRIM)
		floor_mark(Vector2(x,-27),Vector2(2.1,.12),TRIM)

func parking() -> void:
	zone(Vector2(0,29),Vector2(39,13),PARK)
	floor_mark(Vector2(-7,30),Vector2(4.2,6.2),TRIM)
	# The visual and simplified blocking footprint are independent.
	var vehicle := PICKUP_ASSET.instantiate() as Node3D
	add_child(vehicle)
	var bounds := AABB()
	var first := true
	for mesh: MeshInstance3D in vehicle.find_children("*","MeshInstance3D",true,false):
		var part := mesh.global_transform * mesh.get_aabb()
		bounds = part if first else bounds.merge(part)
		first = false
	if not first and bounds.size.length_squared() > 0.001:
		if bounds.size.x > bounds.size.z:
			vehicle.rotation.y = PI * .5
			bounds = Transform3D(Basis(Vector3.UP,PI*.5),Vector3.ZERO) * bounds
		var factor := minf(2.65/maxf(.01,bounds.size.x),4.7/maxf(.01,bounds.size.z))
		vehicle.scale *= factor
		vehicle.position = Vector3(-7,0,30)-Vector3(bounds.get_center().x,bounds.position.y,bounds.get_center().z)*factor
		var collision := BoxShape3D.new()
		collision.size = Vector3(2.65,1.32,4.7)
		_collide(Vector3(-7,.66,30),collision)
	else:
		vehicle.queue_free()
		prop(Vector2(-7,30),Vector3(2.65,1.32,4.7),STEEL_V2)
	prop(Vector2(9,27),Vector3(3,2.45,3.4),STEEL_V2)
	prop(Vector2(13,25),Vector3(2.8,.8,1.8),HAZARD)
	prop(Vector2(-13,26),Vector3(2.7,.95,1.9),CARGO)
	label_at("A  皮卡停车场",Vector2(-5,34))

func apron() -> void:
	zone(Vector2(0,6),Vector2(25,21),APRON)
	zone(Vector2(0,-10),Vector2(9,14),APRON)
	prop(Vector2(-8,8),Vector3(3.6,1.8,2.8),CONTAINER)
	prop(Vector2(8,10),Vector3(3.6,1.0,3.2),CARGO)
	prop(Vector2(6,-3),Vector3(2.1,.9,3.4),HAZARD)
	prop(Vector2(-7,-4),Vector3(3.3,.55,3.8),STEEL_V2)
	prop(Vector2(-9,-3),Vector3(.8,1.5,1.2),METAL)
	label_at("B  中央装卸广场",Vector2(0,9))
	label_at("← 集装箱区     ↑ 传送门     仓库 →",Vector2(0,-2))

func container_yard() -> void:
	zone(Vector2(-22,5),Vector2(18,19),MAZE)
	for entry in [Vector4(-17,9,3,5),Vector4(-24,11,6,2.6),Vector4(-27,5,2.6,6),Vector4(-22,3,6,2.6),Vector4(-17,-2,2.8,4.8),Vector4(-26,-5,6,2.7)]:
		prop(Vector2(entry.x,entry.y),Vector3(entry.z,2.55,entry.w),CONTAINER)
		floor_mark(Vector2(entry.x,entry.y),Vector2(entry.z+.45,entry.w+.45),HAZARD)
	prop(Vector2(-24,-1),Vector3(2,.8,1.9),CARGO)
	label_at("C  集装箱迷宫",Vector2(-22,7))

func workshop() -> void:
	zone(Vector2(-20,-17),Vector2(18,15),WORKSHOP)
	for z in [-21,-13]:
		prop(Vector2(-28,z),Vector3(.5,2.45,4.1),STEEL_V2)
	for x in [-25,-16]:
		prop(Vector2(x,-24),Vector3(4.2,2.3,.52),STEEL_V2)
	prop(Vector2(-16,-18),Vector3(4.2,1.22,2.8),METAL)
	prop(Vector2(-23,-14),Vector3(2,.68,2.6),HAZARD)
	prop(Vector2(-24,-21),Vector3(1.8,1.55,2.7),CARGO)
	label_at("D  维修车间",Vector2(-20,-13))

func warehouse() -> void:
	zone(Vector2(21,5),Vector2(19,22),WAREHOUSE)
	for z in [-3,12]:
		for x in [12.8,29.8]:
			prop(Vector2(x,z),Vector3(.55,2.65,5.2),STEEL_V2)
	for x in [15.8,26.0]:
		for z in [-6,15]:
			prop(Vector2(x,z),Vector3(5.0,2.55,.55),STEEL_V2)
	for point in [Vector2(17,10),Vector2(24,5),Vector2(18,-1)]:
		prop(point,Vector3(2.8,1.64,2.0),CONTAINER)
		floor_mark(point,Vector2(3.3,2.4),TRIM)
	prop(Vector2(26,12),Vector3(2,.84,2.8),HAZARD)
	label_at("E  可进入仓库",Vector2(21,8))

func control_station() -> void:
	zone(Vector2(21,-17),Vector2(18,15),CONTROL)
	for x in [15,24.5]:
		prop(Vector2(x,-22),Vector3(4.1,2.25,2.9),ENERGY)
	prop(Vector2(25,-16),Vector3(4,1.38,2.3),METAL)
	prop(Vector2(14,-14),Vector3(2.8,.78,1.5),HAZARD)
	for x in [13,18,23,28]:
		floor_mark(Vector2(x,-20),Vector2(3.1,.25),TRIM)
	label_at("F  工业控制站",Vector2(21,-12))

func energy_station() -> void:
	zone(Vector2(0,-31),Vector2(23,13),ENERGY)
	for side in [-1,1]:
		prop(Vector2(side*8,-34),Vector3(2.2,2.5,2.8),ENERGY)
		prop(Vector2(side*6,-36.5),Vector3(3.3,1.1,.5),METAL)
		floor_mark(Vector2(side*6,-30),Vector2(.24,5.2),TRIM)
	label_at("G  传送门能源设施",Vector2(0,-27))

func zone(point: Vector2,size: Vector2,paint: Color) -> void:
	# Paint layers are thin and do not create a second collision surface.
	floor_mark(point,size,paint,.009)

func floor_mark(point: Vector2,size: Vector2,paint: Color,y := .025) -> void:
	_box(Vector3(point.x,y,point.y),Vector3(size.x,.008,size.y),paint,false)

func prop(point: Vector2,size: Vector3,paint: Color) -> void:
	_box(Vector3(point.x,size.y*.5,point.y),size,paint)

func label_at(caption: String,point: Vector2) -> void:
	_sign(caption,Vector3(point.x,0,point.y),Color("#ffe4ae"))

func wall_between(start: Vector2,finish: Vector2) -> void:
	var center := (start+finish)*.5
	var length := (finish-start).abs()+Vector2(.36,.36)
	_box(Vector3(center.x,.8,center.y),Vector3(length.x,1.6,length.y),STEEL_V2)

