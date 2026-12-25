extends Node3D
## A presentation-only replay of successful farm work. No Farm, save, or economy
## references: animation cannot water, harvest, spend, or retry anything.

const Craft := preload("res://scripts/mesh_craft.gd")
const PACK_START := Vector3(.332,.185,-.258)
const PACK_END := Vector3(-.144,.654,-.258)
const FLIGHT_COUNT := 6
const CART_PATH := "res://assets/farm_automation/sprinkler_cart_cc0.glb"
const COMBINE_PATH := "res://assets/farm_automation/combine_cc0.glb"
const WATER_STEP := .52
const HARVEST_STEP := .58
const RETURN_TIME := .66
const MAX_TARGETS := 8
const MAX_REACH := 11.0
# Legacy cart is rendered at .62 scale and can spray the far end of the
# widened J17 parcel: 13 local metres = 8.06 world metres at normal scale.
# The harvester retains its previous bound and aisle behavior.
const WATER_MAX_REACH := 13.0
const WATER_DROPS := 16
const WATER_THREADS := 6
const CHAFF_BITS := 7

static var _models: Dictionary[String,PackedScene] = {}

var _kind := ""
var _level:=1
var _packing:Node3D
var _packing_flap:Node3D
var _flights:Array[MeshInstance3D]=[]
var _standard_bin:Array[Node3D]=[]
var _park_yaw := 0.0
var _body: Node3D
var _head: Node3D
var _reel: Node3D
var _fx: Node3D
var _latch: Node3D
var _stop_paddle: Node3D
var _stop_inlay: Node3D
var _standby_blocked := false
var _drops: Array[MeshInstance3D] = []
var _threads: Array[MeshInstance3D] = []
var _targets: Array[Vector3] = []
var _route: Array[Vector3] = []
var _headings: Array[float] = []
var _leg_times: Array[float] = []
var _leg_targets: Array[int] = []
var _elapsed := 0.0

## X+ of the machine's body is its working end. The root remains unrotated so
## a caller's machine.to_local(tile_global_position) is always authoritative.
static func build(kind: String, row_axis := Vector3.RIGHT) -> Node3D:
	if kind not in ["irrigation","harvest"]:
		return null
	var node := Node3D.new()
	node.set_script(load("res://scripts/farm_automation_machinery.gd"))
	node.call("_setup",kind,row_axis)
	return node

func _setup(kind: String, row_axis: Vector3) -> void:
	_kind = kind
	set_meta("automation_level",1)
	name = "IrrigationMachine" if _kind=="irrigation" else "HarvestMachine"
	_park_yaw = _yaw(row_axis,0.0)
	_body = Node3D.new()
	_body.name = "MachineryBody"
	_body.rotation.y = _park_yaw
	add_child(_body)
	_fx = Node3D.new()
	_fx.name = "WorkFx"
	add_child(_fx)
	if _kind=="irrigation":
		_assemble_irrigator()
	else:
		_assemble_harvester()
	_fit_standby_latch()
	_fx.hide()

func _ready() -> void:
	set_process(false)

static func _model(path: String) -> Node3D:
	var packed: PackedScene = _models.get(path)
	if packed==null and ResourceLoader.exists(path,"PackedScene"):
		packed=load(path) as PackedScene
		if packed!=null:_models[path]=packed
	if packed!=null:
		return packed.instantiate() as Node3D
	# Source checkouts can run headless before the editor's import pass. Keep
	# raw GLB loading as a fallback; exports normally use the imported scene.
	var doc := GLTFDocument.new()
	var source := GLTFState.new()
	if doc.append_from_file(path,source)!=OK:return null
	var generated:=doc.generate_scene(source) as Node3D
	if generated==null:return null
	packed=PackedScene.new()
	if packed.pack(generated)==OK:_models[path]=packed
	return generated

func _mount_source(path: String, draw_scale: float) -> Node3D:
	var model := _model(path)
	if model==null:
		push_error("Missing farm machinery model: "+path)
		return null
	model.name = "SourceChassis"
	model.scale *= draw_scale
	_body.add_child(model)
	return model

func _assemble_irrigator() -> void:
	var model := _mount_source(CART_PATH,.48)
	if model!=null:
		var arm := model.find_child("sprinkler-arm",true,false) as Node3D
		if arm!=null:arm.hide()
	var brass := _material(Color("c99951"),.36)
	var iron := _material(Color("4c6255"),.22)
	_head=Node3D.new()
	_head.name="SwivelSprinklerHead"
	_head.position=Vector3(0,.5616,-.216)
	_body.add_child(_head)
	_box(_head,"HeadCollar",Vector3(0,.009,0),Vector3(.086,.042,.080),iron)
	_box(_head,"SwivelStem",Vector3(.044,.032,0),Vector3(.105,.039,.050),brass)
	_box(_head,"MouthHousing",Vector3(.107,.041,0),Vector3(.045,.050,.061),brass)
	_box(_head,"MouthBore",Vector3(.131,.044,0),Vector3(.004,.026,.037),iron)
	var streak := _material(Color(.53,.87,1.,.64),0.0)
	streak.transparency=BaseMaterial3D.TRANSPARENCY_ALPHA
	streak.shading_mode=BaseMaterial3D.SHADING_MODE_UNSHADED
	var strand := BoxMesh.new()
	strand.size=Vector3(.011,1.0,.011)
	for i in WATER_THREADS:
		_threads.append(_add_mesh(_fx,"Jet%d"%i,strand,Vector3.ZERO,streak))
	var mist := SphereMesh.new()
	mist.radius=.021
	mist.height=.042
	mist.radial_segments=6
	mist.rings=2
	for i in WATER_DROPS:
		_drops.append(_add_mesh(_fx,"Droplet%d"%i,mist,Vector3.ZERO,streak))

func _assemble_harvester() -> void:
	var source:=_mount_source(COMBINE_PATH,.245)
	if source!=null:
		for id:String in ["grain-body","unloading-auger","auger-discharge"]:
			var component:=source.find_child(id,true,false) as Node3D
			if component!=null:_standard_bin.append(component)
	var steel:=_material(Color("b7b09a"),.30)
	var painted:=_material(Color("8a9d5b"),.10)
	var dark:=_material(Color("4d5546"),.12)
	_box(_body,"CutterCasing",Vector3(.357,.103,0),Vector3(.167,.077,.646),painted)
	for side:float in [-1.,1.]:
		_box(_body,"CutterSideCheek",Vector3(.395,.146,side*.299),Vector3(.141,.134,.041),painted)
		for tooth in 3:
			var z:=side*(.047+.08*tooth)
			_box(_body,"CutterFinger",Vector3(.435,.074,z),Vector3(.055,.027,.034),steel)
	_reel=Node3D.new()
	_reel.name="PickUpReel"
	_reel.position=Vector3(.384,.153,0)
	_body.add_child(_reel)
	_box(_reel,"Axle",Vector3.ZERO,Vector3(.036,.036,.571),dark)
	for i in 4:
		var stroke:=Node3D.new()
		stroke.rotation.z=TAU*i/4.
		_reel.add_child(stroke)
		_box(stroke,"Grate",Vector3(0,.058,0),Vector3(.019,.022,.557),steel)
		for side:float in [-1.,1.]:
			_box(stroke,"ReelArm",Vector3(0,.029,side*.264),Vector3(.022,.062,.022),dark)
	var chaff:=BoxMesh.new()
	chaff.size=Vector3(.030,.010,.017)
	var fleck := _material(Color("c4c88a"),.0)
	for i in CHAFF_BITS:
		_drops.append(_add_mesh(_fx,"LeafFleck%d"%i,chaff,Vector3.ZERO,fleck))

## Custom compact packing assembly in the existing CC0 combine wheelbase.
## Standalone grain conveyor imports were too large (even the smallest
## full model includes its own field wheels and support frame); the fit-up
## depicts the same feed/roll/discharge logic with no second vehicle.
func _fit_packing_deck() -> void:
	_packing=Node3D.new()
	_packing.name="HarvestPackingDeck"
	_body.add_child(_packing)
	var steel:=Color("a0a99c")
	var alloy:=Color("3f6458")
	var rubber:=Color("414c46")
	var birch:=Color("c5a671")
	var boards:=Color("a7895a")
	var brass:=Color("cb9d58")
	var kit:=Craft.new()
	kit.box(Vector3(-.100,.487,.018),Vector3(.255,.031,.450),"CarrierChannel",alloy)
	kit.box(Vector3(-.100,.510,.018),Vector3(.230,.019,.397),"CarrierWeb",steel)
	for i in 2:
		var crate:=Node3D.new()
		crate.name="CrateL" if i==0 else "CrateR"
		crate.position=Vector3(-.100,.534,-.081 if i==0 else .116)
		_packing.add_child(crate)
		var frame:=Craft.new()
		frame.box(Vector3.ZERO,Vector3(.217,.022,.165),"WoodPallet",boards)
		for side:float in [-1.,1.]:
			for y:float in [.037,.079]:
				frame.box(Vector3(side*.102,y,0),Vector3(.017,.029,.171),"OpenCrateSlats",birch)
				frame.box(Vector3(0,y,side*.077),Vector3(.204,.029,.017),"OpenCrateSlats",birch)
			for z:float in [-.076,.076]:
				frame.box(Vector3(side*.101,.055,z),Vector3(.023,.103,.022),"CornerIron",alloy)
			frame.box(Vector3(side*.104,.096,0),Vector3(.022,.017,.174),"WearRim",alloy)
			frame.box(Vector3(0,.096,side*.078),Vector3(.200,.017,.022),"WearRim",alloy)
			frame.box(Vector3(side*.118,.072,0),Vector3(.026,.018,.067),"HandGrip",brass)
		for mesh:MeshInstance3D in frame.mount(crate):mesh.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF

	# Stepped lift from the existing header to a pair of open bins; keep all
	# attachments between the original wheel sides and fore/aft header.
	var span:=PACK_END-PACK_START
	var axis:=span.normalized()
	var belt_basis:=Basis(Quaternion(Vector3.UP,axis))
	kit.add(_packing_box(Vector3(.027,span.length()+.027,.108)),Transform3D(belt_basis,PACK_START.lerp(PACK_END,.5)),"ConveyorBed",alloy)
	var normal:=belt_basis.x.normalized()
	if normal.y<0.:normal=-normal
	kit.add(_packing_box(Vector3(.016,span.length(),.075)),Transform3D(belt_basis,PACK_START.lerp(PACK_END,.5)+normal*.022),"RubberTrack",rubber)
	for at:Vector3 in [PACK_START,PACK_END]:
		kit.rod(at-Vector3.BACK*.054,at+Vector3.BACK*.054,.027,"TurnDrums",steel,.027,8)
		kit.rod(at-Vector3.BACK*.056,at-Vector3.BACK*.042,.038,"DriveCaps",brass,.030,8)
	for side:float in [-1.,1.]:
		var rail:=Vector3.BACK*.054*side+normal*.017
		kit.rod(PACK_START+rail,PACK_END+rail,.012,"TubeGuides",steel,.012,6)
	kit.rod(Vector3(-.160,.485,-.206),PACK_END-Vector3.UP*.026,.020,"LiftSupport",alloy,.020,6)
	kit.rod(Vector3(.025,.206,-.201),PACK_START.lerp(PACK_END,.44),.018,"LiftSupport",alloy,.018,6)
	var chute:=Craft.new()
	var a:=Vector3(-.149,.641,-.229)
	var b:=Vector3(-.149,.655,.122)
	var chute_dir:=b-a
	var chute_basis:=Basis(Quaternion(Vector3.UP,chute_dir.normalized()))
	chute.add(_packing_box(Vector3(.101,chute_dir.length(),.019)),Transform3D(chute_basis,a.lerp(b,.5)),"SplitChute",alloy)
	for x:float in [-.053,.053]:
		chute.rod(a+Vector3(x,.017,0),b+Vector3(x,.017,0),.009,"ChuteSides",steel,.009,6)
	for z:float in [-.081,.116]:
		chute.rod(Vector3(-.149,.641,z),Vector3(-.149,.625,z),.035,"DropFunnel",brass,.027,8)
	_packing_flap=Node3D.new()
	_packing_flap.name="DropGate"
	_packing_flap.position=Vector3(-.151,.674,.008)
	_packing.add_child(_packing_flap)
	_box(_packing_flap,"PivotPlate",Vector3(0,.005,0),Vector3(.068,.018,.087),_material(brass,.29))
	for part:Craft in [kit,chute]:
		for mesh:MeshInstance3D in part.mount(_packing):mesh.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var flight:=_packing_box(Vector3(.022,.034,.069))
	var flight_mat:=_material(Color("d9ba76"),.25)
	for i in FLIGHT_COUNT:
		var mesh:=_add_mesh(_packing,"BeltFlight%d"%i,flight,Vector3.ZERO,flight_mat)
		mesh.basis=belt_basis
		_flights.append(mesh)
	_packing_pose(0.,-1)

func _packing_box(size:Vector3) -> BoxMesh:
	var mesh:=BoxMesh.new()
	mesh.size=size
	return mesh

func _packing_pose(phase:float,bed:int) -> void:
	if not is_instance_valid(_packing):return
	# Belt phase/selector have no authority to mint cargo. They are simply
	# driven by the existing animation clock for the selected committed bed.
	for i in _flights.size():
		var flight:=_flights[i]
		var t:=fposmod(float(i)/float(FLIGHT_COUNT)+phase,1.)
		var normal:=flight.basis.x.normalized()
		if normal.y<0.:normal=-normal
		flight.position=PACK_START.lerp(PACK_END,t)+normal*.036
	_packing_flap.rotation.x=0. if bed<0 else (-.34 if bed%2==0 else .34)

## A level edit never stops a moving actor or starts its own service.
func set_automation_level(level:int) -> void:
	level=clampi(level,1,2)
	if level==_level:return
	_level=level
	set_meta("automation_level",level)
	if _kind!="harvest":return
	if level==2 and not is_instance_valid(_packing):_fit_packing_deck()
	if is_instance_valid(_packing):_packing.visible=level==2
	for node:Node3D in _standard_bin:node.visible=level==1

func target_points() -> PackedVector3Array:
	var result:=PackedVector3Array()
	for point:Vector3 in _targets:result.append(to_global(point))
	return result

# The service latch is bolted to the chassis. The paddle lies flat while
# waiting or working, and only stands up to show the carved X when blocked.
func _fit_standby_latch() -> void:
	_latch=Node3D.new()
	_latch.name="StandbyLatch"
	_latch.position=Vector3(-.143,.338,.183) if _kind=="irrigation" else Vector3(-.140,.517,.223)
	_latch.rotation.y=-.38
	_body.add_child(_latch)
	var iron:=_material(Color("4d4e40"),.34)
	var brass:=_material(Color("c7a166"),.42)
	var oak:=_material(Color("936044"),.04)
	var ash:=_material(Color("f2dcac"),.08)
	var post:=.263 if _kind=="irrigation" else .099
	_box(_latch,"ChassisShoe",Vector3(0,-post,-.029),Vector3(.085,.029,.122),iron)
	_box(_latch,"HingeStem",Vector3(0,-post*.5,0),Vector3(.036,post,.038),iron)
	_box(_latch,"HingePin",Vector3.ZERO,Vector3(.046,.042,.080),brass)
	_stop_paddle=Node3D.new()
	_stop_paddle.name="StopPaddle"
	_latch.add_child(_stop_paddle)
	_box(_stop_paddle,"PaddleTongue",Vector3(0,.045,0),Vector3(.020,.101,.043),brass)
	var octagon:=CylinderMesh.new()
	octagon.top_radius=.084
	octagon.bottom_radius=.084
	octagon.height=.024
	octagon.radial_segments=8
	octagon.rings=0
	var paddle:=_add_mesh(_stop_paddle,"OakFace",octagon,Vector3(0,.137,0),oak)
	paddle.rotation.z=PI*.5
	_stop_inlay=Node3D.new()
	_stop_inlay.name="CarvedCross"
	_stop_paddle.add_child(_stop_inlay)
	for side:float in [-1.0,1.0]:
		for angle:float in [-.785,.785]:
			var stave:=_box(_stop_inlay,"AshStroke",Vector3(side*.013,.137,0),Vector3(.008,.121,.024),ash)
			stave.rotation.x=angle
	_sync_standby_latch()

## Cosmetic only. Never abort an accepted job; update the eventual idle pose.
func set_standby_blocked(blocked: bool) -> void:
	if _standby_blocked==blocked:return
	_standby_blocked=blocked
	_sync_standby_latch()

func _sync_standby_latch() -> void:
	if not is_instance_valid(_latch):return
	var raised:=_standby_blocked and _targets.is_empty()
	_stop_paddle.rotation.z=0.0 if raised else -PI*.5
	_stop_inlay.visible=raised
	_latch.set_meta("blocked",raised)

## Replay currently accepted targets only. Refuse implausible/duplicate local
## coordinates; a repeated visual call is safe and cannot touch farm state.
func play(targets: Array[Vector3], aisle_z: float = INF) -> void:
	stop()
	var reach:=WATER_MAX_REACH if _kind=="irrigation" else MAX_REACH
	for p:Vector3 in targets:
		if _targets.size()>=MAX_TARGETS:break
		if not p.is_finite() or p.length_squared()>reach*reach:continue
		var duplicate:=false
		for previous:Vector3 in _targets:
			if previous.distance_squared_to(p)<.0001:
				duplicate=true
				break
		if not duplicate:_targets.append(p)
	if _targets.is_empty():return
	if _kind=="harvest":_plan_route(aisle_z)
	_sync_standby_latch()
	_fx.show()
	set_process(true)
	_process(0.0)

func stop() -> void:
	_elapsed=0.0
	_targets.clear()
	_route.clear()
	_headings.clear()
	_leg_times.clear()
	_leg_targets.clear()
	set_process(false)
	if is_instance_valid(_fx):_fx.hide()
	if is_instance_valid(_body):
		_body.position=Vector3.ZERO
		_body.rotation.y=_park_yaw
	if is_instance_valid(_head):_head.rotation.y=0.0
	if is_instance_valid(_reel):_reel.rotation.z=0.0
	if _level==2:_packing_pose(0.,-1)
	_sync_standby_latch()

func _process(delta: float) -> void:
	if _targets.is_empty():
		stop()
		return
	_elapsed+=maxf(0.,delta)
	if _kind=="irrigation":
		_water_frame()
	else:
		_harvest_frame(delta)

func _water_frame() -> void:
	var i:=int(_elapsed/WATER_STEP)
	if i>=_targets.size():
		stop()
		return
	var goal:=_targets[i]+Vector3.UP*.04
	var base:=_body.transform*_head.position
	_head.rotation.y=wrapf(_yaw(goal-base,_park_yaw)-_park_yaw,-PI,PI)
	var start:=_body.transform*_head.transform*Vector3(.134,.044,0)
	var crown:=clampf(goal.distance_to(start)*.13,.18,.87)
	var f:=fposmod(_elapsed,WATER_STEP)/WATER_STEP
	var spread:=minf(1.,f*5.0)
	for j in _threads.size():
		var a := float(j)/float(_threads.size())
		var b := minf(a+.085,spread)
		var piece := _threads[j]
		piece.visible=b>a
		if piece.visible:_point_strand(piece,_arc(start,goal,crown,a),_arc(start,goal,crown,b))
	var side:=Vector3(goal.z-start.z,0,start.x-goal.x).normalized()
	for j in _drops.size():
		var t:=fposmod(f*1.8+float(j)/float(_drops.size()),1.)
		var drop:=_drops[j]
		drop.visible=t<=spread
		if drop.visible:
			drop.position=_arc(start,goal,crown,t)+side*(sin(1.6*j)*.125*t)
			drop.scale=Vector3.ONE*lerpf(.62,1.24,t)

func _plan_route(aisle_z: float) -> void:
	if is_finite(aisle_z) and absf(aisle_z)<=MAX_REACH:
		# Both live crop rows flank this clear service aisle. Drive along it,
		# turn into only the accepted bed, then back out along the same track.
		var gate:=Vector3(0,0,aisle_z)
		_add_leg(gate)
		var order: Array[int] = []
		for i in _targets.size():order.append(i)
		order.sort_custom(func(a: int,b: int) -> bool: return absf(_targets[a].x) < absf(_targets[b].x))
		for i in order:
			var p:=_targets[i]
			var approach:=Vector3(p.x,0,aisle_z)
			_add_leg(approach)
			var heading:=_yaw(p-approach,_park_yaw)
			var nose:=Vector3(cos(heading),0,-sin(heading))*.398
			_add_leg(p-nose,i,heading)
			_add_leg(approach,-1,heading)
		_add_leg(gate)
	else:
		# Standalone callers without plot geometry can still show the original
		# short presentation; the shipping garden always supplies an aisle.
		for i in _targets.size():
			var from:=Vector3.ZERO if _route.is_empty() else _route[-1]
			var heading:=_yaw(_targets[i]-from,_park_yaw)
			var nose:=Vector3(cos(heading),0,-sin(heading))*.398
			_add_leg(_targets[i]-nose,i,heading)
	_add_leg(Vector3.ZERO,-1,_park_yaw)

func _add_leg(at: Vector3, target := -1, heading: float = INF) -> void:
	var from:=Vector3.ZERO if _route.is_empty() else _route[-1]
	var distance:=at.distance_to(from)
	if distance<.005 and target<0:return
	_route.append(at)
	_headings.append(heading if is_finite(heading) else _yaw(at-from,_park_yaw))
	_leg_times.append(HARVEST_STEP if target>=0 else clampf(distance*.14,.14,RETURN_TIME))
	_leg_targets.append(target)

func _harvest_frame(delta: float) -> void:
	var left:=_elapsed
	var i:=0
	while i<_leg_times.size() and left>=_leg_times[i]:
		left-=_leg_times[i]
		i+=1
	if i>=_leg_times.size():
		stop()
		return
	var target:=_leg_targets[i]
	var from:=Vector3.ZERO if i==0 else _route[i-1]
	var f:=left/_leg_times[i]
	_body.position=from.lerp(_route[i],smoothstep(0.,.86,f) if target>=0 else smoothstep(0.,1.,f))
	_body.rotation.y=lerp_angle(_body.rotation.y,_headings[i],clampf(delta*12.,0.,1.))
	_reel.rotation.z=-_elapsed*15.0 if target>=0 else 0.
	if _level==2:_packing_pose(_elapsed*1.42 if target>=0 else 0.,target)
	_fx.visible=target>=0 and f>.55
	if not _fx.visible:return
	var goal:=_targets[target]+Vector3.UP*.09
	var nose:=_body.transform*Vector3(.37,.24,0)
	for j in _drops.size():
		var t:=clampf((f-.55)*2.25-float(j)*.036,0.,1.)
		var bit:=_drops[j]
		bit.visible=t>.015
		bit.position=_arc(goal,nose,.17,t)+Vector3(0,0,sin(j*2.60)*.105*(1.-t))
		bit.rotation=Vector3(t*TAU,t*j,t*PI*.8)
		bit.scale=Vector3.ONE*(1.-t*.65)

func _arc(a: Vector3, b: Vector3, crown: float, t: float) -> Vector3:
	return a.lerp(b,t)+Vector3.UP*(4.*crown*t*(1.-t))

func _point_strand(piece: MeshInstance3D, a: Vector3, b: Vector3) -> void:
	var up:=(b-a).normalized()
	var axis:=Vector3.RIGHT if absf(up.dot(Vector3.BACK))>.95 else Vector3.BACK
	var right:=up.cross(axis).normalized()
	piece.transform=Transform3D(Basis(right,up*a.distance_to(b),right.cross(up)),a.lerp(b,.5))

func _yaw(direction: Vector3, fallback: float) -> float:
	if not direction.is_finite() or Vector2(direction.x,direction.z).length_squared()<.0001:return fallback
	return atan2(-direction.z,direction.x)

func _material(color: Color, metal: float) -> StandardMaterial3D:
	var mat:=StandardMaterial3D.new()
	mat.albedo_color=color
	mat.metallic=metal
	mat.roughness=.68
	return mat

func _box(parent: Node3D, id: String, at: Vector3, size: Vector3, mat: Material) -> MeshInstance3D:
	var mesh:=BoxMesh.new()
	mesh.size=size
	return _add_mesh(parent,id,mesh,at,mat)

func _add_mesh(parent: Node3D, id: String, mesh: Mesh, at: Vector3, mat: Material) -> MeshInstance3D:
	var node:=MeshInstance3D.new()
	node.name=id
	node.mesh=mesh
	node.material_override=mat
	node.position=at
	node.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	parent.add_child(node)
	return node
