extends RefCounted
## Background geometry for real cooking subviewports, not another interaction
## plane. Keep it behind the seasoning shelf and all dragging bounds.
const Craft:=preload("res://scripts/mesh_craft.gd")
const Trim:=preload("res://scripts/homestead_trim.gd")
const NAMES:=["OakBoardRail","HearthTrivetRail","SlatePassRail"]
const OAK:=Color("9f764d")
const DARK:=Color("68513f")
const WICKER:=Color("c19458")
const BISCUIT:=Color("eac78b")
const CREAM:=Color("fff0ca")
const TERRACOTTA:=Color("ab6c4e")
const SLATE:=Color("476963")
const BRASS:=Color("cfa763")

static func fit(parent:Node3D,tier:int,small_props:bool) -> Node3D:
	var index:=clampi(tier,1,3)-1
	var detail:=Node3D.new()
	detail.name=NAMES[index]
	detail.set_meta("worktop_tier",index+1)
	parent.add_child(detail)
	var c:=Craft.new()
	match index:
		0:_oak(c,small_props)
		1:_clay(c,small_props)
		2:_slate(c,small_props)
	Trim._mount(detail,c,"WorkbenchRearRail")
	return detail

static func _oak(c:RefCounted,props:bool) -> void:
	c.box(Vector3(-1.22,.222,-2.613),Vector3(4.76,.124,.179),"Backstop",DARK)
	for i in 9:
		var at:=Vector3(-3.319+i*.531,.298,-2.592)
		c.box(at,Vector3(.516,.091,.198),"BoardTrim"+str(i%3),OAK.lightened(.07*float(i%3)))
		if i%3==1:c.rod(at+Vector3(-.150,.053,-.028),at+Vector3(-.150,.073,-.028),.020,"Peg",BISCUIT,.018,7)
	for x:float in [-3.55,1.11]:
		c.box(Vector3(x,.253,-2.608),Vector3(.104,.183,.214),"RailEnd",DARK)
	if not props:return
	# A spare board and a folded cloth live outside all input hit targets.
	c.box(Vector3(-2.29,.188,-2.427),Vector3(.822,.054,.137),"Cloth",Color("d7bc87"))
	for i in 3:
		c.box(Vector3(-2.49+i*.19,.213,-2.426),Vector3(.029,.006,.135),"Stitch",Color("75855f"))
	c.box(Vector3(-1.3,.188,-2.421),Vector3(.527,.053,.123),"ParkedBoard",WICKER)

static func _clay(c:RefCounted,props:bool) -> void:
	c.box(Vector3(-.80,.234,-2.688),Vector3(5.88,.147,.247),"Mortar",Color("caa483"))
	for row in 2:
		for i in 15:
			var at:=Vector3(-3.54+i*.374+float(row)*.189,.323+row*.107,-2.661)
			if at.x>1.98:continue
			var color:=TERRACOTTA.lightened(.043*float((i+row)%4))
			c.box(at,Vector3(.357,.094,.252),"FiredClay"+str((i+row)%4),color)
	c.box(Vector3(-.80,.489,-2.706),Vector3(5.90,.042,.281),"HearthCap",DARK)
	# Ribbed cooling cradle, open center. It is behind the working plate.
	for x:float in [-2.84,-1.76]:
		c.box(Vector3(x,.187,-2.432),Vector3(.113,.053,.151),"TrivetFeet",BRASS)
	for i in 8:
		var x:float=-2.82+i*.15
		c.rod(Vector3(x,.221,-2.492),Vector3(x,.221,-2.364),.021,"HearthRails",TERRACOTTA,.019,8)
	if not props:return
	for i in 2:
		c.rod(Vector3(-2.51+i*.29,.242,-2.427),Vector3(-2.51+i*.29,.263,-2.427),.061,"RoundCoaster",WICKER,.065,10)

static func _slate(c:RefCounted,props:bool) -> void:
	# Long open warming shelf and vertical tray dividers. The dark eave,
	# fine joints and stacked porcelain read differently from a tiled wall.
	c.box(Vector3(-.473,.259,-2.692),Vector3(6.21,.197,.323),"ServingBase",SLATE)
	c.box(Vector3(-.473,.347,-2.678),Vector3(6.29,.062,.351),"DovetailedSill",BRASS)
	c.box(Vector3(-.473,.688,-2.683),Vector3(6.29,.069,.349),"SlatePass",SLATE)
	for i in 6:
		var x:float=-3.49+i*1.20
		c.box(Vector3(x,.513,-2.691),Vector3(.071,.346,.288),"TrayDividers",SLATE)
		c.box(Vector3(x,.526,-2.540),Vector3(.073,.263,.019),"BrassInlay",BRASS)
	for i in 4:
		var x:float=-2.9+i*.64
		c.box(Vector3(x,.645,-2.496),Vector3(.33,.015,.017),"NumberlessTallySlot",DARK)
	# Staggered disks in the left chamber only; the oven and spice controls
	# remain in the foreground. Visible without requiring a taller camera.
	for i in (4 if props else 2):
		var x:float=-2.648+i*.28
		for y:float in [.385,.413,.441]:
			c.rod(Vector3(x,y,-2.670),Vector3(x,y+.017,-2.670),.103,"PorcelainChamber",CREAM,.124,12)
