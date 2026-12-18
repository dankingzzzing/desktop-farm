extends "res://scripts/casino_salon_hardware.gd"
## Saucer lips, a china service bell, counter and server's spoon use the original tea table.
## Never receives the flower location or swap list. Cup geometry is not recolored or decorated.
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

func build() -> Node3D:
	if _rail:return self
	name = "CupControls"
	for i in LANES.size():
		_saucer(i)
	_rail = group(self,"TeaService",Vector3(0,-.138,.862))
	_rail.rotation.x = .72
	# Drop the desk fittings onto a tilted front shelf, below the sightline to all three rims.
	for x: float in [-.49,.49]:
		slab(self,"ApronBracket",Vector3(x,-.153,.755),Vector3(.055,.064,.23),finish("805e48"))
	slab(_rail,"TeaServiceShelf",Vector3(0,-.029,0),Vector3(1.38,.036,.249),finish("664a42"))
	# Three separate place settings, rather than a bank of colored push buttons.
	_bell()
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
	disc(mover,"BellPlinth",Vector3(-.079,-.015,0),.092,.022,finish("6b4941"))
	var dome := SphereMesh.new()
	dome.radius = .079
	dome.height = .079
	dome.is_hemisphere = true
	dome.radial_segments = 18
	dome.rings = 7
	part(mover,"BrassBellDome",dome,Vector3(-.079,-.004,0),finish("b69b65",.55))
	disc(mover,"PorcelainBellStud",Vector3(-.079,.080,0),.028,.023,finish("f8ecd7"),16)
	var tag := slab(mover,"EngravedFoothold",Vector3(.070,-.013,0),Vector3(.159,.041,.118),finish("694c47"))
	_legends["observe"] = legend(tag,"BellLegend",Vector3(0,.023,0),"观盏\n免费",.036)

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
	slab(m,"SpoonStem",Vector3(.074,.011,0),Vector3(.178,.021,.025),finish("c5ab87",.56))
	disc(m,"Finial",Vector3(.156,.010,0),.024,.019,finish("f4e5c6"),10)
	var lip := disc(m,"DessertSpoon",Vector3(-.069,.014,0),.097,.019,finish("d1b998",.5))
	lip.scale.z = .81
	var well := disc(m,"SpoonWell",Vector3(-.069,.025,0),.083,.003,finish("61535b",.22))
	well.scale.z = .76
	_legends["reveal"] = legend(m,"SpoonLegend",Vector3(-.069,.028,0),"揭盏",.044)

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
	var can_watch := not _busy and _phase in ["idle","settled"]
	_legends["observe"].text = "换位中" if _phase=="observing" else "已观盏" if _phase=="ready" else "观盏\n免费"
	_legends["observe"].modulate = Color("ffe4ac") if can_watch and _focus=="observe" else Color("f4ead5") if can_watch else Color("bfb4a7")
	_legends["stake"].text = "筹码\n%d"%_stake if _stake>0 else "筹码\n—"
	_legends["stake"].modulate = Color("ffe4ac") if not _busy and _available and _focus=="stake" else Color("f4ead5")
	_legends["reveal"].text = "揭盏中" if _phase=="revealing" else "揭盏"
	_legends["reveal"].modulate = Color("ffe4ac") if _can_reveal and _focus=="reveal" else Color("f4ead5") if _can_reveal else Color("beb5aa")
