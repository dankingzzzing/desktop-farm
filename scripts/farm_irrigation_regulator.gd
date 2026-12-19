extends RefCounted
## Field-scale control manifold mounted on the existing CC0 gate. All new
## geometry is original; reference only: Rain Bird Drip Control Zone Kits
## (https://www.rainbird.com/sites/default/files/media/documents/2019-08/DripTip-DripControlZoneKits-2019.pdf).
## Hardware never changes a route, computes a pressure, or adds a collision.

const Craft := preload("res://scripts/mesh_craft.gd")
const ENAMEL := Color("4e746b")
const CERAMIC := Color("e5d8b6")
const COPPER := Color("bd8e54")
const INK := Color("384a43")
const FACE := Color("fcf2d7")
const HAND := Color("9d4833")
const BASE := Color("ae977a")
const REST_ANGLE := -2.18
const FEED_ANGLE := -.55
const WITNESS_LIFT := .106
static var _model: PackedScene

static func build(at:Vector3) -> Node3D:
	if _model==null:
		var source:=_create()
		for child:Node in source.find_children("*","",true,false):child.owner=source
		var scene:=PackedScene.new()
		if scene.pack(source)!=OK:
			source.position=at
			return source
		source.free()
		_model=scene
	var instance:=_model.instantiate() as Node3D
	instance.position=at
	return instance

static func _create() -> Node3D:
	var root:=Node3D.new()
	root.name="PressureDistribution"
	var kit:=Craft.new()
	# All hardware is inside the eastern apron, outside the planted lanes.
	# The nearest branch visibly merges with the actual feed at (0,0,0).
	kit.box(Vector3(.127,-.039,0),Vector3(.194,.055,.36),"ServiceStone",BASE)
	kit.box(Vector3(.165,.153,0),Vector3(.085,.298,.31),"EnamelHousing",ENAMEL)
	kit.box(Vector3(.174,.286,0),Vector3(.086,.037,.325),"RolledHousingRim",INK)
	kit.box(Vector3(.161,.042,0),Vector3(.093,.041,.32),"RolledHousingRim",INK)
	var entry:=Vector3(.078,.026,0)
	var upper:=Vector3(.087,.330,0)
	kit.rod(Vector3.ZERO,entry,.026,"CopperChannels",COPPER,.022,10)
	kit.rod(Vector3(.026,.009,0),Vector3(.048,.015,0),.038,"CompressionCaps",INK,.038,8)
	for side:float in [-1.,1.]:
		var lower_elbow:=Vector3(.087,.071,side*.108)
		var upper_elbow:=Vector3(.087,.329,side*.108)
		kit.rod(entry,lower_elbow,.017,"CopperChannels",COPPER,.017,8)
		kit.rod(lower_elbow,upper_elbow,.017,"CopperChannels",COPPER,.017,8)
		kit.rod(upper_elbow,upper,.017,"CopperChannels",COPPER,.017,8)
		kit.egg(lower_elbow,Vector3.ONE*.035,"CopperChannels",COPPER,Basis.IDENTITY,8)
		kit.egg(upper_elbow,Vector3.ONE*.035,"CopperChannels",COPPER,Basis.IDENTITY,8)
		var filter:=Vector3(.087,.186,side*.108)
		kit.rod(filter-Vector3.UP*.058,filter+Vector3.UP*.055,.033,"GlazedCeramicFilters",CERAMIC,.036,12)
		for offset:float in [-.054,.047]:
			var p:=filter+Vector3.UP*offset
			kit.rod(p,p+Vector3.UP*.014,.038,"CompressionCaps",INK,.038,10)
		kit.rod(filter+Vector3.UP*.004,filter+Vector3.UP*.016,.035,"EnamelHousing",ENAMEL,.035,12)
		for y:float in [.061,.26]:
			var point:=Vector3(.117,y,.139*side)
			kit.rod(point,point+Vector3.LEFT*.009,.012,"CopperChannels",COPPER,.011,8)
	var gauge_center:=Vector3(.157,.435,0)
	kit.rod(upper,gauge_center-Vector3.UP*.054,.022,"CopperChannels",COPPER,.02,10)
	kit.rod(gauge_center-Vector3.UP*.061,gauge_center-Vector3.UP*.048,.028,"CompressionCaps",INK,.028,10)
	_mount_silent(kit,root)
	var dial:=Node3D.new()
	dial.name="PressureGauge"
	root.add_child(dial)
	# Faces the field aisle and is tilted to remain readable from overhead.
	dial.transform=Transform3D(Basis.from_euler(Vector3(0,-PI*.5,0))*Basis(Vector3.RIGHT,-.64),gauge_center)
	var face:=Craft.new()
	face.rod(Vector3(0,0,-.022),Vector3(0,0,.021),.084,"DialCasing",INK,.084,24)
	face.rod(Vector3(0,0,.020),Vector3(0,0,.026),.084,"CastDialRim",COPPER,.082,24)
	face.rod(Vector3(0,0,.025),Vector3(0,0,.028),.073,"IvoryDialFace",FACE,.073,24)
	for i in 7:
		var angle:=lerpf(-2.18,2.18,i/6.)
		var dir:=Vector3(sin(angle),cos(angle),0)
		var center:=Vector3(0,0,.029)
		face.rod(center+dir*(.050 if i%3==0 else .055),center+dir*.064,.0029,"DialGraduations",INK,.0029,6)
	face.rod(Vector3(0,0,.031),Vector3(0,0,.036),.010,"CastDialRim",COPPER,.010,8)
	_mount_silent(face,dial)
	var needle:=Node3D.new()
	needle.name="Needle"
	dial.add_child(needle)
	needle.rotation.z=REST_ANGLE
	var hand:=Craft.new()
	hand.rod(Vector3(0,-.012,.032),Vector3(0,.053,.032),.0042,"NeedleHand",HAND,.0016,8)
	_mount_silent(hand,needle)
	_add_flow_witness(root)
	return root

## A non-graduated run/rest telltale; not a meter forecasting flow or pressure.
## Working principle reference, not manufacturer mesh or artwork:
## https://www.dwyeromega.com/en-us/resources/flowmeters-and-sight-flow-indicators
static func _add_flow_witness(root:Node3D) -> void:
	var cage:=Node3D.new()
	cage.name="FlowWitness"
	cage.position=Vector3(.073,.124,0)
	root.add_child(cage)
	# An open-sided cutaway shows the seated/lifted float from the beds without
	# translucent material sorting. The two stops link to the real service rail.
	var frame:=Craft.new()
	for y:float in [-.034,WITNESS_LIFT+.034]:
		var foot:=Vector3.UP*y
		frame.rod(foot-Vector3.UP*.007,foot+Vector3.UP*.007,.036,"EndStops",COPPER,.036,10)
		frame.rod(foot,foot+Vector3.RIGHT*.065,.012,"EndStops",COPPER,.012,8)
	for side:float in [-1.,1.]:
		var foot:=Vector3(.007,-.033,side*.031)
		frame.rod(foot,foot+Vector3.UP*(WITNESS_LIFT+.066),.004,"EndStops",COPPER,.004,6)
	frame.box(Vector3(.027,WITNESS_LIFT*.5,0),Vector3(.007,WITNESS_LIFT+.054,.052),"IvoryBackplate",FACE)
	_mount_silent(frame,cage)
	var shuttle:=Node3D.new()
	shuttle.name="Float"
	cage.add_child(shuttle)
	var float_mesh:=Craft.new()
	float_mesh.rod(Vector3.DOWN*.023,Vector3.UP*.004,.012,"EnamelShuttle",HAND,.026,10)
	float_mesh.rod(Vector3.UP*.004,Vector3.UP*.016,.026,"ShuttleLip",INK,.022,10)
	_mount_silent(float_mesh,shuttle)

static func _mount_silent(kit:RefCounted,parent:Node3D) -> void:
	for mesh:MeshInstance3D in kit.mount(parent):mesh.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
