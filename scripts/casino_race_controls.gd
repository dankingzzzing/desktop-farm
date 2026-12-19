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
var _finish_ticket := -1
var _finish_readout: Array[Label3D] = []
var _starting_tapes: Node3D
var _silk_knots: Dictionary[int,Node3D] = {}
var _ticket_lane := -1
const GATE_REST := 0.287
const GATE_LIFT := 0.244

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
		var medal:=turned(seat,"PaddleMedal",Vector3(.019,.025,-.024),.027,.029,.009,INK,16)
		medal.rotation.x=.08
		caption(seat,"LaneNumber",Vector3(.019,.032,-.024),str(i+1),.048)
		_inscriptions[a]=caption(seat,"StableName",Vector3(.019,.027,.039),ALIASES[i],.047)
		_silk_pins.append(pip(seat,"RaisedPin",Vector3(.076,.028,-.052),Vector3(.033,.015,.018),PEARL))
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
	# The register between the controls is a physical seam, not another key.
	plate(_case,"BellBayDivider",Vector3(.451,.054,.036),Vector3(.015,.026,.158),BRASS)
	var bell_plaque:=Node3D.new()
	bell_plaque.name="BellBayPlaque"
	bell_plaque.position=Vector3(.66,.048,.141)
	bell_plaque.rotation_degrees.x=-52.
	_case.add_child(bell_plaque)
	plate(bell_plaque,"Enamel",Vector3.ZERO,Vector3(.204,.064,.013),INK)
	_inscriptions["start"]=caption(bell_plaque,"StartLabel",Vector3(0,0,.008),"发车铃",.043)
	_inscriptions["start"].rotation=Vector3.ZERO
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
	_build_starting_tapes()
	_build_finish_register()
	_redraw()
	return self

# The fixed view of the last finished race. Stand it on the end of the track, at
# eye-readable pitch, separately from the live draft paddles and winner flag.
# Both windows have identical size, contrast and depth: no special win state.
func _build_finish_register() -> void:
	var stock := Node3D.new()
	stock.name="RaceFinishRegister"
	stock.position=Vector3(1.380,.261,-.066)-MOUNT_AT
	stock.rotation_degrees=Vector3(-38.,-12.,0.)
	add_child(stock)
	var nickel:=Color("b7ac95")
	plate(stock,"WalnutHousing",Vector3(0,0,-.018),Vector3(.440,.235,.073),WALNUT)
	plate(stock,"InsetRim",Vector3(0,0,.021),Vector3(.419,.214,.017),BRASS)
	plate(stock,"BlackCeramic",Vector3(0,0,.033),Vector3(.398,.194,.013),INK)
	plate(stock,"CenterDivider",Vector3(0,-.015,.043),Vector3(.011,.145,.009),nickel)
	for i in 2:
		var x:=.100*(2.*float(i)-1.)
		plate(stock,"WindowFrame%d"%i,Vector3(x,-.040,.045),Vector3(.145,.100,.011),nickel)
		plate(stock,"WindowWell%d"%i,Vector3(x,-.040,.052),Vector3(.125,.086,.008),INK.darkened(.25))
		_finish_caption(stock,"Role%d"%i,Vector3(x,.055,.046),["所选","头名"][i],.043)
		_finish_readout.append(_finish_caption(stock,"RecordedLane%d"%i,Vector3(x,-.040,.060),"—",.080))
	for x:float in [-.206,.206]:
		for y:float in [-.100,.100]:
			var screw:=turned(stock,"FlushRivet",Vector3(x,y,.036),.006,.007,.006,nickel,10)
			screw.rotation.x=PI*.5
	# Twin instrument legs bolt to the existing cabinet end, clear of the horses.
	for x:float in [-.112,.112]:
		plate(self,"RegisterSaddle",Vector3(1.359+x*.81,.093,-.078)-MOUNT_AT,Vector3(.041,.182,.052),WALNUT)

func _finish_caption(host:Node3D,id:String,at:Vector3,copy:String,height:float) -> Label3D:
	var face:=caption(host,id,at,copy,height)
	face.rotation.x=0.
	return face

# Model a miniature lift gate in front of the horses' resting noses. Both
# outer sliders and all three coloured silks are connected to one rigid spar.
# Nothing on this assembly has a pick collider or casts a real-time shadow.
func _build_starting_tapes() -> void:
	var gate := Node3D.new()
	gate.name = "LinkedStartingGate"
	gate.position = Vector3(-.738,0,0)-MOUNT_AT
	add_child(gate)
	for z:float in [-.737,.737]:
		plate(gate,"Shoe",Vector3(0,.020,z),Vector3(.112,.042,.075),WALNUT)
		turned(gate,"SlideRail",Vector3(0,.30,z),.012,.016,.56,BRASS,10)
		turned(gate,"RailStop",Vector3(0,.578,z),.025,.027,.015,INK,10)
	_starting_tapes=Node3D.new()
	_starting_tapes.name="TapeCarriage"
	_starting_tapes.position.y=GATE_REST
	gate.add_child(_starting_tapes)
	for z:float in [-.737,.737]:
		turned(_starting_tapes,"MovingSleeve",Vector3(0,0,z),.025,.024,.048,PEARL,10)
	plate(_starting_tapes,"Spreader",Vector3.ZERO,Vector3(.022,.014,1.47),PEARL)
	for lane in 3:
		var z:=.48*float(lane-1)
		plate(_starting_tapes,"LaneSilk%d"%(lane+1),Vector3(0,-.018,z),Vector3(.017,.046,.37),SILKS[lane])

# A direct replay readout, not a clock: no animation or input of its own.
func set_starting_gate(opening:float, ticket:String) -> void:
	_starting_tapes.position.y=GATE_REST+GATE_LIFT*smoothstep(0.,1.,clampf(opening,0.,1.))
	var ticket_lane:=LANES.find(ticket)
	if _ticket_lane!=ticket_lane:
		_ticket_lane=ticket_lane
		_show_selection()

## Fold one saddlecloth around the back. The number is sewn into each flank,
## not a camera-facing label. Horses remain recognizable in grayscale.
func dress_runner(horse: Node3D,lane: int) -> void:
	if lane<0 or lane>=3 or horse.has_node("RaceSilks"):return
	var silks:=Node3D.new()
	silks.name="RaceSilks"
	horse.add_child(silks)
	# One miniature silk bow pinned to the back of the selected saddle. Unlike
	# the gantry flag this tracks the player's choice, not the winning lane.
	var knot:=Node3D.new()
	knot.name="TicketSilkKnot"
	knot.position=Vector3(-.113,.286,0)
	silks.add_child(knot)
	_silk_knots[lane]=knot
	for wing:float in [-1.,1.]:
		var fold:=pip(knot,"RibbonLoop",Vector3(0,.018,wing*.039),Vector3(.037,.025,.077),PEARL)
		fold.rotation.x=-wing*.28
	pip(knot,"Pin",Vector3(0,.027,0),Vector3(.032,.028,.030),BRASS)
	_show_selection()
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
		var badge:=turned(silks,"SaddleclothMedal",Vector3(-.025,.213,side*.097),.044,.045,.008,INK,16)
		badge.rotation.x=side*PI*.5
		var n:=caption(silks,"SewnNumber",Vector3(-.025,.213,side*.103),str(lane+1),.078)
		n.rotation=Vector3(0,0 if side>0 else PI,0)

func _show_selection() -> void:
	var lane:=_ticket_lane if _ticket_lane>=0 else LANES.find(_draft)
	for i:int in _silk_knots:
		_silk_knots[i].visible=(i==lane)

func _redraw() -> void:
	_show_selection()
	if _inscriptions.size()!=5:return
	for i in 3:
		var a: String=LANES[i]
		_silk_pins[i].visible = _draft==a
		indicate(a,_draft==a,_available and not _running)
	indicate("stake",false,_available and not _running)
	indicate("start",false,_ready_to_start and not _running)
	_inscriptions["stake"].text="筹码\n%d"%_stake_value if _stake_value>0 else "筹码\n—"
	_inscriptions["start"].text="赛程中" if _running else "发车铃"
	_inscriptions["start"].modulate=PEARL if _ready_to_start or _running else PEARL.darkened(.29)

## Pass -1 while idle/running/invalid, or the terminal lane from the recorded
## winning path. Draft selection is not, and cannot become, a result.
func set_finish(lane_index: int, ticket := "") -> void:
	var winner:=lane_index if lane_index>=0 and lane_index<LANES.size() else -1
	var selected:=LANES.find(ticket) if winner>=0 else -1
	if winner==_winner and selected==_finish_ticket:return
	_winner=winner
	_finish_ticket=selected
	for i in _pennants.size():_pennants[i].visible=(i==_winner)
	_finish_readout[0].text=str(selected+1) if selected>=0 else "—"
	_finish_readout[1].text=str(winner+1) if winner>=0 else "—"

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
