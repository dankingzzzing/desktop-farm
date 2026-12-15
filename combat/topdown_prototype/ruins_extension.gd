extends RefCounted

const SIZE := Vector2(28, 28)
const CENTER := Vector2(0, -7)
const SPAWN_POINTS := [
	Vector3(-10, 0, -12), Vector3(-10, 0, -18), Vector3(10, 0, -17),
	Vector3(10, 0, -10), Vector3(4, 0, -18), Vector3(-4, 0, -17),
	Vector3(-10, 0, -5), Vector3(10, 0, -5), Vector3(0, 0, -19),
]

static func build(arena: Node3D) -> void:
	var moss := Color("#617669")
	var slate := Color("#849188")
	arena.site._prop("farm_pickup", Vector3(-6.3,0,4.9),0.76,PI*.5)
	arena.solid(Vector3(-6.3,.53,4.9),Vector3(2.0,1.06,1.25))
	var entry := Label3D.new()
	entry.text = "远征入口"
	entry.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	entry.font_size = 54
	entry.pixel_size = .006
	entry.position = Vector3(-6.3,1.65,4.9)
	arena.site.add_child(entry)
	for cover in [Vector3(-8.1,0.43,-13.9),Vector3(8.1,0.43,-10.2)]:
		barrier(arena,cover,Vector3(1.25,.86,1.4),slate.darkened(.15))
	arena.solid(Vector3(0, -0.18, CENTER.y), Vector3(SIZE.x, 0.36, SIZE.y))
	arena.site.box(arena.site, Vector3(0,-0.075,CENTER.y), Vector3(28,0.10,28), moss)
	for side in [-1.0, 1.0]:
		barrier(arena, Vector3(side*14.0,0.55,CENTER.y), Vector3(0.35,1.1,28), moss.darkened(0.23))
		barrier(arena, Vector3(0,0.55,CENTER.y+side*14.0), Vector3(28,1.1,0.35), moss.darkened(0.23))
		for row in 7:
			var z := -18.8 + row * 2.1
			arena.site.box(arena.site, Vector3(side*9,0.004,z), Vector3(2.9,0.024,1.97), slate.darkened(0.11 + row%3*0.07))
		for z in [-19.5, -14.5, -9.7, -4.5, 0.5]:
			var x: float = side * 12.6
			arena.site._prop("rock_1", Vector3(x,0,z), 1.5, z)
			arena.solid(Vector3(x,0.48,z),Vector3(1.2,0.96,1.2))
		for z in [-17.4, -12.3, -7.1]:
			var tree_x: float = side * 12.8
			arena.site._prop("oak_1", Vector3(tree_x,0,z), 0.78, z)
			arena.solid(Vector3(tree_x,0.55,z),Vector3(0.76,1.1,0.76))
		# Low walls flank the central court, leaving passages round their ends.
		barrier(arena,Vector3(side*5.7,0.43,-12.4),Vector3(0.55,0.86,5.2),slate)
		barrier(arena,Vector3(side*3.1,0.36,-15.5),Vector3(2.6,0.72,0.65),slate.darkened(0.16))
		barrier(arena,Vector3(side*4.5,0.56,-8.8),Vector3(2.4,1.12,0.65),slate)
		for z in [-17.8, -10.1]:
			barrier(arena,Vector3(side*2.0,0.54,z),Vector3(0.82,1.08,0.82),slate)
	for i in 7:
		arena.site.box(arena.site,Vector3(0,0.004,-7.6-i*1.84),Vector3(3.5,0.024,1.69),slate.darkened(i%2*0.12))

static func barrier(arena: Node3D, pos: Vector3, size: Vector3, tint: Color) -> void:
	arena.solid(pos,size)
	var masonry: MeshInstance3D = arena.site.box(arena.site,pos,size,tint)
	arena.site._finish(masonry,tint,tint.darkened(0.28),0)
	arena.site.box(arena.site,pos + Vector3.UP*size.y*0.47,Vector3(size.x+0.09,0.09,size.z+0.08),tint.lightened(0.12))




