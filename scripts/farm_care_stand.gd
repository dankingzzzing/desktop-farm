extends Node3D
## Display only. The bench cannot inspect crops, schedule work, or write to disk.
## It replays the verified weed/pest types in a single successful care receipt.
const Craft := preload("res://scripts/mesh_craft.gd")
static var _rake_scene:PackedScene
const RAKE := "res://assets/farm_automation/hand_rake_cc0.glb"
const WOOD := Color("996d49")
const LIGHT := Color("d4ac76")
const IRON := Color("465a50")
const BRASS := Color("cd9b54")
const LINEN := Color("ead7a3")
const GREEN := Color("66836b")
const REPLAY_SECONDS := 1.60
const TAG_REST := 1.46
const TAG_RAISED := -.16
const TAG_WIDTH := .083

var _tags:Dictionary = {}
var _bar:Node3D
var _clock := 0.
var _active := PackedStringArray()
var _blocked := false
var _sequence := 0

func _ready() -> void:
	set_process(false)
	var kit:=Craft.new()
	# Long dimension follows the ledge, not the walking lane. No collision.
	for side:float in [-1.,1.]:
		var z:=side*.218
		kit.box(Vector3(0,.026,z),Vector3(.306,.052,.065),"FootRunners",IRON)
		kit.rod(Vector3(.050,.040,z),Vector3(.060,.555,z),.027,"CedarPosts",WOOD,.023,6)
		kit.rod(Vector3(-.130,.043,z),Vector3(.057,.309,z),.016,"CedarPosts",WOOD,.016,6)
	kit.box(Vector3(.037,.140,0),Vector3(.180,.040,.491),"CedarPosts",WOOD)
	kit.box(Vector3(.048,.388,0),Vector3(.066,.072,.502),"HoneyRail",LIGHT)
	kit.box(Vector3(.058,.533,0),Vector3(.072,.046,.485),"HoneyRail",LIGHT)
	for z:float in [-.140,.137]:
		kit.rod(Vector3(.012,.399,z),Vector3(-.053,.399,z),.012,"ToolHooks",BRASS,.012,8)
		kit.rod(Vector3(-.053,.399,z),Vector3(-.055,.424,z),.012,"ToolHooks",BRASS,.011,8)
	kit.box(Vector3(-.078,.250,0),Vector3(.050,.059,.273),"ReceiptHinge",IRON)
	for z:float in [-.105,.105]:
		kit.rod(Vector3(-.078,.234,z),Vector3(.031,.146,z),.013,"ReceiptHinge",IRON,.013,6)
	_mount(kit,self)
	# Original geometry and its embedded palette, kept intact. The handle lies
	# along -X in this CC0 source; rotate vertically, with the rake head up.
	var rake:=_rake_instance()
	if rake!=null:
		rake.name="CreativeTrioHandRake"
		rake.transform=Transform3D(Basis(Vector3.BACK,1.49).scaled_local(Vector3.ONE*.475),Vector3(-.010,.786,-.129))
		add_child(rake)
		for part in rake.find_children("*","GeometryInstance3D",true,false):
			part.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	else:
		push_error("Care stand missing its licensed hand rake")
	_build_net()
	_bar=Node3D.new()
	_bar.name="ClosedToolGate"
	_bar.position=Vector3(-.061,.483,-.161)
	add_child(_bar)
	var gate:=Craft.new()
	gate.rod(Vector3.ZERO,Vector3(0,0,.294),.016,"HingedGate",IRON,.014,8)
	gate.rod(Vector3(0,0,.085),Vector3(0,0,.113),.020,"RattanGrip",LIGHT,.020,8)
	gate.rod(Vector3(0,0,.135),Vector3(0,0,.162),.020,"RattanGrip",LIGHT,.020,8)
	_mount(gate,_bar)
	_build_tag("weed",-.055)
	_build_tag("pest",.055)
	_rest()

# Pack the source once for subsequent sections. In a cold source checkout the
# .import remap may already exist while its editor-generated scene does not.
# Parse the real GLB there; exported PCKs normally contain only the import.
static func _rake_instance() -> Node3D:
	if _rake_scene!=null:return _rake_scene.instantiate() as Node3D
	var raw:=FileAccess.open(RAKE,FileAccess.READ)
	if raw!=null:
		var data:=raw.get_buffer(raw.get_length())
		raw.close()
		if data.size()>=12 and data.decode_u32(0)==0x46546c67:
			var doc:=GLTFDocument.new()
			var parsed:=GLTFState.new()
			if doc.append_from_buffer(data,RAKE.get_base_dir(),parsed)==OK:
				var mesh_root:=doc.generate_scene(parsed) as Node3D
				if mesh_root!=null:
					var scene:=PackedScene.new()
					if scene.pack(mesh_root)==OK:_rake_scene=scene
					return mesh_root
	if ResourceLoader.exists(RAKE,"PackedScene"):
		_rake_scene=load(RAKE) as PackedScene
		if _rake_scene!=null:return _rake_scene.instantiate() as Node3D
	return null

func _build_net() -> void:
	var net:=Node3D.new()
	net.name="SweepNet"
	add_child(net)
	var body:=Craft.new()
	var center:=Vector3(-.043,.664,.127)
	var rim:Array[Vector3]=[]
	for i in 16:
		var angle:=TAU*i/16.
		rim.append(center+Vector3(-.021*sin(angle),.109*sin(angle),.095*cos(angle)))
	var stem:=Vector3(-.012,.108,.146)
	body.rod(stem,rim[12],.014,"AshNetHandle",LIGHT,.011,8)
	body.rod(stem,stem.lerp(rim[12],.19),.019,"WrappedGrip",GREEN,.015,8)
	body.rod(rim[12]-Vector3.UP*.024,rim[12]+Vector3.UP*.013,.016,"Ferrule",BRASS,.011,8)
	for i in rim.size():body.rod(rim[i],rim[(i+1)%16],.008,"BentHoop",BRASS,.008,6)
	# Open mouth and lowered canvas pouch; sparse geometry instead of alpha.
	var bottom:=center+Vector3(.080,-.196,.003)
	var mid:Array[Vector3]=[]
	for i in 8:mid.append(center.lerp(rim[i*2],.67)+Vector3(.075,-.093,0))
	for i in 8:
		body.rod(rim[i*2],mid[i],.0045,"LinenNetting",LINEN,.0045,5)
		body.rod(mid[i],mid[(i+1)%8],.0045,"LinenNetting",LINEN,.0045,5)
		body.rod(mid[i],bottom,.0045,"LinenNetting",LINEN,.0032,5)
	body.egg(bottom,Vector3(.035,.024,.026),"LinenNetting",LINEN,Basis.IDENTITY,8)
	_mount(body,net)

func _build_tag(hazard:String,z:float) -> void:
	var plate:=Node3D.new()
	plate.name="WeedReceiptLeaf" if hazard=="weed" else "PestReceiptBeetle"
	plate.position=Vector3(-.101,.254,z)
	add_child(plate)
	var kit:=Craft.new()
	kit.box(Vector3(-.007,.066,0),Vector3(.020,.107,TAG_WIDTH),"OchreTab",BRASS)
	kit.rod(Vector3(0,0,-.035),Vector3(0,0,.035),.012,"HingePin",IRON,.012,8)
	kit.rod(Vector3(0,0,0),Vector3(-.007,.034,0),.011,"HingePin",IRON,.011,6)
	if hazard=="weed":
		kit.rod(Vector3(-.021,.038,0),Vector3(-.021,.095,-.018),.0045,"Relief",IRON,.002,6)
		kit.rod(Vector3(-.021,.057,-.006),Vector3(-.021,.083,.018),.005,"Relief",IRON,.002,6)
	else:
		kit.egg(Vector3(-.021,.066,0),Vector3(.009,.041,.032),"Relief",IRON,Basis.IDENTITY,8)
		for side:float in [-1.,1.]:
			for h:float in [.054,.072]:
				kit.rod(Vector3(-.021,h,.010*side),Vector3(-.021,h+.009,.025*side),.0028,"Relief",IRON,.002,5)
	_mount(kit,plate)
	_tags[hazard]=plate

func _mount(kit:RefCounted,parent:Node3D) -> void:
	for part:MeshInstance3D in kit.mount(parent):part.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF

func set_standby_blocked(blocked:bool) -> void:
	_blocked=blocked
	if is_instance_valid(_bar):
		_bar.rotation.x=0. if blocked else -1.39

func clear_receipt() -> void:
	if _sequence==0:return
	_sequence=0
	if has_meta("last_work_indices"):remove_meta("last_work_indices")
	stop()

func stop() -> void:
	_active.clear()
	_clock=0.
	set_process(false)
	if is_instance_valid(_bar):_rest()

func _rest() -> void:
	for tag:Node3D in _tags.values():tag.rotation.z=TAG_REST
	set_standby_blocked(_blocked)

func play_receipt(receipt:Dictionary, index:int) -> bool:
	# Ignore stale, invalid, or duplicate receipts; reload by itself is silent.
	var seq:=int(receipt.get("sequence",0))
	if seq<=_sequence or _tags.is_empty() or receipt.get("kind","")!="care":return false
	if int(receipt.get("section",-1))!=int(get_meta("farm_field",-2)):return false
	if Array(receipt.get("plots",[]))!=[index]:return false
	var resolved:=PackedStringArray(receipt.get("resolved",[]))
	if resolved.is_empty() or resolved.size()>2:return false
	for h in resolved:
		if not _tags.has(h) or resolved.count(h)!=1:return false
	_sequence=seq
	_active=resolved
	_clock=0.
	set_meta("last_work_indices",PackedInt32Array([index]))
	_pose()
	set_process(true)
	return true

func _pose() -> void:
	var swing:=smoothstep(0.,.20,_clock)*(1.-smoothstep(1.20,REPLAY_SECONDS,_clock))
	for key:String in _tags:
		_tags[key].rotation.z=lerpf(TAG_REST,TAG_RAISED,swing) if _active.has(key) else TAG_REST

func _process(delta:float) -> void:
	_clock+=maxf(delta,0.)
	if _clock>=REPLAY_SECONDS:
		stop()
	else:
		_pose()
