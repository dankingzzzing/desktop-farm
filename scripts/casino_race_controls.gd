extends "res://scripts/casino_instrument.gd"
## A rail-mounted bookmaker's selector. Three numbered club silks, a coin
## barrel and an independent start bell; the winning pennant belongs to the gantry.
const META := &"casino_race_action"
const LANES := ["jade","rose","gold"]
const SILKS := [Color("639581"),Color("aa697b"),Color("b09157")]
const ALIASES := ["青玉","绯红","鎏金"]
const ACTIONS := ["jade","rose","gold","stake","start"]
const MOUNT_AT := Vector3(-.10,-.044,.915)
var _case: Node3D
var _silk_pins: Array[MeshInstance3D]=[]
var _pennants: Array[Node3D]=[]
var _hammer: Node3D
var _winner: int=-1

func build() -> Node3D:
	if _case:return self
	name="RaceControls"
	position=MOUNT_AT
	_case=Node3D.new()
	_case.name="StartingRail"
	_case.rotation_degrees.x=22.
	add_child(_case)
	plate(_case,"BookmakerOak",Vector3(0,-.013,0),Vector3(1.81,.105,.258),WALNUT)
	plate(_case,"LeatherInlay",Vector3(0,.043,0),Vector3(1.77,.019,.227),Color("34484a"))
	plate(_case,"FrontWelt",Vector3(0,.049,.113),Vector3(1.73,.013,.01),BRASS)
	for i in 3:
		var x: float=[-.729,-.411,-.093][i]
		var a: String=LANES[i]
		var seat:=key(_case,META,a,Vector3(x,.086,.003),Vector3(.268,.095,.206))
		rim(a,plate(seat,"Socket",Vector3(0,-.027,0),Vector3(.248,.018,.167),BRASS))
		var paddle:=plate(seat,"NumberPaddle",Vector3(0,-.001,.001),Vector3(.223,.035,.144),SILKS[i])
		paddle.rotation.x=.08
		_inscriptions[a]=caption(seat,"LaneNumber",Vector3(0,.023,0),"%d %s"%[i+1,ALIASES[i]],.059)
		_silk_pins.append(pip(seat,"RaisedPin",Vector3(0,.028,-.053),Vector3(.033,.015,.018),PEARL))
	var stk:=key(_case,META,"stake",Vector3(.258,.089,0),Vector3(.205,.093,.207))
	rim("stake",turned(stk,"StakeBarrel",Vector3(0,-.022,0),.088,.098,.053,BRASS,16))
	turned(stk,"Counter",Vector3(0,.014,0),.077,.087,.025,PEARL,16)
	_inscriptions["stake"]=caption(stk,"Stake",Vector3(0,.03,0),"—",.05,INK)
	var bell:=key(_case,META,"start",Vector3(.66,.108,-.001),Vector3(.278,.203,.236))
	rim("start",turned(bell,"BellPlinth",Vector3(0,-.038,0),.098,.127,.043,BRASS))
	pip(bell,"CastBell",Vector3(0,-.012,0),Vector3(.198,.119,.197),BRASS)
	turned(bell,"Stem",Vector3(0,.058,0),.009,.012,.049,PEARL)
	turned(bell,"Cap",Vector3(0,.085,0),.038,.03,.011,PEARL)
	_hammer=Node3D.new()
	_hammer.name="BellStriker"
	_hammer.position=Vector3(-.119,-.044,-.044)
	bell.add_child(_hammer)
	plate(_hammer,"Leaf",Vector3(0,.06,0),Vector3(.012,.128,.014),INK)
	pip(_hammer,"Mallet",Vector3(.018,.129,0),Vector3(.047,.04,.04),WALNUT)
	_inscriptions["start"]=caption(_case,"StartLabel",Vector3(.66,.056,.085),"发车",.048)
	# Attach the three independent winning pointers to the existing timber
	# gantry frame rather than spawning a screen or a second finish arch.
	for i in 3:
		var u:float=absf(float(i)-1.)
		var carrier:=Node3D.new()
		carrier.name="FinishSignal%d"%(i+1)
		carrier.position=Vector3(1.171,.660-.044*u,.48*(i-1))-MOUNT_AT
		add_child(carrier)
		turned(carrier,"Socket",Vector3.ZERO,.023,.029,.035,BRASS)
		var flag:=Node3D.new()
		flag.name="WinningPennant"
		carrier.add_child(flag)
		turned(flag,"Pin",Vector3(0,.080,0),.009,.009,.15,BRASS,8)
		plate(flag,"Silk",Vector3(-.068,.142,0),Vector3(.135,.085,.012),SILKS[i])
		var number:=caption(flag,"Place",Vector3(-.066,.141,.009),str(i+1),.072)
		number.rotation.x=0.
		_pennants.append(flag)
		flag.visible=false
	_redraw()
	return self

## Fold one saddlecloth around the back. The number is sewn into each flank,
## not a camera-facing label. Horses remain recognizable in grayscale.
func dress_runner(horse: Node3D,lane: int) -> void:
	if lane<0 or lane>=3 or horse.has_node("RaceSilks"):return
	var silks:=Node3D.new()
	silks.name="RaceSilks"
	horse.add_child(silks)
	for side:float in [-1.,1.]:
		var mesh:=SurfaceTool.new()
		mesh.begin(Mesh.PRIMITIVE_TRIANGLES)
		var profile:=[Vector3(.279,.010,.065),Vector3(.275,.058,.092),Vector3(.244,.083,.089),Vector3(.191,.095,.081),Vector3(.158,.097,.065)]
		for j in profile.size()-1:
			var a:Vector3=profile[j]
			var b:Vector3=profile[j+1]
			var pts:=[Vector3(-.025-a.z,a.x,side*a.y),Vector3(-.025+a.z,a.x,side*a.y),Vector3(-.025+b.z,b.x,side*b.y),Vector3(-.025-b.z,b.x,side*b.y)]
			var winding: Array=[0,1,2,0,2,3] if side>0 else [0,2,1,0,3,2]
			for k:int in winding:
				mesh.set_normal(Vector3(0,.25,side).normalized())
				mesh.add_vertex(pts[k])
		var cloth:=part(silks,"WovenFlank",mesh.commit(),Vector3.ZERO,SILKS[lane].darkened(.24))
		# A thin cloth has two visible sides along the free bottom hem.
		var mat:=cloth.material_override.duplicate() as StandardMaterial3D
		mat.cull_mode=BaseMaterial3D.CULL_DISABLED
		cloth.material_override=mat
		plate(silks,"Hem",Vector3(-.025,.161,side*.098),Vector3(.13,.008,.005),PEARL)
		var n:=caption(silks,"SewnNumber",Vector3(-.025,.213,side*.100),str(lane+1),.085)
		n.rotation=Vector3(0,0 if side>0 else PI,0)

func _redraw() -> void:
	if _inscriptions.size()!=5:return
	for i in 3:
		var a: String=LANES[i]
		_silk_pins[i].visible = _draft==a
		indicate(a,_draft==a,_available and not _running)
	indicate("stake",false,_available and not _running)
	indicate("start",false,_ready_to_start and not _running)
	_inscriptions["stake"].text="筹码\n%d"%_stake_value if _stake_value>0 else "筹码\n—"
	_inscriptions["start"].text="赛程中" if _running else "发车"
	_inscriptions["start"].modulate=PEARL if _ready_to_start or _running else PEARL.darkened(.29)

## Pass -1 while idle/running/invalid, or the terminal lane from the recorded
## winning path. Draft selection is not, and cannot become, a result.
func set_finish(lane_index: int) -> void:
	_winner=lane_index if lane_index>=0 and lane_index<3 else -1
	for i in _pennants.size():_pennants[i].visible=(i==_winner)

func press(action: String) -> void:
	if action!="start":
		super.press(action)
		return
	if _hammer==null or not is_inside_tree():return
	var previous:=_animations.get(action) as Tween
	if previous and previous.is_valid():previous.kill()
	_hammer.rotation.z=.12
	var tw:=create_tween()
	tw.tween_property(_hammer,"rotation:z",-.34,.055)
	tw.tween_property(_hammer,"rotation:z",.11,.08).set_trans(Tween.TRANS_SINE)
	tw.tween_property(_hammer,"rotation:z",0.,.10)
	_animations[action]=tw
