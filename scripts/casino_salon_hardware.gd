extends Node3D
## Small geometry/pick helpers. No input, economics or RNG; pick bodies never move during presses.
const PICK_LAYER := 1 << 6
var _surfaces: Dictionary = {}
var _targets: Dictionary = {}
var _stamp: Dictionary = {}
var _travels: Dictionary = {}

func finish(color: String, metal := .0) -> StandardMaterial3D:
	var k := "%s:%s"%[color,metal]
	if not _surfaces.has(k):
		var mat := StandardMaterial3D.new()
		mat.albedo_color = Color(color)
		mat.roughness = .5 if metal > 0.0 else .76
		mat.metallic = metal
		_surfaces[k] = mat
	return _surfaces[k]

func group(parent: Node3D, label: String, at := Vector3.ZERO) -> Node3D:
	var n := Node3D.new()
	n.name = label
	n.position = at
	parent.add_child(n)
	return n

func part(parent: Node3D, label: String, mesh: Mesh, at: Vector3, material: Material) -> MeshInstance3D:
	var n := MeshInstance3D.new()
	n.name = label
	n.position = at
	n.mesh = mesh
	n.material_override = material
	n.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	parent.add_child(n)
	return n

func slab(parent: Node3D, label: String, at: Vector3, size: Vector3, m: Material) -> MeshInstance3D:
	var box := BoxMesh.new()
	box.size = size
	return part(parent,label,box,at,m)

func disc(parent: Node3D, label: String, at: Vector3, radius: float, height: float, m: Material, n := 24) -> MeshInstance3D:
	var geo := CylinderMesh.new()
	geo.top_radius = radius
	geo.bottom_radius = radius
	geo.height = height
	geo.radial_segments = n
	geo.rings = 0
	return part(parent,label,geo,at,m)

func legend(parent: Node3D, id: String, at: Vector3, txt: String, height: float, tint := Color("f5e8c9")) -> Label3D:
	var n := Label3D.new()
	n.name = id
	n.text = txt
	n.font_size = 64
	n.pixel_size = height/64.
	n.modulate = tint
	n.rotation.x = -PI/2.
	n.position = at
	n.double_sided = false
	n.outline_size = 0
	n.alpha_cut = Label3D.ALPHA_CUT_DISCARD
	parent.add_child(n)
	return n

func key(parent: Node3D, meta_tag: StringName, action: String, at: Vector3, size: Vector3) -> Node3D:
	var body := StaticBody3D.new()
	body.name = "Pick_" + action
	body.position = at
	body.collision_layer = PICK_LAYER
	body.collision_mask = 0
	body.set_meta(meta_tag,action)
	parent.add_child(body)
	var hit := CollisionShape3D.new()
	hit.name = "CollisionShape3D"
	var box := BoxShape3D.new()
	box.size = size
	hit.shape = box
	body.add_child(hit)
	_targets[action] = body
	var moved := group(body,"Travel")
	_stamp[action] = moved
	return moved

func control_target(action: String) -> Vector3:
	var n := _targets.get(action) as Node3D
	return n.global_position if is_instance_valid(n) else Vector3.ZERO

func press(action: String) -> void:
	var n := _stamp.get(action) as Node3D
	if not is_instance_valid(n) or not is_inside_tree():return
	var old := _travels.get(action) as Tween
	if old != null and old.is_valid():old.kill()
	var t := create_tween()
	_travels[action] = t
	n.position = Vector3(0,-.017,.009) if action == "deal" else Vector3(0,-.012,0)
	t.tween_interval(.035)
	t.tween_property(n,"position",Vector3.ZERO,.12).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
