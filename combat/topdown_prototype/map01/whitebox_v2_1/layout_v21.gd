extends "res://combat/topdown_prototype/map01/whitebox_v2/layout_v2.gd"

const CARGO_MODEL := preload("res://combat/topdown_prototype/map01/assets/shipping-container-a.glb")
const MACHINE_MODEL := preload("res://combat/topdown_prototype/map01/assets/machine.glb")
const BLUE := Color("#527780")
const PALLET := Color("#9b805f")
const STRIPE := Color("#e1ad5a")

func label_at(_caption: String, _point: Vector2) -> void:
	pass

func parking() -> void:
	super.parking()
	outline(Vector2(-7,30),Vector2(4.7,6.5),STRIPE)
	outline(Vector2(4.9,33.4),Vector2(3.0,5.0),STRIPE)
	prop(Vector2(-15,30),Vector3(3.2,1.2,2),PALLET)
	for x in [-3.2,3.2]:
		prop(Vector2(x,24.6),Vector3(.7,.6,.5),HAZARD)
	for x in [-18.2,18.2]:
		sign_post(Vector2(x,28))
	floor_mark(Vector2(0,26),Vector2(.16,4.4),STRIPE)

func apron() -> void:
	zone(Vector2(0,6),Vector2(25,21),APRON)
	zone(Vector2(0,-10),Vector2(9,14),APRON)
	# A tall dock wall breaks the west approach, low cargo preserves the
	# southern sightline, and the east equipment island creates a short flank.
	outline(Vector2(-8.5,8),Vector2(7.5,6.4),STRIPE)
	floor_mark(Vector2(-8.5,8),Vector2(6.9,5.8),BLUE)
	industrial(CARGO_MODEL,Vector2(-8.7,8),Vector2(5.8,2.2),PI*.5)
	stow(Vector2(-8.3,11),Vector3(2.5,.7,1.05))
	stow(Vector2(5.9,11.7),Vector3(1.65,.64,1.3))
	stow(Vector2(8.2,10.9),Vector3(1.7,1.12,1.15))
	stow(Vector2(8.8,7.7),Vector3(1.3,.42,1.15))
	forklift(Vector2(8.0,-3.0))
	industrial(MACHINE_MODEL,Vector2(5.6,-5.6),Vector2(2.0,2.0))
	pipe(Vector2(-8,-4.5),1.9,1.1)
	outline(Vector2(7.4,-3.8),Vector2(6.5,7.0),STRIPE)
	for x in [-3.8,3.8]:
		floor_mark(Vector2(x,0),Vector2(.12,8),STRIPE)

func container_yard() -> void:
	zone(Vector2(-22,5),Vector2(19,21),MAZE)
	for entry in [Vector4(-17,9,2.3,5),Vector4(-24,11,5.8,2.25),Vector4(-28,4,2.2,5.1),Vector4(-22,2,5.1,2.0),Vector4(-16.5,-2,2.3,4.0),Vector4(-27,-5,5.5,2.1)]:
		var point := Vector2(entry.x,entry.y)
		var size := Vector2(entry.z,entry.w)
		industrial(CARGO_MODEL,point,size,PI*.5 if size.x > size.y else 0.0)
		outline(point,size+Vector2(.35,.35),STRIPE)
	prop(Vector2(-24.4,11.0),Vector3(3.4,1.25,1.65),CONTAINER)
	_box(Vector3(-24.4,2.05,11),Vector3(2.9,1.15,1.52),CONTAINER,false)
	stow(Vector2(-24.2,-1.5),Vector3(1.25,.55,1.05))
	stow(Vector2(-18.6,-6.0),Vector3(1.15,.82,1.2))
	floor_mark(Vector2(-21,-5),Vector2(.15,3.0),STRIPE)

func warehouse() -> void:
	zone(Vector2(21,5),Vector2(19,22),WAREHOUSE)
	for z in [-3,12]:
		for x in [12.8,29.8]:
			prop(Vector2(x,z),Vector3(.55,2.65,5.2),STEEL_V2)
	for x in [15.8,26.0]:
		for z in [-6,15]:
			prop(Vector2(x,z),Vector3(5.0,2.55,.55),STEEL_V2)
	for x in [17.4,25.5]:
		for z in [-2.5,6.8]:
			shelf(Vector2(x,z))
		floor_mark(Vector2(x+1.35,4),Vector2(.13,14),STRIPE)
		floor_mark(Vector2(x-1.35,4),Vector2(.13,14),STRIPE)
	stow(Vector2(27.7,12),Vector3(1.25,.64,1.1))
	forklift(Vector2(27.4,-8))
	outline(Vector2(21,12.5),Vector2(4.5,3.4),STRIPE)

func workshop() -> void:
	super.workshop()
	outline(Vector2(-22,-17),Vector2(7.6,6),STRIPE)
	industrial(MACHINE_MODEL,Vector2(-23,-17),Vector2(2.2,2.2))
	prop(Vector2(-16,-21.4),Vector3(3.2,1.05,1.35),STEEL_V2)
	prop(Vector2(-25.7,-17.8),Vector3(1.0,1.6,1.1),BLUE)
	pipe(Vector2(-27,-19.0),1.7,1.35)
	stow(Vector2(-14.2,-12.2),Vector3(1.45,.55,1.1))
	for x in [-27,-13]:
		prop(Vector2(x,-10.8),Vector3(.55,2.65,.55),STEEL_V2)

func control_station() -> void:
	super.control_station()
	outline(Vector2(22,-18.5),Vector2(11,8),STRIPE)
	prop(Vector2(24.6,-18.8),Vector3(2.2,1.14,1),BLUE)
	_box(Vector3(24.6,1.18,-18.8),Vector3(1.9,.14,.8),ENERGY,false)
	industrial(MACHINE_MODEL,Vector2(16.5,-25),Vector2(2.1,1.55))
	prop(Vector2(28,-20.5),Vector3(1.2,2.05,1.9),STEEL_V2)
	pipe(Vector2(26,-24.8),2.15,1.55)
	for z in [-15.5,-13.4]:
		prop(Vector2(29,z),Vector3(.45,1.25,.45),HAZARD)

func energy_station() -> void:
	super.energy_station()
	outline(Vector2(0,-32.5),Vector2(9.6,9.6),STRIPE)
	for side in [-1,1]:
		industrial(MACHINE_MODEL,Vector2(side*10.7,-35.8),Vector2(2.4,2.05))
		pipe(Vector2(side*10,-32),2.0,1.8)
		prop(Vector2(side*6.8,-29.8),Vector3(1.2,1.1,.85),BLUE)
		floor_mark(Vector2(side*8.3,-29.5),Vector2(.23,2.0),STRIPE)

func outline(point: Vector2,size: Vector2,tint: Color) -> void:
	for side in [-1,1]:
		floor_mark(point+Vector2(size.x*.5*side,0),Vector2(.12,size.y),tint,.037)
		floor_mark(point+Vector2(0,size.y*.5*side),Vector2(size.x,.12),tint,.038)

func sign_post(point: Vector2) -> void:
	prop(point,Vector3(.22,1.45,.22),STEEL_V2)
	_box(Vector3(point.x,1.55,point.y),Vector3(.75,.35,.13),STRIPE,false)

func stow(point: Vector2,size: Vector3) -> void:
	prop(point,size,PALLET)
	_box(Vector3(point.x,size.y*.55,point.y),Vector3(.14,size.y, size.z+.018),STEEL_V2,false)

func forklift(point: Vector2) -> void:
	prop(point,Vector3(1.4,.82,1.9),HAZARD)
	_box(Vector3(point.x,1.23,point.y+.26),Vector3(.95,.91,.89),STEEL_V2,false)
	for x in [-.46,.46]:
		_box(Vector3(point.x+x,.12,point.y-1.15),Vector3(.19,.2,.54),STEEL_V2,false)

func pipe(point: Vector2,length: float,height: float) -> void:
	prop(point,Vector3(.45,height,length),BLUE)
	for side in [-1,1]:
		_box(Vector3(point.x,height*.74,point.y+side*length*.46),Vector3(.6,.4,.17),STEEL_V2,false)

func shelf(point: Vector2) -> void:
	# A single body per rack keeps physics and navigation in agreement.
	var body := BoxShape3D.new()
	body.size = Vector3(1.65,1.9,3.35)
	_collide(Vector3(point.x,.95,point.y),body)
	for x in [-.77,.77]:
		for z in [-1.61,1.61]:
			_box(Vector3(point.x+x,1.05,point.y+z),Vector3(.12,2.1,.13),STEEL_V2,false)
	for y in [.22,1.0,1.75]:
		_box(Vector3(point.x,y,point.y),Vector3(1.62,.12,3.27),BLUE,false)
	for y in [.53,1.28]:
		for z in [-.93,.81]:
			_box(Vector3(point.x,y,point.y+z),Vector3(1.26,.45,1.02),PALLET,false)

func industrial(scene: PackedScene,point: Vector2,footprint: Vector2,yaw := 0.0) -> void:
	var asset := scene.instantiate() as Node3D
	asset.rotation.y = yaw
	add_child(asset)
	var bounds := AABB()
	var first := true
	for mesh: MeshInstance3D in asset.find_children("*","MeshInstance3D",true,false):
		var part := mesh.global_transform*mesh.get_aabb()
		bounds = part if first else bounds.merge(part)
		first = false
	var scale_factor := minf(footprint.x/maxf(.01,bounds.size.x),footprint.y/maxf(.01,bounds.size.z))
	asset.scale *= scale_factor
	asset.position = Vector3(point.x,0,point.y)-Vector3(bounds.get_center().x,bounds.position.y,bounds.get_center().z)*scale_factor
	var body := BoxShape3D.new()
	body.size = bounds.size*scale_factor
	_collide(Vector3(point.x,body.size.y*.5,point.y),body)
