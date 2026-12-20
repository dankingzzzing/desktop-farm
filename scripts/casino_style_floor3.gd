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
	_roulette_apron(wing)
	_derby_lantern(wing, pieces)
	_build_west_banquette(wing, pieces)
	_front_curio(wing, pieces)
	_private_race_box(pieces)
	_build_east_listening_nook(wing, pieces)
	_viewing_furniture(wing, pieces)
	_flush(wing, pieces)
	_build_river_vista(wing)
	wing.add_child(preload("res://scripts/casino_room_ambience.gd").new())
	# Warm objects above the table axis stand forward; cool stone and glass
	# recede. Two shadowless lounge washes; the derby lamp has its own tightly bounded pool.
	_light(wing, "SkyLoungeWestCove", Vector3(-10.20, 3.57, -12.60), Color("f1ba8f"), 0.83, 5.90)
	_light(wing, "SkyLoungeEastCove", Vector3(11.25, 4.14, -13.10), Color("ddc1db"), 0.44, 5.35)

static func _front_curio(wing: Node3D, parts: Dictionary) -> void:
	# The transverse lift landing faces this previously unfurnished west pocket.
	# One two-sided piece of joinery: a low resting end and a higher exhibition
	# end. The centre aisle, exterior panorama and table views stay open.
	var pose := Transform3D(Basis(Vector3.UP, .88), Vector3(-6.25,0,4.90))
	var local := {}
	var exhibit := Vector3(.40,0,-.03)
	for tier: Vector3 in [Vector3(.11,2.36,.95), Vector3(.27,2.50,1.01), Vector3(1.00,2.63,1.06)]:
		_piece(local,"p","wood",exhibit+Vector3.UP*tier.x,Basis.IDENTITY.scaled_local(Vector3(tier.y,.16,tier.z)))
	_box(local,"wood",exhibit+Vector3.UP*.62,Vector3(2.36,.65,.91))
	_box(local,"bronze",exhibit+Vector3.UP*.947,Vector3(2.54,.042,1.02))
	for s: float in [-1.,1.]:
		# Slender ribs (front and reverse), not an unmodelled blank backside.
		for j in 4:
			var x := (j-1.5)*.55
			_box(local,"frame",exhibit+Vector3(x,.61,s*.466),Vector3(.49,.43,.037))
			_box(local,"bronze",exhibit+Vector3(x,.815,s*.490),Vector3(.17,.022,.021))
	_box(local,"velvet",exhibit+Vector3(0,1.095,.095),Vector3(1.97,.047,.67))
	# Seven overlapping bevelled leaves form a scalloped, freestanding canopy.
	# A solid back on the low cabinet keeps the high crown from reading as a HUD sign.
	var fan := exhibit+Vector3(0,1.08,-.35)
	for i in 7:
		var ang := (float(i)-3.)*.296
		var reach := 1.29-.042*absf(float(i)-3.)
		var basis := Basis(Vector3.BACK,-ang)
		var along := basis*Vector3.UP
		var tip := fan+along*reach
		var c := fan+along*reach*.49+Vector3(0,0,-.016*absf(float(i)-3.))
		_piece(local,"p","frame",c,basis.scaled_local(Vector3(.355,reach,.112)))
		_bar(local,"bronze",c-along*reach*.33+Vector3.BACK*.068,tip-along*.076+Vector3.BACK*.057,.025,.032)
	# The crescent is an object with a reverse, silver rim and real thickness,
	# on an actual jewellery mount. No transparent panes or live lights.
	var moon := exhibit+Vector3(0,1.59,.085)
	_cylinder(local,"bronze",exhibit+Vector3(0,1.143,.085),Vector3(.61,.052,.32))
	_bar(local,"bronze",moon+Vector3(-.07,-.38,0),moon+Vector3(-.12,-.25,0),.043,.052)
	var sculpt := SurfaceTool.new()
	sculpt.begin(Mesh.PRIMITIVE_TRIANGLES)
	for i in 18:
		var a := -PI*.5+PI*float(i)/18.
		var b := -PI*.5+PI*float(i+1)/18.
		var ao := moon+Vector3(.145-.418*cos(a),.374*sin(a),.042)
		var ai := moon+Vector3(.145-.237*cos(a),.374*sin(a),.042)
		var bo := moon+Vector3(.145-.418*cos(b),.374*sin(b),.042)
		var bi := moon+Vector3(.145-.237*cos(b),.374*sin(b),.042)
		var ar := (ao+ai)*.5+Vector3.BACK*.044*cos(a)
		var br := (bo+bi)*.5+Vector3.BACK*.044*cos(b)
		# At the two tips one triangle tapers to zero. Emit only the nonzero half.
		for strip in [[ao,bo,br,ar,Color("c8c7c6")],[ar,br,bi,ai,Color("eee0b8")]]:
			if i != 17:
				_vista_tri(sculpt,strip[0],strip[1],strip[2],strip[4],Vector3.BACK)
			if i != 0:
				_vista_tri(sculpt,strip[0],strip[2],strip[3],strip[4],Vector3.BACK)
		var thick := Vector3.FORWARD*.080
		_vista_quad(sculpt,ao,bo,bo+thick,ao+thick,Color("ac8b63"),Vector3(-cos((a+b)*.5),sin((a+b)*.5),0))
		_vista_quad(sculpt,ai,bi,bi+thick,ai+thick,Color("ad977b"),Vector3(cos((a+b)*.5),-sin((a+b)*.5),0))
		if i != 17:
			_vista_tri(sculpt,ao+thick,bo+thick,bi+thick,Color("c2ae8c"),Vector3.FORWARD)
		if i != 0:
			_vista_tri(sculpt,ao+thick,bi+thick,ai+thick,Color("c2ae8c"),Vector3.FORWARD)
	var finish := StandardMaterial3D.new()
	finish.vertex_color_use_as_albedo = true
	finish.roughness = .34
	finish.metallic = .29
	sculpt.set_material(finish)
	sculpt.index()
	var carving := MeshInstance3D.new()
	carving.name = "MoonCabinetSilverCrescent"
	carving.mesh = sculpt.commit()
	carving.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	carving.transform = pose
	wing.add_child(carving)
	# Low asymmetrical waiting seat is attached to the cabinet, not a second
	# identical pedestal. Its upholstery rolls over the wooden shell.
	var seat := Vector3(-1.49,0,.07)
	_box(local,"wood",seat+Vector3.UP*.208,Vector3(1.16,.31,.71))
	_piece(local,"p","bronze",seat+Vector3.UP*.383,Basis.IDENTITY.scaled_local(Vector3(1.22,.076,.81)))
	_piece(local,"p","velvet",seat+Vector3.UP*.482,Basis.IDENTITY.scaled_local(Vector3(1.20,.169,.81)))
	_piece(local,"p","linen",seat+Vector3(-.52,.665,-.012),Basis.IDENTITY.scaled_local(Vector3(.18,.35,.79)))
	_piece(local,"p","velvet",seat+Vector3(.006,.676,-.295),Basis.IDENTITY.scaled_local(Vector3(1.02,.34,.20)))
	for key: String in local:
		if not parts.has(key):
			parts[key] = []
		for xform: Transform3D in local[key]:
			parts[key].append(pose*xform)
	var body_center := exhibit+Vector3.UP*.55
	var cabinet := _solid(wing,"CurioCabinet",pose*body_center,Vector3(2.60,1.10,1.04),.88)
	# If the player hops from the low end onto the cabinet, the upright fan
	# still has thickness: no full-height invisible box in front of the exhibit.
	var guard_points := PackedVector3Array()
	for z: float in [-.113,.073]:
		guard_points.append(fan+Vector3(-.20,0,z)-body_center)
		guard_points.append(fan+Vector3(.20,0,z)-body_center)
		for i in 7:
			var ang := (float(i)-3.)*.296
			var reach := 1.29-.042*absf(float(i)-3.)
			guard_points.append(fan+Vector3(sin(ang)*reach,cos(ang)*reach,z)-body_center)
	var hull := ConvexPolygonShape3D.new()
	hull.points = guard_points
	var upright := CollisionShape3D.new()
	upright.shape = hull
	cabinet.add_child(upright)
	var bench := _solid(wing,"CurioRestingSeat",pose*(seat+Vector3.UP*.28),Vector3(1.21,.56,.80),.88)
	for detail: Vector3 in [Vector3(-.52,.65,-.012),Vector3(.006,.675,-.295)]:
		var padding := BoxShape3D.new()
		padding.size = Vector3(.17,.32,.78) if detail.x < -.1 else Vector3(1.00,.32,.19)
		var rim := CollisionShape3D.new()
		rim.shape = padding
		rim.position = detail-Vector3.UP*.28
		bench.add_child(rim)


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

static func _roulette_apron(wing: Node3D) -> void:
	# The relief is inset in the 24 cm front apron, below the gold lip.
	# Its perimeter follows the two planes of the octagonal table edge.
	# No script, lettering, number, odds or simulated wheel result.
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var metal := Color("bda47b")
	var highlight := Color("dac79e")
	var recess := Color("303e51")
	for i in 48:
		var a := TAU * float(i) / 48.
		var b := TAU * float(i+1) / 48.
		var sector := i / 4
		var enamel := Color("435e59") if sector == 0 else (Color("954c4d") if sector % 2 else Color("242e41"))
		_apron_band(st,a,b,1.,.92,-.003,.025,metal.darkened(.14))
		_apron_band(st,a,b,.92,.84,.025,.026,highlight)
		_apron_band(st,a,b,.84,.67,.026,.014,enamel.darkened(.35) if i % 4 == 0 else enamel)
		_apron_band(st,a,b,.67,.61,.014,.023,metal)
		_apron_band(st,a,b,.61,.21,.023,.016,recess)
		_apron_band(st,a,b,.21,.14,.016,.037,highlight)
		_vista_tri(st,_apron_point(a,.14,.037),_apron_point(b,.14,.037),
			_apron_point(0.,0.,.037),metal,Vector3.BACK)
	# The tapered four-hand spindle supplies a clean graphic even in greyscale.
	for i in 4:
		var a := TAU * float(i) / 4. + PI / 4.
		_vista_quad(st,_apron_point(a-.28,.17,.036),_apron_point(a-.11,.53,.033),
			_apron_point(a+.11,.53,.033),_apron_point(a+.28,.17,.036),highlight,Vector3.BACK)
	# Ivory ball swept onto the gold rim, not a number slot or indicator.
	var ball := _apron_point(-.52,.87,.033)
	for i in 12:
		var a := TAU * float(i) / 12.
		var b := TAU * float(i+1) / 12.
		_vista_tri(st,ball+Vector3.BACK*.013,ball+Vector3(cos(a),sin(a),0)*.019,
			ball+Vector3(cos(b),sin(b),0)*.019,Color("f4e5d0"),Vector3.BACK)
	var finish := StandardMaterial3D.new()
	finish.vertex_color_use_as_albedo = true
	finish.metallic = .14
	finish.roughness = .46
	st.set_material(finish)
	st.index()
	var draw := MeshInstance3D.new()
	draw.name = "RouletteApronRelief"
	draw.mesh = st.commit()
	draw.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	wing.add_child(draw)

static func _apron_point(angle: float, radius: float, reveal: float) -> Vector3:
	var x := sin(angle) * radius * .326
	return Vector3(x,.879+cos(angle)*radius*.104,1.416-.254*absf(x)+reveal)

static func _apron_band(st: SurfaceTool,a: float,b: float,outer: float,inner: float,
	outer_depth: float,inner_depth: float,tint: Color) -> void:
	_vista_quad(st,_apron_point(a,outer,outer_depth),_apron_point(b,outer,outer_depth),
		_apron_point(b,inner,inner_depth),_apron_point(a,inner,inner_depth),tint,Vector3.BACK)

static func _derby_lantern(wing: Node3D, parts: Dictionary) -> void:
	# A real suspended fixture for the mechanical race, not a direction sign.
	# The lowest glass is 2.28 m high, above both the visitor and the table.
	var hub := Vector3(6.50, 2.69, -2.76)
	for side: float in [-1.0, 1.0]:
		var end := hub + Vector3(side*1.06, .03, 0)
		_box(parts,"wood",Vector3(end.x,3.232,end.z),Vector3(.28,.096,.24))
		_bar(parts,"bronze",end+Vector3.UP*.14,Vector3(end.x,3.21,end.z),.029,.033)
		# Swept, staggered wings catch light edge-on; there is no box backdrop.
		for step in 3:
			var x1 := .36+step*.045
			var x2 := 1.42-step*.22
			var y := .03-step*.12
			var a := hub+Vector3(side*x1,y,0)
			var b := hub+Vector3(side*x2,y+.12,0)
			_bar(parts,"bronze",a,b,.12,.21)
			_bar(parts,"shade",a+Vector3(0,-.048,.079),b+Vector3(0,-.048,.079),.035,.067)
	# Central opal coin has an original double-sided relief of a horse in profile.
	var orient := Basis(Vector3.RIGHT,PI*.5)
	_piece(parts,"c","bronze",hub,orient.scaled_local(Vector3(.91,.19,.91)))
	_piece(parts,"c","shade",hub,orient.scaled_local(Vector3(.82,.202,.82)))
	var surface := SurfaceTool.new()
	surface.begin(Mesh.PRIMITIVE_TRIANGLES)
	# Slightly hooked nose, pricked ears, swept mane and a cut-away throat. A
	# closed silhouette has real thickness and remains legible moving around it.
	var points := PackedVector2Array([Vector2(-.29,-.277),Vector2(.201,-.277),
		Vector2(.136,-.21),Vector2(.085,-.18),Vector2(.069,-.111),Vector2(.094,-.025),
		Vector2(.149,-.055),Vector2(.212,-.051),Vector2(.253,-.084),Vector2(.299,-.070),
		Vector2(.313,-.002),Vector2(.243,.060),Vector2(.179,.160),Vector2(.113,.203),
		Vector2(.109,.322),Vector2(.048,.276),Vector2(.018,.218),Vector2(-.056,.273),
		Vector2(-.054,.207),Vector2(-.152,.206),Vector2(-.118,.161),Vector2(-.212,.127),
		Vector2(-.176,.104),Vector2(-.246,.035),Vector2(-.209,.029),Vector2(-.246,-.058),
		Vector2(-.213,-.074),Vector2(-.222,-.162)])
	var tri := Geometry2D.triangulate_polygon(points)
	for side: float in [-1.0,1.0]:
		for j in range(0,tri.size(),3):
			var a := points[tri[j]]
			var b := points[tri[j+1]]
			var c := points[tri[j+2]]
			_face(surface,Vector3(side*a.x,a.y,side*.131),Vector3(side*b.x,b.y,side*.131),
				Vector3(side*c.x,c.y,side*.131),Vector3.BACK*side)
		for j in points.size():
			var a := points[j]
			var b := points[(j+1)%points.size()]
			var a0 := Vector3(side*a.x,a.y,side*.100)
			var a1 := Vector3(side*a.x,a.y,side*.131)
			var b0 := Vector3(side*b.x,b.y,side*.100)
			var b1 := Vector3(side*b.x,b.y,side*.131)
			var outward := Vector3(side*(b.y-a.y),a.x-b.x,0).normalized()
			_face(surface,a0,b0,b1,outward)
			_face(surface,a0,b1,a1,outward)
	var ceramic := StandardMaterial3D.new()
	ceramic.albedo_color = Color("352f3c")
	ceramic.metallic = .17
	ceramic.roughness = .35
	surface.index()
	var relief := MeshInstance3D.new()
	relief.name = "DerbyCameo"
	relief.mesh = surface.commit()
	relief.material_override = ceramic
	relief.position = hub
	wing.add_child(relief)
	var lamp := SpotLight3D.new()
	lamp.name = "DerbyTaskLight"
	lamp.position = hub + Vector3(0,-.14,.07)
	lamp.rotation_degrees.x = -78
	lamp.spot_range = 2.69
	lamp.spot_angle = 48
	lamp.light_color = Color("ffdab0")
	lamp.light_energy = 1.10
	lamp.shadow_enabled = false
	wing.add_child(lamp)

static func _private_race_box(parts: Dictionary) -> void:
	# Private bays within the existing built-in seat and roof footprint. No
	# extra body or object in the cross-aisle; the seat-front stays open.
	var wall_x := -14.32
	for z: float in [-11.37,-9.47,-7.47]:
		var foot := Vector3(wall_x, .80, z)
		_box(parts,"wood",foot+Vector3(0,.69,0),Vector3(.16,1.49,.105))
		_bar(parts,"bronze",foot+Vector3(.045,1.40,0),foot+Vector3(.35,1.69,0),.047,.082)
		_bar(parts,"bronze",foot+Vector3(.35,1.69,0),foot+Vector3(.42,1.99,0),.047,.082)
		_box(parts,"wood",Vector3(wall_x,2.98,z),Vector3(.18,1.85,.105))
		_box(parts,"wood",foot+Vector3(.215,2.007,0),Vector3(.48,.071,.121))
	for z: float in [-10.42,-8.47]:
		# Smoked, fluted panels rise above the upholstery. The scalloped crest
		# never reaches the roof, leaving a deep dark reveal along the wall.
		var panel := Vector3(wall_x+.018,1.75,z)
		_box(parts,"velvet",panel,Vector3(.105,1.74,1.70))
		for k in 7:
			var along := float(k-3)/3.0
			var rise := .27*(1.-along*along)
			_piece(parts,"p","velvet",panel+Vector3(.051,.09+rise*.5,along*.23),
				Basis.IDENTITY.scaled_local(Vector3(.13,1.37+rise,.221)))
		_box(parts,"bronze",panel+Vector3(.085,-.66,0),Vector3(.046,.037,1.59))
	# Opera glasses left by a racing form: two flared barrels, connecting
	# bridge and eyepieces, grouped in the existing stone table's bounds.
	var p := Vector3(-12.18,.775,-10.92)
	var yaw := Basis(Vector3.UP,-.54)
	var barrel := yaw*Basis(Vector3.RIGHT,PI*.5)
	for side: float in [-1.,1.]:
		var tube := p+yaw*Vector3(side*.049,0,0)
		_piece(parts,"c","frame",tube,barrel.scaled_local(Vector3(.065,.146,.065)))
		_piece(parts,"c","bronze",tube+yaw*Vector3(0,0,.074),barrel.scaled_local(Vector3(.080,.023,.080)))
		_piece(parts,"c","shadow",tube+yaw*Vector3(0,0,-.077),barrel.scaled_local(Vector3(.047,.037,.047)))
	_box(parts,"bronze",p,Vector3(.12,.027,.039),-.54)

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

static func _build_river_vista(wing: Node3D) -> void:
	# Stage the vista in several actual depth bands. Its geometry is outside
	# the playable room, has no hitboxes and does not borrow the scene lights.
	var land := SurfaceTool.new()
	var lights := SurfaceTool.new()
	land.begin(Mesh.PRIMITIVE_TRIANGLES)
	lights.begin(Mesh.PRIMITIVE_TRIANGLES)
	_sky_gradient(land, lights)
	# Draw distant rolling hills in two irregular layers with clean silhouettes.
	_hills(land, -44.2, Color("384656"), [2.6,3.0,2.75,3.76,3.4,3.12,3.54,4.05,3.72,3.19,3.10,3.50,2.96])
	_hills(land, -40.7, Color("293c4b"), [2.21,2.44,2.32,2.75,2.27,2.5,2.19,2.62,2.12,2.41,2.84,2.35,2.48])
	_vista_box(land, Vector3(0,1.21,-32.66), Vector3(100,.42,28.22), Color("263646"))
	_vista_box(land, Vector3(0,1.43,-27.0), Vector3(88,.022,10.2), Color("2e4d5b"))
	# A second dark quay runs across the river. Rows behind it never extend
	# into the glazing or stand in the first-person walking corridor.
	_vista_box(land,Vector3(0,1.61,-32.83),Vector3(88,.39,2.2),Color("364650"))
	_vista_box(land,Vector3(0,1.82,-32.79),Vector3(88,.084,2.22),Color("405661"))
	var distant := [
		Vector3(-37.0,2.01,-37.1),Vector3(-30.5,1.18,-38.5),Vector3(-24.8,1.94,-35.8),
		Vector3(-19.6,1.67,-37.3),Vector3(-14.1,2.10,-38.0),Vector3(-8.2,1.76,-35.6),
		Vector3(-1.3,1.11,-36.7),Vector3(5.1,1.7,-37.8),Vector3(11.6,1.55,-38.4),
		Vector3(19.3,1.72,-35.6),Vector3(23.7,1.21,-36.3),Vector3(28.4,2.33,-38.8),
		Vector3(33.0,1.92,-37.8),Vector3(37.5,1.49,-36.4)]
	for i in distant.size():
		var p: Vector3 = distant[i]
		var w := 2.46+.23*((i*7)%6)
		var d := 2.04+.31*((i*5)%4)
		_town_house(land,lights,Vector3(p.x,1.76,p.z),Vector3(w,p.y,d),i,false)
	# Near quay structures remain asymmetric, leaving room to see across the
	# canyon of roofs towards the bridge instead of rendering a solid wall.
	var quay := [
		Vector3(-20.2,1.72,-27.6), Vector3(-16.36,1.17,-28.7),
		Vector3(-13.25,1.88,-29.5), Vector3(-9.5,1.08,-30.3),
		Vector3(9.3,1.61,-30.1), Vector3(13.75,1.39,-28.9),
		Vector3(17.21,1.76,-29.4), Vector3(20.82,1.05,-27.65)]
	for i in quay.size():
		var p: Vector3 = quay[i]
		var w := 2.45+.27*((i*7)%4)
		var d := 1.41+.35*((i*5)%4)
		_vista_box(land,Vector3(p.x,1.56,p.z),Vector3(w+.89,.29,d+1.06),Color("394851"))
		_town_house(land,lights,Vector3(p.x,1.70,p.z),Vector3(w,p.y,d),i,true)
	_river_bridge(land,lights)
	_riverside_tower(land,lights)
	# A handful of penumbra streaks instead of glowing billboard city blocks.
	for i in 31:
		var x := -27.2+float(i)*1.77+.59*sin(float(i)*3.17)
		var z := -22.0-float((i*11)%7)*.53
		var c := Color("527181") if i%7==0 else Color("3b5c6c")
		_vista_box(land,Vector3(x,1.445,z),Vector3(.26+.16*(i%5),.010,.030+.014*(i%4)),c)
	for i in 13:
		var edge := -1.0 if i%2==0 else 1.0
		var x := edge*(7.5+floorf(float(i)*.5)*1.62)
		var z := -27.52+float(i%3)*.64
		_vista_box(lights,Vector3(x,1.452,z),Vector3(.07,.018,.57+.075*(i%4)),Color("9b7872"))
	_vista_mesh(wing,land,"RiverDistrictDepth")
	_vista_mesh(wing,lights,"RiverDistrictGlints")

static func _sky_gradient(land: SurfaceTool, lights: SurfaceTool) -> void:
	var heights := [1.25,3.4,5.6,9.3,16.2,62.0]
	var colors := [Color("4a596c"),Color("43526a"),Color("364762"),Color("293b58"),Color("1b2b48"),Color("1b2b48")]
	for j in heights.size()-1:
		var bottom: float = heights[j]
		var top: float = heights[j+1]
		var a := Vector3(-119,bottom,-46.2)
		var b := Vector3(119,bottom,-46.2)
		var c := Vector3(119,top,-46.2)
		var d := Vector3(-119,top,-46.2)
		land.set_normal(Vector3.BACK)
		for i in [0,2,1,0,3,2]:
			var color: Color = colors[j] if i<2 else colors[j+1]
			land.set_color(color.srgb_to_linear())
			var verts := [a,b,c,d]
			land.add_vertex(verts[i])
	for i in 30:
		var x := -38.7+2.92*float(i)
		var y := 4.38+4.61*fposmod(sin(2.664*float(i)+.08)*7.15,1.0)
		var size := .091 if i%6 == 1 else .039+.021*float(i%3)
		var p := Vector3(x,y,-46.05)
		var c := Color("e2cbae") if i%6 == 1 else Color("b4bdcf")
		_vista_quad(lights,p+Vector3.UP*size,p+Vector3.RIGHT*size*.52,
			p+Vector3.DOWN*size,p+Vector3.LEFT*size*.52,c,Vector3.BACK)

static func _hills(st: SurfaceTool, z: float, tint: Color, heights: Array) -> void:
	for i in heights.size()-1:
		var x := -54.6+8.95*i
		var p := Vector3(x, heights[i], z)
		var q := Vector3(x+8.95, heights[i+1], z)
		_vista_quad(st,Vector3(p.x,1.20,z),Vector3(q.x,1.20,z),q,p,tint,Vector3.BACK)

static func _town_house(land: SurfaceTool, lights: SurfaceTool, base: Vector3, size: Vector3, i: int, near: bool) -> void:
	var palette := [Color("424f5c"),Color("4b505e"),Color("52616c"),Color("534f5c")]
	var colors := [Color("714b4d"),Color("394954"),Color("4c5263"),Color("68515b")]
	var paint: Color = palette[i%4]
	var roof: Color = colors[(i*3)%4]
	if not near:
		paint = paint.lerp(Color("3b4d5e"),.42)
		roof = roof.lerp(Color("374958"),.53)
	_vista_box(land,base+Vector3.UP*size.y*.5,size,paint)
	var half_width := size.x*.5+.11
	var half_length := size.z*.5+.13
	var top := base+Vector3.UP*size.y
	var rise := .39 + .18*(i%3)
	var ridge := top+Vector3(0,rise,0)
	var a := top+Vector3(-half_width,0,half_length)
	var b := top+Vector3(half_width,0,half_length)
	var c := top+Vector3(half_width,0,-half_length)
	var d := top+Vector3(-half_width,0,-half_length)
	if i%4 == 2:
		var cap := top+Vector3.UP*.11
		_vista_box(land,cap,Vector3(size.x+.20,.21,size.z+.21),roof)
		_vista_box(land,cap+Vector3.UP*.19,Vector3(size.x*.71,.19,size.z*.75),paint.darkened(.20))
		_vista_box(land,cap+Vector3(0,.35,-.06),Vector3(size.x*.66,.14,size.z*.67),roof)
	else:
		var front_ridge := ridge+Vector3(0,0,half_length)
		var back_ridge := ridge-Vector3(0,0,half_length)
		_vista_tri(land,a,b,front_ridge,paint.lightened(.06),Vector3.BACK)
		_vista_tri(land,d,c,back_ridge,paint.darkened(.08),Vector3.FORWARD)
		_vista_quad(land,b,c,back_ridge,front_ridge,roof.lightened(.14),Vector3.UP)
		_vista_quad(land,a,d,back_ridge,front_ridge,roof,Vector3.UP)
		if near and i%2:
			_vista_box(land,ridge+Vector3(.34,.09,-.14),Vector3(.21,.37,.28),paint.darkened(.10))
	var storeys := 2 if size.y>1.5 else 1
	for row in storeys:
		for j in 3:
			if not near and (i+j+row*2)%3 != 2: continue
			var win := base+Vector3((j-1)*size.x*.28, .43+row*.56, size.z*.5+.022)
			_vista_box(land,win,Vector3(.26,.32,.042),paint.darkened(.42))
			if (i+j*5+row*3)%4 != 1:
				_vista_box(lights,win+Vector3(0,0,.028),Vector3(.166,.227,.021),
					Color("d1a97e") if near else Color("ac9f95"))

static func _river_bridge(land: SurfaceTool, lights: SurfaceTool) -> void:
	# Two true open arch spans; the water and back bank can be seen through
	# the openings when walking laterally behind the panoramic glass.
	var z := -29.19
	var stone := Color("56616b")
	_vista_box(land,Vector3(.02,2.28,z),Vector3(15.7,.18,1.8),stone.lightened(.075))
	for x: float in [-7.55,0.,7.55]:
		_vista_box(land,Vector3(x,1.78,z),Vector3(.51,.91,1.60),stone.darkened(.18))
		_vista_box(land,Vector3(x,1.49,z),Vector3(.77,.12,1.74),stone)
	for mid: float in [-3.83,3.83]:
		for k in 14:
			var a := PI*float(k)/14.0
			var b := PI*float(k+1)/14.0
			var p := Vector3(mid+3.60*cos(a),1.50+.65*sin(a),z+.74)
			var q := Vector3(mid+3.60*cos(b),1.50+.65*sin(b),z+.74)
			_vista_quad(land,p,q,Vector3(q.x,2.25,q.z),Vector3(p.x,2.25,p.z),stone,Vector3.BACK)
			_vista_quad(land,p,q,q-Vector3.BACK*1.46,p-Vector3.BACK*1.46,stone.darkened(.24),Vector3.DOWN)
	_vista_box(land,Vector3(0,2.43,z+.73),Vector3(15.4,.080,.10),stone.darkened(.19))
	for x: float in [-6.84,-3.85,0.,3.85,6.84]:
		_vista_box(land,Vector3(x,2.56,z+.75),Vector3(.080,.44,.080),stone.darkened(.22))
		_vista_box(lights,Vector3(x,2.77,z+.75),Vector3(.13,.10,.132),Color("ecd2a5"))

static func _riverside_tower(land: SurfaceTool, lights: SurfaceTool) -> void:
	# A weather station in a stepped old clock tower, deliberately offset
	# right of centre. The deck is a silhouette, not a luminous game marker.
	var p := Vector3(7.65,1.76,-36.25)
	var body := Color("566473")
	var roof := Color("405263")
	_vista_box(land,p+Vector3.UP*1.42,Vector3(2.4,2.84,2.03),body)
	_vista_box(land,p+Vector3.UP*3.04,Vector3(2.17,.48,1.78),body.lightened(.10))
	_vista_box(land,p+Vector3.UP*3.60,Vector3(1.25,.74,1.37),body)
	_vista_box(land,p+Vector3.UP*4.02,Vector3(1.43,.16,1.49),roof)
	var e := p+Vector3.UP*4.09
	var tip := e+Vector3(0,.80,0)
	var a := e+Vector3(-.68,0,.69)
	var b := e+Vector3(.68,0,.69)
	var c := e+Vector3(.68,0,-.69)
	var d := e+Vector3(-.68,0,-.69)
	_vista_tri(land,a,b,tip,roof.lightened(.16),Vector3.BACK)
	_vista_tri(land,b,c,tip,roof,Vector3.RIGHT)
	_vista_tri(land,c,d,tip,roof,Vector3.FORWARD)
	_vista_tri(land,d,a,tip,roof.lightened(.10),Vector3.LEFT)
	_vista_box(land,tip+Vector3.UP*.10,Vector3(.051,.23,.051),roof)
	_vista_box(land,p+Vector3(0,3.58,.706),Vector3(.52,.51,.048),roof.darkened(.22))
	_vista_box(lights,p+Vector3(0,3.58,.742),Vector3(.41,.40,.034),Color("dbc5aa"))
	for j in 3:
		_vista_box(lights,p+Vector3((j-1)*.51,2.56,1.04),Vector3(.128,.42,.020),Color("b89987"))

static func _vista_box(st: SurfaceTool,p: Vector3, size: Vector3,tint: Color) -> void:
	var h := size*.5
	var a:=p+Vector3(-h.x,-h.y,h.z)
	var b:=p+Vector3(h.x,-h.y,h.z)
	var c:=p+Vector3(h.x,h.y,h.z)
	var d:=p+Vector3(-h.x,h.y,h.z)
	var e:=p+Vector3(-h.x,-h.y,-h.z)
	var f:=p+Vector3(h.x,-h.y,-h.z)
	var g:=p+Vector3(h.x,h.y,-h.z)
	var i:=p+Vector3(-h.x,h.y,-h.z)
	_vista_quad(st,a,b,c,d,tint,Vector3.BACK)
	_vista_quad(st,b,f,g,c,tint.darkened(.17),Vector3.RIGHT)
	_vista_quad(st,f,e,i,g,tint.darkened(.26),Vector3.FORWARD)
	_vista_quad(st,e,a,d,i,tint.darkened(.13),Vector3.LEFT)
	_vista_quad(st,d,c,g,i,tint.lightened(.07),Vector3.UP)
	_vista_quad(st,e,f,b,a,tint.darkened(.40),Vector3.DOWN)

static func _vista_quad(st: SurfaceTool,a: Vector3,b: Vector3,c: Vector3,d: Vector3,tint: Color, axis: Vector3) -> void:
	_vista_tri(st,a,b,c,tint,axis)
	_vista_tri(st,a,c,d,tint,axis)

static func _vista_tri(st: SurfaceTool,a: Vector3,b: Vector3,c: Vector3,tint: Color,axis: Vector3) -> void:
	st.set_color(tint.srgb_to_linear())
	_face(st,a,b,c,axis)

static func _vista_mesh(wing: Node3D,surface: SurfaceTool,label: String) -> void:
	var material := StandardMaterial3D.new()
	material.vertex_color_use_as_albedo = true
	material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	surface.set_material(material)
	surface.index()
	var mesh := MeshInstance3D.new()
	mesh.name = label
	mesh.mesh = surface.commit()
	mesh.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	wing.add_child(mesh)

static func _viewing_furniture(wing: Node3D, parts: Dictionary) -> void:
	# Open fan-back silhouettes flank a tiny writing table. Neither chair nor
	# rug extends onto the main x=0 promenade.
	var anchor := Vector3(-4.85,0,-14.08)
	_box(parts,"carpet",anchor+Vector3(.15,.024,-.18),Vector3(3.94,.019,2.42),.09)
	for n in 2:
		var p := anchor+Vector3(-1.23+2.43*n,0,.23)
		var yaw := -.21+.39*n
		var orient := Basis(Vector3.UP,yaw)
		_box(parts,"wood",p+Vector3.UP*.335,Vector3(.76,.12,.77),yaw)
		_piece(parts,"p","velvet",p+Vector3.UP*.433,orient.scaled_local(Vector3(.74,.134,.75)))
		for side: float in [-1.0,1.0]:
			_bar(parts,"wood",p+orient*Vector3(side*.318,.357,.31),p+orient*Vector3(side*.429,.022,.39),.072,.076)
			_bar(parts,"wood",p+orient*Vector3(side*.317,.357,-.30),p+orient*Vector3(side*.393,.022,-.38),.068,.071)
			_bar(parts,"bronze",p+orient*Vector3(side*.324,.42,.29),p+orient*Vector3(side*.420,1.18,.45),.071,.092)
			_bar(parts,"wood",p+orient*Vector3(side*.339,.676,-.30),p+orient*Vector3(side*.386,.702,.29),.115,.096)
		for j in 6:
			var rel := float(j-2.5)/2.5
			var crown := p+orient*Vector3(.385*rel,1.29-.087*rel*rel,.44)
			var foot := p+orient*Vector3(.208*rel,.514,.29)
			_bar(parts,"wood",foot,crown,.047,.052)
			if j>0:
				var previous := float(j-3.5)/2.5
				var last := p+orient*Vector3(.385*previous,1.29-.087*previous*previous,.44)
				_bar(parts,"bronze",last,crown,.098,.089)
		_solid(wing,"FanbackViewingChair",p+Vector3.UP*.635,Vector3(.87,1.27,.94),yaw)
	var at := anchor+Vector3(0,0,-.54)
	_cylinder(parts,"shadow",at+Vector3.UP*.06,Vector3(.57,.12,.57))
	_cylinder(parts,"bronze",at+Vector3.UP*.28,Vector3(.074,.4,.074))
	_cylinder(parts,"stone",at+Vector3.UP*.533,Vector3(.76,.08,.76))
	_box(parts,"wood",at+Vector3(-.09,.589,-.037),Vector3(.32,.037,.23),.28)
	_box(parts,"paper",at+Vector3(-.09,.611,-.037),Vector3(.287,.012,.208),.28)
	_solid(wing,"VistaWritingTable",at+Vector3.UP*.286,Vector3(.75,.575,.75))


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

static func _solid(parent: Node3D, body_name: String, p: Vector3, size: Vector3, yaw := 0.0) -> StaticBody3D:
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
	return body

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
