extends "res://combat/topdown_prototype/map01/whitebox_v2_2/layout_v22.gd"

const WEST_PAINT := Color("#c79b57")
const EAST_PAINT := Color("#75a8a0")
const ROAD_EDGE := Color("#98a6a3")
const ROCK := preload("res://combat/topdown_prototype/map01/assets/Rock_Medium_1.gltf")
const SHRUB := preload("res://assets/environment/bush.glb")

func _ready() -> void:
	name = "TransportYardV23"
	old_bridge()
	freight_island()
	routes()
	lockdown()
	landscape_edge()

func old_bridge() -> void:
	floor_mark(Vector2(0,34.8), Vector2(7.0,5.4), STEEL_MATTE, .064)
	for z in range(33,38):
		floor_mark(Vector2(0,z), Vector2(6.9,.055), ROAD_EDGE, .069)
	for side in [-1,1]:
		prop(Vector2(side * 4.0,35), Vector3(.36,.64,4.9), INK)
		for z in [33.1,36.9]:
			prop(Vector2(side * 4.0,z), Vector3(.49,1.04,.42), SHALE)
		floor_mark(Vector2(side * 3.35,34.8), Vector2(.12,5.2), CREAM, .076)
	yard_sign("旧桥入口", Vector2(0,36.5), CREAM)
	yard_sign("检查站", Vector2(-1.6,26.4), LIGHT)
	industrial(MACHINE_MODEL, Vector2(-11.8,29.7), Vector2(1.9,1.55))

func freight_island() -> void:
	# A short island divides the apron into lanes. Both ends reconnect.
	outline(Vector2(-4.8,11.2), Vector2(6.0,4.7), WEST_PAINT)
	prop(Vector2(-4.8,11.2), Vector3(3.3,.48,1.95), STEEL_MATTE)
	industrial(CARGO_MODEL, Vector2(-4.8,11.2), Vector2(3.2,1.9))
	for x in [-7.4,-2.2]:
		prop(Vector2(x,11.2), Vector3(.36,.80,.36), WEST_PAINT)
		detail(Vector3(x,.86,11.2), Vector3(.37,.09,.37), CREAM)
	yard_sign("待检货物", Vector2(-4.8,14.0), WEST_PAINT)
	grate(Vector2(2.2,8.4), 2.7)
	industrial(MACHINE_MODEL, Vector2(18.8,-6.8), Vector2(1.8,1.3))
	yard_sign("暂停使用", Vector2(19.0,-5.7), WEST_PAINT)

func routes() -> void:
	mark_lane([Vector2(-3,33),Vector2(-16,32),Vector2(-21,21),Vector2(-29,20),
		Vector2(-32,12),Vector2(-32,-24),Vector2(-27,-27),Vector2(-5,-27)], WEST_PAINT)
	mark_lane([Vector2(3,33),Vector2(20,35),Vector2(23,21),Vector2(31,17),
		Vector2(32,-20),Vector2(28,-27),Vector2(5,-27)], EAST_PAINT)
	mark_lane([Vector2(-27,-27),Vector2(27,-27)], ROAD_EDGE)
	mark_lane([Vector2(-30,18.5),Vector2(29,18.5)], ROAD_EDGE)
	yard_sign("西侧货运道", Vector2(-15,18.3), WEST_PAINT)
	yard_sign("东侧检修道", Vector2(16,18.3), LIGHT)
	yard_sign("仓储检修支路", Vector2(29,7.6), LIGHT)

func mark_lane(points: Array[Vector2], tint: Color) -> void:
	for index in range(1, points.size()):
		var a := points[index-1]
		var offset := points[index]-a
		var count := maxi(1, floori(offset.length()/1.8))
		for dash in count:
			var at := a + offset * ((dash+.5)/count)
			var strip := MeshInstance3D.new()
			strip.position = Vector3(at.x,.073,at.y)
			strip.rotation.y = atan2(offset.x,offset.y)
			strip.mesh = block_mesh(Vector3(.13,.008,.82),false)
			strip.material_override = _material(tint)
			strip.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			add_child(strip)

func lockdown() -> void:
	for side in [-1,1]:
		var x := 5.4 * float(side)
		prop(Vector2(x,-29.9),Vector3(.44,1.2,.46),INK)
		cylinder(Vector3(x,1.24,-29.9),.21,.15,RUST)
		cylinder(Vector3(x,1.34,-29.9),.14,.08,WEST_PAINT)
		pipe(Vector2(side * 12.8,-31.8),2.4,1.05)
		floor_mark(Vector2(x,-30.75),Vector2(.20,1.15),WEST_PAINT,.075)
	yard_sign("封锁区 · 内部通行", Vector2(0,-28.1), WEST_PAINT)

func landscape_edge() -> void:
	for at in [Vector2(-23,23),Vector2(28,21),Vector2(-33,-25),Vector2(32,-25)]:
		var plant := SHRUB.instantiate() as Node3D
		add_child(plant)
		plant.position = Vector3(at.x,0,at.y)
		for side in [-1,1]:
			var stone := ROCK.instantiate() as Node3D
			add_child(stone)
			stone.position = Vector3(at.x + side * .8,0,at.y + .3)
			stone.scale *= .55

func yard_sign(text: String, at: Vector2, tint: Color) -> void:
	var label := Label3D.new()
	label.text = text
	label.font_size = 38
	label.pixel_size = .010
	label.modulate = tint
	label.outline_size = 8
	label.outline_modulate = INK
	label.rotation.x = -PI * .5
	label.position = Vector3(at.x,.095,at.y)
	add_child(label)




