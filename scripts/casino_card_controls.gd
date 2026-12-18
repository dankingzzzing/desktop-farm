extends "res://scripts/casino_salon_hardware.gd"
## Two betting leaves, an edge-striped chip and a sliding pull-tab around the live card pair.
## The two original physical cards are separate actors and the sole source of rank / suit.
const TAG := &"casino_card_action"
const NAMES := {"high":"玩家大","low":"庄家大","stake":"筹码","deal":"发牌"}
var _rail: Node3D
var _legends: Dictionary = {}
var _selection: Dictionary = {}
var _selection_base: Dictionary = {}
var _choice := ""
var _stake := 0
var _can_deal := false
var _busy := false
var _enabled := true
var _focus := ""

func build() -> Node3D:
	if _rail:return self
	name = "CardControls"
	_rail = group(self,"VelvetBettingLeaves",Vector3(0,.056,.81))
	_rail.rotation.x = .23
	# Paired wager plaques are inlaid into the felt, not mounted on a generic keypad.
	for i in 2:
		var a := "high" if i == 0 else "low"
		var pos := Vector3(-.65+i*.38,0,.01-i*.012)
		var plinth := group(_rail,"FeltPad_"+a,pos)
		plinth.rotation.y = -.08 if i==0 else .055
		var mount := disc(plinth,"StampedBrassFrame",Vector3(0,-.006,0),.172,.028,finish("ab8761",.42))
		mount.scale.z = .81
		var mover := key(plinth,TAG,a,Vector3(0,.013,0),Vector3(.325,.047,.241))
		var base := disc(mover,"InsetLeatherMedallion",Vector3.ZERO,.159,.023,finish("4f3942"))
		base.scale.z = .80
		_selection_base[a] = base
		# A real brass stud and a side notch make selection visible without relying on color.
		var selected := disc(mover,"RaisedSelectorStud",Vector3(0,.026,-.084),.026,.024,finish("efc58b",.42),12)
		_selection[a] = selected
		_legends[a] = legend(mover,"WovenLegend",Vector3(0,.014,.017),NAMES[a],.058)
	# Chip-changing well: eight edge inserts remain legible from an oblique first-person viewpoint.
	var chip := key(_rail,TAG,"stake",Vector3(.115,.031,.012),Vector3(.295,.073,.260))
	disc(chip,"BrassWell",Vector3(0,-.029,0),.153,.017,finish("9c784d",.35))
	disc(chip,"MilledChip",Vector3.ZERO,.137,.041,finish("dbc49a"))
	disc(chip,"ClaretInlay",Vector3(0,.022,0),.109,.008,finish("6b3542"))
	for i in 8:
		var phi := TAU*i/8.0
		var notch := slab(chip,"IvoryEdge",Vector3(sin(phi)*.122,.022,cos(phi)*.122),Vector3(.027,.004,.023),finish("774454"))
		notch.rotation.y = phi
	_legends["stake"] = legend(chip,"ChipValue",Vector3(0,.029,0),"",.040)
	# A thumb slide with an exposed vellum edge evokes the shoe behind the two real cards.
	var receiver := group(_rail,"WalnutDrawCradle",Vector3(.585,.010,.012))
	slab(receiver,"Bed",Vector3(0,-.004,0),Vector3(.38,.042,.235),finish("543b39"))
	for x: float in [-.171,.171]:
		slab(receiver,"Guide",Vector3(x,.019,0),Vector3(.020,.045,.212),finish("a88860",.38))
	var slider := key(receiver,TAG,"deal",Vector3(0,.040,.0),Vector3(.315,.067,.197))
	slab(slider,"PaperEdge",Vector3(0,-.006,-.006),Vector3(.302,.031,.18),finish("d6bf9b"))
	slab(slider,"EmbossedBack",Vector3(0,.012,-.008),Vector3(.277,.009,.156),finish("683b4a"))
	slab(slider,"DrawLip",Vector3(0,.018,.077),Vector3(.232,.021,.015),finish("d9b888",.45))
	_legends["deal"] = legend(slider,"DrawLegend",Vector3(0,.019,-.005),"发牌",.055)
	# Flat, physically mounted indications tie each recorded card back to its owner.
	for i in 2:
		var x := (-1.+2.*i)*.238
		var who := legend(self,"CardOwner",Vector3(x,.009,.255-.080*i),"玩家" if i==0 else "庄家",.045,Color("f1dbb3"))
		who.rotation.x = -PI/2.
	legend(self,"PushRule",Vector3(-.57,.011,.46),"平点退注",.035)
	_refresh()
	return self

func set_state(choice: String, stake: int, can_commit: bool, animating := false, odds_available := true) -> void:
	if [choice,stake,can_commit,animating,odds_available]==[_choice,_stake,_can_deal,_busy,_enabled]:return
	_choice = choice
	_stake = stake
	_can_deal = can_commit
	_busy = animating
	_enabled = odds_available
	if _rail:_refresh()

func set_focus(action: String) -> void:
	if _focus == action:return
	_focus = action
	if _rail:_refresh()

func _refresh() -> void:
	for a: String in NAMES:
		var ready := not _busy and (_can_deal if a=="deal" else _enabled)
		_legends[a].modulate = Color("ffe5a5") if ready and a==_focus else Color("fff3dc") if ready else Color("c5bcb5")
		if _selection.has(a):
			_selection[a].visible = a==_choice
			_selection_base[a].material_override = finish("794553" if _choice==a else "4f3942")
	_legends["stake"].text = "筹码\n%d"%_stake if _stake>0 else "筹码\n—"
	_legends["deal"].text = "翻牌中" if _busy else "发牌"
