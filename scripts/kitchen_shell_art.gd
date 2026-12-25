extends RefCounted
## Full-width roof over the enlarged walkable kitchen. The hearth, flue and
## counter controls retain their local points; new wing furnishings sit behind them.
const Craft:=preload("res://scripts/mesh_craft.gd")
const Trim:=preload("res://scripts/homestead_trim.gd")
const NAMES:=["TimberLeanTo","TiledHearthGable","LanternBakehouse"]
const OAK:=Color("9a6542")
const OAK_DARK:=Color("694939")
const OAT:=Color("ebd6aa")
const GREEN:=Color("72876a")
const MORTAR:=Color("d5b28a")
const BRICK:=Color("ac614b")
const SLATE:=Color("405f59")
const COPPER:=Color("b87550")
const BRASS:=Color("deae76")

static func build(parent:Node3D,tier:int,pane:Material) -> Node3D:
	var anchor:=Node3D.new()
	anchor.name=NAMES[clampi(tier,1,3)-1]
	anchor.set_meta("kitchen_shell_tier",tier)
	parent.add_child(anchor)
	var c:=Craft.new()
	match tier:
		1:_shed(c)
		2:_tiled(c)
		3:_bakehouse(c)
	_side_frames(c,tier)
	Trim._mount(anchor,c,"ShellWoodBrickAndRoof")
	_garden_frontage(anchor,tier)
	if tier==3:
		var glass:=Craft.new()
		for x:float in [.319,.692,1.065,1.438]:
			glass.box(Vector3(x,2.615,-.682),Vector3(.329,.163,.027),"LanternGlazing",Color("9fc8c3"))
		glass.mount(anchor,{"LanternGlazing":pane} if pane else {})
	return anchor

static func _backs(c:RefCounted,sill:float,finish:Color,beam:Color) -> void:
	for x:float in [-2.32,2.32]:
		c.box(Vector3(x,1.14,-1.19),Vector3(.143,2.03,.140),"Posts",beam)
		c.box(Vector3(x,.209,-1.185),Vector3(.188,.162,.173),"PostFeet",MORTAR)
	c.box(Vector3(0,(sill+.18)*.5,-1.224),Vector3(4.63,sill-.18,.096),"RearWall",finish)
	c.box(Vector3(0,sill,-1.166),Vector3(4.67,.108,.111),"Lintel",beam)
	c.box(Vector3(0,.265,-1.159),Vector3(4.72,.134,.082),"BaseTrim",beam)

static func _panel(c:RefCounted,x0:float,x1:float,a:Vector2,b:Vector2,thick:float,tint:Color) -> void:
	if x1-x0<.018 or b.x-a.x<.009:return
	var from:=Vector3(0.,a.y,a.x)
	var to:=Vector3(0.,b.y,b.x)
	var run:=to-from
	var local_z:=run.normalized()
	var slab:=BoxMesh.new()
	slab.size=Vector3(x1-x0,thick,run.length()+.008)
	c.add(slab,Transform3D(Basis(Vector3.RIGHT,local_z.cross(Vector3.RIGHT),local_z),Vector3((x0+x1)*.5,0.,0.)+(from+to)*.5),"Roof"+tint.to_html(),tint)

## Roof profiles are split at the live flue instead of covering its centerline.
static func _skin(c:RefCounted,profile:Array[Vector2],tone:Color,ridges:int,thick:float=.07) -> void:
	const X_MIN:=-2.48
	const X_MAX:=2.48
	var width:float=(X_MAX-X_MIN)/float(ridges)
	for segment in profile.size()-1:
		var a:Vector2=profile[segment]
		var b:Vector2=profile[segment+1]
		var cuts:Array[float]=[a.x]
		for gap:float in [-.858,-.439]:
			if a.x<gap and b.x>gap:cuts.append(gap)
		cuts.append(b.x)
		for j in cuts.size()-1:
			var first:float=cuts[j]
			var last:float=cuts[j+1]
			var low:=Vector2(first,lerpf(a.y,b.y,inverse_lerp(a.x,b.x,first)))
			var high:=Vector2(last,lerpf(a.y,b.y,inverse_lerp(a.x,b.x,last)))
			var slot:=first>=-.859 and last<=-.438
			for i in ridges:
				var left:=X_MIN+float(i)*width+.002
				var right:=left+width-.004
				var tint:=tone.lightened(.077*(.50+.49*cos(i*1.17+segment*.7)))
				if slot:
					_panel(c,left,minf(right,-1.185),low,high,thick,tint)
					_panel(c,maxf(left,-.815),right,low,high,thick,tint)
				else:_panel(c,left,right,low,high,thick,tint)

static func _shed(c:RefCounted) -> void:
	_backs(c,1.63,OAT,OAK)
	for i in 18:
		var x:float=-2.1375+i*.251
		c.box(Vector3(x,1.93,-1.218),Vector3(.229,.544,.070),"ShedBoard"+str(i%3),OAK.lightened(.09*float(i%3)))
	for x:float in [-2.32,2.32]:
		_rod(c,Vector3(x,1.44,-1.132),Vector3(x,2.118,-.267),.052,"RafterBrace",OAK,.042,6)
		_rod(c,Vector3(x,2.289,-1.31),Vector3(x,2.105,-.184),.045,"EaveRafter",OAK_DARK,.038,6)
	_skin(c,[Vector2(-1.324,2.323),Vector2(-.095,2.130),Vector2(.92,2.025)],GREEN,20)
	c.box(Vector3(0,2.110,-.092),Vector3(4.94,.092,.086),"Fascia",OAK)
	for x:float in [-2.32,2.32]:
		_rod(c,Vector3(x,2.11,-.083),Vector3(x,2.11,-.040),.022,"TimberPeg",OAT,.021,7)

static func _tiled(c:RefCounted) -> void:
	_backs(c,1.63,MORTAR,OAK_DARK)
	for side:float in [-1.,1.]:
		var x:float=side*1.49
		for row in 11:
			var y:float=.396+float(row)*.167
			c.box(Vector3(x,y,-1.112),Vector3(.246,.153,.233),"BrickQuoin"+str(row%3),BRICK.lightened(.067*float(row%3)))
			if row in [0,3,6,9]:
				c.box(Vector3(x,y,-.956),Vector3(.271,.143,.114),"BrickReturns",BRICK)
		_rod(c,Vector3(x,1.77,-1.08),Vector3(x,2.16,-.28),.052,"OakBrace",OAK_DARK,.041,6)
	c.box(Vector3(.683,1.981,-1.176),Vector3(1.23,.314,.095),"OatGable",OAT)
	var profile:Array[Vector2]=[Vector2(-1.336,2.23),Vector2(-1.069,2.423),Vector2(-.747,2.595),Vector2(-.432,2.484),Vector2(-.219,2.330),Vector2(-.070,2.210),Vector2(1.03,2.03)]
	_skin(c,profile,BRICK,30,.076)
	for end_x:float in [-2.465,2.465]:
		for i in profile.size()-1:
			var a:Vector2=profile[i]
			var b:Vector2=profile[i+1]
			_rod(c,Vector3(end_x,a.y+.005,a.x),Vector3(end_x,b.y+.005,b.x),.039,"GableCaps",COPPER,.039,8)
	# Hollow tile ends are tucked into the fascia and well above the sink.
	c.box(Vector3(0,2.179,-.087),Vector3(4.94,.093,.088),"TerracottaFascia",OAK_DARK)
	for i in 22:
		var x:float=-2.30+i*.219
		_rod(c,Vector3(x,2.235,-.229),Vector3(x,2.208,-.075),.041,"RolledTileEnds",COPPER,.036,8)

static func _bakehouse(c:RefCounted) -> void:
	_backs(c,1.64,Color("d9c69d"),SLATE)
	for side:float in [-1.,1.]:
		var x:float=side*1.565
		c.box(Vector3(x,1.889,-1.108),Vector3(.141,.686,.187),"Shoulders",SLATE)
		_rod(c,Vector3(x,1.857,-1.058),Vector3(x,2.22,-.189),.048,"BakehouseBrace",SLATE,.039,8)
		c.box(Vector3(x,2.173,-.175),Vector3(.181,.175,.151),"BeadedJoint",COPPER)
	var profile:Array[Vector2]=[Vector2(-1.352,2.363),Vector2(-1.067,2.540),Vector2(-.787,2.585),Vector2(-.592,2.517),Vector2(-.312,2.369),Vector2(-.059,2.265),Vector2(1.22,2.12)]
	_skin(c,profile,SLATE,22,.084)
	c.box(Vector3(0,2.235,-.074),Vector3(4.94,.085,.112),"DarkEave",SLATE)
	c.box(Vector3(0,2.247,-.022),Vector3(4.94,.029,.036),"CopperEave",COPPER)
	# The square ventilation lantern aligns with the workroom behind and stays
	# only to the right of the old stove's independent flue.
	c.box(Vector3(.877,2.515,-.751),Vector3(1.636,.099,.576),"GlazingSill",SLATE)
	for x:float in [.123,.505,.875,1.255,1.630]:
		c.box(Vector3(x,2.611,-.674),Vector3(.038,.232,.044),"GlazingSpokes",COPPER)
	for x:float in [.115,1.64]:
		c.box(Vector3(x,2.57,-.881),Vector3(.03,.211,.313),"LanternSide",SLATE)
	c.box(Vector3(.877,2.608,-1.001),Vector3(1.535,.244,.048),"LanternBack",SLATE)
	_panel(c,.069,1.692,Vector2(-1.075,2.706),Vector2(-.878,2.822),.058,COPPER)
	_panel(c,.069,1.692,Vector2(-.878,2.822),Vector2(-.678,2.697),.058,COPPER)
	c.box(Vector3(.88,2.830,-.878),Vector3(1.654,.040,.051),"CopperCrown",BRASS)
	for x:float in [.131,.509,.878,1.249,1.630]:
		_rod(c,Vector3(x,2.710,-1.074),Vector3(x,2.836,-.878),.018,"CopperSeams",BRASS,.017,7)
		_rod(c,Vector3(x,2.836,-.878),Vector3(x,2.712,-.677),.018,"CopperSeams",BRASS,.017,7)

## New timber wings and a front roof edge actually cover the larger work area.
## Posts remain behind the front of the existing solid worktop; the whole
## 2.7m central aisle and the 2.4m entry ramp are physically unobstructed.
static func _side_frames(c:RefCounted,tier:int)->void:
	var tint:Color=OAK if tier==1 else OAK_DARK if tier==2 else SLATE
	var fascia:Color=OAT if tier==1 else BRICK if tier==2 else COPPER
	var front:float=[.92,1.03,1.22][tier-1]
	var height:float=[2.025,2.03,2.12][tier-1]
	for side:float in [-1.,1.]:
		var x:=side*2.323
		c.box(Vector3(x,1.08,-.25),Vector3(.146,1.92,.156),"WingPost",tint)
		c.box(Vector3(x,.226,-.25),Vector3(.20,.19,.21),"WingFoot",MORTAR)
		_rod(c,Vector3(x,1.58,-.25),Vector3(x,height-.075,front-.12),.053,"PorchBrace",tint,.045,6)
		_rod(c,Vector3(x,height-.10,front-.05),Vector3(x,2.20,-1.25),.05,"WingRafter",tint,.05,6)
		c.box(Vector3(x,1.28,-1.10),Vector3(.088,1.70,.083),"WingRearMullion",tint)
		for row in 2+tier:
			var y:float=.62+float(row)*.25
			c.box(Vector3(x,y,-.78),Vector3(.071,.205,.87),"SideLattice",fascia)
	c.box(Vector3(0,height-.016,front+.003),Vector3(4.94,.093,.069),"ExtendedEave",tint)
	if tier>=2:
		for x:float in [-2.2,-1.5,1.5,2.2]:
			c.box(Vector3(x,height-.082,front-.013),Vector3(.105,.098,.111),"CarvedEaveKey",fascia)
	if tier==3:
		c.box(Vector3(0,height+.012,front+.051),Vector3(4.98,.031,.03),"CopperFrontEdge",COPPER)

## Face the new garden with an original, legible bakehouse frontage. All low
## trim lies in the existing solid worktop band, and the cantilever beam and
## pendant sit above walking head-height. No new collision in the open aisle.
static func _garden_frontage(parent:Node3D,tier:int)->void:
	var c:=Craft.new()
	var timber:Color=OAK if tier==1 else OAK_DARK if tier==2 else SLATE
	var hue:Color=OAT if tier==1 else BRICK if tier==2 else COPPER
	var front:float=[.92,1.03,1.22][tier-1]
	var top:float=[2.025,2.03,2.12][tier-1]
	# New faceted end beam reinforces the existing roof overhang without adding
	# posts to the central approach. Two restrained timber knee braces.
	for side:float in [-1.,1.]:
		var x:float=side*2.324
		_rod(c,Vector3(x,1.56,-.243),Vector3(x,top-.106,front-.105),.039,"GardenKneeBraces",timber,.045,6)
		_rod(c,Vector3(x,top-.108,front-.105),Vector3(side*1.82,top-.108,front-.105),.040,"CrossHeadBrace",timber,.039,6)
		for y:float in [.47,.79]:
			c.box(Vector3(side*2.348,y,-1.07),Vector3(.119,.055,.25),"SideLedger",timber)
	# Above the serving entrance, the brick and copper upgrades gain an
	# independent timber dormer. Its own two real slopes join the front
	# roof, never the rear stove/flue. The roof silhouette is visible from
	# the overhead farm camera; the framed gable reads at the player's eye.
	if tier>=2:
		_entry_gable(c,tier,front,top,timber,hue)
	# A continuous shallow gutter on the genuine eave, terminating in a
	# copper collar. The downpipes sit behind the counter, not on the ramp.
	_rod(c,Vector3(-2.43,top-.094,front+.018),Vector3(2.43,top-.094,front+.018),.024,"EaveGutter",hue,.024,8)
	for side:float in [-1.,1.]:
		var x:float=side*2.432
		_rod(c,Vector3(x,top-.095,front+.018),Vector3(x,top-.095,-.24),.021,"GutterReturn",hue,.021,8)
		_rod(c,Vector3(x,top-.095,-.24),Vector3(x,1.86,-.385),.021,"Downpipe",hue,.021,8)
		_rod(c,Vector3(x,1.86,-.385),Vector3(x,.29,-.385),.022,"Downpipe",hue,.022,8)
		for y:float in [.44,1.28,1.76]:
			_rod(c,Vector3(x,y,-.385),Vector3(x,y+.035,-.385),.036,"PipeClamps",timber,.036,8)
		if tier>=2:
			for j in 4:
				c.box(Vector3(side*2.39,.285+.115*j,-.95),Vector3(.074,.102,.47),"MasonryCorners",MORTAR.lightened(.034*float(j%2)))
	# Small real wooden sign on the front beam. A raised kettle silhouette
	# reads from overhead or the garden, rather than floating text or a menu.
	var plaque_y:float=top-.24
	_rod(c,Vector3(-.20,top-.083,front+.018),Vector3(-.20,plaque_y+.11,front+.038),.012,"SignPins",timber,.012,8)
	_rod(c,Vector3(.20,top-.083,front+.018),Vector3(.20,plaque_y+.11,front+.038),.012,"SignPins",timber,.012,8)
	c.box(Vector3(0,plaque_y,front+.036),Vector3(.52,.25,.046),"KettlePlaque",timber)
	c.box(Vector3(0,plaque_y,front+.064),Vector3(.472,.205,.016),"PaintedPlaque",hue)
	c.egg(Vector3(0,plaque_y-.012,front+.081),Vector3(.155,.116,.025),"KettleBadge",timber,Basis.IDENTITY,8)
	c.box(Vector3(0,plaque_y+.051,front+.094),Vector3(.139,.024,.015),"KettleBadge",timber)
	_rod(c,Vector3(-.073,plaque_y-.012,front+.094),Vector3(-.119,plaque_y+.028,front+.094),.012,"KettleBadge",timber,.009,7)
	for x:float in [-.195,.195]:
		_rod(c,Vector3(x,plaque_y,front+.075),Vector3(x,plaque_y,front+.095),.018,"PlaquePins",BRASS,.018,7)
	if tier==3:
		# Richer details only on the finished bakehouse, restrained by the
		# existing cyan slate and copper palette.
		for x:float in [-2.10,-1.62,1.62,2.10]:
			c.box(Vector3(x,top-.125,front+.022),Vector3(.066,.086,.049),"CopperEndKeys",COPPER)
			_rod(c,Vector3(x,top-.142,front+.057),Vector3(x,top-.142,front+.078),.013,"EavePin",BRASS,.013,8)
	Trim._mount(parent,c,"GardenFrontage")
static func _entry_gable(c:RefCounted,tier:int,front:float,eave:float,wood:Color,trim:Color)->void:
	var half:float=.88 if tier==2 else 1.04
	var base:float=eave+.075
	var ridge:float=eave+(.38 if tier==2 else .47)
	var near:float=.08 if tier==2 else .00
	var far:float=front+.018
	var z:float=(near+far)*.5
	var side_points:=[Vector2(-half,base),Vector2(0.,ridge),Vector2(half,base)]
	for i in 2:
		var a:Vector2=side_points[i]
		var b:Vector2=side_points[i+1]
		var along:=Vector3(b.x-a.x,b.y-a.y,0.)
		var local_x:=along.normalized()
		var panel:=BoxMesh.new()
		panel.size=Vector3(along.length()+.011,.079,far-near)
		var tile:Color=BRICK if tier==2 else SLATE
		c.add(panel,Transform3D(Basis(local_x,Vector3.BACK.cross(local_x),Vector3.BACK),Vector3((a.x+b.x)*.5,(a.y+b.y)*.5,z)),"EntryRoof",tile)
		_rod(c,Vector3(a.x,a.y,far+.015),Vector3(b.x,b.y,far+.015),.034,"DormerBinding",trim,.034,8)
		for j in 4:
			var t:float=float(j+1)/5.
			var x:float=lerpf(a.x,b.x,t)
			var y:float=lerpf(a.y,b.y,t)
			_rod(c,Vector3(x,y+.040,near+.008),Vector3(x,y+.040,far-.007),.018,"StandingSeam",trim,.018,7)
	_rod(c,Vector3(0,ridge+.030,near),Vector3(0,ridge+.030,far+.025),.039,"DormerCrown",trim,.039,8)
	# Slatted wood infill inside the projected front triangle, with closed
	# end panel rather than a floating roof plaque. Keep the low eave open.
	for i in range(-5,6):
		var x:float=float(i)*half/6.
		var width:float=half/6.-.014
		var roof_y:float=lerpf(ridge,base,absf(x/half)+.07)
		var height:=roof_y-base-.033
		if height<.035:continue
		c.box(Vector3(x,base+height*.5,far-.048),Vector3(width,height,.049),"DormerBoards",OAT if tier==2 else MORTAR)
	c.box(Vector3(0,base-.016,far-.036),Vector3(half*1.97,.087,.092),"DormerTie",wood)
	_rod(c,Vector3(-half,base,far-.009),Vector3(0,ridge-.012,far-.009),.026,"GableFrame",wood,.026,8)
	_rod(c,Vector3(0,ridge-.012,far-.009),Vector3(half,base,far-.009),.026,"GableFrame",wood,.026,8)
	if tier==3:
		_rod(c,Vector3(0,base+.165,far-.012),Vector3(0,base+.165,far+.013),.082,"DormerVent",wood,.082,12)
		for dy:float in [-.035,0.,.035]:
			c.box(Vector3(0,base+.165+dy,far+.025),Vector3(.112,.013,.019),"VentLouvers",COPPER)
## A straight roof seam or tie uses the same radial cut and caps with zero
## redundant axial rings. This does not change the shared shape builder.
static func _rod(c:RefCounted,a:Vector3,b:Vector3,r:float,label:String,tint:Color,top:float=-1.,detail:int=8)->void:
	var d:=b-a
	if d.length()<.0001:return
	var m:=CylinderMesh.new()
	m.bottom_radius=r
	m.top_radius=r if top<0. else top
	m.height=d.length()
	m.radial_segments=detail
	m.rings=0
	c.add(m,Transform3D(Basis(Quaternion(Vector3.UP,d.normalized())),(a+b)*.5),label,tint)