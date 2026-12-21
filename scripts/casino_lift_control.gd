extends Node3D
## Physical lift control, on its own ray layer. The visit owns access rules.
const PICK_LAYER := 1 << 9
const FLOOR_TITLE := ["翡翠厅","绯红厅","观星厅"]
const READY := Color("f8db9c")
const CURRENT := Color("bdf4d0")
const LOCKED := Color("b6bac8")

# Contact only: the live pick shape and the admission decision never move.
const KEY_STROKE := .008
var _caps: Array[Node3D] = []
var _springs: Dictionary[int, Tween] = {}
var _faces: Array[MeshInstance3D] = []
var _digits: Array[Label3D] = []
var _states: Array[Label3D] = []
var _here: Label3D
var _last_state: Array = []

func build() -> Node3D:
	name="LiftControl"
	position=Vector3(10.92,0,8.14)
	# Shallow case hung beside the lift, outside its approach corridor.
	_box(Vector3(0,1.49,0),Vector3(.62,1.20,.18),Color("413e34"),.52)
	_box(Vector3(0,1.49,.092),Vector3(.59,1.17,.035),Color("a17b50"),.57)
	_box(Vector3(0,1.49,.113),Vector3(.51,1.08,.015),Color("24292c"),.18)
	_here=_label("",Vector3(0,1.986,.129),.063,READY)
	_label("楼层选择",Vector3(0,1.889,.129),.046,Color("e0d4ba"))
	for level in range(1,4):
		var y := 2.04-.28*level
		var at := Vector3(0,y,.12)
		var area:=Area3D.new()
		area.name="LiftButton%d"%level
		area.position=at
		area.collision_layer=PICK_LAYER
		area.collision_mask=0
		area.monitoring=false
		area.monitorable=false
		area.set_meta("lift_floor",level)
		add_child(area)
		var hit:=CollisionShape3D.new()
		var shape:=BoxShape3D.new()
		shape.size=Vector3(.46,.213,.080)
		hit.shape=shape
		area.add_child(hit)
		_box(at+Vector3(0,0,.009),Vector3(.46,.206,.04),Color("877154"),.41)
		_faces.append(_box(at+Vector3(0,0,.029),Vector3(.411,.174,.030),Color("443725"),.21))
		_digits.append(_label("%dF"%level,at+Vector3(-.099,0,.051),.071,READY))
		_states.append(_label("",at+Vector3(.088,.001,.051),.044,READY))
		var cap:=Node3D.new()
		cap.name="Keycap%d"%level
		add_child(cap)
		# A zero-origin parent leaves the existing rest geometry untouched.
		_faces.back().reparent(cap,false)
		_digits.back().reparent(cap,false)
		_states.back().reparent(cap,false)
		_caps.append(cap)
	_label("E / 点击",Vector3(0,.997,.13),.043,Color("dbceb5"))
	return self

func press(level: int, reduce_motion: bool) -> void:
	if level < 1 or level > _caps.size():return
	var cap := _caps[level-1]
	var spring := _springs.get(level) as Tween
	if spring and spring.is_valid():spring.kill()
	if reduce_motion:
		cap.position.z = 0.
		return
	cap.position.z = -KEY_STROKE
	spring = cap.create_tween()
	_springs[level] = spring
	spring.tween_interval(.055)
	spring.tween_property(cap,"position:z",0.,.115).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)

func set_access(here: int, access: Array[bool]) -> void:
	var next: Array = [here,access[0],access[1],access[2]]
	if next==_last_state:return
	_last_state=next
	_here.text="%dF  %s"%[here,FLOOR_TITLE[here-1]]
	for i in 3:
		var active := i+1==here
		var allowed: bool = access[i]
		var label_tint: Color = CURRENT if active else READY if allowed else LOCKED
		var material := _faces[i].material_override as StandardMaterial3D
		material.albedo_color=Color("1b4036") if active else Color("443725") if allowed else Color("30333c")
		material.emission_enabled=active
		material.emission=Color("337659")
		material.emission_energy_multiplier=.48
		_digits[i].modulate=label_tint
		_states[i].modulate=label_tint
		_states[i].text="本层" if active else "可达" if allowed else "锁定"

func _box(at:Vector3,size:Vector3,tint:Color,metal:float) -> MeshInstance3D:
	var node:=MeshInstance3D.new()
	var mesh:=BoxMesh.new()
	mesh.size=size
	node.mesh=mesh
	node.position=at
	var finish:=StandardMaterial3D.new()
	finish.albedo_color=tint
	finish.roughness=.64
	finish.metallic=metal
	node.material_override=finish
	add_child(node)
	return node

func _label(value:String,at:Vector3,scale_:float,tint:Color) -> Label3D:
	var node:=Label3D.new()
	node.text=value
	node.position=at
	node.font_size=56
	node.pixel_size=scale_/56.
	node.outline_size=2
	node.outline_modulate=Color("1d252a")
	node.modulate=tint
	node.no_depth_test=false
	node.shaded=false
	node.double_sided=false
	add_child(node)
	return node
