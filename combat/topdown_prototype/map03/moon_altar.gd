@tool
extends Node3D

# Palette and roughness follow the surrounding Map03 stonework.
const DEEP := Color("#465d67")
const SLATE := Color("#6c8488")
const FACE := Color("#a5b4ab")
const GOLD := Color("#d9b46f")
const MOSS := Color("#758f54")
const SECTORS := 120
const FACE_RINGS := 54
const FACE_RADIUS := 1.38
const FACE_HEIGHT := .85

func _ready() -> void:
	build_courses()
	build_carving()
	build_inlays()

func build_courses() -> void:
	# Each point describes the radius and height at a cut in the profile.
	var profile := [Vector2(1.56,0),Vector2(1.62,.065),Vector2(1.62,.24),
		Vector2(1.54,.34),Vector2(1.34,.39),Vector2(1.34,.42),
		Vector2(1.41,.48),Vector2(1.41,.64),Vector2(1.37,.68),
		Vector2(1.49,.71),Vector2(1.49,.78),Vector2(FACE_RADIUS,FACE_HEIGHT)]
	var colors := [DEEP,SLATE.darkened(.22),DEEP,SLATE,DEEP,SLATE,SLATE,DEEP,FACE.darkened(.23),SLATE,FACE]
	var surface := SurfaceTool.new()
	surface.begin(Mesh.PRIMITIVE_TRIANGLES)
	surface.set_smooth_group(-1)
	for row in profile.size()-1:
		for index in SECTORS:
			var a := TAU*index/SECTORS
			var b := TAU*(index+1)/SECTORS
			var low: Vector2 = profile[row]
			var high: Vector2 = profile[row+1]
			var points := [profile_point(low,a),profile_point(low,b),profile_point(high,b),profile_point(high,a)]
			for corner in [0,1,2,0,2,3]:
				var heading := a if corner==0 or corner==3 else b
				var color: Color = colors[row]
				var patina := chip(heading) * .30 if row in [2,4,5,9] else 0.0
				surface.set_color(color.lerp(MOSS,patina).srgb_to_linear())
				surface.add_vertex(points[corner])
	finish_mesh(surface,"BeveledStoneCourses")

func build_carving() -> void:
	var surface := SurfaceTool.new()
	surface.begin(Mesh.PRIMITIVE_TRIANGLES)
	for ring in FACE_RINGS:
		var inner := float(ring)/FACE_RINGS
		var outer := float(ring+1)/FACE_RINGS
		for index in SECTORS:
			var a := TAU*index/SECTORS
			var b := TAU*(index+1)/SECTORS
			var ia := face_point(inner,a)
			var oa := face_point(outer,a)
			var ob := face_point(outer,b)
			add_carved_vertex(surface,ia)
			add_carved_vertex(surface,oa)
			add_carved_vertex(surface,ob)
			if ring>0:
				add_carved_vertex(surface,ia)
				add_carved_vertex(surface,ob)
				add_carved_vertex(surface,face_point(inner,b))
	surface.index()
	finish_mesh(surface,"RecessedCrescent")

func build_inlays() -> void:
	var metal := StandardMaterial3D.new()
	metal.albedo_color = GOLD.darkened(.13)
	metal.roughness = .84
	var inset := BoxMesh.new()
	inset.size = Vector3(.23,.087,.05)
	inset.material = metal
	for index in 6:
		var a := TAU*(index+.5)/6
		var plate := MeshInstance3D.new()
		plate.mesh = inset
		plate.position = Vector3(1.417*cos(a),.55,1.417*sin(a))
		plate.rotation.y = PI*.5-a
		add_child(plate)

func profile_point(section: Vector2, heading: float) -> Vector3:
	var radius := outline(section.x,heading,section.y)
	return Vector3(radius*cos(heading),section.y,radius*sin(heading))

func outline(radius: float, heading: float, height: float) -> float:
	var step := TAU/12.0
	var facet := fposmod(heading+step*.5,step)-step*.5
	var chip_depth := .085*smoothstep(.66,.80,height)*chip(heading)
	return radius*cos(step*.5)/cos(facet)-chip_depth

func chip(heading: float) -> float:
	var depth := 0.0
	for at: float in [1.15,3.20,5.06]:
		var distance := absf(angle_difference(heading,at))
		depth = maxf(depth,1.0-smoothstep(.026,.115,distance))
	return depth

func face_point(ratio: float, heading: float) -> Vector2:
	return Vector2(cos(heading),sin(heading))*ratio*outline(FACE_RADIUS,heading,FACE_HEIGHT)

func add_carved_vertex(surface: SurfaceTool, point: Vector2) -> void:
	var crescent := maxf(point.length()-.71,.637-point.distance_to(Vector2(-.275,-.025)))
	var bevel := 1.0-smoothstep(-.075,.01,crescent)
	var lip := 1.0-smoothstep(.0,.045,absf(crescent+.023))
	var wear := .5+.5*sin(point.x*12.17+sin(point.y*14.2))*cos(point.y*11.3)
	var color := FACE.lerp(DEEP,bevel*.74).lightened(lip*.085 + wear*.047)
	var edge := smoothstep(1.07,1.28,point.length())
	color = color.lerp(MOSS,edge*chip(point.angle())*.29)
	surface.set_color(color.srgb_to_linear())
	surface.add_vertex(Vector3(point.x,FACE_HEIGHT-bevel*.041,point.y))

func finish_mesh(surface: SurfaceTool, label: String) -> void:
	surface.generate_normals()
	var stone := StandardMaterial3D.new()
	stone.vertex_color_use_as_albedo = true
	stone.roughness = .84
	var item := MeshInstance3D.new()
	item.name = label
	item.mesh = surface.commit()
	item.material_override = stone
	add_child(item)
