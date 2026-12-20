extends Node3D
## Three indigenous casino species: cap clerks, velvet moth-buds, and pearl conchs.
## Appearance and gesture are presentation only; the floor owns station events.

const FaceArt := preload("res://scripts/casino_staff_face.gd")
const MOTION := "res://scripts/casino_staff_motion.gd"
const Palms := preload("res://scripts/casino_staff_palms.gd")
const SHELF_CAP := "res://assets/casino_staff/shelf_cap.tscn"
const PETAL_BLOOM := "res://assets/casino_staff/petal_bloom.tscn"

# Stable worker name, role, palette index, planted station, angle, station cue.
const ROSTER := [
	[
		["CrewDiceDealer","dice_dealer",0,Vector3(-1.09,0,-1.68),16.0,"table"],
		["CrewCashier","cashier",1,Vector3(-8.83,0,1.12),2.0,"cashier"],
		["CrewMechanic","mechanic",2,Vector3(4.93,0,-3.47),69.0,"secondary"],
	],
	[
		["CrewCardDealer","card_dealer",0,Vector3(-.91,0,-1.53),13.0,"table"],
		["CrewTeaServer","tea_server",1,Vector3(6.78,0,-4.43),-12.0,"secondary"],
		["CrewUsher","usher",2,Vector3(-4.56,0,4.93),28.0,"lift"],
	],
	[
		["CrewCroupier","croupier",0,Vector3(.94,0,-1.75),-12.0,"table"],
		["CrewSteward","steward",1,Vector3(6.52,0,-4.51),-9.0,"secondary"],
		["CrewCurator","curator",2,Vector3(-3.85,0,-2.97),12.0,""],
	]
]
# Wall and body should not merge under the actual floor lighting. Colors are
# broken with tissue-side shading; cuteness comes from the fitted crown, not
# metallic joints or glowing panels.
const DYES := [
	[["6a5641","aa8667","d89773"],["766150","b29a79","ddbc92"],["656343","a7a379","afae78"]],
	[["563f52","ad819b","e0b3b7"],["65504d","bd9385","e3c7a6"],["4f4051","94677c","c29399"]],
	[["474459","a4a6bb","e3d4bd"],["414e59","879ba6","ccd0bd"],["504559","a58e9e","d4bdae"]],
]
const LEFT_ROLES := ["cashier", "tea_server", "usher", "steward"]
const SIDES := 20
static var _tissue_material: StandardMaterial3D
# Mesh geometry is immutable; do not rebuild loops every time the lift returns.
static var _fitted_meshes: Dictionary = {}
var _stations: Dictionary = {}
var _held: Array[Dictionary] = []

func build(floor_number: int) -> Node3D:
	name = &"CasinoStaff"
	process_priority = 25
	if floor_number < 1 or floor_number > 3:
		return self
	for i in range(ROSTER[floor_number - 1].size()):
		_add_worker(ROSTER[floor_number - 1][i],floor_number,floor_number*71+i*37)
	set_process(not _held.is_empty())
	return self

func cue_for(station: String) -> bool:
	var motion: Node = _stations.get(station)
	if not is_instance_valid(motion) or not motion.has_method("cue"):
		return false
	motion.call("cue")
	return true

## A stored counter transaction can notify the front-desk gesture; opening
## the form or failing to save does not call this. The cast owns no payment.
func service_completed(kind: String) -> bool:
	if kind not in ["membership","buy","redeem"]:return false
	var motion: Node = _stations.get("cashier")
	if not is_instance_valid(motion) or not motion.has_method("service_completed"):
		return false
	motion.call("service_completed",kind)
	return true

func _add_worker(spec: Array, floor_number: int, seed_value: int) -> void:
	var actor := Node3D.new()
	var role := String(spec[1])
	var morph := int(spec[2])
	actor.name = StringName(spec[0])
	actor.position = spec[3]
	actor.rotation.y = deg_to_rad(float(spec[4]))
	actor.set_meta(&"role",role)
	actor.set_meta(&"station",String(spec[5]))
	actor.set_meta(&"species",["root_sack","velvet_pod","void_conch"][floor_number-1])
	add_child(actor)
	var colors: Array = DYES[floor_number-1][morph]
	var dark := Color(String(colors[0]))
	var mid := Color(String(colors[1]))
	var light := Color(String(colors[2]))
	var breadth := [1.0, .87, 1.07][morph] as float
	var rise := [1.0, 1.035, .92][morph] as float
	# Read as creatures over 1.1 m counters from standing first person, not
	# an unrecognizable lump behind the dice or wheel.
	if morph==0:rise*=1.40 if floor_number!=2 else 1.21
	elif role=="cashier":
		breadth*=1.04
		rise*=1.18
	elif role=="mechanic":rise*=1.12
	var body := Node3D.new()
	body.name = &"MotionBody"
	body.scale = Vector3(breadth,rise,breadth)
	actor.add_child(body)
	var crown := Node3D.new()
	crown.name = &"MotionCrown"
	body.add_child(crown)
	match floor_number:
		1: _root_shape(body,crown,dark,mid,light,morph)
		2: _pod_shape(body,crown,dark,mid,light,morph)
		3: _conch_shape(body,crown,dark,mid,light,morph)
	_workwear(body,crown,floor_number,morph,role)
	var left := _limb(actor, &"MotionLeft", 1.0, floor_number, breadth, dark, mid, light, role in LEFT_ROLES)
	var right := _limb(actor, &"MotionRight", -1.0, floor_number, breadth, dark, mid, light, not role in LEFT_ROLES)
	var grip := (left if role in LEFT_ROLES else right).get_node("WorkGripSocket") as Node3D
	_equip(actor,role,grip)
	var blocker := StaticBody3D.new()
	blocker.name = &"StaffFootprint"
	var shape := CollisionShape3D.new()
	var capsule := CapsuleShape3D.new()
	capsule.radius = .225
	capsule.height = 1.55
	shape.shape = capsule
	shape.position.y = .775
	blocker.add_child(shape)
	actor.add_child(blocker)
	var motion_type := load(MOTION) as Script
	if motion_type == null:
		push_error("Casino staff motion is missing")
		return
	var motion = motion_type.new()
	motion.name = &"RoleMotion"
	actor.add_child(motion)
	motion.setup(actor,role,seed_value)
	var station := String(spec[5])
	if station != "":
		_stations[station] = motion

func _root_shape(body: Node3D, crown: Node3D, dark: Color, mid: Color, light: Color, morph: int) -> void:
	# A low rhizome with irregular cracks, flaring shoulders and no head/neck seam.
	_profile(body,"FurrowedStock",[
		Vector4(.001,.005,.001,.012),Vector4(.19,.018,.15,.034),Vector4(.31,.10,.235,.014),
		Vector4(.30,.25,.252,-.037),Vector4(.24,.47,.254,-.038),Vector4(.285,.69,.259,.007),
		Vector4(.335,.82,.225,.035),Vector4(.26,.97,.205,.046),Vector4(.14,1.09,.148,.051),
		Vector4(.002,1.14,.002,.063)],dark,mid,.13,float(morph)*1.8)
	for i in 4:
		var angle := float(i)*1.58+.44+float(morph)*.63
		var dir := Vector3(cos(angle),0,sin(angle))
		_pipe(body,"GroundRhizome%d"%i,[dir*.16+Vector3.UP*.17,
			dir*.23+Vector3.UP*.084,dir*(.31+float(i%2)*.04)+Vector3.UP*.028],
			[.111,.086,.005],dark,mid,.72)
	crown.position = Vector3(.048,.991,-.014)
	crown.rotation.z = -.14 + morph*.125
	if morph == 0:
		# Angle the dealer cap so the underside reads above the display dice.
		crown.rotation.x = -.17
		crown.position += Vector3(-.075,.048,0)
	_profile(crown,"ScallopedPileus",[
		Vector4(.072,-.082,.065,.01),Vector4(.23,-.034,.18,-.02),Vector4(.39,.092,.30,-.004),
		Vector4(.385,.149,.32,.018),Vector4(.31,.275,.29,.074),Vector4(.17,.389,.17,.14),
		Vector4(.002,.430,.002,.156)],dark,light,.113,.7+morph*.8)
	_pileus_lamellae(crown, dark, mid, light, morph)
	# CC0 shelf mushrooms remain visibly grown only on the mechanic's flank;
	# the underlying stock/pileus stays original and does not depend on an asset.
	if morph == 2:
		_attach_growth(body,SHELF_CAP,&"CultivatedShelfGrowth",
			Vector3(.188,.60,-.045),Vector3(0,.37,-.74),Vector3.ONE*.32)


func _pod_shape(body: Node3D, crown: Node3D, dark: Color, mid: Color, light: Color, morph: int) -> void:
	# Velvet is the cuticle of this species: layered folding lobes, never a robe.
	_profile(body,"VelvetRhizome",[
		Vector4(.002,.012,.002,0),Vector4(.23,.033,.216,.013),Vector4(.30,.20,.28,.022),
		Vector4(.30,.43,.253,-.017),Vector4(.255,.63,.214,-.041),Vector4(.248,.84,.215,.006),
		Vector4(.285,1.04,.232,.008),Vector4(.195,1.18,.163,.023),Vector4(.005,1.26,.004,.057)
	],dark,mid,.075,.9+morph)
	crown.position = Vector3(.006,.63,-.016)
	for i in 5:
		var lobe := Node3D.new()
		lobe.name = StringName("SealedFold%d"%i)
		lobe.rotation.y = float(i)/5.0*TAU+.45+float(morph)*.21
		var high := [.86,.71,.56,.66,.97][(i+morph)%5] as float
		lobe.position = Vector3(cos(lobe.rotation.y)*.175,-.05+float(i%2)*.065,-sin(lobe.rotation.y)*.177)
		crown.add_child(lobe)
		_profile(lobe,"LongitudinalMembrane",[
			Vector4(.012,-.38,.011,-.021),Vector4(.103,-.265,.094,-.005),
			Vector4(.172,-.085,.103,.043),Vector4(.178,.115,.106,.083),
			Vector4(.131,high*.48,.092,.094),Vector4(.069,high*.78,.057,.052),
			Vector4(.022,high*.95,.027,.001),Vector4(.002,high,.002,-.025)
			],dark,mid.lerp(light,.34+float(i%3)*.14),.078,.73+i*.36)
	if morph == 2:
		# Acquired dormant bract from the licensed collection. Face the whole
		# appendage up/back, flatten the flower and dye it as exposed pod tissue.
		var growth := _attach_growth(crown,PETAL_BLOOM,&"DormantOcellatedBract",
			Vector3(.095,.36,-.13),Vector3(-.26,1.32,-.42),Vector3(.29,.37,.23))
		if growth != null:
			var parts := growth.find_children("*","MeshInstance3D",true,false)
			if growth is MeshInstance3D:
				parts.append(growth)
			for part: MeshInstance3D in parts:
				if part.mesh == null:
					continue
				for j in part.mesh.get_surface_count():
					var original := part.get_active_material(j) as StandardMaterial3D
					if original == null:
						continue
					var tissue := original.duplicate() as StandardMaterial3D
					tissue.albedo_color = mid.lerp(light,.19+.30*original.albedo_color.get_luminance())
					tissue.roughness = .92
					part.set_surface_override_material(j,tissue)


func _conch_shape(body: Node3D, crown: Node3D, dark: Color, mid: Color, light: Color, morph: int) -> void:
	# Heavy mineral foot rises into a spiral conch; the opening turns obliquely
	# aside and is a dark structural recess, not a head with facial features.
	_profile(body,"HewnAnchor",[
		Vector4(.002,.006,.002,-.06),Vector4(.227,.034,.192,-.044),Vector4(.275,.15,.237,-.056),
		Vector4(.244,.37,.209,-.05),Vector4(.194,.58,.189,-.024),Vector4(.254,.79,.209,.01),
		Vector4(.279,.99,.229,.022),Vector4(.231,1.12,.218,.043),Vector4(.002,1.29,.003,.092)
	],dark,mid,.09,.5+morph)
	crown.position = Vector3(.036,1.20,-.033)
	crown.rotation = Vector3(.025,.48+morph*.2,-.16+float(morph)*.09)
	var points: Array[Vector3] = []
	var radii: Array[float] = []
	for i in 33:
		var f := float(i)/32.0
		var a := -1.65+f*TAU*.93
		var r := .355-f*.251
		points.append(Vector3(cos(a)*r*1.16,sin(a)*r*1.25,-.085+f*.225 + .045*sin(a)))
		var flange := pow(maxf(0.0,cos(f*TAU*13.0+.36)),4.0)*.021
		radii.append(.024+pow(1.0-f,1.36)*.204+flange)
	_pipe(crown,"LaminatedSpiral",points,radii,mid,light,.74)
	var secondary := Node3D.new()
	secondary.position = Vector3(-.16,-.21,-.148)
	secondary.rotation.z = -.45
	secondary.scale = Vector3(.79,.78,.81)
	crown.add_child(secondary)
	_profile(secondary,"DorsalKeel",[
		Vector4(.002,-.24,.002,0),Vector4(.085,-.138,.16,-.028),Vector4(.169,.019,.163,-.044),
		Vector4(.145,.22,.148,-.089),Vector4(.078,.403,.101,-.114),Vector4(.002,.49,.003,-.167)
	],dark.lightened(.1),light,.14,1.15+morph)

	# A discreet lower flange catches light across the curved shell underside.
	var flange: Array[Vector3] = []
	var flange_sizes: Array[float] = []
	for i in 8:
		var t := float(i)/7.0
		flange.append(Vector3(-.23+t*.43,-.28+.12*t+.075*sin(t*PI),-.025-.14*t))
		flange_sizes.append(.006+sin(t*PI)*.048)
	_pipe(crown,"MottledShellSkirt",flange,flange_sizes,mid,light,.72)

func _pileus_lamellae(parent: Node3D, dark: Color, mid: Color, light: Color, morph:int) -> void:
	# One shallow mesh under the cap, not another array of parts to animate.
	var surface := SurfaceTool.new()
	surface.begin(Mesh.PRIMITIVE_TRIANGLES)
	for i in 15:
		var angle := TAU * float(i) / 15.0 + morph*.36
		var outer := .82 + .12*cos(i*1.86+morph)
		var inner := .112 + .022*sin(i*1.66)
		var rad := Vector2(cos(angle),sin(angle))
		var side := Vector2(-rad.y,rad.x)*(.009+.003*cos(i*2.3))
		var a := Vector3(rad.x*inner, -.086, rad.y*inner*.82)
		var b := Vector3(rad.x*.235, -.056, rad.y*.235*.78)
		var c := Vector3(rad.x*.355*outer, .025, rad.y*.337*outer*.82)
		var depth := .022+.008*sin(i*1.8)
		for outline:Vector3 in [
			a + Vector3(side.x,0,side.y), b - Vector3(0,depth,0), c + Vector3(side.x,0,side.y),
			c - Vector3(side.x,0,side.y), b - Vector3(0,depth,0), a - Vector3(side.x,0,side.y)
		]:
			surface.set_color(mid.lerp(dark,.43) if outline.y < -.064 else light.lerp(mid,.7))
			surface.add_vertex(outline)
	surface.generate_normals()
	var ribs := MeshInstance3D.new()
	ribs.name = &"PileusLamellae"
	ribs.mesh = surface.commit()
	ribs.material_override = _skin_material()
	parent.add_child(ribs)


func _attach_growth(parent: Node3D, path: String, label: StringName,
		at: Vector3, angle: Vector3, dim: Vector3) -> Node3D:
	if not ResourceLoader.exists(path):
		return null
	var pack := load(path) as PackedScene
	if pack == null:
		return null
	var growth := pack.instantiate() as Node3D
	if growth == null:
		return null
	growth.name = label
	growth.position = at
	growth.rotation = angle
	growth.scale = dim
	parent.add_child(growth)
	return growth


func _limb(actor: Node3D, label: StringName, side: float, floor_number: int,
		breadth: float, dark: Color, mid: Color, light: Color, working: bool) -> Node3D:
	var root := Node3D.new()
	root.name = label
	var y := [ .835, .90, .94 ][floor_number-1] as float
	var role:=String(actor.get_meta("role",""))
	if role in ["dice_dealer","card_dealer","croupier"]:y+=.18
	if working and role in ["dice_dealer","card_dealer"]:y+=.105
	# Lift the shoulder and the working tip above the opaque table edge.
	# The head cannot be the only sign that a visitor is facing a dealer.
	if role=="dice_dealer":y+=.16 if working else .11
	elif role=="croupier":y+=.30 if working else .13
	# The actual counter is 1.10 m high and the grille starts at 1.78 m.
	# Keep the clerk's working wrists in that public handover window.
	if role=="cashier":y+=.305 if working else .35
	# At the secondary counters a tray or ledger below the tabletop
	# disappeared together with its owner's hands in ordinary first person.
	if role=="tea_server":y+=.29 if working else .18
	elif role=="steward":y+=.26 if working else .17
	elif role=="curator" and not working:y+=.16
	root.position = Vector3(side*.165*breadth,y,.043)
	actor.add_child(root)
	var reach := [.33,.389,.355][floor_number-1] as float
	var tip := Vector3(side*(.087 if working else .13),.105 if working else -.28,reach if working else .19)
	if role=="cashier":
		tip=Vector3(side*(.192 if working else .15),.173 if working else .095,.475 if working else .367)
	if working and role == "croupier":tip += Vector3(side*.104,.072,0)
	if working and role in ["dice_dealer","card_dealer"]:
		# Lift one tool-bearing tendril above the table, sideways from the props.
		# Its anchored base, actor collision and interaction station stay fixed.
		tip += Vector3(side*.137,.091,0)
	if not working and role in ["tea_server","steward","curator"]:
		tip = Vector3(side*.257,.20,.35)
	elif not working and role=="mechanic":
		# Relax against the cabinet flank; do not raise a hand through its face.
		tip = Vector3(side*.225,-.045,.23)
	if not working and role in ["dice_dealer", "card_dealer", "croupier"]:
		# The visitor stands on the far side of an opaque table. The resting
		# hand, not just the tool, needs a place above the felt and off the bet.
		tip = Vector3(side*.267, [.17,.24,.19][floor_number-1], .34)
	var points: Array[Vector3] = [
		Vector3(-side*.053,0,-.082),Vector3(side*.094,.005,.03),Vector3(side*.146,-.08,.13),
		tip+Vector3(side*.054,-.059,-.084),tip]
	_pipe(root,"CreasedTendril",points,[.112,.109,.079,.052,.029],dark,mid,.86)
	var palm := Palms.build(floor_number, side, working, dark, mid, light, role)
	palm.position = tip
	root.add_child(palm)
	if working:
		var grip := Node3D.new()
		grip.name = &"WorkGripSocket"
		grip.position = tip
		root.add_child(grip)
	return root

func _profile(parent: Node3D, label: String, rings: Array, dark: Color,
		light: Color, warp: float, seed_value: float) -> void:
	var rows: Array[PackedVector3Array] = []
	var tints: Array[PackedColorArray] = []
	var i := 0
	for shape: Vector4 in rings:
		var v := PackedVector3Array()
		var colors := PackedColorArray()
		for j in SIDES:
			var a := TAU*float(j)/float(SIDES)
			var speed := 1.0 + warp*(sin(3.0*a+seed_value+i*.67)*.56
				+ cos(5.0*a+i*.26)*.47 + sin(8.0*a+seed_value)*.23)
			# Add fine structural furrows to velvet folds and mineral bedding to shell feet.
			if label == "LongitudinalMembrane":
				speed -= .035*pow(maxf(0.0,cos(5.0*a+seed_value)),2.0)
			elif label == "HewnAnchor":
				speed += .028*cos(i*2.55 + .60*sin(a*3.0))
			v.append(Vector3(shape.w+cos(a)*shape.x*speed,
				shape.y+sin(a*2.0+seed_value)*minf(.031,shape.x*.19),
				sin(a)*shape.z*speed))
			var base := lerpf(.09,.64,float(i)/float(rings.size()-1))
			var tint := base + .16*cos(a+seed_value) + .11*sin(5.0*a+i*.63) + .055*cos(11.0*a+float(i))
			if label == "LongitudinalMembrane":
				tint -= .09*maxf(0.0,cos(5.0*a+seed_value))
			elif label == "HewnAnchor":
				tint += .085*cos(i*2.55 + .60*sin(a*3.0))
			colors.append(dark.lerp(light,clampf(tint,0.0,.96)))
		rows.append(v)
		tints.append(colors)
		i += 1
	_skin(parent,label,rows,tints)

func _pipe(parent: Node3D, label: String, points: Array, sizes: Array,
		dark: Color, light: Color, depth: float) -> void:
	var rows: Array[PackedVector3Array] = []
	var tints: Array[PackedColorArray] = []
	for i in points.size():
		var p: Vector3 = points[i]
		var following: Vector3 = points[mini(points.size()-1,i+1)]
		var leading: Vector3 = points[maxi(0,i-1)]
		var tangent := (following-leading).normalized()
		var u := tangent.cross(Vector3.BACK).normalized()
		if u.length_squared()<.02:
			u = tangent.cross(Vector3.UP).normalized()
		var v := u.cross(tangent).normalized()
		var curve := PackedVector3Array()
		var colors := PackedColorArray()
		for j in SIDES:
			var a := TAU*float(j)/float(SIDES)
			curve.append(p+float(sizes[i])*(cos(a)*u+sin(a)*v*depth))
			var tint := .37 + .25*cos(a-.7) + .15*cos(float(i)*2.66 + .32*cos(a))
			colors.append(dark.lerp(light,clampf(tint,0.0,.92)))
		rows.append(curve)
		tints.append(colors)
	_skin(parent,label,rows,tints)

func _skin(parent: Node3D, label: String, rows: Array[PackedVector3Array], tints: Array[PackedColorArray]) -> void:
	var painter := SurfaceTool.new()
	painter.begin(Mesh.PRIMITIVE_TRIANGLES)
	painter.set_smooth_group(0)
	for i in range(rows.size()-1):
		for j in SIDES:
			var k := (j+1)%SIDES
			for ij: Vector2i in [Vector2i(i,j),Vector2i(i,k),Vector2i(i+1,k),
				Vector2i(i,j),Vector2i(i+1,k),Vector2i(i+1,j)]:
				painter.set_color(tints[ij.x][ij.y])
				painter.add_vertex(rows[ij.x][ij.y])
	painter.index()
	painter.generate_normals()
	var result := MeshInstance3D.new()
	result.name = StringName(label)
	result.mesh = painter.commit()
	result.material_override = _skin_material()
	parent.add_child(result)


static func _skin_material() -> StandardMaterial3D:
	if _tissue_material == null:
		_tissue_material = StandardMaterial3D.new()
		_tissue_material.vertex_color_use_as_albedo = true
		_tissue_material.vertex_color_is_srgb = true
		_tissue_material.roughness = .9
		_tissue_material.cull_mode = BaseMaterial3D.CULL_DISABLED
	return _tissue_material

# Each worker has two fitted meshes, not a swarm of free-floating accessories:
# cloth deforms with the trunk; small growths and crown ornaments turn with the crown.
func _workwear(body: Node3D, crown: Node3D, floor_number: int, morph: int, role: String) -> void:
	if _fitted_meshes.has(role):
		var cached:Array=_fitted_meshes[role]
		var vest:=MeshInstance3D.new()
		vest.name=StringName("WorkAttire_"+role)
		vest.mesh=cached[0]
		body.add_child(vest)
		var crest:=MeshInstance3D.new()
		crest.name=StringName("CrownSignature_"+role)
		crest.mesh=cached[1]
		crown.add_child(crest)
		return
	var cloth := PropKit.new()
	var top := PropKit.new()
	top.st.set_uv2(Vector2.ZERO)
	match floor_number:
		1:
			# Soft mushroom cap with cream patches following the slope, stitched
			# canvas and a differently cut uniform for each job, not shared recolors.
			# A little pale cap margin peeks through the ochre cuticle; the
			# bead eyes are part of the organic form, not a projected face.
			top.bead(Vector3(.011,.137,.305),Vector3(.191,.084,.067),"e4ca98",Basis(Vector3.FORWARD,.055))
			for sign_x:float in [-1.,1.]:
				var eye:=Vector3(.011+sign_x*.079,.148+sign_x*.004,.364)
				top.st.set_uv2(Vector2(eye.x,eye.y))
				top.bead(eye,Vector3(.022,.027,.014),"493b36")
				top.bead(eye+Vector3(-.005,.008,.013),Vector3(.006,.007,.004),"fff0cd")
				top.st.set_uv2(Vector2.ZERO)
			var spots := [
				[.03,.35,.16,.103],[-.14,.25,.18,.076],[.23,.26,.15,.061],
				[.28,.17,-.13,.069],[-.17,.23,-.18,.082],[.12,.35,-.15,.055]]
			for s: Array in spots:
				var sx:=float(s[0])
				var sz:=float(s[2])
				var at:=Vector3(sx,float(s[1]),sz)
				var outward:=Vector3((sx-.10)*2.7,1.,sz*3.0).normalized()
				top.bead(at,Vector3(float(s[3])*.95,.019,float(s[3])*.72),"f1ddb1",Basis(Quaternion(Vector3.UP,outward)))
			if morph==0:
				cloth.dice_waistcoat()
				top.dice_kerchief()
			elif morph==1:
				# Single stem of pressed leaf on the apron; patched cuff and
				# brass shop spectacles read at the service window's height.
				cloth.apron(.99,.49,.274,.31,1.08,"355750","ceaf7a",true)
				cloth.bead(Vector3(-.077,.960,.249),Vector3(.109,.045,.026),"ded0ac",Basis(Vector3.FORWARD,.36))
				cloth.bead(Vector3(.067,.960,.249),Vector3(.109,.045,.026),"ded0ac",Basis(Vector3.FORWARD,-.36))
				cloth.star(Vector3(.008,.904,.289),.047,"dcb075")
				cloth.block(Vector3(-.006,.683,.307),Vector3(.232,.104,.024),"875f47",Basis(Vector3.FORWARD,.04))
				cloth.block(Vector3(-.008,.694,.323),Vector3(.214,.076,.014),"a78059",Basis(Vector3.FORWARD,.04))
				cloth.stripe(Vector3(-.106,.72,.33),Vector3(.093,.728,.33),.016,"e7cc94")
				cloth.sprig(Vector3(-.10,.717,.25),.67,"a2b685")
				top.cashier_peak()
				top.cashier_spectacles()
			else:
				cloth.apron(.83,.38,.28,.30,.99,"496166","a3b8a5",false)
				cloth.stripe(Vector3(-.18,.78,.20),Vector3(.16,.51,.253),.050,"bf8b54")
				cloth.bead(Vector3(.152,.515,.264),Vector3(.082,.070,.035),"875c38")
				top.sprig(Vector3(.21,.27,.082),.62,"91af72")
		2:
			# Rounded velvet-moth feelers grow out of the bud. The cups and
			# cards remain the only things in the character's working hand.
			top.bead(Vector3(-.015,.48,.301),Vector3(.132,.098,.067),"e9c8b2")
			for sign_x:float in [-1.,1.]:
				var eye:=Vector3(-.015+sign_x*.060,.494,.359)
				top.st.set_uv2(Vector2(eye.x,eye.y))
				top.bead(eye,Vector3(.020,.024,.013),"593e48")
				top.bead(eye+Vector3(-.004,.007,.012),Vector3(.005,.006,.004),"ffe3cd")
				top.st.set_uv2(Vector2.ZERO)
			var crest_y:float=[.69,.62,.66][morph]
			var tips: Array=[Vector2(-.22,.23),Vector2(.215,.28)]
			for i in 2:
				var sign_x:float=[-1.,1.][i]
				var tip:Vector2=tips[i]
				var base:=Vector3(sign_x*.095,crest_y-.10,.024)
				var elbow:=base+Vector3(sign_x*.038,.17,0.)
				var finish:=Vector3(tip.x,crest_y+tip.y,.053)
				top.round_bar(base,elbow,.026,"bca08f")
				top.round_bar(elbow,finish,.021,"d5b99a")
				top.bead(finish,Vector3(.052,.095,.043),"eac9af",Basis(Vector3.FORWARD,sign_x*.80))
			if morph==0:
				cloth.apron(.95,.40,.29,.32,1.10,"603d53","cb9b87",false)
				cloth.bow(Vector3(0,1.03,.294),1.2,"ead9b6","a87163")
				top.bead(Vector3(-.21,.63,.12),Vector3(.040,.080,.032),"de8e96",Basis(Vector3.FORWARD,-.6))
			elif morph==1:
				cloth.apron(.94,.36,.30,.36,1.12,"8f625a","e4c7a7",true)
				cloth.fan_rosette(Vector3(-.02,.93,.329),.110,"e9d4b0","b88868")
				top.sprig(Vector3(.155,.55,.13),.55,"d9b18a")
			else:
				cloth.apron(.89,.46,.305,.33,.97,"704355","cf9c91",false)
				cloth.stripe(Vector3(-.175,.94,.22),Vector3(.17,.65,.275),.078,"c89c79")
				cloth.fan_rosette(Vector3(-.14,.94,.286),.085,"d79a9f","eac394")
		3:
			# Nautilus: a nonfacial, pearlescent peek of mantle and soft curled
			# palps. The nacre grows along the actual spiral rather than hovering.
			for i in 7:
				var f:float=.30+.085*i
				var a:float=-1.65+f*TAU*.93
				var r:float=.355-f*.251
				var p:=Vector3(cos(a)*r*1.16,sin(a)*r*1.25,-.085+f*.225+.045*sin(a))
				var tube:float=.024+pow(1.-f,1.36)*.204
				top.bead(p+Vector3(0,0,tube*.77),Vector3(.025,.026,.022)*(1.12-f*.35),"ecdaba")
			top.bead(Vector3(-.076,-.059,.154),Vector3(.158,.113,.111),"c3bcc8",Basis(Vector3.FORWARD,.15))
			for i in 2:
				var s:float=[-1.,1.][i]
				top.bead(Vector3(-.076+s*.120,-.095,.203),Vector3(.098,.041,.051),"ddc9bb",Basis(Vector3.FORWARD,s*.30))
				var stalk:=Vector3(-.076+s*.083,-.005,.209)
				top.bead(stalk,Vector3(.042,.054,.041),"d7c9c6",Basis(Vector3.FORWARD,s*.23))
				top.st.set_uv2(Vector2(stalk.x,stalk.y+.012))
				top.bead(stalk+Vector3(0,.012,.039),Vector3(.020,.024,.013),"49495d")
				top.bead(stalk+Vector3(-.004,.020,.050),Vector3(.005,.007,.005),"f5e9da")
				top.st.set_uv2(Vector2.ZERO)
			match morph:
				0:
					cloth.apron(.90,.45,.24,.28,1.0,"304c5b","b29a78",false)
					cloth.fan_rosette(Vector3(-.096,.94,.227),.118,"ece0c1","b09868")
					cloth.braid(Vector3(-.11,.88,.195),Vector3(.198,.78,.158),"cda978")
					top.sprig(Vector3(.064,.19,.019),.56,"bc9a67")
				1:
					cloth.apron(.96,.38,.23,.31,1.13,"4b5764","b7a181",true)
					cloth.bow(Vector3(0,.956,.263),1.1,"c1ab84","868499")
					cloth.braid(Vector3(-.14,.93,.237),Vector3(.195,.84,.16),"d4b989")
				2:
					cloth.apron(.89,.46,.24,.28,1.0,"4b4d65","a99eb3",false)
					cloth.stripe(Vector3(-.18,.93,.19),Vector3(.180,.62,.217),.062,"9e8882")
					cloth.star(Vector3(.091,.72,.278),.080,"e9cd92")
					top.sprig(Vector3(-.13,.20,.025),-.64,"cec1ad")
	var vest:=cloth.finish("WorkAttire_"+role)
	var crest:=top.finish("CrownSignature_"+role)
	crest.mesh=FaceArt.finish_eyes(crest.mesh,role)
	_fitted_meshes[role]=[vest.mesh,crest.mesh]
	body.add_child(vest)
	crown.add_child(crest)

func _equip(actor: Node3D, role: String, socket: Node3D) -> void:
	var tool := PropKit.new()
	var offset := Vector3(0,.027,.027)
	match role:
		"dice_dealer":
			# Rim, inner wall and recessed floor share the same moving mesh.
			# Origin lies in the grip so wrist rotation cannot throw it loose.
			offset=Vector3(0,.020,.014)
			tool.dice_cup()
		"cashier":
			# An open ledger (two gathering sections, leather spine and a
			# paper tab) stays attached to the hand. No UI graphic on the desk.
			offset=Vector3(0,.042,.033)
			tool.cashier_ledger()
		"mechanic":
			tool.bar(Vector3(-.025,-.01,-.03),Vector3(.055,.12,.11),.025,"a3a9a5")
			tool.bar(Vector3(.052,.118,.10),Vector3(.087,.144,.111),.023,"afb6af")
			tool.bar(Vector3(.087,.144,.111),Vector3(.080,.175,.147),.023,"afb6af")
			tool.bar(Vector3(.052,.118,.10),Vector3(.036,.140,.143),.023,"afb6af")
		"card_dealer":
			offset.y=.016
			for i in 3:
				var t:=Basis(Vector3.UP,deg_to_rad(-20.0+i*17.0))
				var c:=t*Vector3(0,.005*i,.048)
				tool.block(c,Vector3(.064,.005,.092),"faf1d8",t)
				tool.block(c+Vector3.UP*.0037,Vector3(.042,.003,.066),"784659",t)
				tool.block(c+Vector3.UP*.006,Vector3(.021,.002,.021),"dfc89b",t.rotated(Vector3.UP,PI/4.0))
		"tea_server":
			offset=Vector3(0,.015,.04)
			tool.disc(Vector3.ZERO,.187,.018,"a38156")
			tool.disc(Vector3.UP*.011,.174,.008,"5b4038")
			for x:float in [-.070,.064]:
				tool.disc(Vector3(x,.020,.017),.052,.009,"e8d6ac")
				tool.frustum(Vector3(x,.051,.017),.028,.039,.057,"f2e6ca")
				tool.disc(Vector3(x,.080,.017),.032,.004,"915d3c")
				tool.bar(Vector3(x+.034,.062,.017),Vector3(x+.055,.067,.017),.010,"eee0bd")
				tool.bar(Vector3(x+.055,.067,.017),Vector3(x+.049,.045,.017),.009,"eee0bd")
				tool.bar(Vector3(x+.049,.045,.017),Vector3(x+.033,.044,.017),.009,"eee0bd")
		"usher":
			tool.ledger("825368",true)
		"croupier":
			# Light brass V-tip rake, with the butt behind the hand and tip over the felt.
			tool.bar(Vector3(.025,-.03,-.10),Vector3(-.17,.028,.58),.018,"b99b70")
			tool.bar(Vector3(-.17,.028,.58),Vector3(-.22,.028,.63),.016,"745e46")
			tool.bar(Vector3(-.17,.028,.58),Vector3(-.14,.028,.65),.016,"745e46")
		"steward":
			tool.ledger("364a65",true)
		"curator":
			tool.bar(Vector3(0,0,-.05),Vector3(-.06,.08,.24),.015,"926a43")
			tool.bar(Vector3(-.06,.08,.24),Vector3(-.071,.091,.28),.012,"dfbf8c")
	var working := tool.finish("WorkProp_"+role)
	actor.add_child(working)
	# Grab pose is already present in the detached scene, then follows the
	# tendon each frame: artifacts remain level even under an easing gesture.
	working.position = socket.get_parent().transform * socket.position + offset
	_held.append({"actor":actor,"socket":socket,"prop":working,"offset":offset,
		"ledger_support":socket.get_parent().get_node("TaskPalm") if role=="cashier" else null})

func _process(_delta: float) -> void:
	if not is_visible_in_tree():
		return
	for link in _held:
		var actor: Node3D = link.actor
		var hand: Node3D = link.socket
		var object: MeshInstance3D = link.prop
		object.position = actor.to_local(hand.global_position)+Vector3(link.offset)
		# The clerk keeps the open book level. Its lower wrist compensates
		# for the forearm swing like a waiter balancing a tray; the hand heel
		# stays at the joint and the fingertips stay UNDER the printed page.
		var support := link.ledger_support as MeshInstance3D
		if support != null:
			support.basis = (hand.get_parent() as Node3D).basis.inverse()

class PropKit:
	static var _unit_bead:SphereMesh
	var st:=SurfaceTool.new()

	func _init() -> void:
		st.begin(Mesh.PRIMITIVE_TRIANGLES)

	func solid(mesh:PrimitiveMesh,p:Vector3,dim:Vector3,ink:String,basis:=Basis.IDENTITY) -> void:
		var arrays:=mesh.get_mesh_arrays()
		var v:PackedVector3Array=arrays[Mesh.ARRAY_VERTEX]
		var n:PackedVector3Array=arrays[Mesh.ARRAY_NORMAL]
		var index:PackedInt32Array=arrays[Mesh.ARRAY_INDEX]
		var m:=basis.scaled_local(dim)
		var normal:=m.inverse().transposed()
		var color:=Color(ink)
		for j in index:
			st.set_color(color)
			st.set_normal((normal*n[j]).normalized())
			st.add_vertex(m*v[j]+p)

	func block(p:Vector3,dim:Vector3,c:String,b:=Basis.IDENTITY) -> void:
		var cube:=BoxMesh.new()
		cube.size=Vector3.ONE
		solid(cube,p,dim,c,b)

	func frustum(p:Vector3,bottom:float,top:float,h:float,c:String) -> void:
		var cyl:=CylinderMesh.new()
		cyl.radial_segments=16
		cyl.rings=0
		cyl.bottom_radius=bottom
		cyl.top_radius=top
		cyl.height=h
		solid(cyl,p,Vector3.ONE,c)

	func disc(p:Vector3,r:float,h:float,c:String) -> void:
		frustum(p,r,r,h,c)

	func bar(p:Vector3,q:Vector3,w:float,c:String) -> void:
		var axis:=q-p
		if axis.length()<.001:return
		var b:=Basis(Quaternion(Vector3.UP,axis.normalized()))
		block((p+q)*.5,Vector3(w,axis.length(),w),c,b)


	# Semi-ellipsoids, hemmed cloth, handmade fittings and ribbons are baked
	# with the rest of their pivot into one indexed draw surface.
	func bead(p:Vector3,r:Vector3,c:String,b:=Basis.IDENTITY) -> void:
		if _unit_bead==null:
			_unit_bead=SphereMesh.new()
			_unit_bead.radius=1.
			_unit_bead.height=2.
			_unit_bead.radial_segments=12
			_unit_bead.rings=5
		solid(_unit_bead,p,r,c,b)

	func round_bar(a:Vector3,b:Vector3,r:float,c:String) -> void:
		var axis:=b-a
		if axis.length()<.001:return
		var dir:=Basis(Quaternion(Vector3.UP,axis.normalized()))
		bead((a+b)*.5,Vector3(r,axis.length()*.54,r),c,dir)

	func stripe(a:Vector3,b:Vector3,width:float,c:String) -> void:
		var delta:=b-a
		var by:=delta.normalized()
		var bx:=by.cross(Vector3.BACK).normalized()
		var bz:=bx.cross(by).normalized()
		block((a+b)*.5,Vector3(width,delta.length(),.018),c,Basis(bx,by,bz))

	func bow(p:Vector3,k:float,c:String,button:String) -> void:
		for i in 2:
			var s:=float(2*i-1)
			var r:=Basis(Vector3.FORWARD,s*.37)
			bead(p+Vector3(s*.064,.012,.006)*k,Vector3(.078,.049,.025)*k,c,r)
			stripe(p+Vector3(s*.016,-.003,0)*k,p+Vector3(s*.041,-.072,0)*k,.035*k,c)
		bead(p+Vector3(0,0,.02)*k,Vector3(.038,.035,.022)*k,button)

	func sprig(p:Vector3,tilt:float,c:String) -> void:
		var b:=Basis(Vector3.FORWARD,tilt)
		round_bar(p,p+b*Vector3(.018,.19,0),.009,c)
		for i in 4:
			var s:=float(2*(i%2)-1)
			bead(p+b*Vector3(s*.030,.047+i*.034,0),Vector3(.027,.056,.013),c,b*Basis(Vector3.FORWARD,s*.72))

	func fan_rosette(p:Vector3,r:float,c:String,center:String) -> void:
		for i in 6:
			var angle:=TAU*i/6.
			var dir:=Vector3(sin(angle),cos(angle),0)
			bead(p+dir*r*.48,Vector3(r*.31,r*.52,r*.17),c,Basis(Vector3.FORWARD,angle))
		bead(p+Vector3(0,0,r*.18),Vector3(r*.35,r*.35,r*.21),center)

	func braid(a:Vector3,b:Vector3,c:String) -> void:
		var last:=a
		for i in range(1,8):
			var t:=float(i)/7.
			var p:=a.lerp(b,t)+Vector3(0,-.072*sin(PI*t),.072*sin(PI*t))
			round_bar(last,p,.010,c)
			last=p

	func star(p:Vector3,r:float,c:String) -> void:
		for i in 4:
			var angle:=i*PI/4.
			bead(p,Vector3(r*.15,r*(.68 if i%2 else 1.),r*.16),c,Basis(Vector3.FORWARD,angle))

	func apron(upper:float,lower:float,depth:float,radius:float,spread:float,base:String,trim:String,pocket:bool) -> void:
		# Wrap the front contour instead of treating the uniform like a flat sticker.
		# Normals point outward; Godot front faces wind clockwise.
		var rows:Array[PackedVector3Array]=[]
		var count:=10
		for j in 4:
			var row:=PackedVector3Array()
			var f:=float(j)/3.
			for i in count+1:
				var t:=float(i)/count
				var a:float=(t*2.-1.)*(spread+.15*f)
				var hem:=.027*(1.-cos(a))+.010*cos(t*TAU*3.)*f
				row.append(Vector3(sin(a)*(radius+.012*f),lerpf(upper,lower,f)+hem,
					(depth+.016*sin(f*PI))*cos(a)+.014*cos(a*7.)*f))
			rows.append(row)
		for j in 3:
			for i in count:
				for v:Vector2i in [Vector2i(j,i),Vector2i(j,i+1),Vector2i(j+1,i+1),
					Vector2i(j,i),Vector2i(j+1,i+1),Vector2i(j+1,i)]:
					var loc:=rows[v.x][v.y]
					st.set_color(Color(base).lightened(.044 if v.y%3==0 else .0))
					st.set_normal(Vector3(loc.x,.025,loc.z).normalized())
					st.add_vertex(loc)
		for i in count:
			bar(rows[3][i],rows[3][i+1],.014,trim)
			if i in [1,2,7,8]:
				bar(rows[0][i],rows[0][i+1],.017,trim)
		if pocket:
			var z:float=depth+.041
			block(Vector3(0,lerpf(lower,upper,.38),z),Vector3(.139,.071,.018),trim)
			block(Vector3(0,lerpf(lower,upper,.38)+.008,z+.008),Vector3(.126,.047,.013),base)

	# 1F dice dealer: a short, open waistcoat on the mushroom stock.
	# Split contours and the turned-back lapels show even above the table;
	# the shirt is an inset, not another apron or a text badge.
	func dice_waistcoat() -> void:
		bead(Vector3(.01,.816,.233),Vector3(.144,.161,.048),"ead3a0")
		for side:float in [-1.,1.]:
			for j in 4:
				var inner:float=[.08,.31,.15,.04,.19][j]
				var inner_next:float=[.08,.31,.15,.04,.19][j+1]
				var y:float=[.413,.514,.672,.789,.943][j]
				var y_next:float=[.413,.514,.672,.789,.943][j+1]
				var edge:float=[1.36,1.47,1.48,1.55,1.04][j]
				var edge_next:float=[1.36,1.47,1.48,1.55,1.04][j+1]
				for i in 6:
					var corners:=PackedVector3Array()
					for pos:Vector2i in [Vector2i(i,0),Vector2i(i+1,0),Vector2i(i+1,1),Vector2i(i,1)]:
						var a:float=side*lerpf(inner if pos.y==0 else inner_next,edge if pos.y==0 else edge_next,float(pos.x)/6.)
						var h:float=y if pos.y==0 else y_next
						var radius:float=lerpf(.267,.329,smoothstep(.42,.83,h))
						var v:=Vector3(.013+radius*sin(a),h+.017*sin(absf(a)),(.284+.014*sin(h*PI))*cos(a))
						corners.append(v)
					var winding:Array=[0,2,1,0,3,2] if side>0. else [0,1,2,0,2,3]
					for k:int in winding:
						var point:=corners[k]
						st.set_color(Color("3a6257").lightened(.032 if i%3==0 else .0))
						st.set_normal(Vector3(point.x,.035,point.z).normalized())
						st.add_vertex(point)
					if i==0:
						if j>1:bar(corners[0],corners[3],.017,"c7b586")
			var lapel:=Vector3(side*.147,.900,.253)
			bead(lapel,Vector3(.044,.119,.020),"82967c",Basis(Vector3.FORWARD,-side*.53))
		for b in 2:
			bead(Vector3(.025,.724+b*.060,.300),Vector3(.012,.012,.007),"be9964")

	# A single folded work kerchief, tied at the left of the cap. The
	# hanging tails break the silhouette without adding another hat/face.
	func dice_kerchief() -> void:
		var prev:=Vector3.ZERO
		for i in 21:
			var a:=TAU*float(i)/20.
			var point:=Vector3(.054+.316*cos(a),.259-.046*cos(a),.275*sin(a))
			if i>0:bar(prev,point,.036,"796151")
			prev=point
		var knot:=Vector3(-.258,.291,.099)
		bead(knot,Vector3(.070,.061,.048),"d6aa76",Basis(Vector3.FORWARD,.30))
		bead(knot+Vector3(-.060,-.037,.005),Vector3(.034,.096,.019),"ad7957",Basis(Vector3.FORWARD,.68))
		bead(knot+Vector3(-.056,.045,-.005),Vector3(.031,.084,.018),"e1ba82",Basis(Vector3.FORWARD,-.91))

	# Continuous turned profile: outer foot, belly, lip, inner wall and
	# inset floor. Open at the rim from every viewing angle. The broad
	# continuous band avoids shimmering scores or fake die pips.
	func dice_cup() -> void:
		var radial:=20
		# Match a wooden shaker rather than a bowl. The stage prop is scaled
		# to the creature's hand, not the size of a human table accessory.
		var width:=.90
		var height:=1.25
		# (radius, height); both bottom faces meet their own ring exactly.
		var section:Array[Vector2]=[Vector2(.065,-.041),Vector2(.078,-.034),
			Vector2(.083,-.018),Vector2(.082,-.011),Vector2(.091,.068),
			Vector2(.103,.109),Vector2(.104,.122),Vector2(.098,.129),
			Vector2(.087,.129),Vector2(.082,.121),Vector2(.080,.107),
			Vector2(.064,-.012)]
		var swatches:Array[String]=["714b39","bc9665","8f6244","95684a","b38759",
			"76563f","d3ad73","e2bd82","b18c61","795b43","58443a"]
		for band in section.size()-1:
			var lo:=section[band]
			var hi:=section[band+1]
			for i in radial:
				var shade:=Color(swatches[band])
				if band in [3,4]:shade=shade.lightened(.032+.025*cos(float(i)*2.13))
				for ij:Vector2i in [Vector2i(i,0),Vector2i(i+1,0),Vector2i(i+1,1),
					Vector2i(i,0),Vector2i(i+1,1),Vector2i(i,1)]:
					var theta:=TAU*float(ij.x%radial)/float(radial)
					var ring:=lo if ij.y==0 else hi
					var dir:=Vector2(cos(theta),sin(theta))
					var face:=Vector3((hi.y-lo.y)*height*dir.x,(lo.x-hi.x)*width,(hi.y-lo.y)*height*dir.y).normalized()
					st.set_color(shade)
					st.set_normal(face)
					st.add_vertex(Vector3(dir.x*ring.x*width,ring.y*height,dir.y*ring.x*width))
		for cap in 2:
			var ring:=section[0] if cap==0 else section[section.size()-1]
			var center:=Vector3.UP*ring.y*height
			var normal:=Vector3.DOWN if cap==0 else Vector3.UP
			var tint:=Color("714b39" if cap==0 else "514338")
			for i in radial:
				st.set_color(tint)
				st.set_normal(normal)
				st.add_vertex(center)
				for n:int in ([i+1,i] if cap==0 else [i,i+1]):
					var a:=TAU*float(n%radial)/float(radial)
					st.set_color(tint)
					st.set_normal(normal)
					st.add_vertex(center+Vector3(cos(a),0,sin(a))*ring.x*width)

	func cashier_peak() -> void:
		# Fitted 1920s clerk cap; its round crown is a sewn section,
		# brim mates with the existing mushroom swelling instead of hovering.
		var turn:=Basis(Vector3.FORWARD,-.11)
		bead(Vector3(.08,.364,.010),Vector3(.271,.109,.260),"405d54",turn)
		bead(Vector3(.080,.324,.063),Vector3(.276,.041,.256),"9b865e",turn)
		bead(Vector3(.05,.316,.226),Vector3(.236,.023,.133),"35524e",turn)
		round_bar(Vector3(-.150,.342,.158),Vector3(-.261,.464,.156),.011,"b4a06d")
		round_bar(Vector3(-.261,.464,.156),Vector3(-.291,.489,.157),.011,"e8c7a1")
		bead(Vector3(.203,.345,.259),Vector3(.041,.038,.020),"c9ac75")

	func cashier_spectacles() -> void:
		# Small rounded half-rims and a bridge with eye highlights unobscured.
		# Using plain geometry keeps the cap, attire and lenses one surface.
		for side:float in [-1.,1.]:
			var center:=Vector3(.011+side*.079,.134,.377)
			var previous:=center+Vector3(-.052,.01,0)
			for j in range(1,9):
				var theta:=PI+float(j)/8.*PI
				var next:=center+Vector3(.052*cos(theta),.01+.038*sin(theta),0)
				bar(previous,next,.007,"896745")
				previous=next
			bar(center+Vector3(.052*side,.01,0),center+Vector3(.080*side,.027,-.039),.007,"896745")
		round_bar(Vector3(-.016,.145,.378),Vector3(.038,.145,.378),.006,"b0875d")

	func cashier_ledger() -> void:
		var tilt:=Basis(Vector3.RIGHT,deg_to_rad(44.))
		var origin:=Vector3(0,.045,.022)
		for side:float in [-1.,1.]:
			var leaf:=tilt*Basis(Vector3.FORWARD,-side*.11)
			var at:=origin+tilt*Vector3(side*.067,0,0)
			block(at,Vector3(.145,.014,.183),"485e55",leaf)
			block(at+leaf*Vector3(0,.009,0),Vector3(.129,.009,.165),"eee1bf",leaf)
			for n in 4:
				block(at+leaf*Vector3(-side*.005,.015,-.048+n*.028),
					Vector3(.084,.003,.004),"a08c70",leaf)
			if side>0.:
				block(at+leaf*Vector3(.031,.012,.087),Vector3(.021,.007,.046),"b76659",leaf)
		bar(origin+tilt*Vector3(0,.010,-.089),origin+tilt*Vector3(0,.010,.089),.009,"b69a68")
		block(origin+tilt*Vector3(-.053,.019,-.045),Vector3(.087,.006,.065),"92a68b",tilt*Basis(Vector3.UP,-.19))

	func ledger(cover:String, tall:bool) -> void:
		var basis:=Basis(Vector3.RIGHT,deg_to_rad(56.0 if tall else 28.0))
		var origin:=Vector3(0,.035,.032)
		block(origin,Vector3(.154,.016,.208),cover,basis)
		block(origin+basis*Vector3(.004,.011,.001),Vector3(.139,.009,.191),"efe3c9",basis)
		block(origin+basis*Vector3(-.057,.017,.002),Vector3(.009,.004,.188),"bf9a68",basis)
		for j in 4:
			block(origin+basis*Vector3(.012,.018,-.056+j*.026),Vector3(.082-j*.008,.0025,.004),"958878",basis)

	func finish(label: String) -> MeshInstance3D:
		st.index()
		var mesh:=st.commit()
		var mat:=StandardMaterial3D.new()
		mat.vertex_color_use_as_albedo=true
		mat.vertex_color_is_srgb=true
		mat.roughness=.78
		mesh.surface_set_material(0,mat)
		var out:=MeshInstance3D.new()
		out.name=StringName(label)
		out.mesh=mesh
		return out
