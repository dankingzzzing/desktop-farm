extends Node3D
## Four physical inputs on the first-floor dice bench. Presentation only:
## this class owns neither input dispatch nor wagers, RNG, or receipts.
const PICK_LAYER := 1 << 6
const MOUNT_AT := Vector3(0, .003, .84) # Relative to CasinoLiveTable (y = 1.150).
const ACTIONS := ["low", "high", "stake", "roll"]
const KEY_X := [-.55, -.22, .12, .50]
const KEY_WIDTH := [.280, .280, .278, .325]
const TOP_Y := .084
const PRESS_DEPTH := .013
const LATCH_DEPTH := .006
const PALM_REST := -PI / 18.0
const PALM_STOP := PI / 36.0
const IVORY := Color("f5e6c7")
const INK := Color("2d2b26")
const MUTED := Color("c6bbad")

var _plate: Node3D
var _travel: Dictionary[String, Node3D] = {}
var _labels: Dictionary[String, Label3D] = {}
var _faces: Dictionary[String, StandardMaterial3D] = {}
var _seats: Dictionary[String, StandardMaterial3D] = {}
var _markers: Dictionary[String, MeshInstance3D] = {}
var _guide_tips: Array[MeshInstance3D] = []
var _presses: Dictionary[String, Tween] = {}
var _side_latches: Dictionary[String, Node3D] = {}
var _palm: Node3D
var _palm_label: Label3D
var _choice := ""
var _focus := ""
var _stake := 0
var _can_commit := false
var _animating := false
var _odds_available := true

func build() -> Node3D:
	if _plate != null:
		return self
	name = "DiceControls"
	position = MOUNT_AT
	_plate = Node3D.new()
	_plate.name = "SlopedFace"
	_plate.rotation.x = deg_to_rad(18.0)
	_plate.position.y = .034
	add_child(_plate)

	_block(self,"OakMount",Vector3(0,.015,0),Vector3(1.52,.030,.360),.027,.007,_finish("674b35"))
	_block(_plate,"PressedOakCase",Vector3(0,.018,0),Vector3(1.49,.062,.345),.035,.010,_finish("74543a"))
	_block(_plate,"FacePlate",Vector3(0,.052,0),Vector3(1.426,.015,.312),.023,.005,_finish("303536",.19))
	# Four round captive screw heads, not UI indicators.
	var screw := CylinderMesh.new()
	screw.height = .004
	screw.top_radius = .011
	screw.bottom_radius = .012
	screw.radial_segments = 8
	var screw_head := _finish("a68c62",.50)
	for x: float in [-.687,.687]:
		for z: float in [-.117,.125]:
			_mesh(_plate,"Head",screw,Vector3(x,.061,z),screw_head)
	_build_guide()
	var rules := _label(_plate,"HouseEtching",Vector3(-.01,.062,.135),.019)
	rules.text = "7 点原注退回"
	rules.modulate = Color("eee0c1")

	for i in ACTIONS.size():
		_build_key(ACTIONS[i],KEY_X[i],KEY_WIDTH[i])
	_refresh()
	return self

func _build_guide() -> void:
	# Fastened rear badges form a physical sequence over the corresponding keys.
	# The middle badge says "check", not "pay": cycling the draft is optional.
	var badges := Node3D.new()
	badges.name = "OperatorRail"
	_plate.add_child(badges)
	var oak := _finish("594334")
	var gold := _finish("a68c62",.36)
	var etched := _finish("f0deae")
	var centers := [(KEY_X[0]+KEY_X[1])*.5,KEY_X[2],KEY_X[3]]
	var widths := [.423,.267,.279]
	var legends := ["1  选小或大","2  核对筹码","3  按木柄"]
	var ids := ["Choose","Check","Throw"]
	for i in 3:
		var x: float = centers[i]
		var badge := Node3D.new()
		badge.name = ids[i]
		badge.position.x = x
		badges.add_child(badge)
		var width: float = widths[i]
		_block(badge,"OakBed",Vector3(0,.063,-.113),Vector3(width,.009,.063),.012,.002,oak)
		_block(badge,"EdgeInlay",Vector3(0,.068,-.136),Vector3(width-.030,.002,.003),.001,.0004,gold)
		var label := _label(badge,"Engraving",Vector3(0,.069,-.118),.024)
		label.text = legends[i]
		label.modulate = Color("eee0c1")
		var dot := _block(badge,"IndexNotch",Vector3(0,.069,-.089),Vector3(.040,.004,.005),.002,.0006,etched)
		dot.hide()
		_guide_tips.append(dot)

func _build_key(action: String, x: float, width: float) -> void:
	var confirm := action == "roll"
	var at := Vector3(x,0,.031)
	var key := StaticBody3D.new()
	key.name = "DiceControl_" + action
	key.position = at
	key.collision_layer = PICK_LAYER
	key.collision_mask = 0
	key.set_meta("casino_dice_action",action)
	var shape := BoxShape3D.new()
	shape.size = Vector3(width+.013,.043,.167)
	var hit := CollisionShape3D.new()
	hit.name = "CollisionShape3D"
	hit.position.y = .077
	hit.shape = shape
	_plate.add_child(key)
	key.add_child(hit)

	_seats[action] = _finish("856c4b",.47)
	_block(key,"MetalSeat",Vector3(0,.061,0),Vector3(width+.009,.015,.163),.019,.004,_seats[action])
	var mover := Node3D.new()
	mover.name = "KeyTravel"
	key.add_child(mover)
	_travel[action] = mover
	_faces[action] = _finish("766756" if confirm else "43554b")
	if confirm:
		_build_palm(key,mover,width)
		_labels[action] = _palm_label
		return
	var face := mover
	if action in ["low","high"]:
		# Spring travel is momentary; the chosen key stays mechanically latched.
		face = Node3D.new()
		face.name = "ChoiceLatch"
		mover.add_child(face)
		_side_latches[action] = face
		_markers[action] = _block(face,"SelectionBar",Vector3(0,.094,-.046),Vector3(.065,.004,.012),.004,.001,_finish("eee7c2"))
	_block(face,"BevelledCap",Vector3(0,.078,0),Vector3(width-.018,.028,.138),.016,.007,_faces[action])
	_labels[action] = _label(face,"ButtonLabel",Vector3(0,.094,.008),.051)

func _build_palm(key: Node3D, mover: Node3D, width: float) -> void:
	# Rear axle belongs to the case. The paddle, caption and grip rotate together.
	var brass := _finish("aa8a59",.48)
	var oak := _finish("825638")
	var bearing_x := width*.5-.016
	for side: float in [-1.,1.]:
		_block(key,"Bearing",Vector3(side*bearing_x,.076,-.058),Vector3(.026,.038,.044),.005,.003,brass)
	_palm = Node3D.new()
	_palm.name = "PalmLever"
	_palm.position = Vector3(0,.083,-.058)
	_palm.rotation.x = PALM_REST
	mover.add_child(_palm)
	var axle := CylinderMesh.new()
	axle.height = width+.003
	axle.top_radius = .009
	axle.bottom_radius = .009
	axle.radial_segments = 12
	var spindle := _mesh(key,"HingePin",axle,_palm.position,brass)
	spindle.rotation.z = PI*.5
	_block(_palm,"PalmFace",Vector3(0,.000,.059),Vector3(width-.074,.018,.119),.016,.004,_faces["roll"])
	_block(_palm,"OakFingerRest",Vector3(0,.014,.113),Vector3(width-.062,.019,.022),.009,.004,oak)
	_palm_label = _label(_palm,"ButtonLabel",Vector3(0,.0105,.058),.051)

func set_state(choice: String, stake: int, can_commit: bool, animating := false, odds_available := true) -> void:
	if choice == _choice and stake == _stake and can_commit == _can_commit and animating == _animating and odds_available == _odds_available:
		return
	_choice = choice
	_stake = stake
	_can_commit = can_commit
	_animating = animating
	_odds_available = odds_available
	if _plate != null:
		_refresh()

func set_focus(action: String) -> void:
	if _focus == action:
		return
	_focus = action
	if _plate != null:
		_refresh()

func _refresh() -> void:
	_labels["low"].text = "小  2—6"
	_labels["high"].text = "大  8—12"
	_labels["stake"].text = "筹码 %d"%_stake if _stake > 0 else "筹码 —"
	_labels["roll"].text = "读点中" if _animating else "掷骰"
	var guide := -1
	if not _animating and _odds_available:
		if _choice.is_empty():
			guide = 0
		elif _can_commit:
			guide = 2
	for i in _guide_tips.size():
		_guide_tips[i].visible = i==guide
	for action: String in ACTIONS:
		var confirm := action == "roll"
		var selected := action == _choice and action in ["low","high"]
		var ready := not _animating and (_can_commit if confirm else _odds_available)
		var hot := ready and action == _focus
		var metal := _seats[action]
		metal.albedo_color = Color("e6c48b") if hot else Color("ab955c") if selected else Color("867154")
		metal.emission_enabled = hot
		metal.emission = Color("e6c48b")
		metal.emission_energy_multiplier = .18
		var face := _faces[action]
		if confirm:
			face.albedo_color = Color("d2a567") if ready else Color("62594c")
		elif selected:
			face.albedo_color = Color("526f59") if ready else Color("4a564c")
		else:
			face.albedo_color = Color("42564c") if ready else Color("484e4a")
		_labels[action].modulate = INK if confirm and ready else IVORY if ready or selected else MUTED
		if _markers.has(action):
			_markers[action].visible = selected
			_side_latches[action].position.y = -LATCH_DEPTH if selected else 0.0

## World target for camera positioning and regression inspection. Live picking
## uses the static bodies with room-occlusion checks in the visit controller.
func control_target(action: String) -> Vector3:
	var key := _travel.get(action) as Node3D
	if key == null:
		return Vector3.ZERO
	return key.to_global(Vector3(0,TOP_Y+.010,.008))

func press(action: String) -> void:
	var key := _travel.get(action) as Node3D
	if key == null or not is_inside_tree():
		return
	var previous := _presses.get(action) as Tween
	if previous and previous.is_valid():
		previous.kill()
	if action == "roll":
		_palm.rotation.x = PALM_STOP
		var return_spring := create_tween()
		return_spring.tween_interval(.052)
		return_spring.tween_property(_palm,"rotation:x",PALM_REST,.145).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
		_presses[action] = return_spring
		return
	key.position.y = -PRESS_DEPTH
	var tween := create_tween()
	tween.tween_interval(.038)
	tween.tween_property(key,"position:y",0.0,.108).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	_presses[action] = tween

func _finish(color: String, metal := .0) -> StandardMaterial3D:
	var material := StandardMaterial3D.new()
	material.albedo_color = Color(color)
	material.metallic = metal
	material.roughness = .58
	return material

func _label(parent: Node3D, id: String, at: Vector3, height: float) -> Label3D:
	var label := Label3D.new()
	label.name = id
	label.font_size = 56
	label.pixel_size = height / float(label.font_size)
	label.outline_size = 0
	label.shaded = false
	label.double_sided = false
	label.no_depth_test = false
	label.alpha_cut = Label3D.ALPHA_CUT_DISCARD
	label.rotation.x = -PI*.5
	label.position = at
	parent.add_child(label)
	return label

func _mesh(parent: Node3D, id: String, geometry: Mesh, at: Vector3, finish: StandardMaterial3D) -> MeshInstance3D:
	var item := MeshInstance3D.new()
	item.name = id
	item.mesh = geometry
	item.position = at
	item.material_override = finish
	item.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	parent.add_child(item)
	return item

func _block(parent: Node3D, id: String, at: Vector3, size: Vector3, corner: float, bevel: float, finish: StandardMaterial3D) -> MeshInstance3D:
	# Eight-sided rings produce true chamfer highlights, rather than flat box
	# shading or an alpha trick. The shallow key assembly consists of 4 rings.
	var half := size*.5
	var tool := SurfaceTool.new()
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	var rings: Array[PackedVector3Array] = [
		_octagon(half.x-bevel,-half.y,half.z-bevel,corner-bevel*.5),
		_octagon(half.x,-half.y+bevel,half.z,corner),
		_octagon(half.x,half.y-bevel,half.z,corner),
		_octagon(half.x-bevel,half.y,half.z-bevel,corner-bevel*.5),
	]
	for index in 3:
		var lower := rings[index]
		var upper := rings[index+1]
		for j in 8:
			var k := (j+1)%8
			_triangle(tool,lower[j],upper[k],upper[j])
			_triangle(tool,lower[j],lower[k],upper[k])
	for j in range(1,7):
		_triangle(tool,rings[3][0],rings[3][j],rings[3][j+1])
		_triangle(tool,rings[0][0],rings[0][j+1],rings[0][j])
	tool.index()
	return _mesh(parent,id,tool.commit(),at,finish)

func _octagon(x: float, y: float, z: float, cut: float) -> PackedVector3Array:
	return PackedVector3Array([
		Vector3(-x+cut,y,-z),Vector3(x-cut,y,-z),Vector3(x,y,-z+cut),Vector3(x,y,z-cut),
		Vector3(x-cut,y,z),Vector3(-x+cut,y,z),Vector3(-x,y,z-cut),Vector3(-x,y,-z+cut),
	])

func _triangle(tool: SurfaceTool,a: Vector3,b: Vector3,c: Vector3) -> void:
	# Godot treats clockwise winding as outward-facing.
	var normal := (c-a).cross(b-a).normalized()
	for part in [a,b,c]:
		tool.set_normal(normal)
		tool.add_vertex(part)
