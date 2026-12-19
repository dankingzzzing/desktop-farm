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
var _shoe_roller: Node3D
var _shoe_foot: Node3D
var _choice_carriage: Node3D
var _shoe_tween: Tween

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
		_legends[a] = legend(mover,"WovenLegend",Vector3(0,.014,.022),NAMES[a],.058)
		_stamp_prediction(mover,a=="high")
	# One low etched instruction for the pair, far enough behind the picks
	# and fore-edge of each live face to stay on the table instead of the HUD.
	var guide:=group(_rail,"PredictionEtching",Vector3(-.46,.003,-.209))
	slab(guide,"WalnutSupport",Vector3(0,-.001,0),Vector3(.374,.014,.076),finish("543b39"))
	slab(guide,"EtchedBand",Vector3(0,.006,0),Vector3(.350,.003,.056),finish("392b30"))
	legend(guide,"FirstStep",Vector3(0,.009,0),"① 选谁点数大",.036,Color("e8d3ae"))
	# A little brass vernier travels to the chosen leather leaf. Neutral retracts it.
	# This is the player's DRAFT, never an indication of which card is higher.
	var slot := group(_rail,"PredictionRegister",Vector3(-.46,.008,-.151))
	slab(slot,"EbonyGroove",Vector3.ZERO,Vector3(.436,.018,.045),finish("30262c"))
	slab(slot,"Runner",Vector3(0,.011,0),Vector3(.426,.007,.011),finish("b09066",.42))
	_choice_carriage=group(slot,"DraftCursor")
	slab(_choice_carriage,"Shoe",Vector3(0,.019,0),Vector3(.061,.013,.033),finish("e6c593",.45))
	var point:=slab(_choice_carriage,"IndexTip",Vector3(0,.020,.021),Vector3(.027,.009,.027),finish("f5e1b8",.3))
	point.rotation.y=PI*.25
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
	# Low working draw shoe: stepped leaves, axle cheeks, scalloped pressure
	# foot, and an exposed thumb slide. All paper is an anonymous card back.
	var receiver := group(_rail,"WalnutDrawCradle",Vector3(.585,.010,.012))
	slab(receiver,"Bed",Vector3(0,-.004,-.044),Vector3(.38,.042,.391),finish("543b39"))
	for i in 3:
		var at:=Vector3(0,.020+i*.009,-.155-i*.006)
		slab(receiver,"StockEdge%d"%i,at,Vector3(.278,.007,.134),finish("dbcfb6" if i%2==0 else "bba58c"))
	var backstop:=slab(receiver,"WalnutHeel",Vector3(0,.055,-.225),Vector3(.328,.098,.026),finish("60483d"))
	backstop.rotation.x=-.16
	for x: float in [-.171,.171]:
		slab(receiver,"Guide",Vector3(x,.019,-.042),Vector3(.020,.046,.335),finish("a88860",.38))
		slab(receiver,"AxleCheek",Vector3(x,.059,-.095),Vector3(.024,.089,.067),finish("684a3e"))
		var pin:=disc(receiver,"AxleCap",Vector3(x+signf(x)*.015,.081,-.095),.017,.012,finish("e1c494",.51),12)
		pin.rotation.z=PI/2.
	_shoe_roller=group(receiver,"FeedRoller",Vector3(0,.081,-.095))
	var drum:=disc(_shoe_roller,"BurnishedRoller",Vector3.ZERO,.033,.321,finish("5b4947",.36),20)
	drum.rotation.z=PI/2.
	for x:float in [-.120,.120]:
		var band:=disc(_shoe_roller,"Collar",Vector3(x,0,0),.035,.018,finish("ceb081",.48),20)
		band.rotation.z=PI/2.
	slab(_shoe_roller,"RollerInlay",Vector3(0,.032,0),Vector3(.185,.003,.009),finish("d5ba91",.4))
	_shoe_foot=group(receiver,"PressureFoot",Vector3(0,.077,-.20))
	var tongue:=slab(_shoe_foot,"BentLeaf",Vector3(0,.002,.038),Vector3(.078,.009,.083),finish("b8986c",.44))
	tongue.rotation.x=-.10
	var slider := key(receiver,TAG,"deal",Vector3(0,.040,.0),Vector3(.315,.067,.197))
	slab(slider,"PaperEdge",Vector3(0,-.006,-.006),Vector3(.302,.031,.18),finish("d6bf9b"))
	slab(slider,"EmbossedBack",Vector3(0,.012,-.008),Vector3(.277,.009,.156),finish("683b4a"))
	slab(slider,"DrawLip",Vector3(0,.018,.077),Vector3(.232,.021,.015),finish("d9b888",.45))
	_legends["deal"] = legend(slider,"DrawLegend",Vector3(0,.019,-.005),"② 发牌",.055)
	# Flat, physically mounted indications tie each recorded card back to its owner.
	for i in 2:
		var x := (-1.+2.*i)*.238
		var who := legend(self,"CardOwner",Vector3(x,.009,.255-.080*i),"玩家" if i==0 else "庄家",.045,Color("f1dbb3"))
		who.rotation.x = -PI/2.
	legend(self,"PushRule",Vector3(-.57,.011,.46),"平点退注",.035)
	_refresh()
	return self

func _stamp_prediction(pad:Node3D,player_larger:bool) -> void:
	var pair:=group(pad,"SizeComparisonStamp",Vector3(0,.013,-.042))
	# Both options use the same material; the left (player) and right (dealer)
	# backs differ only in outline size. They never display ranks or suits.
	var frame:=finish("dcc199",.38)
	var fill:=finish("5a3c44")
	for i in 2:
		var at:=Vector3(-.033 if i==0 else .033,0,0)
		var large:=player_larger==(i==0)
		var width:=.048 if large else .034
		var length:=.052 if large else .036
		var which:="Player" if i==0 else "Dealer"
		var emblem:=group(pair,which,at)
		emblem.rotation.y = -.11 if i==0 else .11
		slab(emblem,"BackOutline",Vector3.ZERO,Vector3(width,.0028,length),frame)
		slab(emblem,"BlindInlay",Vector3(0,.0019,0),Vector3(width-.007,.0014,length-.007),fill)

func set_state(choice: String, stake: int, can_commit: bool, animating := false, odds_available := true) -> void:
	if [choice,stake,can_commit,animating,odds_available]==[_choice,_stake,_can_deal,_busy,_enabled]:return
	_choice = choice
	_stake = stake
	_can_deal = can_commit
	var start_draw := animating and not _busy
	_busy = animating
	if start_draw and _rail and is_inside_tree():
		_begin_shoe_stroke()
	elif not animating and _shoe_tween != null:
		_shoe_tween.kill()
		_shoe_tween=null
		_set_shoe_stroke(0.)
	_enabled = odds_available
	if _rail:_refresh()

func _begin_shoe_stroke() -> void:
	if _shoe_tween != null: _shoe_tween.kill()
	_shoe_tween=create_tween()
	_set_shoe_stroke(0.)
	_shoe_tween.tween_method(_set_shoe_stroke,0.,1.,.095).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	_shoe_tween.tween_interval(.045)
	_shoe_tween.tween_method(_set_shoe_stroke,1.,0.,.17).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)

func _set_shoe_stroke(t:float) -> void:
	var slider:=_stamp["deal"] as Node3D
	slider.position=Vector3(0,-.004*t,.071*t)
	_shoe_roller.rotation.x=t*1.82
	_shoe_foot.rotation.x=-.13*t

func press(action:String) -> void:
	# Start only on the committed presentation's actual busy edge (keyboard or
	# physical). Cold clicks, failed writes and instant results never pull the shoe.
	if action!="deal":super.press(action)

func set_focus(action: String) -> void:
	if _focus == action:return
	_focus = action
	if _rail:_refresh()

func _refresh() -> void:
	_choice_carriage.visible = _choice in ["high","low"]
	_choice_carriage.position.x = -.19 if _choice=="high" else .19
	for a: String in NAMES:
		var ready := not _busy and (_can_deal if a=="deal" else _enabled)
		_legends[a].modulate = Color("ffe5a5") if ready and a==_focus else Color("fff3dc") if ready else Color("c5bcb5")
		if _selection.has(a):
			_selection[a].visible = a==_choice
			_selection_base[a].material_override = finish("794553" if _choice==a else "4f3942")
	_legends["stake"].text = "筹码\n%d"%_stake if _stake>0 else "筹码\n—"
	_legends["deal"].text = "翻牌中" if _busy else "② 发牌"
