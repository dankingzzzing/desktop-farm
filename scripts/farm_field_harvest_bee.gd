extends Node3D
## Warehouse crew visual from a committed harvest receipt, not a second harvester.
const Craft := preload("res://scripts/mesh_craft.gd")
const Bee := preload("res://assets/farm_worker/sowing_bee.glb")
const Layout := preload("res://scripts/ranch_layout.gd")
const MAX_REACH := 7.4
const PARK_YAW := -PI * .5
const DIP_SECONDS := .36
const DROP_SECONDS := .32
const MAX_PLOTS := 2

var _rig:Node3D
var _left:Node3D
var _right:Node3D
var _bundle:Node3D
var _basket:Node3D
var _sequence:=0
var _targets := PackedVector3Array()
var _elapsed:=0.
var _leg:=0
var _phase:="parked"
var _ends:Vector3
var _starts:Vector3
var _duration:=.4
var _blocked:=false

func _ready() -> void:
	set_process(false)
	var dock:=Craft.new()
	dock.rod(Vector3(-.10,-.290,0.),Vector3(-.09,-.213,0.),.021,"BrassVanes",Color("a57746"),.016,8)
	dock.rod(Vector3(.10,-.290,0.),Vector3(.09,-.213,0.),.021,"BrassVanes",Color("a57746"),.016,8)
	dock.rod(Vector3(0.,-.215,0.),Vector3(0.,-.202,0.),.128,"PerchRim",Color("b78f50"),.134,8)
	dock.rod(Vector3(0.,-.202,0.),Vector3(0.,-.192,0.),.125,"PerchDeck",Color("6b6c47"),.128,8)
	_mount(dock,self)
	_rig=Node3D.new()
	_rig.name="HarvestBeeRig"
	add_child(_rig)
	var model:=Bee.instantiate() as Node3D
	model.name="QuaterniusWorkerBee"
	_rig.add_child(model)
	_left=model.find_child("WingLeft",true,false) as Node3D
	_right=model.find_child("WingRight",true,false) as Node3D
	_build_carrier()
	_rest()

func _build_carrier() -> void:
	_basket=Node3D.new()
	_basket.name="RattanGatheringBasket"
	_basket.position=Vector3(0.,-.142,-.095)
	_rig.add_child(_basket)
	var weave:=Craft.new()
	var amber:=Color("bc904f")
	var darker:=Color("8a683e")
	var pale:=Color("dfbf7d")
	var bronze:=Color("a3773d")
	for i in 10:
		var a:float=TAU*i/10.
		var b:float=TAU*(i+1)/10.
		var v:=Vector3(.113*cos(a),0.,.105*sin(a))
		var next:=Vector3(.113*cos(b),0.,.105*sin(b))
		weave.rod(v,next,.011,"BasketRim",pale,.011,8)
		weave.rod(v*.74-Vector3.UP*.073,next*.74-Vector3.UP*.073,.008,"BasketFloorRim",darker,.008,6)
		weave.rod(v,v*.72-Vector3.UP*.071,.006,"RattanRibs",bronze,.006,6)
		for row:int in 3:
			var fraction:float=.84+.052*row
			var depth:float=-.061+.018*row
			weave.rod(v*fraction+Vector3.UP*depth,next*fraction+Vector3.UP*depth,.009,"RattanWeave"+str(row%2),amber if row%2==0 else pale,.009,6)
	weave.rod(Vector3.ZERO-Vector3.UP*.078,Vector3.ZERO-Vector3.UP*.069,.078,"BasketBase",darker,.089,8)
	for x:float in [-.082,.082]:
		weave.rod(Vector3(x,.005,.042),Vector3(x*.98,.112,.074),.012,"FrayedHarness",Color("82614b"),.011,6)
	_mount(weave,_basket)
	_bundle=Node3D.new()
	_bundle.name="WrappedProduceBundle"
	_basket.add_child(_bundle)
	var parcel:=Craft.new()
	parcel.rounded_box(Vector3(.004,.026,0.),Vector3(.151,.133,.136),.036,"LinenWrap",Color("ead2a2"))
	parcel.egg(Vector3(.009,.091,.003),Vector3(.082,.049,.070),"LinenTwist",Color("ead2a2"),Basis.IDENTITY,8)
	parcel.rod(Vector3(-.033,.075,.02),Vector3(.049,.075,.022),.014,"WaxedTie",Color("a96548"),.011,8)
	parcel.leaf(Vector3(.004,.087,.022),Vector3(-.023,.109,.030),Vector3(-.053,.121,.036),.018,"TagLeaf",Color("708653"))
	_mount(parcel,_bundle)

func _mount(craft:RefCounted,parent:Node3D) -> void:
	for part:MeshInstance3D in craft.mount(parent):
		part.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF

func set_standby_blocked(value:bool) -> void:
	_blocked=value

func standby_blocked() -> bool:
	return _blocked

func clear_receipt() -> bool:
	if _sequence==0:return false
	_sequence=0
	_rest()
	return true

func play_receipt(receipt:Dictionary,indices:Array[int],points:Array[Vector3],level:int) -> bool:
	var seq:=int(receipt.get("sequence",0))
	var section:=int(get_meta("farm_field",-1))
	if section<0 or seq<=_sequence or receipt.get("kind","")!="harvest" or int(receipt.get("section",-2))!=section:return false
	if indices.is_empty() or indices.size()!=points.size() or indices.size()>clampi(level,1,MAX_PLOTS):return false
	var listed:=PackedInt32Array(receipt.get("plots",[]))
	if listed.size()!=indices.size() or str(receipt.get("product","")).is_empty() or int(receipt.get("amount",0))<=0:return false
	for i in indices.size():
		var index:=indices[i]
		if index<0 or Layout.field_for_plot(index)!=section or floori(float(index)/3.)!=floori(float(indices[0])/3.) or indices.count(index)!=1 or not listed.has(index):return false
		if not points[i].is_finite() or global_position.distance_squared_to(points[i])>MAX_REACH*MAX_REACH:return false
	_sequence=seq
	_targets=PackedVector3Array(points)
	# The visual travels to the nearest accepted bed first, like its partner.
	if _targets.size()==2 and global_position.distance_squared_to(_targets[0])>global_position.distance_squared_to(_targets[1]):
		var far:=_targets[0]
		_targets[0]=_targets[1]
		_targets[1]=far
	_leg=0
	_begin_visit(_rig.global_position)
	set_process(true)
	return true

func target_points() -> PackedVector3Array:
	return _targets.duplicate()

func phase() -> String:
	return _phase

func _begin_visit(start:Vector3) -> void:
	_starts=start
	var soil:=_targets[_leg]
	var direction:=Vector2(global_position.x-soil.x,global_position.z-soil.z).normalized()
	_ends=soil+Vector3(direction.x*.22,.58,direction.y*.22)
	_duration=clampf(.48+_starts.distance_to(_ends)*.082,.53,1.03)
	_elapsed=0.
	_phase="out"
	_bundle.hide()

func _process(delta:float) -> void:
	if delta<0. or not is_finite(delta):return
	_elapsed+=delta
	# Consume a long frame without replaying an already shown loading phase.
	while _elapsed>=_duration and _phase!="parked":
		var remain:=_elapsed-_duration
		match _phase:
			"out":
				_phase="gather"
				_duration=DIP_SECONDS
			"gather":
				_phase="return"
				_starts=_ends
				_duration=clampf(.58+_starts.distance_to(global_position)*.076,.64,1.10)
				_bundle.show()
			"return":
				_phase="drop"
				_duration=DROP_SECONDS
				_bundle.hide()
			"drop":
				_leg+=1
				if _leg>=_targets.size():
					_rest()
					return
				_begin_visit(global_position)
		_elapsed=remain
	var t:=clampf(_elapsed/_duration,0.,1.)
	match _phase:
		"out":
			_arc(_starts,_ends,t,.55)
		"gather":
			var dip:=sin(PI*t)
			_rig.global_position=_ends-Vector3.UP*dip*.165
			_rig.rotation.x=-dip*.27
			_basket.rotation.x=dip*.37
		"return":
			_basket.rotation.x=0.
			_arc(_starts,global_position,t,.54)
		"drop":
			_rig.position=Vector3.ZERO
			_rig.rotation=Vector3(0.,PARK_YAW,0.)
			_basket.rotation.x=-.46*sin(PI*t)
	_flap(sin(_elapsed*TAU*10.8)*.52+.06)

func _arc(start:Vector3,finish:Vector3,t:float,height:float) -> void:
	var travel:=finish-start
	var facing:=atan2(-travel.x,-travel.z)
	_rig.global_position=start.lerp(finish,smoothstep(0.,1.,t))+Vector3.UP*sin(PI*t)*height
	_rig.global_rotation=Vector3(.17*sin(PI*t),facing,.18*sin(TAU*t))

func _flap(pose:float) -> void:
	if _left!=null:_left.rotation.z=pose
	if _right!=null:_right.rotation.z=-pose

func _rest() -> void:
	set_process(false)
	_phase="parked"
	_targets.clear()
	_rig.position=Vector3.ZERO
	_rig.rotation=Vector3(0.,PARK_YAW,0.)
	_basket.rotation.x=0.
	_bundle.hide()
	_flap(-.22)
