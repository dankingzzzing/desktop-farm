extends Node3D
## World-space lift concierge, not an access checker. One immutable surface for
## the whole bullfrog and its fitted uniform, no extra lights or collision wall.
const StaffModels := preload("res://scripts/casino_staff.gd")
const STATION := Vector3(12.14, 0, 8.57)
const FACING := -53.0
const COATS := ["364b48", "503e4a", "384754"]
static var _uniform_meshes: Dictionary = {}
var _figure: MeshInstance3D
var _response: Tween

func build(floor_number: int) -> Node3D:
	name = &"CasinoGatekeeper"
	position = STATION
	rotation_degrees.y = FACING
	set_meta(&"role", "lift_concierge")
	var level := clampi(floor_number, 1, 3)
	_figure = MeshInstance3D.new()
	_figure.name = &"BullfrogConcierge"
	if not _uniform_meshes.has(level):
		_uniform_meshes[level] = _bake_uniform(level)
	_figure.mesh = _uniform_meshes[level]
	add_child(_figure)

	var anchor := Marker3D.new()
	anchor.name = &"TalkAnchor"
	anchor.position = Vector3(0, 2.04, .04)
	add_child(anchor)

	# Only the person has a footprint. Neither this capsule nor a denial
	# creates a barrier in the public foyer or occupies the lift landing.
	var body := StaticBody3D.new()
	body.name = &"GatekeeperFootprint"
	var shape := CollisionShape3D.new()
	var capsule := CapsuleShape3D.new()
	capsule.radius = .48
	capsule.height = 1.66
	shape.shape = capsule
	shape.position = Vector3(0, .83, -.05)
	body.add_child(shape)
	add_child(body)
	return self

func _bake_uniform(level: int) -> ArrayMesh:
	var kit := StaffModels.PropKit.new()
	var coat: String = COATS[level-1]
	var leaf := "81976d"
	var skin := "9aab7b"
	var moss := "718663"
	var throat := "d0bf90"
	var ivory := "e8dbb8"
	var seam := "b89965"
	var cuff := "d6c49c"

	# A genuinely squat, four-footed silhouette, not a large head on a human
	# torso. Planted haunches project backwards; thick forearms point forwards.
	for side: float in [-1., 1.]:
		var turn := Basis(Vector3.UP, side*.18)
		kit.bead(Vector3(side*.46,.40,-.16), Vector3(.365,.36,.43), moss, turn)
		kit.bead(Vector3(side*.51,.136,-.049),Vector3(.285,.124,.315),leaf,turn)
		for toe in 3:
			var along := float(toe-1)
			kit.bead(Vector3(side*(.519+along*.120),.092,.16+.07*(1.-absf(along))),
				Vector3(.080,.064,.142), skin, Basis(Vector3.UP,side*along*.28))
	kit.bead(Vector3(0,.63,-.107),Vector3(.578,.657,.468),moss)
	kit.bead(Vector3(0,.775,.013),Vector3(.58,.53,.423),coat)
	# Cream placket, overlapping cloth lapels, little woven buttons.
	kit.bead(Vector3(0,.78,.359),Vector3(.199,.374,.100),ivory)
	for s: float in [-1.,1.]:
		kit.stripe(Vector3(s*.326,1.075,.338),Vector3(s*.078,.712,.452),.094,coat)
		kit.stripe(Vector3(s*.277,1.045,.366),Vector3(s*.080,.755,.464),.021,seam)
	for j in 3:
		kit.bead(Vector3(.012,.671-j*.085,.454-j*.019),Vector3(.022,.022,.014),seam)
	kit.bow(Vector3(0,1.018,.438),1.34,"895d55","c7a471")
	kit.braid(Vector3(-.324,.873,.326),Vector3(-.11,.792,.443),seam)

	# Large rounded upper arms and two blunt, webbed forepaws. Arms are bent
	# across the front apron, with the open paws visible from the lobby.
	var arms := [StaffModels.PropKit.new(), StaffModels.PropKit.new()]
	for s: float in [-1.,1.]:
		var arm: StaffModels.PropKit = arms[0 if s>0. else 1]
		arm.bead(Vector3(s*.493,.906,.042),Vector3(.265,.306,.304),coat,
			Basis(Vector3.FORWARD,s*.23))
		arm.bead(Vector3(s*.516,.740,.252),Vector3(.219,.226,.208),coat)
		arm.bead(Vector3(s*.456,.651,.357),Vector3(.172,.149,.120),cuff,
			Basis(Vector3.FORWARD,s*.40))
		arm.bead(Vector3(s*.368,.642,.448),Vector3(.175,.127,.133),leaf,
			Basis(Vector3.FORWARD,s*.32))
		for j in 3:
			var f := float(j-1)
			arm.bead(Vector3(s*(.298+f*.057),.636+f*.028,.540-absf(f)*.015),
				Vector3(.055,.058,.074),skin)

	# Broad throat, wide continuous snout and perched gold eyes. The top lids,
	# horizontal pupils and tympanum are modeled in relief on each side.
	kit.bead(Vector3(0,1.125,.111),Vector3(.501,.284,.324),throat)
	kit.bead(Vector3(0,1.338,.059),Vector3(.591,.295,.356),leaf)
	kit.bead(Vector3(0,1.302,.300),Vector3(.489,.174,.282),skin)
	kit.bead(Vector3(0,1.204,.362),Vector3(.377,.114,.167),throat)
	for s: float in [-1.,1.]:
		kit.bead(Vector3(s*.392,1.467,.188),Vector3(.184,.176,.167),moss)
		kit.bead(Vector3(s*.385,1.479,.299),Vector3(.136,.114,.075),"cab47e")
		kit.bead(Vector3(s*.384,1.480,.363),Vector3(.070,.032,.018),"393f39")
		kit.bead(Vector3(s*.367,1.496,.378),Vector3(.014,.012,.007),"f6dfad")
		kit.bead(Vector3(s*.378,1.559,.283),Vector3(.156,.071,.091),leaf,
			Basis(Vector3.FORWARD,s*.13))
		kit.bead(Vector3(s*.207,1.384,.495),Vector3(.025,.015,.018),"6e775d")
		kit.bead(Vector3(s*.503,1.323,.233),Vector3(.055,.095,.079),"a3a77b")
		for i in 3:
			var f:=float(i)
			kit.bead(Vector3(s*(.453+f*.043),1.355-f*.035,.322-f*.039),
				Vector3(.025,.019,.016),"bec096")
	# Peaked fabric cap with a sewn band (no police markings); its brim
	# leaves the eyes visible. An actual keyhole pin identifies this position.
	var tilt := Basis(Vector3.FORWARD,-.085)
	kit.bead(Vector3(-.035,1.583,-.052),Vector3(.365,.102,.308),coat,tilt)
	kit.bead(Vector3(-.047,1.650,-.098),Vector3(.396,.133,.315),coat,tilt)
	kit.bead(Vector3(-.012,1.597,.194),Vector3(.335,.040,.215),"4b5149",tilt)
	kit.bead(Vector3(-.050,1.666,.194),Vector3(.061,.067,.021),seam)
	kit.bead(Vector3(-.050,1.679,.212),Vector3(.016,.020,.008),coat)
	kit.block(Vector3(-.050,1.659,.215),Vector3(.015,.030,.006),coat)
	# Concierge's badge and folded membership folio are physical details.
	kit.bead(Vector3(.347,.949,.352),Vector3(.076,.079,.023),seam)
	kit.bead(Vector3(.347,.955,.375),Vector3(.046,.047,.012),ivory)
	kit.bead(Vector3(.347,.967,.389),Vector3(.013,.016,.005),coat)
	kit.block(Vector3(.347,.948,.388),Vector3(.011,.022,.007),coat)
	kit.block(Vector3(.318,.765,.362),Vector3(.159,.109,.022),coat,Basis(Vector3.FORWARD,.10))
	kit.stripe(Vector3(.258,.823,.385),Vector3(.369,.812,.385),.016,seam)
	return _merge_and_pose([kit,arms[0],arms[1]])

# Bake both forepaws into the same surface with true vertex/normal morphs;
# one renderer group even at the busiest arcade. This runs only once per
# floor uniform, works in Compatibility as well as Vulkan, and does not move
# the guard's StaticBody. No shader magic or overlay is required.
func _merge_and_pose(parts: Array) -> ArrayMesh:
	var vertices:=PackedVector3Array()
	var normals:=PackedVector3Array()
	var colors:=PackedColorArray()
	var indices:=PackedInt32Array()
	var stop_vertices:=PackedVector3Array()
	var stop_normals:=PackedVector3Array()
	var bow_vertices:=PackedVector3Array()
	var bow_normals:=PackedVector3Array()
	var fabric: Material
	for group in parts.size():
		var temporary: MeshInstance3D=parts[group].finish("BakedPart")
		var mesh:=temporary.mesh as ArrayMesh
		if fabric==null:fabric=mesh.surface_get_material(0)
		var arrays:=mesh.surface_get_arrays(0)
		var source: PackedVector3Array=arrays[Mesh.ARRAY_VERTEX]
		var dirs: PackedVector3Array=arrays[Mesh.ARRAY_NORMAL]
		var ink: PackedColorArray=arrays[Mesh.ARRAY_COLOR]
		var faces: PackedInt32Array=arrays[Mesh.ARRAY_INDEX]
		var start:=vertices.size()
		vertices.append_array(source)
		normals.append_array(dirs)
		colors.append_array(ink)
		for k in faces:indices.append(start+k)
		for j in source.size():
			var point:=source[j]
			var normal:=dirs[j]
			var blocked:=point
			var waved:=point
			var bn:=normal
			var wn:=normal
			if group==1:
				var pivot:=Vector3(.493,.915,.044)
				var stretch:=smoothstep(.10,.52,point.z)
				var twist:=Basis(Vector3.RIGHT,-.57)*Basis(Vector3.UP,-.36)
				blocked=pivot+twist*(point-pivot)+Vector3(-.014,.018,.235)*stretch
				bn=twist*normal
			elif group==2:
				var pivot:=Vector3(-.493,.915,.044)
				var stretch:=smoothstep(.11,.50,point.z)
				var twist:=Basis(Vector3.UP,-.99)*Basis(Vector3.RIGHT,-.36)
				waved=pivot+twist*(point-pivot)+Vector3(-.11,.030,0)*stretch
				wn=twist*normal
			stop_vertices.append(blocked)
			bow_vertices.append(waved)
			stop_normals.append(bn.normalized())
			bow_normals.append(wn.normalized())
		temporary.free()
	var base: Array=[]
	base.resize(Mesh.ARRAY_MAX)
	base[Mesh.ARRAY_VERTEX]=vertices
	base[Mesh.ARRAY_NORMAL]=normals
	base[Mesh.ARRAY_COLOR]=colors
	base[Mesh.ARRAY_INDEX]=indices
	var stop: Array=[]
	var beckon: Array=[]
	stop.resize(Mesh.ARRAY_MAX)
	beckon.resize(Mesh.ARRAY_MAX)
	stop[Mesh.ARRAY_VERTEX]=stop_vertices
	stop[Mesh.ARRAY_NORMAL]=stop_normals
	beckon[Mesh.ARRAY_VERTEX]=bow_vertices
	beckon[Mesh.ARRAY_NORMAL]=bow_normals
	var targets: Array[Array]=[stop,beckon]
	var result:=ArrayMesh.new()
	result.add_blend_shape(&"BlockWithPaw")
	result.add_blend_shape(&"SweepAside")
	result.blend_shape_mode=Mesh.BLEND_SHAPE_MODE_NORMALIZED
	result.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,base,targets)
	result.surface_set_material(0,fabric)
	return result

## Denied: a broad forepaw comes out, holds, settles (0.57 s).
## Welcome: the opposite paw sweeps aside and the whole animal bows (0.63 s).
## The rendered reaction cannot grant entry, spend money, or capture input.
func react(denied: bool) -> void:
	if not is_inside_tree() or not is_instance_valid(_figure):return
	if _response and _response.is_valid():_response.kill()
	var start:=Vector2(_figure.get_blend_shape_value(0),_figure.get_blend_shape_value(1))
	var peak:=Vector2(1.,0.) if denied else Vector2(0.,1.)
	_response=create_tween().set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	_response.tween_method(_pose,start,peak,.16 if denied else .21)
	_response.tween_interval(.15 if denied else .14)
	_response.tween_method(_pose,peak,Vector2.ZERO,.26 if denied else .28)

func _pose(weight:Vector2) -> void:
	_figure.set_blend_shape_value(0,weight.x)
	_figure.set_blend_shape_value(1,weight.y)
	_figure.rotation=Vector3(.155*weight.y,-.052*weight.x,-.028*weight.y)
	_figure.position.y=-.055*weight.y
