extends "res://scripts/casino_salon_hardware.gd"
## Saucer lips, a china service bell, counter and server's spoon use the original tea table.
## Only accepts the two recorded seats after terminal paid replay, never the
## hidden observation coordinates or swap list. Cups are still identical.
const TAG := &"casino_cup_action"
const LANES := ["left","middle","right"]
var _rail: Node3D
var _inlays: Dictionary = {}
var _studs: Dictionary = {}
var _legends: Dictionary = {}
var _choice := ""
var _stake := 0
var _can_reveal := false
var _busy := false
var _available := true
var _focus := ""
var _phase := "idle"
var _plunger: Node3D
var _hammer: Node3D
var _spoon: Node3D
var _selection_engraving: Label3D
var _mechanism_tweens: Dictionary = {}
var _receipt_tokens: Array[Node3D] = []
var _receipt_flowers: Array[Node3D] = []
var _receipt_selected := -1
var _receipt_found := -1

func build() -> Node3D:
	if _rail:return self
	name = "CupControls"
	for i in LANES.size():
		_saucer(i)
		_cup_receipt_mount(i)
	_rail = group(self,"TeaService",Vector3(0,-.138,.862))
	_rail.rotation.x = .72
	# Drop the desk fittings onto a tilted front shelf, below the sightline to all three rims.
	for x: float in [-.49,.49]:
		slab(self,"ApronBracket",Vector3(x,-.153,.755),Vector3(.055,.064,.23),finish("805e48"))
	slab(_rail,"TeaServiceShelf",Vector3(0,-.029,0),Vector3(1.38,.036,.249),finish("664a42"))
	# Three separate place settings, rather than a bank of colored push buttons.
	_bell()
	_selection_guide()
	_counter()
	_server()
	_refresh()
	return self

func _saucer(i: int) -> void:
	var a: String = LANES[i]
	var cx := (i-1)*.67
	var cup := group(self,"Coaster_"+a,Vector3(cx,.033,.03))
	# Original saucer edge radius is .285 and the ceramic base .241. Extend its
	# near arc only, leaving the identical real cup and moving flower unaltered.
	arc(cup,"BoundSaucerEdge",.254,.365,-.76,.76,.0,finish("bb9469",.4))
	var mover := key(cup,TAG,a,Vector3(0,.009,.307),Vector3(.357,.052,.107))
	# Arc mesh rotates around the CUP centre, while the physical button travels locally.
	var arc_pivot := group(mover,"Crescent",Vector3(0,-.005,-.307))
	_inlays[a] = arc(arc_pivot,"GlazedThumbLip",.263,.356,-.71,.71,.004,finish("46576a"))
	var caption: String = ["左盏","中盏","右盏"][i]
	_legends[a] = legend(mover,"CoasterLegend",Vector3(0,.012,-.001),caption,.040)
	_studs[a] = disc(mover,"ReservationBead",Vector3(.101,.014,-.005),.015,.017,finish("ebc785",.4),12)
	# The visible cup itself is also a target. Static seats remain stable while the
	# observation animation runs; Visit locks choice during that animation.
	var pick := StaticBody3D.new()
	pick.name = "CupSilhouettePick"
	pick.collision_layer = PICK_LAYER
	pick.collision_mask = 0
	pick.set_meta(TAG,a)
	pick.position.y = -.002 # Coaster mount .033; the real cup rests at .031.
	cup.add_child(pick)
	# A tapered porcelain bell and the narrow raised knop are separate hulls;
	# a single tall cylinder would catch air at the neck and miss the foot/knop.
	_pick_profile(pick, "PorcelainShell", [Vector2(.220,.009),Vector2(.238,.014),Vector2(.241,.034),Vector2(.181,.164),Vector2(.111,.279),Vector2(.100,.287)])
	_pick_profile(pick, "LidKnop", [Vector2(.063,.285),Vector2(.072,.295),Vector2(.041,.318),Vector2(.020,.344)])

func _cup_receipt_mount(i: int) -> void:
	# Three low inlaid plaques, all identical until a readout exists. They sit
	# between the real saucer and the service shelf, outside every pick shape.
	var plaque := group(self,"CupReceipt_"+LANES[i],Vector3((i-1)*.67,.016,.490))
	plaque.rotation.x = .57
	var brass := finish("aa825f",.32)
	var walnut := finish("754c45")
	var inset := finish("342e33")
	for x: float in [-.101,.101]:
		slab(plaque,"MountFoot",Vector3(x,-.019,0),Vector3(.038,.044,.091),walnut)
	slab(plaque,"WalnutCartouche",Vector3.ZERO,Vector3(.260,.021,.113),walnut)
	slab(plaque,"NarrowBezel",Vector3(0,.012,0),Vector3(.246,.005,.101),brass)
	slab(plaque,"EnamelBedding",Vector3(0,.015,0),Vector3(.231,.005,.089),inset)
	slab(plaque,"SocketDivider",Vector3(0,.018,0),Vector3(.003,.003,.065),brass)
	var pick := group(plaque,"ChosenToken",Vector3(-.061,.023,0))
	# Solid cut rhombus on the left records what the player picked.
	disc(pick,"EngravedRhombus",Vector3.ZERO,.036,.010,finish("e5c68f",.28),4)
	disc(pick,"TokenInset",Vector3(0,.005,0),.010,.003,walnut,12)
	pick.hide()
	_receipt_tokens.append(pick)
	var result := group(plaque,"FoundBlossom",Vector3(.061,.023,0))
	# Five ivory petals on the right name the flower's seat, whether or not
	# it is the player's seat. Same materials and silhouettes on every result.
	var petals := finish("f0e2bd")
	for j in 5:
		var angle := float(j)*TAU/5.
		var petal := disc(result,"Petal",Vector3(sin(angle)*.023,0.,cos(angle)*.023),.014,.006,petals,9)
		petal.scale.z = 1.3
		petal.rotation.y = angle
	disc(result,"FlowerHeart",Vector3(0,.003,0),.012,.008,brass,12)
	result.hide()
	_receipt_flowers.append(result)

func set_reveal_receipt(selected: int, found: int) -> void:
	if not (selected in [0,1,2] and found in [0,1,2]):
		selected = -1
		found = -1
	if _receipt_selected==selected and _receipt_found==found:return
	_receipt_selected = selected
	_receipt_found = found
	for i in LANES.size():
		_receipt_tokens[i].visible = i==selected
		_receipt_flowers[i].visible = i==found

func _pick_profile(body: StaticBody3D, id: String, rings: Array[Vector2]) -> void:
	var points := PackedVector3Array()
	for ring: Vector2 in rings:
		for i in 16:
			var t := TAU*i/16.
			points.append(Vector3(sin(t)*ring.x,ring.y,cos(t)*ring.x))
	var volume := ConvexPolygonShape3D.new()
	volume.points = points
	var hit := CollisionShape3D.new()
	hit.name = id
	hit.shape = volume
	body.add_child(hit)

func _bell() -> void:
	var mover := key(_rail,TAG,"observe",Vector3(-.462,.039,0),Vector3(.35,.131,.210))
	# A fixed resonator with a spring button; the hammer pivots against the
	# flared lip. Only this desk's accepted observation strokes the mechanism.
	# Construction reference: Soundiron Desk Bell user manual, not a sampled sound.
	var brass := finish("b69b65",.55)
	var enamel := finish("f8ecd7")
	var mount := group(mover,"BellMount",Vector3(-.079,0,0))
	disc(mount,"BellPlinth",Vector3(0,-.015,0),.096,.022,finish("6b4941"))
	disc(mount,"FootIvory",Vector3(0,-.002,0),.089,.008,enamel)
	var canopy := SphereMesh.new()
	canopy.radius = .076
	canopy.height = .064
	canopy.is_hemisphere = true
	canopy.radial_segments = 24
	canopy.rings = 8
	part(mount,"BrassBellDome",canopy,Vector3(0,.024,0),brass)
	var skirt := CylinderMesh.new()
	skirt.bottom_radius = .084
	skirt.top_radius = .075
	skirt.height = .013
	skirt.radial_segments = 24
	skirt.rings = 0
	part(mount,"RolledBellLip",skirt,Vector3(0,.021,0),brass)
	_plunger = group(mount,"SpringButton",Vector3(0,.096,0))
	disc(_plunger,"Spindle",Vector3(0,-.004,0),.012,.029,brass,12)
	disc(_plunger,"PorcelainBellStud",Vector3(0,.012,0),.034,.017,enamel,16)
	# Forward-facing, on a stationary pivot: the head can swing into the bell.
	_hammer = group(mount,"RimHammer",Vector3(0,.002,.066))
	slab(_hammer,"HammerReed",Vector3(0,.017,.012),Vector3(.010,.037,.010),brass).rotation.x = .46
	disc(_hammer,"HammerHead",Vector3(0,.033,.022),.013,.022,finish("765e51",.45),12).rotation.z = PI/2.
	var tag := slab(mover,"EngravedFoothold",Vector3(.070,-.013,0),Vector3(.172,.041,.118),finish("694c47"))
	_legends["observe"] = legend(tag,"BellLegend",Vector3(0,.023,0),"1 看换位\n免费",.034)

func _selection_guide() -> void:
	# An engraved fitting between the receipt and the service shelf, not a
	# selectable target. Every tea cup remains identical and equally marked.
	var trim := group(self,"SelectionStep",Vector3(0,.018,.609))
	trim.rotation.x = .49
	slab(trim,"WalnutSeat",Vector3(0,-.014,0),Vector3(.285,.031,.097),finish("754c45"))
	slab(trim,"BrassLip",Vector3(0,.002,0),Vector3(.260,.004,.084),finish("aa825f",.32))
	slab(trim,"EngravingInset",Vector3(0,.006,0),Vector3(.248,.006,.073),finish("3c3037"))
	_selection_engraving = legend(trim,"SelectCupLegend",Vector3(0,.012,0),"2 选一盏",.038)

func _counter() -> void:
	var m := key(_rail,TAG,"stake",Vector3(0,.022,.018),Vector3(.28,.072,.206))
	var foot := disc(m,"LowSilverDish",Vector3(0,-.010,0),.139,.022,finish("baa589",.42))
	foot.scale.z = .75
	var top := disc(m,"Cabochon",Vector3(0,.007,0),.119,.020,finish("67535b"))
	top.scale.z = .74
	_legends["stake"] = legend(m,"CounterLegend",Vector3(0,.023,0),"",.038)

func _server() -> void:
	var m := key(_rail,TAG,"reveal",Vector3(.46,.025,0),Vector3(.360,.080,.175))
	slab(m,"WalnutRest",Vector3(0,-.017,0),Vector3(.362,.028,.166),finish("624843"))
	var pivot_x := .035
	disc(m,"ServingFulcrum",Vector3(pivot_x,.002,0),.019,.062,finish("997858",.5),12).rotation.x = PI/2.
	_spoon = group(m,"ServingRocker",Vector3(pivot_x,.016,0))
	slab(_spoon,"SpoonStem",Vector3(.074-pivot_x,.002,0),Vector3(.178,.019,.025),finish("c5ab87",.56))
	disc(_spoon,"Finial",Vector3(.156-pivot_x,.003,0),.024,.019,finish("f4e5c6"),10)
	var lip := disc(_spoon,"DessertSpoon",Vector3(-.069-pivot_x,.004,0),.097,.019,finish("d1b998",.5))
	lip.scale.z = .81
	var well := disc(_spoon,"SpoonWell",Vector3(-.069-pivot_x,.015,0),.083,.003,finish("61535b",.22))
	well.scale.z = .76
	_legends["reveal"] = legend(_spoon,"SpoonLegend",Vector3(-.069-pivot_x,.018,0),"3 揭盏",.044)

func press(action: String) -> void:
	# Keep the mounts and click shapes still. Presses are cosmetic: no timers
	# start a challenge, touch a receipt, or consult the hidden flower.
	if action not in ["observe","reveal"]:
		super.press(action)
		return
	if not _rail or not is_inside_tree():return
	var old := _mechanism_tweens.get(action) as Tween
	if old and old.is_valid():old.kill()
	var t := create_tween()
	_mechanism_tweens[action] = t
	if action=="observe":
		_plunger.position.y = .076
		_hammer.rotation.x = -.41
		t.tween_interval(.035)
		t.tween_property(_plunger,"position:y",.096,.15).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
		t.parallel().tween_property(_hammer,"rotation:x",.13,.12).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
		t.tween_property(_hammer,"rotation:x",0.,.12).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	else:
		_spoon.rotation.z = -.20
		t.tween_interval(.045)
		t.tween_property(_spoon,"rotation:z",0.,.21).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)

func arc(parent: Node3D, id: String, inner: float, outer: float, start: float, end: float, h: float, mat: Material) -> MeshInstance3D:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for i in 12:
		var a := lerpf(start,end,i/12.)
		var b := lerpf(start,end,(i+1)/12.)
		var u := Vector3(sin(a),0,cos(a))
		var v := Vector3(sin(b),0,cos(b))
		for p: Vector3 in [u*inner,v*outer,u*outer,u*inner,v*inner,v*outer]:
			st.set_normal(Vector3.UP)
			st.add_vertex(p+Vector3.UP*h)
	st.index()
	return part(parent,id,st.commit(),Vector3.ZERO,mat)

func set_state(choice: String, stake: int, can_commit: bool, animating := false, odds_available := true) -> void:
	if [choice,stake,can_commit,animating,odds_available]==[_choice,_stake,_can_reveal,_busy,_available]:return
	_choice = choice
	_stake = stake
	_can_reveal = can_commit
	_busy = animating
	_available = odds_available
	if _rail:_refresh()

func set_focus(action: String) -> void:
	if _focus==action:return
	_focus=action
	if _rail:_refresh()

func set_phase(phase: String) -> void:
	if phase==_phase:return
	_phase = phase
	if _rail:_refresh()

func _refresh() -> void:
	var can_choose := _phase=="ready" and not _busy
	for a: String in LANES:
		var selected: bool = can_choose and _choice==a
		_studs[a].visible = selected
		_inlays[a].material_override = finish("765c59" if selected else "46576a")
		_legends[a].modulate = Color("fff0bb") if can_choose and _focus==a else Color("dfdfd6")
	_selection_engraving.modulate = Color("f4ead5") if can_choose and _available and _choice.is_empty() else Color("bfb4a7")
	var can_watch := not _busy and _phase in ["idle","settled"]
	_legends["observe"].text = "换位中" if _phase=="observing" else "已观盏" if _phase=="ready" else "1 看换位\n免费"
	_legends["observe"].modulate = Color("ffe4ac") if can_watch and _focus=="observe" else Color("f4ead5") if can_watch else Color("bfb4a7")
	_legends["stake"].text = "筹码\n%d"%_stake if _stake>0 else "筹码\n—"
	_legends["stake"].modulate = Color("ffe4ac") if not _busy and _available and _focus=="stake" else Color("f4ead5")
	_legends["reveal"].text = "揭盏中" if _phase=="revealing" else "3 揭盏"
	_legends["reveal"].modulate = Color("ffe4ac") if _can_reveal and _focus=="reveal" else Color("f4ead5") if _can_reveal else Color("beb5aa")
