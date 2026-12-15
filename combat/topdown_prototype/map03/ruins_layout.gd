extends Node3D

const FLOOR := preload("res://combat/topdown_prototype/map03/ruins_floor.gdshader")
const PICKUP := preload("res://assets/environment/farm_pickup.glb")
const OAK := preload("res://assets/environment/oak_2.glb")
const OUTCROP := preload("res://assets/environment/valley_strata_outcrop.glb")
const FERN := preload("res://assets/environment/woodland_fern.glb")
const FLOWERS := preload("res://assets/environment/woodland_flowers.glb")
const LANTERN := preload("res://assets/environment/night_lantern.glb")
const MOON_ALTAR := preload("res://combat/topdown_prototype/map03/moon_altar.tscn")
const PAVER := preload("res://assets/environment/courtyard_paver.glb")
const SLATE := Color("#6c8488")
const LIGHT_STONE := Color("#a5b4ab")
const DEEP := Color("#465d67")
const TEAL := Color("#76dccd")
const GOLD := Color("#d9b46f")
const MOSS := Color("#758f54")
const GARDEN := Color("#849c64")
var arena: Node3D
var site: Node3D
var bounds: Dictionary[PackedScene, AABB] = {}
var rng := RandomNumberGenerator.new()
var carved_blocks: Dictionary[Vector3, ArrayMesh] = {}

func build(battle: Node3D) -> void:
	arena = battle
	site = battle.site
	rng.seed = 31042
	terrain()
	roadwork()
	entry()
	court()
	west()
	east()
	sanctuary()
	perimeter()
	weathered_details()
	forest_frame()
	decorate_court()
	decorate_galleries()
	decorate_seal()

func terrain() -> void:
	surface(Vector3(0,-.77,0), Vector3(224,.40,132), GARDEN.darkened(.15), 4, 0)
	surface(Vector3(0,-.30,10), Vector3(68,.6,80), GARDEN, 4, 0)
	arena.solid(Vector3(0,-.30,10),Vector3(68,.6,80))
	surface(Vector3(0,.40,-42), Vector3(68,.8,16), SLATE, 2.6)
	arena.solid(Vector3(0,.40,-42),Vector3(68,.8,16))
	var angle := atan(.2)
	var depth := Vector3(68,.36,sqrt(16.64))
	var at := Vector3(0,.4,-32) - Vector3(0,cos(angle),sin(angle)) * .18
	var ramp := surface(at,depth,SLATE,2.6)
	ramp.rotation.x = angle
	arena.solid(at,depth)
	(arena.get_child(arena.get_child_count()-1) as StaticBody3D).rotation.x = angle
	for side: float in [-1,1]:
		arena.solid(Vector3(side*34,1.4,0),Vector3(.38,4,100))
		arena.solid(Vector3(0,1.4,side*50),Vector3(68,4,.38))
	site.terrain_height = func(z: float) -> float: return clampf((-z - 30.0)*.2,0,.8)

func surface(at: Vector3, size: Vector3, tint: Color, tile: float, joints := 1.0) -> MeshInstance3D:
	var item: MeshInstance3D = site.box(self,at,size,tint)
	var stone_shader := ShaderMaterial.new()
	stone_shader.shader = FLOOR
	stone_shader.set_shader_parameter("stone",tint)
	stone_shader.set_shader_parameter("tile",tile)
	stone_shader.set_shader_parameter("joints",joints)
	item.material_override = stone_shader
	item.add_to_group(&"walkable_surface")
	item.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	return item

func roadwork() -> void:
	for side: float in [-1,1]:
		path(Vector2(side*18,-1),Vector2(8,58))
		path(Vector2(side*10,36),Vector2(25,9))
		path(Vector2(side*10,-25),Vector2(25,8))
	path(Vector2(0,3),Vector2(34,10))
	path(Vector2(0,43),Vector2(15,11))
	path(Vector2(0,25),Vector2(12,10))
	path(Vector2(0,-25),Vector2(12,8))
	for side: float in [-1,1]:
		for z in range(-27,28,3):
			for x: float in [side*14,side*22]:
				var p: MeshInstance3D = site.box(self,Vector3(x,.013,z),Vector3(.17,.024,2.58),LIGHT_STONE.darkened(.09))
				p.add_to_group(&"walkable_surface")
				p.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF

func path(at: Vector2, size: Vector2) -> void:
	surface(Vector3(at.x,.001,at.y),Vector3(size.x,.010,size.y),SLATE.lightened(.12),2.2)

func entry() -> void:
	prop(PICKUP,Vector3(-1.9,0,45),Vector3(3.4,2.1,4.6),PI)
	arch(Vector3(0,0,36),9.0,4.7)
	wall_run(Vector3(0,0,23.5),7,1.28)
	for side: float in [-1,1]:
		wall_run(Vector3(side*10.2,0,36),5,2.15)
		pillar(Vector3(side*6.0,0,45),1.65)
		beacon(Vector3(side*5.9,1.65,45))
		pillar(Vector3(side*11,0,26),2.2)
		wall_run(Vector3(side*5.8,0,25),3,2.15)
		prop(OUTCROP,Vector3(side*12,0,29),Vector3(2.5,1.6,2))
		prop(PAVER,Vector3(side*5.1,0,32),Vector3(1.2,.09,1.1),side*.4)

func court() -> void:
	disc(Vector3(0,.024,1),6.2,.045,SLATE.lightened(.22),20,true)
	ring(Vector3(0,.06,1),5.75,.10,GOLD,false)
	ring(Vector3(0,.063,1),3.75,.08,DEEP,false)
	for index in 12:
		var heading := index*TAU/12
		var point := Vector3(cos(heading)*4.8,.07,1+sin(heading)*4.8)
		moon_mark(point,.42,GOLD,false,true)
	wall_run(Vector3(0,0,-16.8),7,1.10)
	var plinth := Vector3(0,0,1)
	var altar := MOON_ALTAR.instantiate() as Node3D
	altar.position = plinth
	add_child(altar)
	arena.solid(plinth+Vector3.UP*.38,Vector3(2.5,.76,2.5))
	var reserve := Marker3D.new()
	reserve.name = "GuardianReserve"
	reserve.position = Vector3(0,0,-4.4)
	add_child(reserve)
	for side: float in [-1,1]:
		pillar(Vector3(side*8.8,0,8.8),3.5)
		pillar(Vector3(side*9.6,0,-7),2.1)
		beacon(Vector3(side*9.6,2.1,-7))
		wall_run(Vector3(side*6.3,0,16),4,2.55)
		wall_run(Vector3(side*5.8,0,-17),4,2.25)

func west() -> void:
	for index in 6:
		var z := 17.0 - index*7.4
		pillar(Vector3(-23.8,0,z),[3.5,2.2,4.2][index%3])
		pillar(Vector3(-12.7,0,z-1.4),[1.4,3.1,2.6][index%3])
	for coordinate in [Vector3(-27,0,8),Vector3(-23.7,0,-11.2)]:
		stele(coordinate)
		prop(FLOWERS,coordinate+Vector3(1.2,0,.8),Vector3(.84,.42,.84))
	wall_run(Vector3(-28,0,-17),4,2.9,true)
	wall_run(Vector3(-29,0,13),4,2.55,true)
	prop(OUTCROP,Vector3(-27.5,0,-7),Vector3(2.7,1.2,2.8),.6)

func east() -> void:
	for index in 7:
		var z := 18.0-index*6.4
		pillar(Vector3(23.6,0,z),3.3 if index%3 else 2.0)
		pillar(Vector3(12.4,0,z+1.8),2.5 if index%2 else 3.2)
	for z: float in [11, -7, -16]:
		wall_run(Vector3(28.3,0,z),4,2.7,true)
		var at := Vector3(26.6,0,z+1.5)
		disc(at+Vector3.UP*.21,.80,.42,SLATE,10)
		disc(at+Vector3.UP*.46,.66,.13,LIGHT_STONE,10)
		arena.solid(at+Vector3.UP*.23,Vector3(1.3,.46,1.3))
		ring(at+Vector3.UP*.54,.43,.075,GOLD,false)
		beacon(at+Vector3.UP*.53)
	stair_terrace(Vector3(26.4,0,2.6))
	stele(Vector3(25.7,0,-23.0))
	arch(Vector3(18,0,-20.5),7.6,4.1)

func sanctuary() -> void:
	arch(Vector3(0,.8,-39),10.0,5.4)
	for side: float in [-1,1]:
		wall_run(Vector3(side*10,.8,-47),5,3.1)
		pillar(Vector3(side*8,.8,-43),3.8)
		beacon(Vector3(side*8,4.6,-43))
		pillar(Vector3(side*5.9,.8,-46.6),2.1)
		ring(Vector3(side*3.95,.85,-43),.95,.09,TEAL,true)
		for i in 5:
			var line := Vector3(side*(1.8+i*.4),.831,-43)
			stone(line,Vector3(.35,.03,.14),TEAL,true,true)
	var at := Vector3(0,.8,-43)
	disc(at + Vector3.UP*.031,3.5,.06,DEEP,16,true)
	disc(at + Vector3.UP*.063,2.65,.045,SLATE,16,true)
	ring(at+Vector3.UP*.097,2.7,.1,GOLD,false)
	ring(at+Vector3.UP*.105,2.3,.07,TEAL,true)
	for i in 9:
		var angle := TAU*i/9
		var origin := at + Vector3(cos(angle)*1.56,.28 + .11*(i%3),sin(angle)*1.56)
		var mote: MeshInstance3D = site.sphere(self,origin,.043,TEAL,true)
		var tween := mote.create_tween().set_loops().set_trans(Tween.TRANS_SINE)
		tween.tween_property(mote,"position:y",origin.y+.54,1.15+i*.11)
		tween.tween_property(mote,"position:y",origin.y,1.15+i*.11)
	for i in 8:
		var r := TAU*i/8
		moon_mark(at+Vector3(cos(r)*3.05,.10,sin(r)*3.05),.45,GOLD,false,true)
	var sample := Marker3D.new()
	sample.name = "SealingSampleReserve"
	sample.position = Vector3(9,.8,-44)
	add_child(sample)
	disc(sample.position+Vector3.UP*.26,.71,.52,SLATE,9)
	arena.solid(sample.position+Vector3.UP*.26,Vector3(1.15,.52,1.15))
	moon_mark(sample.position+Vector3.UP*.54,.82,TEAL,true,true)

func perimeter() -> void:
	for side: float in [-1,1]:
		for index in 13:
			var z := -47.0 + index*7.7
			var y: float = site.terrain_height.call(z)
			wall_run(Vector3(side*33.7,y,z),3,1.25+(index%4)*.19,true)
			if index%2 == 0:
				prop(OAK,Vector3(side*(37.5+rng.randf_range(0,2)),-.56,z),Vector3(5.5,5.0,5.2),index*1.2)
			prop(OUTCROP,Vector3(side*(30.4+rng.randf_range(0,1.2)),y,z+1),Vector3(2.0,1.25,2.3),index)
		for x in range(-30,31,6):
			var z := side*49.5
			wall_run(Vector3(x,site.terrain_height.call(z),z),3,1.3)
			var plant := OAK if x%12 == 0 else OUTCROP
			prop(plant,Vector3(x,-.56,side*54),Vector3(5.6,5.1,5.3) if plant==OAK else Vector3(3.8,2,3.3),x)
	for index in 60:
		var x := rng.randf_range(23.0,32.0) * (-1.0 if index%2==0 else 1.0)
		var z := rng.randf_range(-46,47)
		prop(FERN if index%3 else FLOWERS,Vector3(x,site.terrain_height.call(z),z),Vector3(.8,.5,.85),index)

func pillar(at: Vector3, height: float) -> void:
	stone(at+Vector3.UP*.16,Vector3(1.53,.32,1.53),DEEP)
	stone(at+Vector3.UP*.37,Vector3(1.27,.18,1.27),LIGHT_STONE)
	var shaft := CylinderMesh.new()
	shaft.radial_segments = 8
	shaft.rings = 0
	shaft.top_radius = .44
	shaft.bottom_radius = .57
	shaft.height = height-.57
	site._mesh(self,shaft,at+Vector3.UP*(height*.5+.14),SLATE)
	disc(at+Vector3.UP*(height-.18),.58,.17,LIGHT_STONE,8)
	stone(at+Vector3.UP*(height-.04),Vector3(1.10,.16,1.1),DEEP)
	arena.solid(at+Vector3.UP*(height*.5),Vector3(1.25,height,1.25))

func arch(at: Vector3, opening: float, height: float) -> void:
	for side: float in [-1,1]:
		pillar(at+Vector3(side*opening*.5,0,0),height)
	var center := at+Vector3.UP*(height-.37)
	var radius := opening*.5
	var thickness := .76
	for i in 13:
		var a := i*PI/13+.009
		var b := (i+1)*PI/13-.009
		arch_stone(center,a,b,radius,thickness,1.04, LIGHT_STONE if i%3==0 else SLATE)
		arch_stone(center,a,b,radius+thickness*.12,.14,1.16,DEEP)
		arch_stone(center,a,b,radius+thickness*.76,.13,1.18,DEEP)
	var crest := center+Vector3(0,(radius+thickness)*.42,.58)
	stone(crest,Vector3(.62,.74,.29),DEEP)
	if at.z < -35.0:
		moon_mark(crest+Vector3.BACK*.17,.53,TEAL,true)
	else:
		relief_stamp(crest+Vector3.BACK*.17,.44)

func arch_stone(center: Vector3, a: float, b: float, radius: float, thickness: float, depth: float, tint: Color) -> void:
	var rim := PackedVector2Array()
	for data in [Vector2(a,radius),Vector2(b,radius),Vector2(b,radius+thickness),Vector2(a,radius+thickness)]:
		rim.append(Vector2(cos(data.x)*data.y,sin(data.x)*data.y*.42))
	var mesh := SurfaceTool.new()
	mesh.begin(Mesh.PRIMITIVE_TRIANGLES)
	mesh.set_smooth_group(-1)
	var corners := PackedVector3Array()
	for z: float in [-depth*.5,depth*.5]:
		for p in rim:
			corners.append(Vector3(p.x,p.y,z))
	for index in [0,2,1,0,3,2,4,5,6,4,6,7]:
		mesh.add_vertex(corners[index])
	for i in 4:
		var j := (i+1)%4
		for index in [i,j,j+4,i,j+4,i+4]:
			mesh.add_vertex(corners[index])
	mesh.generate_normals()
	var piece: MeshInstance3D = site._mesh(self,mesh.commit(),center,tint)
	var finish: StandardMaterial3D = piece.material_override.duplicate()
	finish.cull_mode = BaseMaterial3D.CULL_DISABLED
	piece.material_override = finish

func stele(at: Vector3) -> void:
	stone(at+Vector3.UP*.18,Vector3(1.8,.36,1.1),DEEP)
	stone(at+Vector3.UP*1.31,Vector3(1.26,2.36,.52),SLATE.lightened(.14))
	stone(at+Vector3.UP*2.48,Vector3(1.38,.29,.63),LIGHT_STONE)
	relief_stamp(at+Vector3(0,1.92,.275),.66)
	for i in 3:
		stone(at+Vector3(0.07*(i%2),1.47-.18*i,.277),Vector3(.75-.13*i,.042,.035),DEEP)
	arena.solid(at+Vector3.UP*1.23,Vector3(1.45,2.46,.82))
	var hook := Marker3D.new()
	hook.position = at+Vector3(0,0,1.45)
	hook.name = "SteleReserve"
	add_child(hook,true)

func beacon(at: Vector3) -> void:
	prop(LANTERN,at,Vector3(.48,.65,.48))
	var light := OmniLight3D.new()
	light.position = at+Vector3.UP*.38
	light.light_color = Color("#ffd294")
	light.light_energy = .52
	light.omni_range = 3.7
	add_child(light)

func wall_run(at: Vector3, count: int, height: float, along_z := false) -> void:
	var axis := Vector3.BACK if along_z else Vector3.RIGHT
	var sizes := func(long: float, tall: float, wide: float) -> Vector3:
		return Vector3(wide,tall,long) if along_z else Vector3(long,tall,wide)
	for i in count:
		var point := at+axis*((i-(count-1)*.5)*1.15)
		var top := height- .20*((i+count)%3)
		for row in 3:
			var tint := SLATE.lightened(.04*((i+row*2)%4))
			stone(point+Vector3.UP*(top*(row+.5)/3),sizes.call(1.14,top/3-.022,.80),tint)
		if i%2 == 0:
			stone(point+Vector3.UP*(top+.04),sizes.call(1.11,.13,.9),LIGHT_STONE)
	arena.solid(at+Vector3.UP*(height*.44),sizes.call(count*1.15,height*.88,.83))

func disc(at: Vector3, radius: float, height: float, tint: Color, sides: int, flat := false) -> void:
	var model := CylinderMesh.new()
	model.top_radius = radius
	model.bottom_radius = radius*.96
	model.height = height
	model.radial_segments = sides
	model.rings = 0
	var instance: MeshInstance3D = site._mesh(self,model,at,tint)
	if flat:
		instance.add_to_group(&"walkable_surface")

func ring(at: Vector3, radius: float, width: float, tint: Color, lit: bool) -> void:
	var model := TorusMesh.new()
	model.inner_radius = radius-width
	model.outer_radius = radius
	model.rings = 40
	model.ring_segments = 6
	var instance: MeshInstance3D = site._mesh(self,model,at,tint,lit)
	instance.add_to_group(&"walkable_surface")
	instance.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF

func moon_mark(at: Vector3, size: float, tint: Color, lit: bool, flat := false) -> void:
	var mesh := ImmediateMesh.new()
	mesh.surface_begin(Mesh.PRIMITIVE_TRIANGLES)
	for i in 18:
		var a := lerpf(-1.28,1.28,float(i)/18)
		var b := lerpf(-1.28,1.28,float(i+1)/18)
		var outer_a := Vector2(cos(a)*.53-.15,sin(a)*.57)*size
		var outer_b := Vector2(cos(b)*.53-.15,sin(b)*.57)*size
		var inner_a := outer_a-Vector2(.23*cos(a)*size,0)
		var inner_b := outer_b-Vector2(.23*cos(b)*size,0)
		for point in [outer_a,outer_b,inner_a,inner_a,outer_b,inner_b]:
			mesh.surface_add_vertex(Vector3(point.x,0,point.y) if flat else Vector3(point.x,point.y,0))
	mesh.surface_end()
	var instance: MeshInstance3D = site._mesh(self,mesh,at,tint,lit)
	instance.material_override = instance.material_override.duplicate()
	instance.material_override.cull_mode = BaseMaterial3D.CULL_DISABLED
	instance.material_override.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	instance.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	if flat:
		instance.add_to_group(&"walkable_surface")

func stone(at: Vector3, size: Vector3, tint: Color, lit := false, flat := false) -> void:
	if size.y < .14:
		var plate: MeshInstance3D = site.box(self,at,size,tint,lit)
		if flat:
			plate.add_to_group(&"walkable_surface")
		return
	if carved_blocks.has(size):
		site._mesh(self,carved_blocks[size],at,tint,lit)
		return
	var bevel := minf(.09,minf(size.x,minf(size.y,size.z))*.20)
	var shape := SurfaceTool.new()
	shape.begin(Mesh.PRIMITIVE_TRIANGLES)
	shape.set_smooth_group(-1)
	var loops: Array[PackedVector3Array] = []
	for level in 4:
		var foot := size*.5
		var rim := level==0 or level==3
		var x := foot.x-(bevel if rim else 0.)
		var z := foot.z-(bevel if rim else 0.)
		var y := [-foot.y,-foot.y+bevel,foot.y-bevel,foot.y][level] as float
		var k := bevel*.76
		loops.append(PackedVector3Array([Vector3(-x+k,y,-z),Vector3(x-k,y,-z),Vector3(x,y,-z+k),Vector3(x,y,z-k),Vector3(x-k,y,z),Vector3(-x+k,y,z),Vector3(-x,y,z-k),Vector3(-x,y,-z+k)]))
	for level in 3:
		for i in 8:
			var j := (i+1)%8
			for point in [loops[level][i],loops[level][j],loops[level+1][j],loops[level][i],loops[level+1][j],loops[level+1][i]]:
				shape.add_vertex(point)
	for i in range(1,7):
		for point in [loops[3][0],loops[3][i],loops[3][i+1],loops[0][0],loops[0][i+1],loops[0][i]]:
			shape.add_vertex(point)
	shape.generate_normals()
	var mesh := shape.commit()
	carved_blocks[size] = mesh
	site._mesh(self,mesh,at,tint,lit)

func prop(scene: PackedScene, at: Vector3, fit: Vector3, yaw := 0.0) -> void:
	var model := scene.instantiate() as Node3D
	if not bounds.has(scene):
		var box := AABB()
		var first := true
		for part: MeshInstance3D in model.find_children("*","MeshInstance3D",true,false):
			var transform_to_root := Transform3D.IDENTITY
			var cursor: Node3D = part
			while cursor != model:
				transform_to_root = cursor.transform * transform_to_root
				cursor = cursor.get_parent() as Node3D
			var piece := transform_to_root * part.get_aabb()
			box = piece if first else box.merge(piece)
			first = false
		bounds[scene] = box
	var local: AABB = bounds[scene]
	var holder := Node3D.new()
	add_child(holder)
	holder.position = at
	holder.rotation.y = yaw
	holder.add_child(model)
	model.scale = fit / local.size.max(Vector3.ONE*.01)
	model.position = -Vector3(local.get_center().x,local.position.y,local.get_center().z)*model.scale

func weathered_details() -> void:
	# Cluster details at structure feet and grass margins, leaving the path width legible.
	for side: float in [-1,1]:
		for z: float in [30,21,12,-7,-19,-26, -39]:
			var x := side*(9.3 if z > -30 else 14.0)
			var y: float = site.terrain_height.call(z)
			plant_cluster(Vector3(x,y,z),side)
		for z: float in [33,24,15,5,-4,-13,-22,-30]:
			plant_cluster(Vector3(side*29,0,z),-side)
		for z: float in [28,12,-8,-23]:
			var y: float = site.terrain_height.call(z)
			var at := Vector3(side*24.4,y,z)
			prop(OAK,at,Vector3(3.4,3.7,3.3),z*.38)
			arena.solid(at+Vector3.UP*.55,Vector3(.74,1.1,.74))
			plant_cluster(at + Vector3(side*.7,0,.65),side)
		for z: float in [19, 9, -9, -22]:
			var at := Vector3(side*8.2,.028,z)
			for j in 3:
				var chip := at+Vector3(side*j*.58,0,sin(j*2.1)*.34)
				prop(PAVER,chip,Vector3(.59,.075,.51),j*.6)
		for coordinate in [Vector3(side*5.7,0,23.5),Vector3(side*5.0,0,-16.8)]:
			prop(OUTCROP,coordinate,Vector3(2.0,.80,1.2),side*.3)
			plant_cluster(coordinate+Vector3(0,0,1.0),side)

func plant_cluster(at: Vector3, side: float) -> void:
	prop(FERN,at,Vector3(1.12,.61,.96),rng.randf_range(0,TAU))
	prop(FLOWERS,at+Vector3(side*.63,0,.34),Vector3(.77,.40,.58),rng.randf_range(0,TAU))
	prop(OUTCROP,at+Vector3(-side*.52,-.10,-.38),Vector3(1.04,.48,.82),rng.randf_range(0,TAU))

func forest_frame() -> void:
	# A continuous wooded margin frames the playable clearing from the combat camera.
	for side: float in [-1,1]:
		for row in 5:
			var spacing := 8.7+row*.48
			for index in 13:
				var z := -54.0+spacing*index+rng.randf_range(-1.6,1.6)
				if z > 63.0:
					continue
				var x := side*(40.0+row*9.7+rng.randf_range(-2.4,2.4))
				var size := rng.randf_range(4.3,7.8)
				var asset := OAK if (row+index)%4!=0 else OUTCROP
				prop(asset,Vector3(x,-.56,z),Vector3(size,size*.89,size*.93) if asset==OAK else Vector3(size*.82,1.75,size*.7),rng.randf_range(0,TAU))

func stair_terrace(at: Vector3) -> void:
	for step in 3:
		var height := .15*(step+1)
		var stone_center := at+Vector3(0,height*.5,1.4-step*.55)
		stone(stone_center,Vector3(3.35,height,.55),LIGHT_STONE)
	var angle := atan(.45/1.65)
	var ramp := at+Vector3(0,.225,.85)-Vector3(0,cos(angle),sin(angle))*.15
	arena.solid(ramp,Vector3(3.35,.30,Vector2(1.65,.45).length()))
	(arena.get_child(arena.get_child_count()-1) as StaticBody3D).rotation.x = angle
	var platform := at+Vector3(0,.225,-.65)
	surface(platform,Vector3(3.35,.45,1.35),SLATE,1.0)
	arena.solid(platform,Vector3(3.35,.45,1.35))
	stone(at+Vector3(0,.46,-.65),Vector3(.48,.018,.48),LIGHT_STONE,false,true)


# Visual details are mounted on existing structures or kept near ground level.
func decorate_court() -> void:
	var center := Vector3(0,0,1)
	ring(center+Vector3.UP*.065,6.03,.19,DEEP,false)
	ring(center+Vector3.UP*.068,5.49,.055,LIGHT_STONE,false)
	ring(center+Vector3.UP*.068,3.48,.15,DEEP,false)
	for index in 16:
		var heading := TAU*index/16
		var radial := Vector3(cos(heading),0,sin(heading))
		var tile: MeshInstance3D = site.box(self,center+radial*5.83+Vector3.UP*.067,Vector3(.26,.022,.10),LIGHT_STONE)
		tile.rotation.y = -heading
		tile.add_to_group(&"walkable_surface")
	for side: float in [-1,1]:
		carved_cap(Vector3(side*8.8,3.54,8.8),.87)
		grown_wall(Vector3(side*6.3,0,16),2.55,false)
		grown_wall(Vector3(side*5.8,0,-17),2.25,false)
		ground_cluster(Vector3(side*7.7,0,11.3),side)
		ground_cluster(Vector3(side*7.2,0,-10.2),side)
		ground_cluster(Vector3(side*5.8,0,-14.3),-side)
		ground_cluster(Vector3(side*4.9,0,14.3),-side)

func decorate_galleries() -> void:
	for side: float in [-1,1]:
		for z: float in [18.1,9.0,-1.0,-12.1,-22.7]:
			ground_cluster(Vector3(side*22.8,0,z+.85),side)
		for z: float in [15.1,7.2,-2.1,-10.4,-18.2,-25.1]:
			ground_cluster(Vector3(side*25.0,0,z),side)
		for z: float in [13.8,7.2,-4.3,-9.7,-15.5,-22.7]:
			prop(FERN,Vector3(side*12.3,0,z),Vector3(1.25,.70,1.02),z*.39)
			prop(FLOWERS,Vector3(side*11.3,0,z+.42),Vector3(.88,.40,.83),z)
	# Fragmented masonry sits on the original collision strips.
	for z: float in [13,-17]:
		gallery_wall(Vector3(-29 if z>0 else -28,0,z),2.55 if z>0 else 2.90,1)
	for z: float in [11,-7,-16]:
		gallery_wall(Vector3(28.3,0,z),2.7,-1)
	# Preserve the original pillar bases and give each side a different rhythm.
	carved_cap(Vector3(-23.8,4.22,2.2),.90)
	carved_cap(Vector3(-12.7,3.16,-14),1.04)
	carved_cap(Vector3(-12.7,2.66,-21.4),.85)
	carved_cap(Vector3(23.6,3.36,-7.6),1.15)
	carved_cap(Vector3(12.4,3.25,-18.6),1.03)
	gallery_pier(Vector3(-12.7,0,-6.6),1.4,1)
	gallery_pier(Vector3(-23.8,0,-12.6),2.2,1)
	gallery_pier(Vector3(23.6,0,-14),3.3,-1)
	gallery_pier(Vector3(12.4,0,-12.2),2.5,1)

func gallery_wall(at: Vector3, height: float, inward: float) -> void:
	for segment in 4:
		var offset := (segment-1.5)*1.15
		var rise := [1.05,.48,.83,.22][segment] as float
		var top := height-.20*((segment+4)%3)
		var cap := at+Vector3(0,top+rise*.5,offset)
		stone(cap,Vector3(.79,rise,.95),SLATE.darkened(.06*(segment%3)))
		stone(cap+Vector3(0,rise*.5,.04),Vector3(.83,.18,.90),LIGHT_STONE)
		var panel: MeshInstance3D = site.box(self,at+Vector3(inward*.429,top-.4,offset),Vector3(.07,.64,.77),DEEP)
		panel.rotate_y(inward*.018)
		grown_wall_vines(at+Vector3(inward*.47,top+.10,offset),segment)

func gallery_pier(at: Vector3, height: float, inward: float) -> void:
	stone(at+Vector3(0,height+.22,0),Vector3(.86,.55,1.04),DEEP)
	stone(at+Vector3(0,height+.55,-.17),Vector3(.72,.25,.65),SLATE)
	stone(at+Vector3(0,height+.72,-.23),Vector3(.50,.17,.47),LIGHT_STONE)
	var relief_at := at+Vector3(0,height-.43,.56)
	stone(relief_at,Vector3(.60,.76,.11),DEEP)
	relief_stamp(relief_at+Vector3.BACK*.061,.43)
	grown_wall_vines(at+Vector3(.58*inward,height-.31,-.12),1)

func relief_stamp(at: Vector3, size: float) -> void:
	for index in 3:
		var bar: MeshInstance3D = site.box(self,at+Vector3.UP*size*(.31-index*.31),Vector3(size*(.38+index*.19),size*.12,.032),GOLD)
		bar.rotation.z = .11 if index%2 else -.11

func grown_wall_vines(at: Vector3, variant: int) -> void:
	var leaf := SphereMesh.new()
	leaf.radial_segments = 6
	leaf.rings = 3
	leaf.radius = .16
	leaf.height = .25
	for index in 5+variant%3:
		var p := at+Vector3(.021*sin(index*1.8),-.16*index,.14*sin(index*1.6+variant))
		var foliage: MeshInstance3D = site._mesh(self,leaf,p,MOSS.lightened(.09*(index%3)))
		foliage.scale.x = .45
func decorate_seal() -> void:
	var center := Vector3(0,.8,-43)
	ring(center+Vector3.UP*.112,3.35,.12,GOLD,false)
	for index in 12:
		var a := TAU*index/12
		var radial := Vector3(cos(a),0,sin(a))
		var at := center+radial*3.18+Vector3.UP*.121
		var plate: MeshInstance3D = site.box(self,at,Vector3(.22,.026,.11),TEAL,true)
		plate.rotation.y = -a
		plate.add_to_group(&"walkable_surface")
	for side: float in [-1,1]:
		carved_cap(Vector3(side*5.9,2.93,-46.6),1.18)
		seal_totem(Vector3(side*8, .8,-43))
		shrine_pavilion(side)
		grown_wall(Vector3(side*10,.8,-47),3.10,false)
		ground_cluster(Vector3(side*10.5,.8,-44.4),side)
		ground_cluster(Vector3(side*7.7,.8,-47.2),side)
	shrine_main_hall()
	# This floating stone belongs to the shrine art. The existing expedition ring still reports portal state.
	var core := SphereMesh.new()
	core.radius = .31
	core.height = 1.48
	core.radial_segments = 6
	core.rings = 2
	var core_mesh: MeshInstance3D = site._mesh(self,core,center+Vector3.UP*2.66,TEAL,true)
	var tween := core_mesh.create_tween().set_loops().set_trans(Tween.TRANS_SINE)
	tween.tween_property(core_mesh,"position:y",core_mesh.position.y+.18,1.7)
	tween.tween_property(core_mesh,"position:y",core_mesh.position.y,1.7)
	for sign_y: float in [-1,1]:
		var orbit := TorusMesh.new()
		orbit.inner_radius = .81
		orbit.outer_radius = .86
		orbit.rings = 36
		orbit.ring_segments = 5
		var frame_mesh: MeshInstance3D = site._mesh(self,orbit,center+Vector3.UP*2.67,GOLD)
		frame_mesh.rotation = Vector3(.59*sign_y,0,.32*sign_y)
		frame_mesh.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF

func carved_cap(at: Vector3, size: float) -> void:
	var stone_head := SphereMesh.new()
	stone_head.radius = size*.37
	stone_head.height = size*.77
	stone_head.radial_segments = 9
	stone_head.rings = 4
	var head: MeshInstance3D = site._mesh(self,stone_head,at+Vector3.UP*size*.38,LIGHT_STONE)
	head.scale.z = .77
	for side: float in [-1,1]:
		var brow: MeshInstance3D = site.box(self,at+Vector3(side*size*.17,size*.49,size*.236),Vector3(size*.29,size*.09,size*.08),DEEP)
		brow.rotation.z = side*-.23
		stone(at+Vector3(side*size*.26,size*.61,0),Vector3(size*.20,size*.32,size*.27),SLATE)
	var beak: MeshInstance3D = site.box(self,at+Vector3(0,size*.30,size*.28),Vector3(size*.133,size*.19,size*.16),GOLD)
	beak.rotation.z = PI*.25

func grown_wall(at: Vector3, height: float, along_z: bool) -> void:
	var span := Vector3.BACK if along_z else Vector3.RIGHT
	var front := Vector3.LEFT if along_z else Vector3.BACK
	for index in 3:
		var t := float(index)-1.0
		var cap := at+span*(t*1.13)+Vector3.UP*(height-.15+.15*cos(index*2.4))
		stone(cap,Vector3(.70,.29,.73),DEEP.lightened(.14))
		for leaf in 6:
			var along := .09*sin(index*2.0+leaf*2.2)
			var p := cap+front*.45+span*along-Vector3.UP*(leaf*.16+.02)
			var branch := SphereMesh.new()
			branch.radial_segments = 6
			branch.rings = 3
			branch.radius = .13
			branch.height = .18
			var sprig: MeshInstance3D = site._mesh(self,branch,p,MOSS.lightened(.09*(leaf%3)))
			sprig.scale.z = .58 if not along_z else 1.0
			sprig.scale.x = .58 if along_z else 1.0

func ground_cluster(at: Vector3, side: float) -> void:
	prop(FERN,at,Vector3(1.16,.57,.91),side*.65)
	prop(FLOWERS,at+Vector3(side*.72,0,.21),Vector3(.87,.37,.62),side*.4)
	prop(FERN,at+Vector3(side*.51,0,-.58),Vector3(.65,.31,.68),-side*.73)
	prop(OUTCROP,at+Vector3(-side*.55,-.13,-.34),Vector3(.83,.35,.76),side*1.3)

func shrine_main_hall() -> void:
	# The hall foundation starts behind the original northern collision wall.
	var front := Vector3(0,.8,-50.6)
	var roof_color := DEEP.darkened(.19)
	stone(front+Vector3(0,.25,-2.00),Vector3(11.85,.49,4.00),DEEP)
	stone(front+Vector3(0,2.05,-2.16),Vector3(11.18,3.42,4.14),SLATE.darkened(.17))
	stone(front+Vector3(0,3.66,-2.13),Vector3(11.97,.34,4.64),LIGHT_STONE)
	for x: float in [-5.22,-3.25,3.25,5.22]:
		stone(front+Vector3(x,1.78,.05),Vector3(.63,3.22,.53),SLATE)
		stone(front+Vector3(x,.34,.07),Vector3(.88,.28,.67),DEEP)
		stone(front+Vector3(x,3.27,.08),Vector3(.87,.24,.67),LIGHT_STONE)
	# Recessed bronze doors and the stone surround mark the middle bay.
	stone(front+Vector3(0,1.47,.036),Vector3(4.48,2.86,.43),DEEP)
	stone(front+Vector3(0,1.39,.263),Vector3(3.64,2.61,.13),Color("#514c43"))
	for side: float in [-1,1]:
		stone(front+Vector3(side*1.75,1.54,.31),Vector3(.22,2.76,.19),GOLD)
		stone(front+Vector3(side*.84,1.54,.34),Vector3(1.04,1.92,.08),Color("#78644b"))
		stone(front+Vector3(side*.21,1.38,.409),Vector3(.11,.37,.12),GOLD)
		# The return joins the taller hall eave to the existing wing fascia.
		var connector := Vector3(side*6.31,4.52,-48.53)
		stone(connector+Vector3(0,-.22,0),Vector3(3.02,.63,2.51),SLATE.darkened(.17))
		stone(connector+Vector3(0,.15,0),Vector3(3.12,.18,2.72),LIGHT_STONE)
		stone(connector+Vector3(0,.35,-.20),Vector3(3.10,.23,2.61),roof_color)
		for offset: float in [-.72,.72]:
			stone(connector+Vector3(offset,-.18,1.25),Vector3(.17,.34,.13),GOLD)
	stone(front+Vector3(0,2.97,.33),Vector3(4.24,.24,.23),LIGHT_STONE)
	stone(front+Vector3(0,3.20,.28),Vector3(2.30,.19,.26),DEEP)
	moon_mark(front+Vector3(0,2.11,.418),1.22,TEAL,true)
	# The main roof uses enclosed gables, projecting eaves and a raised ridge.
	var roof_center := front+Vector3(0,4.08,-2.10)
	for slope: float in [-1,1]:
		var roof: MeshInstance3D = site.box(self,roof_center+Vector3(0,.61,slope*1.19),Vector3(12.12,.22,2.74),roof_color)
		roof.rotation.x = slope*.43
		for seam in range(-7,8):
			var rib: MeshInstance3D = site.box(self,roof.position+Vector3(seam*.78,.131,0),Vector3(.085,.068,2.73),SLATE)
			rib.rotation.x = roof.rotation.x
		stone(roof_center+Vector3(0,.07,slope*2.44),Vector3(12.28,.22,.24),LIGHT_STONE)
	for side: float in [-1,1]:
		shrine_gable(roof_center+Vector3(side*5.72,0,0),4.62,1.17)
	stone(roof_center+Vector3.UP*1.21,Vector3(12.38,.27,.34),LIGHT_STONE)
	for x: float in [-5.88,5.88]:
		carved_cap(roof_center+Vector3(x,1.37,0),.43)

func shrine_gable(at: Vector3, width: float, rise: float) -> void:
	var mesh := ImmediateMesh.new()
	mesh.surface_begin(Mesh.PRIMITIVE_TRIANGLES)
	for point in [Vector3(0,0,-width*.5),Vector3(0,rise,0),Vector3(0,0,width*.5),
			Vector3(0,0,width*.5),Vector3(0,rise,0),Vector3(0,0,-width*.5)]:
		mesh.surface_set_normal(Vector3(signf(at.x),0,0))
		mesh.surface_add_vertex(point)
	mesh.surface_end()
	site._mesh(self,mesh,at,SLATE.darkened(.12))
func shrine_pavilion(side: float) -> void:
	# The wings rise from the existing rear wall and overhang only above head height.
	var at := Vector3(9.25*side,.8,-47)
	stone(at+Vector3.UP*3.81,Vector3(3.92,1.48,.79),DEEP)
	for x: float in [-1.68,1.68]:
		stone(at+Vector3(x,2.68,.03),Vector3(.46,4.91,.75),SLATE.darkened(.12))
		stone(at+Vector3(x,4.75,.095),Vector3(.65,.29,.83),LIGHT_STONE)
	stone(at+Vector3(0,4.56,.07),Vector3(4.15,.43,.98),LIGHT_STONE)
	stone(at+Vector3(0,3.87,.432),Vector3(2.29,.55,.16),SLATE)
	for x: float in [-.85,0,.85]:
		stone(at+Vector3(x,3.88,.524),Vector3(.30,.29,.14),GOLD)
	# Two pitched roof planes and a ridge create a readable roofline in the combat camera.
	for slope: float in [-1,1]:
		var roof: MeshInstance3D = site.box(self,at+Vector3(0,5.03,slope*.61),Vector3(4.68,.19,1.47),DEEP.darkened(.18))
		roof.rotation.x = slope*.48
		for seam in range(-3,4):
			var rib: MeshInstance3D = site.box(self,at+Vector3(seam*.60,5.15,slope*.61),Vector3(.05,.09,1.43),SLATE)
			rib.rotation.x = slope*.48
	stone(at+Vector3.UP*5.42,Vector3(4.79,.21,.27),LIGHT_STONE)
	var crown := at+Vector3(0,5.05,.87)
	stone(crown,Vector3(.78,.67,.26),DEEP)
	moon_mark(crown+Vector3.BACK*.143,.62,TEAL,true)
func seal_totem(at: Vector3) -> void:
	stone(at+Vector3(0,2.58,.40),Vector3(.69,1.75,.22),DEEP)
	stone(at+Vector3(0,3.34,.55),Vector3(.78,.23,.19),GOLD)
	for i in 4:
		stone(at+Vector3(0,1.97+i*.24,.53),Vector3(.27+(i%2)*.15,.09,.07),TEAL,true)
	carved_cap(at+Vector3.UP*3.88,1.34)
	var light := OmniLight3D.new()
	light.position = at+Vector3(0,2.65,.84)
	light.light_color = TEAL
	light.light_energy = .68
	light.omni_range = 3.2
	add_child(light)




