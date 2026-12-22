extends Node3D
## Installed irrigation hardware only. Every fitting is placed on paths from the
## farm scene. No gameplay, timers, collision bodies or reason to process frames.

const Art := preload("res://scripts/art_direction.gd")
const Craft := preload("res://scripts/mesh_craft.gd")
const Flow := preload("res://scripts/farm_irrigation_flow.gd")
const Regulator := preload("res://scripts/farm_irrigation_regulator.gd")
const GATE_MODEL := "res://assets/farm_irrigation/knife_gate_cc0.glb"
const GATE_SCALE := .64
const PIPE := Color("667d71")
const BRASS := Color("b58b53")
const CLAY := Color("e3c8a2")
const WOOD := Color("8e6548")
const DARK := Color("344b46")
const TRUNK_R := .036
const ROW_R := .026
const WHEEL_BASE := .309
const VALVE_TRAVEL := .070
const MATCH_SQUARED := .000225

static var _gate_resource: PackedScene

var _trunk := PackedVector3Array()
var _branches: Array[PackedVector3Array] = []
var _mouths: Array[PackedVector3Array] = []
var _entry: Array[int] = []
var _anchors: Array[PackedInt32Array] = []
var _wheel: Node3D
var _stem: MeshInstance3D
var _valve_pos := Vector3.INF
var _valve_open := false

var _gate_anchor := Vector3.INF
var _automation_level := 1
var _regulator: Node3D
var _gauge_needle: Node3D
var _flow_float: Node3D
# Keys are independent row (fixed) or nozzle (laid) presentation instances.
# Signal-driven: no frame polling and no second source of gameplay truth.
var _active_replays: Dictionary = {}

func _init() -> void:
	child_entered_tree.connect(_watch_flow)
	child_exiting_tree.connect(_unwatch_flow)

func _watch_flow(node:Node) -> void:
	if not node is Flow:return
	var flow:=node as Flow
	var id:=flow.get_instance_id()
	var callback:=_flow_activity.bind(id)
	if not flow.active_changed.is_connected(callback):flow.active_changed.connect(callback)
	if flow.is_playing():_flow_activity(true,id)

func _unwatch_flow(node:Node) -> void:
	if not node is Flow:return
	var flow:=node as Flow
	var id:=flow.get_instance_id()
	var callback:=_flow_activity.bind(id)
	if flow.active_changed.is_connected(callback):flow.active_changed.disconnect(callback)
	_flow_activity(false,id)

func _flow_activity(active:bool,id:int) -> void:
	if active and _valve_open:_active_replays[id]=true
	else:_active_replays.erase(id)
	_sync_witness()

func _sync_witness() -> void:
	if is_instance_valid(_flow_float):
		_flow_float.position.y=Regulator.WITNESS_LIFT if _valve_open and not _active_replays.is_empty() else 0.


## Pure visual retrofit. Upgrading must not rebuild the pipe or restart a
## real watering effect that is already traversing its physical route.
func set_automation_level(level:int) -> void:
	var normalized:=clampi(level,1,2)
	if level<1:normalized=1
	if _automation_level==normalized:return
	_automation_level=normalized
	_sync_regulator()

func _sync_regulator() -> void:
	if _automation_level<2:
		if is_instance_valid(_regulator):
			remove_child(_regulator)
			_regulator.queue_free()
		_regulator=null
		_gauge_needle=null
		_flow_float=null
		return
	if not _gate_anchor.is_finite() or is_instance_valid(_regulator):return
	_regulator=Regulator.build(_gate_anchor)
	add_child(_regulator)
	_gauge_needle=_regulator.get_node("PressureGauge/Needle") as Node3D
	_flow_float=_regulator.get_node("FlowWitness/Float") as Node3D
	_sync_gauge()
	_sync_witness()

func _sync_gauge() -> void:
	# Direction is a mechanical closed/feed cue, not a simulated measurement.
	if is_instance_valid(_gauge_needle):_gauge_needle.rotation.z=Regulator.FEED_ANGLE if _valve_open else Regulator.REST_ANGLE

## All coordinates are local rail centerlines. Branch[0] must match a trunk
## vertex. Explicit spray mouths share X/Z with a branch vertex, with placed
## height. Empty branches preserve row indexing on a partly opened field.
static func build(trunk: PackedVector3Array, branches: Array[PackedVector3Array],
		valve_index: int = 1, nozzles: Array[PackedVector3Array] = []) -> Node3D:
	if trunk.size()<2:return null
	for p:Vector3 in trunk:
		if not p.is_finite():return null
	var node:=Node3D.new()
	node.set_script(load("res://scripts/farm_irrigation_pipes.gd"))
	node.call("_assemble",trunk,branches,valve_index,nozzles)
	return node

func _assemble(trunk: PackedVector3Array, branches: Array[PackedVector3Array], valve_index: int,
		nozzles: Array[PackedVector3Array]) -> void:
	name="InstalledIrrigationPipes"
	_trunk=trunk.duplicate()
	var kit:=Craft.new()
	_route(kit,_trunk,TRUNK_R,"SupplyPipe")
	_build_inlet()
	var junctions:=Node3D.new()
	junctions.name="Manifold"
	add_child(junctions)
	for row in branches.size():
		var branch:=branches[row].duplicate()
		var mouths:=PackedVector3Array()
		var anchors:=PackedInt32Array()
		var entry:=_match_vertex(_trunk,branch[0]) if branch.size()>=2 else -1
		for p:Vector3 in branch:
			if not p.is_finite():entry=-1
		if entry>=0:
			# Snap only a validated near-identical junction, so the visible
			# distance there is zero and the replay shares the exact geometry.
			branch[0]=_trunk[entry]
			_route(kit,branch,ROW_R,"RowTube")
			_junction(junctions,branch[0],branch[1]-branch[0],row)
			var wanted:=nozzles[row] if row<nozzles.size() else PackedVector3Array([branch[-1]])
			for p:Vector3 in wanted:
				var matched:=_match_vertex(branch,p,true)
				anchors.append(matched)
				if matched<0 or p.y<branch[matched].y-.004:
					anchors[-1]=-1
					mouths.append(Vector3.INF)
					continue
				mouths.append(p)
				_build_nozzle(kit,branch[matched],p,row,mouths.size()-1)
		_branches.append(branch)
		_mouths.append(mouths)
		_entry.append(entry)
		_anchors.append(anchors)
	var pipe_mesh:=Node3D.new()
	pipe_mesh.name="ConnectedPipes"
	add_child(pipe_mesh)
	for mesh:MeshInstance3D in kit.mount(pipe_mesh):
		mesh.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var index:=clampi(valve_index,0,_trunk.size()-1)
	var heading:Vector3=_trunk[index+1]-_trunk[index] if index+1<_trunk.size() else _trunk[index]-_trunk[index-1]
	_build_gate(_trunk[index],heading)
	set_valve_open(false)

func nozzle(row: int, column: int = 0) -> Vector3:
	if row<0 or row>=_mouths.size() or column<0 or column>=_mouths[row].size():return Vector3.INF
	return _mouths[row][column]

func flow_path(row: int, column: int = 0) -> PackedVector3Array:
	var out:=PackedVector3Array()
	var end:=nozzle(row,column)
	if not end.is_finite():return out
	for i in range(_entry[row]+1):_append_unique(out,_trunk[i])
	for i in range(_anchors[row][column]+1):_append_unique(out,_branches[row][i])
	_append_unique(out,end)
	return out

func valve_target() -> Vector3:
	return _valve_pos

func valve_hit_half_extents() -> Vector3:
	return Vector3(.22,.24,.22)

## Direct discrete pose from the saved valve state; never animates or toggles
## the real valve itself. Changing the model pose cannot trigger water.
func set_valve_open(opened: bool) -> void:
	_valve_open=opened
	if not opened:_active_replays.clear()
	_sync_gauge()
	_sync_witness()
	set_meta("valve_open",opened)
	if not is_instance_valid(_wheel):return
	var lift:=VALVE_TRAVEL if opened else 0.0
	_wheel.position.y=WHEEL_BASE+lift
	_wheel.rotation.y=PI*.55 if opened else -.16
	_stem.scale.y=1.0+lift/.186
	_stem.position.y=.218+lift*.5

func _route(kit: RefCounted, points: PackedVector3Array, radius: float, material_name: String) -> void:
	for i in range(1,points.size()):
		var a:=points[i-1]
		var b:=points[i]
		var span:=a.distance_to(b)
		if span<.001:continue
		kit.rod(a,b,radius,material_name,PIPE,radius,8)
		if i+1>=points.size():continue
		var next:=points[i+1]
		if (b-a).normalized().dot((next-b).normalized())<.995:
			kit.egg(b,Vector3.ONE*radius*2.06,material_name,PIPE,Basis.IDENTITY,8)
		if i%3==0 and span>.3:
			var tangent:=(b-a).normalized()
			var collar:=a.lerp(b,.75)
			kit.rod(collar-tangent*.029,collar+tangent*.029,radius+.013,"BrassJoints",BRASS,radius+.013,8)

func _build_inlet() -> void:
	var box:=Node3D.new()
	box.name="SupplyInlet"
	box.position=_trunk[0]
	add_child(box)
	var kit:=Craft.new()
	var axis:=(_trunk[1]-_trunk[0]).normalized()
	# Short strainer and oak bed seat the inlet against the source the world
	# selected, rather than presenting a disconnected freestanding tank.
	kit.box(Vector3(0,-.060,0),Vector3(.29,.072,.23),"OakIntakeSeat",WOOD)
	kit.rod(-axis*.11,axis*.09,.083,"IntakeStrainerBody",DARK,.083,10)
	for t:float in [-.092,-.065,.066]:
		kit.rod(axis*(t-.010),axis*(t+.010),.091,"IntakeRim",BRASS,.091,10)
	for mesh:MeshInstance3D in kit.mount(box):mesh.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF

func _junction(parent: Node3D, at: Vector3, direction: Vector3, row: int) -> void:
	var node:=Node3D.new()
	node.name="Branch%dJunction"%row
	node.position=at
	parent.add_child(node)
	var kit:=Craft.new()
	var along:=direction.normalized()
	kit.box(Vector3(0,-.055,0),Vector3(.24,.069,.19),"TeeSaddle",WOOD)
	kit.egg(Vector3.ZERO,Vector3(.145,.116,.145),"TeeBody",DARK,Basis.IDENTITY,10)
	kit.rod(along*.021,along*.108,.050,"TeeOutlet",BRASS,.042,8)
	for mesh:MeshInstance3D in kit.mount(node):mesh.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF

func _build_nozzle(kit: RefCounted, seat: Vector3, mouth: Vector3, row: int, column: int) -> void:
	var id:=Node3D.new()
	id.name="Nozzle%d_%d"%[row,column]
	id.position=mouth
	add_child(id)
	kit.rod(seat,mouth-Vector3.UP*.012,.027,"RowTube",PIPE,.022,8)
	kit.rod(mouth-Vector3.UP*.065,mouth-Vector3.UP*.012,.038,"CeramicNozzle",CLAY,.029,8)
	kit.rod(mouth-Vector3.UP*.012,mouth,.030,"BrassJoints",BRASS,.026,8)
	# The small recess stops at the exact origin delivered to water FX.
	kit.rod(mouth-Vector3.UP*.008,mouth+Vector3.UP*.0005,.014,"NozzleRecess",DARK,.014,8)

func _build_gate(at: Vector3, direction: Vector3) -> void:
	var gate:=Node3D.new()
	gate.name="GateValve"
	gate.position=at
	_gate_anchor=at
	var heading:=Vector3(direction.x,0,direction.z)
	if heading.length_squared()>.00001:gate.rotation.y=atan2(-heading.x,-heading.z)
	add_child(gate)
	_valve_pos=at+Vector3.UP*(WHEEL_BASE+VALVE_TRAVEL*.5)
	var source:=_load_gate()
	if source!=null:
		source.name="KernelGateBody"
		source.scale*=GATE_SCALE
		source.position.y=-.175*GATE_SCALE
		gate.add_child(source)
		_hide_piece(source,"handwheel")
		_hide_piece(source,"stem")
		# The original author supplies one unpainted white palette. Retain its
		# geometry, dress the cast enamel housing and the genuinely metal unions.
		var enamel:=Art.family_material("painted_pump",1)
		var graphite:=Art.family_material("iron",0)
		var brass:=Art.family_material("brass",0)
		for part:MeshInstance3D in source.find_children("*","MeshInstance3D",true,false):
			var id:=String(part.name).to_lower().replace("_","-")
			part.material_override=graphite if id.contains("pipe") or id.contains("foot") else (brass if id.contains("bonnet") else enamel)
		var ferrules:=Craft.new()
		for side:float in [-1.,1.]:
			var end:=Vector3(0.,.004,.195*side)
			ferrules.rod(end,end+Vector3.BACK*side*.014,.067,"Gland",BRASS,.065,12)
			for i in 4:
				var angle:=TAU*.25*i+PI*.25
				var p:=end+Vector3(cos(angle)*.053,sin(angle)*.053,side*.009)
				ferrules.rod(p,p+Vector3.BACK*side*.011,.007,"Bolts",DARK,.007,6)
		ferrules.mount(gate,{"Gland":brass,"Bolts":graphite})
	else:
		# If original imports are unavailable, the grip and serviced valve
		# remain readable; this does not fall back to any external runtime.
		var body:=Craft.new()
		body.box(Vector3(0,.020,0),Vector3(.178,.182,.176),"CastGateHousing",DARK)
		body.rod(Vector3(0,.0,-.202),Vector3(0,.0,.202),.056,"CastGateJoin",PIPE,.056,10)
		body.mount(gate)
	gate.set_meta("uses_cc0_body",source!=null)
	_wheel=Node3D.new()
	_wheel.name="Handwheel"
	gate.add_child(_wheel)
	var wheel_shape:=Craft.new()
	var ring:=TorusMesh.new()
	ring.inner_radius=.081
	ring.outer_radius=.116
	ring.rings=12
	ring.ring_segments=5
	wheel_shape.add(ring,Transform3D.IDENTITY,"CastRim",BRASS)
	for i in 3:
		var a:=TAU*float(i)/3.0
		wheel_shape.rod(Vector3.ZERO,Vector3(cos(a),0,sin(a))*.104,.013,"WheelSpokes",BRASS,.011,6)
	wheel_shape.rod(Vector3.DOWN*.025,Vector3.UP*.020,.031,"AxleCap",DARK,.025,8)
	wheel_shape.rod(Vector3(.092,.014,0),Vector3(.092,.061,0),.021,"WoodKnob",WOOD,.021,8)
	wheel_shape.mount(_wheel)
	var stem:=CylinderMesh.new()
	stem.height=.186
	stem.top_radius=.016
	stem.bottom_radius=.016
	stem.radial_segments=8
	_stem=MeshInstance3D.new()
	_stem.name="RisingStem"
	_stem.mesh=stem
	var stem_mat:=StandardMaterial3D.new()
	stem_mat.albedo_color=BRASS
	stem_mat.metallic=.32
	stem_mat.roughness=.62
	_stem.material_override=stem_mat
	gate.add_child(_stem)
	_sync_regulator()

static func _load_gate() -> Node3D:
	if _gate_resource==null and ResourceLoader.exists(GATE_MODEL,"PackedScene"):
		_gate_resource=load(GATE_MODEL) as PackedScene
	if _gate_resource!=null:return _gate_resource.instantiate() as Node3D
	# A script-only checkout may be tested before its first import scan.
	var doc:=GLTFDocument.new()
	var data:=GLTFState.new()
	if doc.append_from_file(GATE_MODEL,data)!=OK:return null
	var model:=doc.generate_scene(data) as Node3D
	if model!=null:
		var packed:=PackedScene.new()
		if packed.pack(model)==OK:_gate_resource=packed
	return model

func _hide_piece(parent: Node3D, id: String) -> void:
	var node:=parent.find_child(id,true,false) as Node3D
	if node!=null:node.hide()

func _match_vertex(points: PackedVector3Array, p: Vector3, ignore_y := false) -> int:
	if not p.is_finite():return -1
	var chosen:=-1
	var best:=MATCH_SQUARED
	for i in points.size():
		var d:=points[i]-p
		if ignore_y:d.y=0.0
		var score:=d.length_squared()
		if score<best:
			best=score
			chosen=i
	return chosen

func _append_unique(points: PackedVector3Array, p: Vector3) -> void:
	if points.is_empty() or points[-1].distance_squared_to(p)>.000001:points.append(p)
