extends Node3D
## Mechanical parts shared by the observatory instruments. No game rules or wallet access.
const PICK_LAYER := 1 << 6
const INK := Color("2b343c")
const PEARL := Color("f2e3bd")
const BRASS := Color("c6a577")
const WALNUT := Color("5e463c")
const NAVY := Color("364a55")
var _targets: Dictionary[String,StaticBody3D] = {}
var _moving_parts: Dictionary[String,Node3D] = {}
var _inscriptions: Dictionary[String,Label3D] = {}
var _rings: Dictionary[String,StandardMaterial3D] = {}
var _animations: Dictionary[String,Tween] = {}
var _draft := ""
var _stake_value := 0
var _ready_to_start := false
var _running := false
var _available := true
var _focus := ""
var _materials: Dictionary[Color,StandardMaterial3D] = {}

func coat(color: Color) -> StandardMaterial3D:
	if not _materials.has(color):
		var mat := StandardMaterial3D.new()
		mat.albedo_color = color
		mat.metallic = .42 if color==BRASS else .08
		mat.roughness = .43 if color==BRASS else .65
		_materials[color] = mat
	return _materials[color]

func part(host: Node3D, id: String, mesh: Mesh, at: Vector3, color: Color) -> MeshInstance3D:
	var obj := MeshInstance3D.new()
	obj.name=id
	obj.mesh=mesh
	obj.position=at
	obj.material_override=coat(color)
	obj.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	host.add_child(obj)
	return obj

func plate(host: Node3D,id: String,at: Vector3,dims: Vector3,color: Color) -> MeshInstance3D:
	var mesh:=BoxMesh.new()
	mesh.size=dims
	return part(host,id,mesh,at,color)

func turned(host: Node3D,id: String,at: Vector3,top: float,bottom: float,height: float,color: Color,segments:=20) -> MeshInstance3D:
	var mesh:=CylinderMesh.new()
	mesh.top_radius=top
	mesh.bottom_radius=bottom
	mesh.height=height
	mesh.radial_segments=segments
	mesh.rings=0
	return part(host,id,mesh,at,color)

func pip(host: Node3D,id: String,at: Vector3,scale_axes: Vector3,color: Color) -> MeshInstance3D:
	var mesh:=SphereMesh.new()
	mesh.radius=.5
	mesh.height=1.
	mesh.radial_segments=16
	mesh.rings=6
	var obj:=part(host,id,mesh,at,color)
	obj.scale=scale_axes
	return obj

func caption(host: Node3D,id: String,at: Vector3,copy: String,height: float,color:=PEARL) -> Label3D:
	var lbl:=Label3D.new()
	lbl.name=id
	lbl.position=at
	lbl.rotation.x=-PI*.5
	lbl.font_size=48
	lbl.pixel_size=height/48.
	lbl.text=copy
	lbl.modulate=color
	lbl.outline_size=0
	lbl.shaded=false
	lbl.double_sided=false
	lbl.no_depth_test=false
	lbl.alpha_cut=Label3D.ALPHA_CUT_DISCARD
	host.add_child(lbl)
	return lbl

func key(host: Node3D,meta_key: StringName,action: String,at: Vector3,hit_size: Vector3) -> Node3D:
	var body:=StaticBody3D.new()
	body.name="Pick_"+action.replace(":","_")
	body.position=at
	body.collision_layer=PICK_LAYER
	body.collision_mask=0
	body.set_meta(meta_key,action)
	var shape:=BoxShape3D.new()
	shape.size=hit_size
	var hit:=CollisionShape3D.new()
	hit.name="CollisionShape3D"
	hit.shape=shape
	body.add_child(hit)
	host.add_child(body)
	_targets[action]=body
	var travel:=Node3D.new()
	travel.name="Travel"
	body.add_child(travel)
	_moving_parts[action]=travel
	return travel

func rim(action: String,item: MeshInstance3D) -> void:
	var mat:=StandardMaterial3D.new()
	mat.metallic=.40
	mat.roughness=.46
	mat.albedo_color=BRASS
	item.material_override=mat
	_rings[action]=mat

func set_state(choice: String,stake: int,can_commit: bool,animating:=false,odds_available:=true) -> void:
	if choice==_draft and stake==_stake_value and can_commit==_ready_to_start and animating==_running and odds_available==_available:return
	_draft=choice
	_stake_value=stake
	_ready_to_start=can_commit
	_running=animating
	_available=odds_available
	_redraw()

func set_focus(action: String) -> void:
	if _focus!=action:
		_focus=action
		_redraw()

func indicate(action: String,selected: bool,enabled: bool) -> void:
	var mat:=_rings[action]
	var hot:=_focus==action and enabled
	mat.albedo_color=Color("ffe5a1") if hot else (Color("d4bf80") if selected else BRASS.darkened(.32))
	mat.emission_enabled=hot
	mat.emission=Color("ccb37a")
	mat.emission_energy_multiplier=.24

func control_target(action: String) -> Vector3:
	var body:=_targets.get(action) as StaticBody3D
	return body.global_position if body else Vector3.ZERO

func press(action: String) -> void:
	var node:=_moving_parts.get(action) as Node3D
	if node==null or not is_inside_tree():return
	var previous:=_animations.get(action) as Tween
	if previous and previous.is_valid():previous.kill()
	node.position.y=-.012
	var tw:=create_tween()
	tw.tween_interval(.045)
	tw.tween_property(node,"position:y",0.,.14).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	_animations[action]=tw

func _redraw() -> void:
	pass
