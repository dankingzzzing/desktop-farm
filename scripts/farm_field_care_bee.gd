extends Node3D
## A physical replay of one committed care order; no game or save dependencies.
const Craft := preload("res://scripts/mesh_craft.gd")
const Bee := preload("res://assets/farm_worker/sowing_bee.glb")
const MAX_REACH := 7.15 # One wider 3x2 parcel; still bounded to its own six crop IDs.
const PARK_YAW := PI * .5
const PARK := Vector3(.38,.67,0.)
const FERN := Color("537e6c")
const CEDAR := Color("79583f")
const BIRCH := Color("d9a772")
const LINEN := Color("ead9aa")
const BRASS := Color("b88a41")
const DARK := Color("354e45")

var _rig: Node3D
var _left: Node3D
var _right: Node3D
var _rake: Node3D
var _net: Node3D
var _stand: Node3D
var _badge: Node3D
var _last_seq := 0
var _target := Vector3.INF
var _dock := Vector3.INF
var _from := Vector3.ZERO
var _hover := Vector3.ZERO
var _yaw := PARK_YAW
var _elapsed := 0.
var _fly_time := .6
var _job_time := .5
var _tasks := PackedStringArray()
var _action := ""
var _blocked := false

func _ready() -> void:
	hide()
	set_process(false)
	var post := Craft.new()
	post.rounded_box(Vector3(PARK.x,.063,0.),Vector3(.24,.125,.21),.032,"CedarShoe",CEDAR)
	post.rod(Vector3(PARK.x,.062,0.),Vector3(PARK.x,.40,0.),.032,"CradleStem",CEDAR,.049,8)
	post.rod(Vector3(PARK.x,.386,0.),Vector3(PARK.x,.420,0.),.123,"FernCradle",FERN,.151,6)
	post.rod(Vector3(PARK.x,.42,0.),Vector3(PARK.x,.432,0.),.143,"BrassRim",BRASS,.143,6)
	post.rod(Vector3(PARK.x,.432,0.),Vector3(PARK.x,.438,0.),.125,"LinenNest",LINEN,.121,8)
	_mount(post,self)
	_badge = Node3D.new()
	_badge.name="CareBeeRestMarker"
	_badge.position=Vector3(PARK.x,.429,.13)
	add_child(_badge)
	var closed := Craft.new()
	closed.rounded_box(Vector3(0.,.028,.007),Vector3(.088,.056,.018),.007,"RestMarker",BIRCH)
	closed.box(Vector3(0.,.029,.018),Vector3(.043,.009,.003),"RestDash",DARK)
	_mount(closed,_badge)
	_rig=Node3D.new()
	_rig.name="CareFlightRig"
	add_child(_rig)
	var model:=Bee.instantiate() as Node3D
	model.name="QuaterniusWorkerBee"
	_rig.add_child(model)
	_left=model.find_child("WingLeft",true,false) as Node3D
	_right=model.find_child("WingRight",true,false) as Node3D
	_build_kit()

func _build_kit() -> void:
	# A split green field apron, with clear space around the original face.
	_stand=Node3D.new()
	_stand.name="FernWorkApron"
	_rig.add_child(_stand)
	var cloth:=Craft.new()
	cloth.rounded_box(Vector3(0.,-.127,-.055),Vector3(.183,.107,.103),.034,"Apron",FERN)
	cloth.rounded_box(Vector3(0.,-.129,-.110),Vector3(.106,.067,.015),.013,"ApronPocket",LINEN)
	for side:float in [-1.,1.]:
		cloth.rod(Vector3(.064*side,-.082,-.067),Vector3(.099*side,-.018,.012),.012,"Bands",BRASS,.012,6)
		cloth.rod(Vector3(.090*side,-.09,-.056),Vector3(.098*side,-.072,-.102),.007,"Trim",BIRCH,.006,6)
	_mount(cloth,_stand)
	_rake=Node3D.new()
	_rake.name="FoldoutWeedRake"
	_rake.position=Vector3(-.119,-.084,-.022)
	_rig.add_child(_rake)
	var tines:=Craft.new()
	tines.rod(Vector3.ZERO,Vector3(.004,-.220,0.),.018,"BeeAshHandle",BIRCH,.011,8)
	tines.rod(Vector3(-.062,-.223,0.),Vector3(.063,-.223,0.),.012,"BeeTineBar",FERN,.012,8)
	for i in 4:
		var x:float=-.047+.031*i
		tines.rod(Vector3(x,-.222,0.),Vector3(x,-.256,-.037),.007,"BeeTines",BRASS,.004,6)
	_mount(tines,_rake)
	_net=Node3D.new()
	_net.name="FoldoutPestNet"
	_net.position=Vector3(.129,-.080,-.014)
	_rig.add_child(_net)
	var basket:=Craft.new()
	basket.rod(Vector3.ZERO,Vector3(.04,-.190,-.035),.015,"BeeAshHandle",BIRCH,.009,8)
	var rim:=Vector3(.085,-.202,-.040)
	var tip:=Vector3(.094,-.306,.036)
	for i in 10:
		var a:float=TAU*i/10.
		var b:float=TAU*(i+1)/10.
		var p:=rim+Vector3(.069*cos(a),.012*sin(a),.067*sin(a))
		var q:=rim+Vector3(.069*cos(b),.012*sin(b),.067*sin(b))
		basket.rod(p,q,.007,"RattanHoop",BRASS,.007,6)
		basket.rod(p,tip,.0035,"LinenMesh",LINEN,.003,5)
	_mount(basket,_net)
	_fold_tools()

func _mount(craft: RefCounted,parent: Node3D) -> void:
	for part: MeshInstance3D in craft.mount(parent):
		part.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF

func park(world_position: Vector3) -> void:
	if not world_position.is_finite() or (_dock.is_finite() and world_position.is_equal_approx(_dock)):return
	_dock=world_position
	global_position=world_position
	show()
	_rest()

func set_standby_blocked(blocked: bool) -> void:
	_blocked=blocked
	_badge.visible=blocked and not is_processing()

func clear_receipt() -> void:
	if _last_seq==0:return
	_last_seq=0
	_rest()

func play_receipt(receipt: Dictionary,index: int,position: Vector3) -> bool:
	var seq:=int(receipt.get("sequence",0))
	if not _dock.is_finite() or not position.is_finite() or _dock.distance_squared_to(position)>MAX_REACH*MAX_REACH:return false
	if seq<=_last_seq or receipt.get("kind","")!="care" or int(receipt.get("section",-1))!=int(get_meta("farm_field",-2)):return false
	if Array(receipt.get("plots",[]))!=[index]:return false
	var hazards:=PackedStringArray(receipt.get("resolved",[]))
	if hazards.is_empty() or hazards.size()>2:return false
	for h in hazards:
		if h not in ["weed","pest"] or hazards.count(h)!=1:return false
	_last_seq=seq
	_tasks=hazards
	_target=position
	_from=_rig.global_position
	# Work from the near edge of the real bed, clear of the central plant.
	var side:float=-1. if (_dock.z<position.z) else 1.
	_hover=position+Vector3(0.,.70,side*.55)
	_yaw=PI if side<0. else 0.
	_fly_time=.50+Vector2(_dock.x-position.x,_dock.z-position.z).length()*.083
	_job_time=.58 if hazards.size()==1 else .96
	_elapsed=0.
	_action=""
	_fold_tools()
	_badge.hide()
	set_process(true)
	return true

func target_point() -> Vector3:
	return _target

func active_tool() -> String:
	return _action

func _process(delta: float) -> void:
	if not is_finite(delta) or delta<=0.:return
	_elapsed+=delta
	if _elapsed<_fly_time:
		_flight(_from,_hover,_elapsed/_fly_time,_yaw)
		return
	var job:=_elapsed-_fly_time
	if job<_job_time:
		var width:=_job_time/float(_tasks.size())
		var step:=mini(int(job/width),_tasks.size()-1)
		var pose:=sin(PI*fposmod(job,width)/width)
		_action=_tasks[step]
		var across:=.18*sin(TAU*fposmod(job,width)/width)
		_rig.global_position=_hover+Vector3(across,-.16*pose,0.)
		_rig.global_rotation=Vector3(-.23*pose,_yaw,.15*pose)
		_rake.rotation=Vector3(lerpf(.96,-.99,pose) if _action=="weed" else .96,0.,.12)
		_net.rotation=Vector3(lerpf(1.02,-1.10,pose) if _action=="pest" else 1.02,0.,-.14)
		_flap(.58,.2)
		return
	var t:float=(job-_job_time)/_fly_time
	if t>=1.:
		_rest()
		return
	_action=""
	_fold_tools()
	_flight(_hover,to_global(PARK),t,PARK_YAW)

func _flight(start: Vector3,finish: Vector3,t: float,final_yaw: float) -> void:
	var d:=finish-start
	var heading:=atan2(-d.x,-d.z)
	_rig.global_position=start.lerp(finish,smoothstep(0.,1.,t))+Vector3.UP*sin(PI*t)*.48
	_rig.global_rotation=Vector3(.16*sin(PI*t),lerp_angle(heading,final_yaw,smoothstep(.62,1.,t)),.22*sin(TAU*t))
	_flap(.57,.06)

func _flap(amplitude: float,base: float) -> void:
	if not is_instance_valid(_left) or not is_instance_valid(_right):return
	_left.rotation.z=base+amplitude*sin(_elapsed*TAU*10.5)
	_right.rotation.z=-_left.rotation.z

func _fold_tools() -> void:
	_rake.rotation=Vector3(.96,0.,.12)
	_net.rotation=Vector3(1.02,0.,-.14)

func _rest() -> void:
	set_process(false)
	_action=""
	_target=Vector3.INF
	_tasks.clear()
	_rig.position=PARK
	_rig.rotation=Vector3(0.,PARK_YAW,0.)
	_fold_tools()
	_flap(0.,-.24)
	_badge.visible=_blocked
