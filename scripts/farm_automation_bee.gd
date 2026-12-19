extends Node3D
## Cosmetic worker: receives a successful sow target from the farm scene.
## This component has no save, inventory, crop, or automation dependencies.
const BEE_SCENE := preload("res://assets/farm_worker/sowing_bee.glb")
const PARK_HEIGHT := .56
const DIP_HEIGHT := .38
const SWITCH_TIME := .43
const PARK_YAW := PI * .5
const SEED_X := [-.075, .041, .068]
const SEED_Z := [.030, -.053, .048]
const TWIN_PARK_HEIGHT := .62
const MAX_WORK_RADIUS := 9.0
const SAME_ROW_TOLERANCE := .32
const MAX_RECEIPT_POINTS := 12

var _rig: Node3D
var _wing_left: Node3D
var _wing_right: Node3D
var _pouch: Node3D
var _single_bag: Node3D
var _twin_satchel: Node3D
var _twin_dock: Node3D
var _hatches: Array[Node3D] = []
var _origins: Array[Node3D] = []
var _level := 1
var _fitted_level := 1
var _route: Array[Vector3] = []
var _leg := 0
var _blocked_flag: Node3D
var _standby_blocked := false
var _seed_meshes: Array[MeshInstance3D] = []
var _dock_world := Vector3.ZERO
var _launch := Vector3.ZERO
var _target := Vector3.ZERO
var _has_dock := false
var _active := false
var _elapsed := 0.
var _flight_time := .4
var _out_yaw := PARK_YAW
var _land_from_yaw := PARK_YAW
var _paints: Dictionary = {}

func _ready() -> void:
	if _rig != null:return
	visible = false
	set_process(false)
	var dock := Node3D.new()
	dock.name = "SeedWorkerDock"
	add_child(dock)
	_build_dock(dock)
	_rig = Node3D.new()
	_rig.name = "WorkerFlightRig"
	add_child(_rig)
	var look := BEE_SCENE.instantiate() as Node3D
	_rig.add_child(look)
	_wing_left = look.find_child("WingLeft",true,false) as Node3D
	_wing_right = look.find_child("WingRight",true,false) as Node3D
	_build_pouch()
	_build_seed_meshes()
	set_meta("automation_level",_level)
	_sync_equipment()

## Anchor is a world-space soil surface point, not the bee's flight height.
## Reapplying the same dock does not restart or cut a sow animation.
func park(world_position: Vector3) -> void:
	if not is_inside_tree() or not world_position.is_finite():return
	if _has_dock and world_position.is_equal_approx(_dock_world):return
	_dock_world = world_position
	_has_dock = true
	global_position = world_position
	visible = true
	_finish()

func set_automation_level(level: int) -> void:
	var next := clampi(level,1,2)
	if _level==next:return
	_level=next
	set_meta("automation_level",_level)
	# Refit at service, not in midair. Existing durable jobs keep the luggage
	# they dispatched with; the next receipt always obeys the new capacity.
	if _rig==null or _active:return
	_sync_equipment()
	if _has_dock:_finish()

func _hover_park_height() -> float:
	return TWIN_PARK_HEIGHT if _fitted_level==2 else PARK_HEIGHT

func _sync_equipment() -> void:
	_fitted_level=_level
	if _level==2 and _twin_dock==null:
		_build_twin_dock(get_node("SeedWorkerDock") as Node3D)
		_build_twin_satchel()
	if _twin_dock:
		_twin_dock.visible=_level==2
		_twin_satchel.visible=_level==2
	_single_bag.visible=_level==1

## Trigger only after a real planting transaction; no worker can plant on its
## own. A newer receipt supersedes the visual, starting at the current pose.
func show_sow(world_position: Vector3) -> void:
	show_sow_batch([world_position])

func show_sow_batch(targets: Array[Vector3]) -> void:
	if not _has_dock or not is_inside_tree():return
	var route: Array[Vector3] = []
	for i in mini(targets.size(),MAX_RECEIPT_POINTS):
		var point:=targets[i]
		if not point.is_finite() or point.distance_squared_to(_dock_world)>MAX_WORK_RADIUS*MAX_WORK_RADIUS:continue
		if not route.is_empty():
			var first:=route[0]
			if absf(point.z-first.z)>SAME_ROW_TOLERANCE:continue
			if Vector2(point.x-first.x,point.z-first.z).length_squared()<.04:continue
		route.append(point)
		if route.size()>=_level:break
	if route.is_empty():return
	if _fitted_level!=_level:_sync_equipment()
	_route=route
	_leg=0
	_active=true
	_begin_leg(_rig.global_position,_rig.global_rotation.y)
	_sync_blocked_flag()
	set_process(true)

func _begin_leg(from: Vector3, from_yaw: float) -> void:
	_launch=from
	_target=_route[_leg]
	_land_from_yaw=from_yaw
	var travel:=Vector2(_target.x-from.x,_target.z-from.z).length()
	var return_distance:=Vector2(_target.x-_dock_world.x,_target.z-_dock_world.z).length()
	_flight_time=clampf(.31+maxf(travel,return_distance)*.043,.42,.76)
	_out_yaw=_yaw_between(from,_target,from_yaw)
	_elapsed=0.
	_pouch.rotation.x=0.
	_hide_seeds()
	_pose_hatches(0.)

func set_standby_blocked(blocked: bool) -> void:
	_standby_blocked = blocked
	_sync_blocked_flag()

func standby_blocked() -> bool:
	return _standby_blocked

func _sync_blocked_flag() -> void:
	if _blocked_flag != null:_blocked_flag.visible = _has_dock and _standby_blocked and not _active

func is_sowing() -> bool:
	return _active

## Read-only public replay telemetry, in the same world-space coordinates as soil.
func target_points() -> PackedVector3Array:
	return PackedVector3Array(_route)

func _process(delta: float) -> void:
	if not _active:return
	_elapsed += delta
	# At most one intermediate handoff. Consume overshoot even when the
	# window stalls, so a frame jump cannot pin a hover or replay the first bed.
	if _leg+1<_route.size() and _elapsed>=_flight_time+SWITCH_TIME:
		var spill:=_elapsed-_flight_time-SWITCH_TIME
		_leg+=1
		_begin_leg(_target+Vector3.UP*.58,_out_yaw)
		_elapsed=spill
	if _elapsed < _flight_time:
		var t := _elapsed / _flight_time
		_flight(_launch,_target+Vector3.UP*.58,t,_land_from_yaw,_out_yaw)
		_wing_pose(.05 + .41 * sin(_elapsed*TAU*10.8))
		return
	var hover := _elapsed - _flight_time
	if hover < SWITCH_TIME:
		var t := hover / SWITCH_TIME
		var dip := sin(PI*t)
		_rig.global_position = _target + Vector3.UP * lerpf(.58,DIP_HEIGHT,dip)
		_rig.global_rotation = Vector3(-.26*dip,_out_yaw,.025*dip)
		_pouch.rotation.x = .24 * dip
		_wing_pose(.08 + .46 * sin(_elapsed*TAU*11.8))
		_pose_hatches(smoothstep(.17,.37,t)*(1.-smoothstep(.72,1.,t)))
		_animate_seeds(t)
		return
	var back := (hover - SWITCH_TIME)/_flight_time
	if back >= 1.:
		_finish()
		return
	_hide_seeds()
	_pouch.rotation.x = 0.
	_pose_hatches(0.)
	var exit_yaw := _yaw_between(_target,_dock_world,_out_yaw)
	var park_yaw := lerp_angle(exit_yaw,PARK_YAW,smoothstep(.66,1.,back))
	_flight(_target+Vector3.UP*.58,_dock_world+Vector3.UP*_hover_park_height(),back,_out_yaw,park_yaw)
	_wing_pose(lerpf(.05,-.23,smoothstep(.7,1.,back)) + .41*(1.-pow(back,8.))*sin(_elapsed*TAU*10.8))

func _flight(from: Vector3, to: Vector3, t: float, yaw_from: float, yaw_to: float) -> void:
	var eased := smoothstep(0.,1.,t)
	_rig.global_position = from.lerp(to,eased) + Vector3.UP * sin(PI*t)*.55
	var yaw := lerp_angle(yaw_from,yaw_to,smoothstep(0.,.33,t))
	_rig.global_rotation = Vector3(.10*sin(PI*t),yaw,.07*sin(TAU*t))

func _yaw_between(from: Vector3, to: Vector3, fallback: float) -> float:
	var v := Vector2(to.x-from.x,to.z-from.z)
	return fallback if v.length_squared()<.0025 else atan2(-v.x,-v.y)

func _wing_pose(angle: float) -> void:
	if _wing_left != null:_wing_left.rotation.z = angle
	if _wing_right != null:_wing_right.rotation.z = -angle

func _finish() -> void:
	_active = false
	set_process(false)
	_route.clear()
	_leg=0
	if _fitted_level!=_level:_sync_equipment()
	_rig.global_position = _dock_world + Vector3.UP*_hover_park_height()
	_rig.global_rotation = Vector3(0.,PARK_YAW,0.)
	_pouch.rotation.x = 0.
	_wing_pose(-.23)
	_pose_hatches(0.)
	_hide_seeds()
	_sync_blocked_flag()

func _animate_seeds(hover: float) -> void:
	# The seed glints replay one representative already completed job. They
	# are short-lived meshes and cannot be collected or change the crop.
	for i in _seed_meshes.size():
		var t := (hover-.25-i*.065)/.58
		var seed := _seed_meshes[i]
		seed.visible = t>=0. and t<1.
		if not seed.visible:continue
		var start := _pouch.global_position + Vector3.DOWN*.10
		if _fitted_level==2:start=_origins[mini(_leg,_origins.size()-1)].global_position
		var finish := _target + Vector3(SEED_X[i],.046,SEED_Z[i])
		seed.global_position = start.lerp(finish,t*t)
		seed.rotation = Vector3(t*4.,float(i),t*3.)
		seed.scale = Vector3.ONE * lerpf(1.,.28,smoothstep(.63,1.,t))

func _hide_seeds() -> void:
	for seed in _seed_meshes:seed.hide()

func _build_dock(parent: Node3D) -> void:
	# A small hexagonal landing pad sunk onto timber legs; no collision or
	# clearance requests. Only this worker can stand on the prop.
	for side: float in [-1.,1.]:
		_box(parent,"CedarLeg",Vector3(side*.109,.109,0),Vector3(.062,.218,.132),"997656")
		_box(parent,"FootPad",Vector3(side*.109,.021,0),Vector3(.112,.042,.217),"795542")
	_box(parent,"Crossbar",Vector3(0,.112,0),Vector3(.273,.055,.064),"866349")
	var edge := _disc(parent,"HoneycombLandingPad",Vector3(0,.227,0),.232,.063,6,"996245")
	edge.scale.z = .82
	var deck := _disc(parent,"SageDeck",Vector3(0,.266,0),.217,.030,6,"7b9c6f")
	deck.scale.z = .82
	var seal := _disc(parent,"SeedDockStamp",Vector3(0,.284,0),.079,.007,6,"f0d695")
	seal.scale.z = .76
	var notch := _oval(parent,"SplitGrain",Vector3(0,.289,-.005),Vector3(.041,.009,.066),"b2834b")
	notch.rotation.y = -.42
	# An inert hinged marker on the dock: appears only when this worker is
	# waiting for conditions, never announces work or interrupts a flight.
	_blocked_flag = Node3D.new()
	_blocked_flag.name = "BlockedFlag"
	_blocked_flag.position = Vector3(-.132,.281,.094)
	parent.add_child(_blocked_flag)
	var tab := _box(_blocked_flag,"AmberStandbyTab",Vector3(0,.031,0),Vector3(.071,.061,.015),"d9a65c")
	tab.rotation.x = -.19
	_box(_blocked_flag,"DarkDash",Vector3(0,.033,.010),Vector3(.035,.010,.004),"62533e")
	_box(_blocked_flag,"Hinge",Vector3.ZERO,Vector3(.077,.015,.023),"7b5843")
	_sync_blocked_flag()

func _build_pouch() -> void:
	_pouch = Node3D.new()
	_pouch.name = "CanvasSeedPouch"
	_pouch.position = Vector3(.052,-.121,.118)
	_rig.add_child(_pouch)
	_single_bag=Node3D.new()
	_single_bag.name="SingleLinenBag"
	_pouch.add_child(_single_bag)
	_oval(_single_bag,"LinenSeedBag",Vector3(.007,-.019,.002),Vector3(.225,.208,.182),"d6ae72")
	_oval(_single_bag,"GatheredCollar",Vector3(.007,.066,.014),Vector3(.156,.054,.132),"e3c38b")
	_oval(_single_bag,"SageDrawstring",Vector3(.007,.067,.016),Vector3(.158,.019,.135),"5a7958")
	_box(_single_bag,"Harness",Vector3(.002,.037,-.106),Vector3(.043,.046,.146),"967249")
	_oval(_single_bag,"SeedKnot",Vector3(.006,.076,.085),Vector3(.034,.033,.027),"6b8558")
	for side: float in [-1.,1.]:
		var leaf := _oval(_single_bag,"FeltLeaf",Vector3(.009+side*.018,.005,.091),Vector3(.027,.049,.010),"6b8654")
		leaf.rotation.z = side*.55

# A true geometry upgrade, not a different paint on the original stool. The
# forked dock is at most .63m wide, with two visibly separate resting pockets.
func _build_twin_dock(dock: Node3D) -> void:
	_twin_dock=Node3D.new()
	_twin_dock.name="TwinCradleServiceDock"
	dock.add_child(_twin_dock)
	_box(_twin_dock,"MortisedServiceRail",Vector3(0,.235,0),Vector3(.62,.066,.13),"886547")
	for i in 2:
		var side:=float(i*2-1)
		var cradle:=Node3D.new()
		cradle.name="CradleLeft" if i==0 else "CradleRight"
		cradle.position=Vector3(0.,0.,side*.215)
		_twin_dock.add_child(cradle)
		_box(cradle,"RaisedFloor",Vector3(0,.291,0.),Vector3(.405,.044,.182),"886547")
		_box(cradle,"DarkTrayInset",Vector3(0,.322,0.),Vector3(.272,.019,.107),"5b634a")
		_box(cradle,"RoundedGrip",Vector3(.052,.346,side*.085),Vector3(.329,.045,.039),"d4a96f").rotation.z=side*.04
		for x:float in [-1.,1.]:
			var end:=_box(cradle,"TaperedJaw",Vector3(x*.178,.369,0),Vector3(.052,.147,.143),"886547")
			end.rotation.z=-x*.26
			_box(cradle,"JawCap",Vector3(x*.193,.432,0),Vector3(.067,.035,.142),"d4a96f")
		_box(cradle,"WornRunner",Vector3(0,.084,0),Vector3(.417,.061,.129),"71543e")
		_box(cradle,"RunnerBrace",Vector3(.148,.156,0),Vector3(.059,.185,.067),"886547").rotation.z=-.36
		_box(cradle,"RunnerBrace",Vector3(-.148,.156,0),Vector3(.059,.185,.067),"886547").rotation.z=.36
		_bake_static_parts(cradle)
	_bake_static_parts(_twin_dock)

# The compartments hang under the abdomen, clear of the original GLB wing
# hinge. The two trapdoors use separate anchors so each releases its own load.
func _build_twin_satchel() -> void:
	_twin_satchel=Node3D.new()
	_twin_satchel.name="BraidedTwinSeedSatchel"
	_twin_satchel.position=Vector3(-.045,-.027,-.065)
	_pouch.add_child(_twin_satchel)
	_box(_twin_satchel,"SaddleBridge",Vector3(0.,.034,.011),Vector3(.285,.045,.123),"886547")
	for i in 2:
		var side:=float(i*2-1)
		var pack:=Node3D.new()
		pack.name="SeedSlotLeft" if i==0 else "SeedSlotRight"
		pack.position=Vector3(side*.123,-.041,0)
		_twin_satchel.add_child(pack)
		_oval(pack,"WovenCase",Vector3(0,.012,.012),Vector3(.165,.160,.191),"d4a96f")
		_oval(pack,"WovenShoulder",Vector3(0,.061,.009),Vector3(.156,.069,.181),"e4bf88")
		_oval(pack,"ReinforcedHem",Vector3(0,-.042,.034),Vector3(.150,.047,.153),"886547")
		_oval(pack,"ShadowedSeedSlot",Vector3(0,-.059,.045),Vector3(.096,.027,.101),"5b634a")
		var mouth:=Node3D.new();mouth.name="SeedSpout";mouth.position=Vector3(0,-.075,.056);pack.add_child(mouth);_origins.append(mouth)
		var hatch:=Node3D.new();hatch.name="HingedHatch";hatch.position=Vector3(0,-.062,.003);pack.add_child(hatch);_hatches.append(hatch)
		_box(hatch,"GatedFlap",Vector3(0.,0.,.035),Vector3(.113,.019,.105),"a47d52")
		_box(hatch,"HingePin",Vector3(0.,.009,0.),Vector3(.118,.022,.027),"d4a96f")
		_bake_static_parts(hatch)
		_bake_static_parts(pack)
	# Three actual interlaced cords sit across the outside face, not a texture.
	for strand in 3:
		var phase:=TAU*strand/3.
		var previous:=Vector3(-.153,.057+sin(phase)*.012,.111+cos(phase)*.009)
		for step in range(1,13):
			var t:=step/12.
			var theta:=phase+t*TAU*2.
			var next:=Vector3(lerpf(-.153,.153,t),.057+sin(theta)*.012+.02*sin(t*PI),.111+cos(theta)*.009)
			_braid_stitch(_twin_satchel,previous,next,["e4bf88","ac875a","caa272"][strand])
			previous=next
	_bake_static_parts(_twin_satchel)

func _pose_hatches(dip:float) -> void:
	for i in _hatches.size():
		_hatches[i].rotation.x=.90*dip if _fitted_level==2 and _leg==i else 0.

func _braid_stitch(parent:Node3D,from:Vector3,to:Vector3,hex:String) -> void:
	var stitch:=_disc(parent,"BraidedStitch",(from+to)*.5,.008,from.distance_to(to)*1.05,5,hex)
	var along:=from.direction_to(to)
	var perpendicular:=along.cross(Vector3.UP).normalized()
	stitch.basis=Basis(perpendicular,along,perpendicular.cross(along))

# Keep the detailed static lashing/pockets to one mesh per assembly, grouping
# surfaces by paint. Functional hinges and seed sockets remain free to move.
func _bake_static_parts(parent:Node3D) -> void:
	var paints:Dictionary={}
	for child in parent.get_children():
		var part:=child as MeshInstance3D
		if not part:continue
		var paint:=part.material_override
		if not paints.has(paint):
			var builder:=SurfaceTool.new()
			builder.begin(Mesh.PRIMITIVE_TRIANGLES)
			builder.set_material(paint)
			paints[paint]=builder
		var builder:SurfaceTool=paints[paint]
		builder.append_from(part.mesh,0,part.transform)
		parent.remove_child(part)
		part.queue_free()
	if paints.is_empty():return
	var assembly:=ArrayMesh.new()
	for builder:SurfaceTool in paints.values():builder.commit(assembly)
	var detail:=MeshInstance3D.new()
	detail.name="BakedGeometry"
	detail.mesh=assembly
	detail.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	parent.add_child(detail)

func _build_seed_meshes() -> void:
	for i in SEED_X.size():
		var seed := _oval(self,"VisualSeed%d"%i,Vector3.ZERO,Vector3(.040,.068,.039),"dfa866")
		seed.hide()
		_seed_meshes.append(seed)

func _paint(hex: String) -> Material:
	if not _paints.has(hex):
		var paint := StandardMaterial3D.new()
		paint.albedo_color = Color(hex)
		paint.roughness = .87
		_paints[hex] = paint
	return _paints[hex]

func _part(parent: Node3D, label: String, at: Vector3, mesh: Mesh, hex: String) -> MeshInstance3D:
	var p := MeshInstance3D.new()
	p.name = label
	p.position = at
	p.mesh = mesh
	p.material_override = _paint(hex)
	p.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	parent.add_child(p)
	return p

func _oval(parent: Node3D, label: String, at: Vector3, size: Vector3, hex: String) -> MeshInstance3D:
	var mesh := SphereMesh.new()
	mesh.radius = .5
	mesh.height = 1.
	mesh.radial_segments = 11
	mesh.rings = 5
	var part := _part(parent,label,at,mesh,hex)
	part.scale = size
	return part

func _box(parent: Node3D, label: String, at: Vector3, size: Vector3, hex: String) -> MeshInstance3D:
	var mesh := BoxMesh.new()
	mesh.size = size
	return _part(parent,label,at,mesh,hex)

func _disc(parent: Node3D, label: String, at: Vector3, radius: float, height: float, sides: int, hex: String) -> MeshInstance3D:
	var mesh := CylinderMesh.new()
	mesh.top_radius = radius
	mesh.bottom_radius = radius
	mesh.height = height
	mesh.radial_segments = sides
	mesh.rings = 0
	return _part(parent,label,at,mesh,hex)
