extends RefCounted
## Reuses the surveyed resting shell and its collision/route contract.
## These decorative meshes never add a wall, path, or capability.
const Craft:=preload("res://scripts/mesh_craft.gd")
const Trim:=preload("res://scripts/homestead_trim.gd")
const Layout:=preload("res://scripts/ranch_layout.gd")
const IVORY:=Color("ead0a5")
const BUTTER:=Color("edc587")
const OAK:=Color("a67550")
const SHADE:=Color("495954")
const BRASS:=Color("cc9f59")
const STONE:=Color("b3a191")

# Front faces are along +Z. Originals have intentionally different surveyed
# entrances and roof profiles; do not rescale unrelated animals to one shell.
# Front fascia / minimum clearance / ridge height / colour / shape pitch.
const PROFILE:Dictionary={
	"cattle":{"face":4.75,"lintel":2.085,"peak":2.92,"arch":.40,"roof":"ae684f","side":"c79667"},
	"sheep":{"face":3.14,"lintel":2.055,"peak":2.66,"arch":.25,"roof":"ba9452","side":"dac195"},
	"pigs":{"face":3.55,"lintel":1.425,"peak":2.09,"arch":.47,"roof":"ba6954","side":"ca8d75"},
	"rabbits":{"face":2.72,"lintel":1.475,"peak":1.98,"arch":.27,"roof":"749486","side":"c69873"},
	"meadow":{"face":2.72,"lintel":2.395,"peak":3.05,"arch":.35,"roof":"648979","side":"ae9270"},
	"poultry":{"face":2.78,"lintel":1.53,"peak":2.25,"arch":.34,"roof":"6b9388","side":"dba878"}
}
static var _library:Dictionary={}

static func fit(parent:Node3D,zone:String,tier:int,origin:Vector3) -> void:
	if tier<1 or not PROFILE.has(zone):return
	var holder:=Node3D.new()
	holder.name="QExterior_"+zone
	holder.position=origin
	holder.set_meta("visual_tier",tier)
	parent.add_child(holder)
	_mount(holder,zone,1,"RoundedThreshold")
	if tier>=2:_mount(holder,zone,2,"SoftCanopy")
	if tier>=3:_mount(holder,zone,3,"RoofCrown")
	if zone=="rabbits" and tier>=3:preload("res://scripts/rabbit_hutch_finish.gd").fit(holder.get_node("RoundedThreshold"))

static func _mount(parent:Node3D,zone:String,piece:int,label:String) -> void:
	var key:=Vector2i(PROFILE.keys().find(zone),piece)
	if not _library.has(key):
		var data:Dictionary=PROFILE[zone]
		var q:Dictionary=Layout.SHELTERS[zone]
		var kit:=Craft.new()
		match piece:
			1:_threshold(kit,zone,data,q)
			2:_canopy(kit,zone,data,q)
			3:_crown(kit,zone,data,q)
		var temp:=Node3D.new()
		Trim._mount(temp,kit,"Geometry")
		_library[key]=(temp.get_child(0) as MeshInstance3D).mesh
		temp.free()
	var node:=MeshInstance3D.new()
	node.name=label
	node.mesh=_library[key]
	parent.add_child(node)

static func _arch(t:float,zone:String) -> float:
	var bow:=maxf(0.,sin(PI*t))
	match zone:
		"cattle":return pow(bow,.63)
		"pigs":return pow(bow,.54)
		"rabbits":return pow(bow,.89)
		"meadow":return bow*(.80+.20*t)
		"poultry":return bow*(1.0-.15*cos(PI*t))
		_:return pow(bow,.73)

static func _point(t:float,z:float,h:float,half:float,rise:float,zone:String) -> Vector3:
	return Vector3(lerpf(-half,half,t),h+rise*_arch(t,zone),z)

static func _threshold(kit:Craft,zone:String,d:Dictionary,q:Dictionary) -> void:
	var face:=float(d.face)
	var lintel:=float(d.lintel)
	var side:=Color(d.side)
	var half:=float(q.width)*.5
	var court:=half-.114
	# The jamb boots brace the existing side walls. The walking opening is
	# untouched, including the asymmetric poultry ramp and pig entry.
	for sign:float in [-1.,1.]:
		var x:=sign*court
		var foot:=Vector3(x,maxf(.02,float(q.get("floor",0.))),minf(float(q.depth)-.075,face-.115))
		kit.rod(foot,foot+Vector3.UP*.175,.051,"RoundSocket",STONE,.045,8)
		var at:=Vector3(x,lintel-.31,face-.096)
		var elbow:=Vector3(x,lintel-.060,face-.122)
		kit.rod(at,elbow,.053,"RoundedJamb",side,.041,8)
		kit.rod(elbow,Vector3(x-sign*.19,lintel+.044,face-.116),.055,"RoundedJamb",side,.040,8)
		kit.rod(elbow+Vector3(.014*sign,-.044,.039),elbow+Vector3(.014*sign,-.044,.047),.017,"WoodDowel",BRASS,.015,6)
	# Front lintel arches upward; its very lowest point is still above the
	# old rain shelter travel sill. No bars are drawn across the opening.
	var span:=half-.115
	for i in 10:
		var a:=_point(i/10.,face-.054,lintel,span,float(d.arch),zone)
		var b:=_point((i+1)/10.,face-.054,lintel,span,float(d.arch),zone)
		kit.rod(a,b,.061,"RoundedEntranceBeam",side,.061,8)
		kit.rod(a+Vector3(0,-.022,.037),b+Vector3(0,-.022,.037),.019,"SapwoodEdge",IVORY,.019,6)

static func _canopy(kit:Craft,zone:String,d:Dictionary,q:Dictionary) -> void:
	if zone=="cattle":
		preload("res://scripts/cattle_loading_eave.gd").fit(kit)
		return
	var z:=float(d.face)-.018
	var base:=float(d.lintel)+.113
	var span:=float(q.width)*.5-.042
	var rise:=float(d.arch)+.067
	var roof:=Color(d.roof)
	var back:=.395 if zone in ["cattle","sheep","meadow"] else .29
	var crest:=PackedVector3Array()
	var under:=PackedVector3Array()
	var samples:=12
	for i in range(samples+1):
		var t:=float(i)/samples
		var y:=_point(t,z,base,span,rise,zone)
		var texture:=.016*cos(i*PI*.58)
		var front_point:=y+Vector3.UP*texture
		var back_point:=y+Vector3(0,.137,-back)
		if zone=="poultry":
			# The imported main coop eave slopes more sharply than the
			# other roofs. Keep all seams below its measured underside
			# (2.10 - .275 * abs(x)); otherwise they poke through its tiles.
			var underside:=2.10-.275*absf(y.x)
			front_point.y=minf(front_point.y,underside-.074)
			back_point.y=minf(back_point.y,underside-.049)
		crest.append(front_point)
		under.append(back_point)
	for i in samples:
		var a:=crest[i]
		var b:=crest[i+1]
		var p:=under[i]
		var q2:=under[i+1]
		# Two actual coloured faces plus a wrapped lip close the dipped edge;
		# irregular bays have genuine curved ends rather than a decal.
		Trim._quad(kit,p,q2,b,a,roof.lightened(.036*(i%3)))
		var lower:=Vector3.DOWN*.055
		Trim._quad(kit,a+lower,b+lower,q2+lower,p+lower,roof.darkened(.20))
		Trim._quad(kit,a,b,b+lower,a+lower,roof.lightened(.22))
		kit.rod(a-Vector3.UP*.036,b-Vector3.UP*.036,.033,"RolledRainEdge",roof.lightened(.19),.033,8)
		if i%2==0:
			kit.rod(a+Vector3(0,.008,-.005),p+Vector3.UP*.008,.016,"SeamBinding",IVORY,.013,6)
	for i in [1,5,8,11]:
		var a:=crest[i]
		kit.rod(a+Vector3(0,-.059,-.185),a+Vector3(0,-.059,-.012),.026,"FasciaPeg",OAK,.023,7)

static func _crown(kit:Craft,zone:String,d:Dictionary,q:Dictionary) -> void:
	var half:=float(q.width)*.5
	var base:=float(d.peak)
	var roof:=Color(d.roof)
	# Set the new shoulder forms beside existing vents, not in them. The
	# slender plinths extend down into the actual sloped roof surface.
	match zone:
		"cattle":
			for s:float in [-1.,1.]:
				var p:=Vector3(s*1.06,base-.15,2.43)
				_box_vent(kit,p,Vector2(.50,.76),roof,true)
		"sheep":
			for s:float in [-1.,1.]:
				var p:=Vector3(s*.95,base-.19,1.97)
				_bell_vent(kit,p,.242,.42,roof)
		"pigs":
			for s:float in [-1.,1.]:
				var p:=Vector3(s*1.15,base-.23,2.47)
				_bell_vent(kit,p,.237,.46,roof)
		"rabbits":
			for s:float in [-1.,1.]:
				var p:=Vector3(s*half*.49,base-.21,1.84)
				_box_vent(kit,p,Vector2(.44,.55),roof,false)
		"meadow":
			var p:=Vector3(-.72,base-.18,1.88)
			_box_vent(kit,p,Vector2(.56,.60),roof,true)
		"poultry":
			var main:=Vector3(-.98,base-.18,1.59)
			_bell_vent(kit,main,.282,.49,roof)

static func _bell_vent(kit:Craft,p:Vector3,radius:float,lift:float,roof:Color) -> void:
	kit.rod(p-Vector3.UP*.183,p+Vector3.UP*.038,radius*.76,"InsetCollar",roof.darkened(.23),radius*.71,10)
	kit.rod(p+Vector3.UP*.034,p+Vector3.UP*.064,radius*.77,"LowerRim",IVORY,radius*.74,10)
	for i in 7:
		var ring:=p+Vector3.RIGHT.rotated(Vector3.UP,i*TAU/7.)*radius*.58
		kit.rod(ring+Vector3.UP*.045,ring+Vector3.UP*(lift*.62),.025,"OpenSlat",IVORY,.019,6)
	kit.rod(p+Vector3.UP*(lift*.57),p+Vector3.UP*(lift*.66),radius,"SoftShoulder",roof,radius*.94,12)
	kit.rod(p+Vector3.UP*(lift*.66),p+Vector3.UP*(lift*.83),radius*.94,"SoftShoulder",roof,radius*.54,12)
	kit.rod(p+Vector3.UP*(lift*.83),p+Vector3.UP*(lift*.96),radius*.54,"SoftShoulder",roof,radius*.16,10)
	kit.rod(p+Vector3.UP*(lift*.96),p+Vector3.UP*(lift+.042),.041,"CapBead",BRASS,.016,8)

static func _box_vent(kit:Craft,p:Vector3,dim:Vector2,roof:Color,loft:bool) -> void:
	kit.box(p+Vector3.DOWN*.08,Vector3(dim.x*.82,.29,dim.y*.84),"InsetPlinth",roof.darkened(.15))
	kit.box(p+Vector3.UP*.035,Vector3(dim.x*.97,.074,dim.y*.97),"Sill",IVORY)
	for s:float in [-1.,1.]:
		for t:float in [-1.,1.]:
			var at:=p+Vector3(s*dim.x*.38,.052,t*dim.y*.37)
			kit.rod(at,at+Vector3.UP*.185,.044,"RoundedFrame",IVORY,.039,8)
		for y:float in [.101,.157,.213]:
			var at:=p+Vector3(0,y,s*dim.y*.37)
			kit.rod(at-Vector3.RIGHT*dim.x*.40,at+Vector3.RIGHT*dim.x*.40,.020,"OpenSlat",OAK,.020,6)
	var top:=.345 if loft else .295
	var crest:=p+Vector3.UP*top
	for s:float in [-1.,1.]:
		var near:=crest+Vector3(s*dim.x*.57,-.12,-dim.y*.58)
		var far:=crest+Vector3(s*dim.x*.57,-.12,dim.y*.58)
		var p1:=crest+Vector3(0,0,-dim.y*.58)
		var p2:=crest+Vector3(0,0,dim.y*.58)
		if s>0:Trim._quad(kit,p1,p2,far,near,roof)
		else:Trim._quad(kit,p1,near,far,p2,roof)
		kit.rod(near,far,.041,"RolledEave",roof.lightened(.20),.039,8)
	kit.rod(crest+Vector3.BACK*(-dim.y*.60),crest+Vector3.BACK*(dim.y*.60),.051,"RidgeRoll",roof.lightened(.18),.039,8)
