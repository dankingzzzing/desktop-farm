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

var _rig: Node3D
var _wing_left: Node3D
var _wing_right: Node3D
var _pouch: Node3D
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

## Trigger only after a real planting transaction. Interrupted animations
## simply retarget from the currently visible pose; the farm owns progress.
func show_sow(world_position: Vector3) -> void:
	if not _has_dock or not is_inside_tree() or not world_position.is_finite():return
	_launch = _rig.global_position
	_target = world_position
	_land_from_yaw = _rig.global_rotation.y
	var travel := Vector2(_target.x-_launch.x,_target.z-_launch.z).length()
	var return_distance := Vector2(_target.x-_dock_world.x,_target.z-_dock_world.z).length()
	_flight_time = clampf(.31 + maxf(travel,return_distance)*.043,.42,.76)
	_out_yaw = _yaw_between(_launch,_target,_land_from_yaw)
	_elapsed = 0.
	_active = true
	_sync_blocked_flag()
	_hide_seeds()
	set_process(true)

func set_standby_blocked(blocked: bool) -> void:
	_standby_blocked = blocked
	_sync_blocked_flag()

func standby_blocked() -> bool:
	return _standby_blocked

func _sync_blocked_flag() -> void:
	if _blocked_flag != null:_blocked_flag.visible = _has_dock and _standby_blocked and not _active

func is_sowing() -> bool:
	return _active

func _process(delta: float) -> void:
	_elapsed += delta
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
		_animate_seeds(t)
		return
	var back := (hover - SWITCH_TIME)/_flight_time
	if back >= 1.:
		_finish()
		return
	_hide_seeds()
	_pouch.rotation.x = 0.
	var exit_yaw := _yaw_between(_target,_dock_world,_out_yaw)
	var park_yaw := lerp_angle(exit_yaw,PARK_YAW,smoothstep(.66,1.,back))
	_flight(_target+Vector3.UP*.58,_dock_world+Vector3.UP*PARK_HEIGHT,back,_out_yaw,park_yaw)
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
	_rig.global_position = _dock_world + Vector3.UP*PARK_HEIGHT
	_rig.global_rotation = Vector3(0.,PARK_YAW,0.)
	_pouch.rotation.x = 0.
	_wing_pose(-.23)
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
	_oval(_pouch,"LinenSeedBag",Vector3(.007,-.019,.002),Vector3(.225,.208,.182),"d6ae72")
	_oval(_pouch,"GatheredCollar",Vector3(.007,.066,.014),Vector3(.156,.054,.132),"e3c38b")
	_oval(_pouch,"SageDrawstring",Vector3(.007,.067,.016),Vector3(.158,.019,.135),"5a7958")
	_box(_pouch,"Harness",Vector3(.002,.037,-.106),Vector3(.043,.046,.146),"967249")
	_oval(_pouch,"SeedKnot",Vector3(.006,.076,.085),Vector3(.034,.033,.027),"6b8558")
	for side: float in [-1.,1.]:
		var leaf := _oval(_pouch,"FeltLeaf",Vector3(.009+side*.018,.005,.091),Vector3(.027,.049,.010),"6b8654")
		leaf.rotation.z = side*.55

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
