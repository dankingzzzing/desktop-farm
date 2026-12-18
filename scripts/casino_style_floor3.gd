extends RefCounted
## Original glazed sky-lounge fitout. Lives entirely in the third-floor scene
## and shares its scale and window grid. No interaction, input, or save state.

const VIEW_Z := -16.69
const WINDOW_PIERS := [-14.47, -6.22, 6.22, 14.47]
const FINISH := {
	"bronze": Color("ad885c"), "shadow": Color("302944"),
	"frame": Color("4b3e52"), "stone": Color("b49b86"),
	"linen": Color("c2a894"), "velvet": Color("59465d"),
	"wood": Color("695047"), "carpet": Color("4d4657"),
	"shade": Color("f4c59c"), "paper": Color("e6d0ab"),
}

static func build(root: Node3D) -> void:
	var wing := Node3D.new()
	wing.name = "GlasshouseSkyLounge"
	root.add_child(wing)
	var pieces := {}
	_build_rear_cove(pieces)
	for side: float in [-1.0, 1.0]:
		_build_side_aisle(pieces, side)
	_build_west_banquette(wing, pieces)
	_build_east_listening_nook(wing, pieces)
	_flush(wing, pieces)
	# Warm objects above the table axis stand forward; cool stone and glass
	# recede. Only two local, shadowless accent lights beyond the main hall.
	_light(wing, "SkyLoungeWestCove", Vector3(-10.20, 3.57, -12.60), Color("f1ba8f"), 0.83, 5.90)
	_light(wing, "SkyLoungeEastCove", Vector3(11.25, 4.14, -13.10), Color("ddc1db"), 0.44, 5.35)

static func _build_rear_cove(parts: Dictionary) -> void:
	# A deep, faceted bronze-and-plaster arch actually projects from the
	# window wall into the room; its ceiling ribbons are visible when moving.
	# Lower eye-level glazing and every mullion opening stay unchanged.
	_box(parts, "shadow", Vector3(0, 6.225, -16.83), Vector3(28.90, 0.37, 1.40))
	_box(parts, "stone", Vector3(0, 6.105, -15.98), Vector3(28.86, 0.18, 0.38))
	_box(parts, "bronze", Vector3(0, 6.006, -15.84), Vector3(28.86, 0.042, 0.11))
	for x: float in WINDOW_PIERS:
		_box(parts, "frame", Vector3(x, 5.75, -16.24), Vector3(.37, .81, .57))
		_box(parts, "stone", Vector3(x, 5.96, -15.95), Vector3(.55, .23, .20))
		_bar(parts, "frame", Vector3(x, 6.08, -16.19), Vector3(x, 5.74, -12.85), .25, .28)
		_bar(parts, "bronze", Vector3(x, 5.93, -16.12), Vector3(x, 5.59, -12.87), .055, .075)
	_box(parts, "frame", Vector3(0, 5.77, -12.84), Vector3(28.93, .24, .40))
	_box(parts, "stone", Vector3(0, 5.60, -12.84), Vector3(28.93, .115, .29))
	_box(parts, "bronze", Vector3(0, 5.53, -12.78), Vector3(28.93, .040, .092))
	# Distinct central lens spans the wider opening. Beyond it there is no
	# inserted fake glass plane, wall, or collision, just the existing skyline.
	_lens(parts, 0.0, 5.86, .79)
	for side: float in [-1.0, 1.0]:
		_lens(parts, side*10.345, 3.83, .51)
		# Wrapped flanks visually tie the rear glazing into the side walls.
		_box(parts, "shadow", Vector3(side*14.36, 4.22, -14.82), Vector3(.92, 2.81, 3.56))
		_box(parts, "frame", Vector3(side*14.03, 4.22, -14.82), Vector3(.18, 2.58, 3.32))
		_box(parts, "bronze", Vector3(side*13.929, 4.14, -14.83), Vector3(.035, .046, 2.57))

static func _lens(parts: Dictionary, x: float, half_span: float, rise: float) -> void:
	for i in 14:
		var t := PI*float(i)/14.0
		var u := PI*float(i+1)/14.0
		var a := Vector3(x + cos(t)*half_span, 5.34 + rise*sin(t), VIEW_Z)
		var b := Vector3(x + cos(u)*half_span, 5.34 + rise*sin(u), VIEW_Z)
		_bar(parts, "frame", a, b, .28, .38)
		_bar(parts, "stone", a + Vector3(0,-.095,.135), b + Vector3(0,-.095,.135), .085, .13)
		_bar(parts, "bronze", a + Vector3(0,-.132,.193), b + Vector3(0,-.132,.193), .020, .036)
	for side: float in [-1.0, 1.0]:
		_box(parts, "bronze", Vector3(x+side*half_span, 5.26, VIEW_Z+.19), Vector3(.108,.188,.13))

static func _build_side_aisle(parts: Dictionary, side: float) -> void:
	# Compress the wall-edge room to 3.92m against the much higher wheel hall.
	# Side jambs and covered lighting give the space an occupied silhouette.
	var x := side*13.25
	_box(parts, "shadow", Vector3(x,4.18,-9.16), Vector3(3.16,.38,7.27))
	_box(parts, "frame", Vector3(x,3.982,-9.16), Vector3(2.72,.088,7.08))
	_box(parts, "bronze", Vector3(side*11.80,4.034,-9.16), Vector3(.16,.17,7.26))
	for z: float in [-11.43,-8.89,-6.95]:
		_box(parts, "wood", Vector3(x,3.908,z), Vector3(2.74,.082,.145))
		_box(parts, "bronze", Vector3(x,3.874,z), Vector3(1.32,.048,.158))
	for z: float in [-10.12,-7.54]:
		_wall_lamp(parts, side, z)

static func _wall_lamp(parts: Dictionary, side: float, z: float) -> void:
	_box(parts, "wood", Vector3(side*14.51,2.82,z), Vector3(.15,.54,.27))
	_bar(parts, "bronze", Vector3(side*14.46,2.75,z), Vector3(side*14.14,2.88,z), .069, .090)
	_box(parts, "bronze", Vector3(side*14.09,2.93,z), Vector3(.29,.057,.41))
	_cylinder(parts, "shade", Vector3(side*14.09,3.08,z), Vector3(.28,.27,.39))
	_box(parts, "bronze", Vector3(side*14.09,3.23,z), Vector3(.37,.048,.45))

static func _build_west_banquette(wing: Node3D, parts: Dictionary) -> void:
	# The banquette follows the wall, not the centered path through the vault.
	# Low furniture, warm fabric and enough aisle to meet the rear view in person.
	var at := Vector3(-13.77, 0, -9.39)
	_box(parts,"carpet",at+Vector3(.56,.025,.02),Vector3(2.41,.019,4.96))
	_box(parts,"wood",at+Vector3(0,.16,0),Vector3(.85,.32,4.26))
	_box(parts,"bronze",at+Vector3(.445,.16,0),Vector3(.08,.063,4.30))
	_box(parts,"velvet",at+Vector3(-.17,.54,0),Vector3(.55,.77,4.26))
	_box(parts,"wood",at+Vector3(-.315,.91,0),Vector3(.28,.098,4.42))
	for i in 5:
		var z := (i-2)*.83
		_piece(parts,"p","linen",at+Vector3(.08,.407,z),Basis.IDENTITY.scaled_local(Vector3(.78,.183,.808)))
		_piece(parts,"p","velvet",at+Vector3(.117,.72,z),Basis.IDENTITY.scaled_local(Vector3(.26,.39,.808)))
		_box(parts,"frame",at+Vector3(.268,.69,z),Vector3(.027,.22,.016))
	_solid(wing,"WallBanquetteBody",at+Vector3(-.013,.50,0),Vector3(.96,1.0,4.40))
	for z: float in [-10.82,-8.19]:
		var p := Vector3(-12.06,0,z)
		_cylinder(parts,"shadow",p+Vector3.UP*.071,Vector3(.58,.142,.58))
		_cylinder(parts,"bronze",p+Vector3.UP*.37,Vector3(.076,.55,.076))
		_cylinder(parts,"stone",p+Vector3.UP*.66,Vector3(.68,.07,.63))
		_solid(wing,"BanquetteSideTable",p+Vector3.UP*.34,Vector3(.64,.68,.62))
		_cylinder(parts,"shade",p+Vector3(.13,.74,.10),Vector3(.14,.12,.14))
		_box(parts,"paper",p+Vector3(-.09,.708,-.02),Vector3(.21,.022,.16),.45)

static func _build_east_listening_nook(wing: Node3D, parts: Dictionary) -> void:
	# An asymmetric pocket furniture group: two unfussy armchairs face one
	# shared record cabinet. Clean floor opens into the panorama on its left.
	for k in 2:
		var at := Vector3(13.13, 0, -9.65 + k*1.28)
		var yaw := -.75 + k*.11
		var orient := Basis(Vector3.UP, yaw)
		_box(parts,"wood",at+Vector3.UP*.215,Vector3(.78,.28,.77),yaw)
		_piece(parts,"p","linen",at+Vector3.UP*.413,orient.scaled_local(Vector3(.76,.15,.74)))
		_box(parts,"velvet",at+orient*Vector3(0,.68,.31),Vector3(.79,.62,.19),yaw)
		for side: float in [-1.0,1.0]:
			_box(parts,"wood",at+orient*Vector3(side*.40,.51,.01),Vector3(.094,.13,.73),yaw)
		_solid(wing,"ListeningArmchair",at+Vector3.UP*.49,Vector3(.86,.98,.81),yaw)
	var c := Vector3(13.95,0,-11.41)
	_box(parts,"wood",c+Vector3.UP*.47,Vector3(.77,.94,1.64))
	_box(parts,"shadow",c+Vector3(-.394,.61,0),Vector3(.03,.45,1.43))
	for j in 7:
		_box(parts,"frame",c+Vector3(-.42,.62,(j-3)*.177),Vector3(.03,.40,.136))
	_box(parts,"stone",c+Vector3.UP*.98,Vector3(.87,.09,1.72))
	_box(parts,"wood",c+Vector3(-.04,1.07,.30),Vector3(.47,.12,.57),.25)
	_cylinder(parts,"shadow",c+Vector3(-.04,1.146,.30),Vector3(.399,.018,.399))
	_cylinder(parts,"bronze",c+Vector3(-.04,1.158,.30),Vector3(.070,.012,.070))
	_solid(wing,"ListeningRecordCabinet",c+Vector3.UP*.505,Vector3(.87,1.01,1.72))

static func _light(wing: Node3D, light_name: String, at: Vector3, color: Color, energy: float, reach: float) -> void:
	var light := OmniLight3D.new()
	light.name = light_name
	light.position = at
	light.light_color = color
	light.light_energy = energy
	light.omni_range = reach
	light.omni_attenuation = 1.4
	light.shadow_enabled = false
	wing.add_child(light)

static func _solid(parent: Node3D, body_name: String, p: Vector3, size: Vector3, yaw := 0.0) -> void:
	var body := StaticBody3D.new()
	body.name = body_name
	body.position = p
	body.rotation.y = yaw
	var shape := CollisionShape3D.new()
	var box := BoxShape3D.new()
	box.size = size
	shape.shape = box
	body.add_child(shape)
	parent.add_child(body, true)

static func _box(parts: Dictionary, group: String, p: Vector3, size: Vector3, yaw := 0.0) -> void:
	_piece(parts, "b", group, p, Basis(Vector3.UP, yaw).scaled_local(size))

static func _bar(parts: Dictionary, group: String, a: Vector3, b: Vector3, width: float, depth: float) -> void:
	var shift := b-a
	var basis := Basis(Quaternion(Vector3.UP, shift.normalized()))
	_piece(parts, "b", group, (a+b)*.5, basis.scaled_local(Vector3(width,shift.length()+.017,depth)))

static func _cylinder(parts: Dictionary, group: String, p: Vector3, size: Vector3) -> void:
	_piece(parts, "c", group, p, Basis.IDENTITY.scaled_local(size))

static func _piece(parts: Dictionary, primitive: String, group: String, p: Vector3, basis: Basis) -> void:
	var key := primitive+"_"+group
	if not parts.has(key):
		parts[key] = []
	parts[key].append(Transform3D(basis,p))

static func _cushion_mesh() -> ArrayMesh:
	# A trimmed eight-sided silhouette highlights the rounded edge without
	# using smoothing or a per-seat material. Lower flats meet timber visibly.
	var points := [Vector2(-.40,-.5), Vector2(.40,-.5), Vector2(.50,-.40), Vector2(.50,.40),
		Vector2(.40,.5),Vector2(-.40,.5),Vector2(-.5,.40),Vector2(-.5,-.40)]
	var layers := [Vector2(-.50,.84),Vector2(-.30,1.0),Vector2(.28,1.0),Vector2(.50,.88)]
	var surface := SurfaceTool.new()
	surface.begin(Mesh.PRIMITIVE_TRIANGLES)
	for i in points.size():
		var p: Vector2 = points[i]
		var q: Vector2 = points[(i+1)%points.size()]
		for k in layers.size()-1:
			var low: Vector2 = layers[k]
			var high: Vector2 = layers[k+1]
			var a := Vector3(p.x*low.y,low.x,p.y*low.y)
			var b := Vector3(q.x*low.y,low.x,q.y*low.y)
			var c := Vector3(q.x*high.y,high.x,q.y*high.y)
			var d := Vector3(p.x*high.y,high.x,p.y*high.y)
			var normal := Vector3(p.x+q.x,0,p.y+q.y).normalized()
			_face(surface,a,b,c,normal)
			_face(surface,a,c,d,normal)
		for edge: int in [0,3]:
			var end: Vector2 = layers[edge]
			_face(surface,Vector3(0,end.x,0),Vector3(p.x*end.y,end.x,p.y*end.y),
				Vector3(q.x*end.y,end.x,q.y*end.y),Vector3.UP if edge==3 else Vector3.DOWN)
	return surface.commit()

static func _face(surface: SurfaceTool, a: Vector3, b: Vector3, c: Vector3, normal: Vector3) -> void:
	var face_normal := (c-a).cross(b-a).normalized()
	var forward := face_normal.dot(normal)>0.
	surface.set_normal(face_normal if forward else -face_normal)
	surface.add_vertex(a)
	surface.add_vertex(b if forward else c)
	surface.add_vertex(c if forward else b)

static func _flush(wing: Node3D, parts: Dictionary) -> void:
	var cube := BoxMesh.new()
	var cylinder := CylinderMesh.new()
	cylinder.height = 1.0
	cylinder.top_radius = 0.5
	cylinder.bottom_radius = 0.5
	cylinder.radial_segments = 12
	cylinder.rings = 1
	var cushion := _cushion_mesh()
	var materials := {}
	for key: String in parts:
		var group := key.substr(2)
		if not materials.has(group):
			var material := StandardMaterial3D.new()
			material.albedo_color = FINISH[group]
			material.roughness = 0.42 if group == "bronze" else 0.86
			material.metallic = 0.42 if group == "bronze" else 0.0
			if group == "shade":
				material.emission_enabled = true
				material.emission = Color("f6bf9b")
				material.emission_energy_multiplier = 0.55
			materials[group] = material
		var transforms: Array = parts[key]
		var group_mesh := MultiMesh.new()
		group_mesh.transform_format = MultiMesh.TRANSFORM_3D
		group_mesh.mesh = cube if key.begins_with("b_") else (cushion if key.begins_with("p_") else cylinder)
		group_mesh.instance_count = transforms.size()
		for i in transforms.size():
			group_mesh.set_instance_transform(i, transforms[i])
		var draw := MultiMeshInstance3D.new()
		draw.name = key
		draw.material_override = materials[group]
		draw.multimesh = group_mesh
		wing.add_child(draw)
