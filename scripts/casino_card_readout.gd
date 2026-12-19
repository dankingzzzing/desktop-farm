extends "res://scripts/casino_salon_hardware.gd"
## Cards-only physical register. It presents already revealed faces; no stake,
## choice, payout receipt, animation, or input enters this model.
const Economy := preload("res://scripts/casino_economy.gd")
const INK := Color("fff1d4")

var _marks: Node3D
var _rank_window: Array[Label3D] = []
var _comparison: Label3D
var _tie_label: Label3D
var _shown := Vector2i(-2,-2)

func build() -> Node3D:
	name = "CardReadingStand"
	position = Vector3(.735,0,.327)
	rotation.y = -.13
	var walnut := finish("523a35")
	var brass := finish("ae885b",.42)
	var dark := finish("282433")
	slab(self,"WalnutSole",Vector3(0,.014,-.025),Vector3(.52,.028,.126),walnut)
	for x: float in [-.184,.184]:
		slab(self,"BrocadeBracket",Vector3(x,.052,-.013),Vector3(.042,.067,.057),brass)
	var panel := group(self,"TiltedBoard",Vector3(0,.143,0))
	panel.rotation.x = -.225
	slab(panel,"Backboard",Vector3.ZERO,Vector3(.512,.231,.035),walnut)
	slab(panel,"Trim",Vector3(0,0,.020),Vector3(.499,.221,.014),brass)
	slab(panel,"DarkFace",Vector3(0,0,.028),Vector3(.48,.207,.008),dark)
	_marks = group(panel,"RecordedValueTag")
	for i in 2:
		var x := (-1.+i*2.)*.135
		var which := "Player" if i==0 else "Dealer"
		slab(panel,which+"Inset",Vector3(x,.024,.033),Vector3(.169,.137,.006),finish("393041"))
		_ink(panel,which+"Caption","玩家" if i==0 else "庄家",Vector3(x,.063,.044),.044)
		_rank_window.append(_ink(_marks,which+"Card","",Vector3(x,.004,.045),.102))
		slab(panel,which+"ReadingRule",Vector3(x,-.043,.037),Vector3(.144,.0028,.003),brass)
	_comparison = _ink(_marks,"Compare","",Vector3(0,.004,.045),.084)
	# An inset brass-framed header holds the tie slip clear of the card shoe
	# and makes room for both rank columns, even in the tight opening view.
	slab(panel,"TieCrestFrame",Vector3(0,.133,.025),Vector3(.294,.067,.029),brass)
	slab(panel,"TieCrestInset",Vector3(0,.133,.042),Vector3(.280,.054,.009),dark)
	_tie_label = _ink(_marks,"EqualRanks","",Vector3(0,.133,.054),.054)
	present(-1,-1)
	return self

func _ink(parent:Node3D,id:String,words:String,at:Vector3,size_metres:float) -> Label3D:
	var label := legend(parent,id,at,words,size_metres,INK)
	label.rotation.x = 0.
	return label

func present(player:int,dealer:int) -> void:
	var keys := Vector2i(player,dealer)
	if keys==_shown:return
	_shown=keys
	var show := player>=0 and player<52 and dealer>=0 and dealer<52 and player!=dealer
	_marks.visible=show
	_rank_window[0].text=Economy.card_label(player) if show else ""
	_rank_window[1].text=Economy.card_label(dealer) if show else ""
	# The symbols explain the faces, not whether the player's prediction won.
	var player_rank := player % 13
	var dealer_rank := dealer % 13
	var tie := show and player_rank==dealer_rank
	_comparison.text=("=" if tie else (">" if player_rank>dealer_rank else "<")) if show else ""
	_tie_label.text="同点 · 退注" if tie else ""
	_tie_label.visible=tie
