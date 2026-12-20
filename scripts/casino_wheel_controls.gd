extends "res://scripts/casino_instrument.gd"
## The front rail is a compact ship's telegraph: paired ranks of punched keys,
## a two-way number register and an independent wooden-handled launch yoke.
const META := &"casino_wheel_action"
const ACTIONS := ["red","black","green","odd","even","dozen:1","dozen:2","dozen:3","number_down","number_up","stake","spin"]
const LEGEND := {"red":"红","black":"黑","green":"绿 0","odd":"单","even":"双","dozen:1":"1–12","dozen:2":"13–24","dozen:3":"25–36"}
# Four indexed brass stops choose an exact number; +/- remain the single-step detents.
# All four use the existing canonical number:N market. None launch the wheel.
const STOPS := [0,9,18,27]
const NUM := ["number_down","number_up"]
const MOUNT_AT := Vector3(-.07,.015,.966)
var _console: Node3D
var _legend: Label3D
var _dial: Node3D
var _pointers: Dictionary[String,MeshInstance3D] = {}
var _lever: Node3D

func build() -> Node3D:
	if _console:return self
	name="WheelControls"
	position=MOUNT_AT
	_console=Node3D.new()
	_console.name="Telegraph"
	_console.rotation_degrees.x=26.
	_console.position.y=.051
	add_child(_console)
	plate(self,"RailMount",Vector3(0,-.021,-.017),Vector3(2.025,.062,.37),WALNUT)
	plate(_console,"BrassChassis",Vector3.ZERO,Vector3(2.05,.048,.448),BRASS)
	plate(_console,"GunmetalFace",Vector3(0,.027,0),Vector3(2.024,.015,.423),INK)
	# Structural end lobes and four captive fasteners; mounting is visible on both rims.
	for x: float in [-1.,1.]:
		plate(_console,"RailReturn",Vector3(x*.997,.039,0),Vector3(.022,.012,.398),BRASS)
		for z: float in [-.186,.186]:
			turned(_console,"Screw",Vector3(x*.962,.042,z),.012,.014,.008,BRASS,8)
	# Stamped brass badge on the left rail sits behind the group keys.
	# Segments are deliberately not pick bodies; the controls below are.
	plate(_console,"MarketGroupBadge",Vector3(-.514,.041,-.194),Vector3(.291,.012,.037),BRASS)
	caption(_console,"MarketGroupStamp",Vector3(-.514,.048,-.194),"组选",.036,INK)
	for side:float in [-1.,1.]:
		plate(_console,"GroupScoreL" if side<0. else "GroupScoreR",Vector3(-.514+side*.254,.038,-.194),Vector3(.175,.006,.007),BRASS)
	for i in 8:
		var action: String=ACTIONS[i]
		var x: float=[-.84,-.62,-.40,-.18,-.18,-.84,-.62,-.40][i]
		var z: float=-.095 if i<4 else .09
		var tint: Color=[Color("ad5e5c"),Color("3f414a"),Color("588c77"),NAVY,NAVY,NAVY,NAVY,NAVY][i]
		_wager_key(action,x,z,tint)
	# Two physically separate detents on a shared axle, with a register above.
	for n in 2:
		var a: String=NUM[n]
		var x:=.010 if n==0 else .273
		var m:=key(_console,META,a,Vector3(x,.067,.096),Vector3(.172,.063,.146))
		rim(a,turned(m,"Bearing",Vector3.ZERO,.080,.085,.032,BRASS))
		turned(m,"IvoryRocker",Vector3(0,.024,0),.066,.073,.026,PEARL,16)
		_inscriptions[a]=caption(m,"Direction",Vector3(0,.04,0),"−" if n==0 else "+",.086,INK)
	_dial=Node3D.new()
	_dial.name="NumberIndex"
	_dial.position=Vector3(.14,.06,.096)
	_console.add_child(_dial)
	turned(_dial,"KnurledSleeve",Vector3.ZERO,.041,.044,.032,BRASS,12)
	plate(_dial,"Index",Vector3(0,.02,-.013),Vector3(.007,.008,.025),INK)
	plate(_console,"RegisterRim",Vector3(.144,.053,-.104),Vector3(.386,.047,.139),BRASS)
	plate(_console,"RegisterWell",Vector3(.144,.080,-.104),Vector3(.367,.015,.123),NAVY)
	_legend=caption(_console,"ChosenMarket",Vector3(.144,.091,-.104),"未选",.066)
	caption(_console,"NumberDialLegend",Vector3(.144,.045,-.001),"单号微调",.037)
	_build_quick_stops()
	# The coin cap and brass pivot are independent of the selection bank.
	var stake:=key(_console,META,"stake",Vector3(.504,.076,0),Vector3(.239,.085,.234))
	rim("stake",turned(stake,"KnurledSeat",Vector3.ZERO,.111,.116,.039,BRASS,16))
	turned(stake,"Coin",Vector3(0,.028,0),.098,.107,.028,PEARL)
	_inscriptions["stake"]=caption(stake,"StakeWindow",Vector3(0,.044,0),"—",.052,INK)
	var spin:=key(_console,META,"spin",Vector3(.800,.097,.001),Vector3(.265,.196,.257))
	rim("spin",plate(spin,"YokeBed",Vector3(0,-.042,0),Vector3(.232,.021,.247),BRASS))
	_lever=Node3D.new()
	_lever.name="LaunchYoke"
	_lever.position=Vector3(0,-.023,-.075)
	spin.add_child(_lever)
	for x: float in [-.084,.084]:
		plate(_lever,"PivotArm",Vector3(x,.042,.043),Vector3(.026,.059,.12),BRASS).rotation.x=-.29
	var grip:=turned(_lever,"BoxwoodGrip",Vector3(0,.083,.092),.034,.034,.227,WALNUT)
	grip.rotation.z=PI*.5
	_inscriptions["spin"]=caption(spin,"LaunchLegend",Vector3(0,-.025,.083),"启轮",.046)
	_redraw()
	return self

# The wheelwright's register is carried ahead of the number register on two cantilevers,
# outside the ivory ball track. Four broad stops let a player jump along the
# number register; a raised brass pip stays at the selected detent.
func _build_quick_stops() -> void:
	var bank:=Node3D.new()
	bank.name="QuadrantRegister"
	bank.position=Vector3(.300,.047,.286)
	_console.add_child(bank)
	for x:float in [-.208,.208]:
		plate(bank,"Cantilever",Vector3(x,-.017,-.038),Vector3(.033,.039,.168),BRASS)
	plate(bank,"Rail",Vector3.ZERO,Vector3(.63,.042,.144),WALNUT)
	plate(bank,"IndexStrip",Vector3(0,.022,0),Vector3(.617,.010,.133),BRASS)
	for i in STOPS.size():
		var a:="number:%d"%STOPS[i]
		var x:=(float(i)-1.5)*.15
		var move:=key(bank,META,a,Vector3(x,.044,.0),Vector3(.140,.048,.117))
		rim(a,plate(move,"StampedRim",Vector3.ZERO,Vector3(.140,.019,.116),BRASS))
		plate(move,"EnamelStop",Vector3(0,.014,0),Vector3(.129,.016,.108),NAVY)
		_inscriptions[a]=caption(move,"Number",Vector3(0,.024,-.006),str(STOPS[i]),.057)
		_pointers[a]=plate(move,"IndexPip",Vector3(0,.026,.039),Vector3(.042,.006,.007),PEARL)

func _wager_key(action: String,x: float,z: float,tint: Color) -> void:
	var m:=key(_console,META,action,Vector3(x,.063,z),Vector3(.192,.065,.146))
	rim(action,plate(m,"BrassBezel",Vector3(0,-.016,0),Vector3(.193,.025,.144),BRASS))
	plate(m,"EnamelFace",Vector3(0,.009,0),Vector3(.174,.034,.123),tint)
	_inscriptions[action]=caption(m,"StampedLegend",Vector3(0,.027,-.007),LEGEND[action],.060)
	_pointers[action]=plate(m,"RaisedChoiceTab",Vector3(0,.029,.046),Vector3(.049,.007,.008),PEARL)

func _redraw() -> void:
	if not _legend:return
	var is_number:=_draft.begins_with("number:")
	_legend.text=("直押 "+_draft.get_slice(":",1)) if is_number else str(LEGEND.get(_draft,"未选"))
	_dial.rotation.y= -TAU*float(_draft.get_slice(":",1).to_int())/37.0 if is_number else 0.
	_inscriptions["stake"].text="筹码\n%d"%_stake_value if _stake_value>0 else "筹码\n—"
	_inscriptions["spin"].text="转动中" if _running else ("确认启轮" if _ready_to_start else "启轮")
	for a: String in _targets:
		var selected:=a==_draft or (is_number and a in NUM)
		var enabled:=not _running and (_ready_to_start if a=="spin" else _available)
		indicate(a,selected,enabled)
		if _pointers.has(a):_pointers[a].visible=selected
		var color:=INK if a=="stake" or a in NUM else PEARL
		_inscriptions[a].modulate=color if enabled or selected else color.darkened(.24)

func press(action: String) -> void:
	if action!="spin":
		super.press(action)
		return
	if _lever==null or not is_inside_tree():return
	var previous:=_animations.get(action) as Tween
	if previous and previous.is_valid():previous.kill()
	_lever.rotation.x=.23
	var tw:=create_tween()
	tw.tween_property(_lever,"rotation:x",-.26,.082).set_trans(Tween.TRANS_QUAD)
	tw.tween_property(_lever,"rotation:x",0.,.18).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
	_animations[action]=tw
