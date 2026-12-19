extends Node3D
## Two inset pip windows, a numbered sum and a neutral rule index, attached to
## the right-hand edge of the landing tray. No bet, reward or RNG state here.
const PIP_GRID := [
	[4], [0, 8], [0, 4, 8], [0, 2, 6, 8], [0, 2, 4, 6, 8], [0, 2, 3, 5, 6, 8],
]
const RULE_COPIES := ["小 2–6", "7 退回", "大 8–12"]
const BAND_NAMES := ["Low", "Push", "High"]

var _windows: Array[Node3D] = []
var _bands: Array[MeshInstance3D] = []
var _total: Label3D
var _shown := PackedInt32Array()

func build() -> Node3D:
	name = "RecordedValueTag"
	position = Vector3(.820, 0., .430)
	var oak := _finish("78583e")
	var brass := _finish("9e8053", .31)
	var edge := _finish("292f2c")
	var pip := _finish("283532")
	_block(self, "DoublePinShoe", Vector3(0,.013,-.025), Vector3(.387,.026,.131), oak)
	for x: float in [-.137,.137]:
		_block(self, "StandPin", Vector3(x,.061,-.031), Vector3(.022,.079,.035), brass)

	var face := Node3D.new()
	face.name = "InstrumentFace"
	face.position = Vector3(0,.156,0)
	face.rotation_degrees = Vector3(-24., -12., 0.)
	add_child(face)
	_block(face, "OakCasing", Vector3(0,0,-.013), Vector3(.429,.181,.041), oak)
	_block(face, "BrassBezel", Vector3(0,0,.011), Vector3(.416,.171,.009), brass)
	_block(face, "EbonyLeaf", Vector3(0,0,.017), Vector3(.400,.156,.007), edge)
	for side: float in [-1.,1.]:
		for row: float in [-1.,1.]:
			_round(face, "BrassRivet", Vector3(side*.198,row*.075,.022), .0048, brass)
	_block(face, "RuleRail", Vector3(0,-.021,.021), Vector3(.365,.003,.003), brass)

	var bone := _finish("ebce94")
	var porcelain := _finish("eee5c9")
	for i in 2:
		var window := Node3D.new()
		window.name = "PipWindow%d" % [i+1]
		window.position = Vector3(-.134+.103*i,.024,.021)
		face.add_child(window)
		_windows.append(window)
		_block(window, "Seat", Vector3.ZERO, Vector3(.081,.075,.003), brass)
		_block(window, "DieTile", Vector3(0,0,.004), Vector3(.071,.063,.005), bone if i==0 else porcelain)
		for j in 9:
			var dot := _round(window, "InsetPip%d" % j, Vector3(.017*(j%3-1),.015*(1-floori(j/3.0)),.008), .0048, pip)
			dot.hide()
	_label(face, "Plus", Vector3(-.082,.024,.027), .00049, "+")
	_label(face, "SumCaption", Vector3(.103,.057,.027), .00029, "合计")
	_total = _label(face, "ActualValue", Vector3(.103,.021,.027), .00089, "—")
	for i in RULE_COPIES.size():
		var x := (i-1)*.124
		_label(face, BAND_NAMES[i]+"Rule", Vector3(x,-.044,.027), .00034, RULE_COPIES[i])
		var notch := _block(face, BAND_NAMES[i]+"Notch", Vector3(x,-.065,.024), Vector3(.048,.004,.006), porcelain)
		notch.hide()
		_bands.append(notch)
	return self

func show_dice(values: PackedInt32Array) -> void:
	var valid := values.size() == 2 and values[0] >= 1 and values[0] <= 6 and values[1] >= 1 and values[1] <= 6
	var shown: PackedInt32Array = values.duplicate() if valid else PackedInt32Array()
	if _shown == shown:
		return
	_shown = shown
	for i in 2:
		var dots: Array = PIP_GRID[shown[i]-1] if valid else []
		for j in 9:
			_windows[i].get_node("InsetPip%d" % j).visible = j in dots
	var sum_ := shown[0]+shown[1] if valid else 0
	_total.text = str(sum_) if valid else "—"
	for i in _bands.size():
		_bands[i].visible = valid and i == (0 if sum_ < 7 else (1 if sum_ == 7 else 2))

func _finish(hex: String, metal := 0.) -> StandardMaterial3D:
	var finish := StandardMaterial3D.new()
	finish.albedo_color = Color(hex)
	finish.roughness = .55
	finish.metallic = metal
	return finish

func _label(parent: Node3D, item_name: String, at: Vector3, ratio: float, words: String) -> Label3D:
	var label := Label3D.new()
	label.name = item_name
	label.position = at
	label.font_size = 64
	label.pixel_size = ratio
	label.outline_size = 0
	label.double_sided = false
	label.no_depth_test = false
	label.modulate = Color("f3e7c7")
	label.alpha_cut = Label3D.ALPHA_CUT_DISCARD
	label.text = words
	parent.add_child(label)
	return label

func _block(parent: Node3D, item_name: String, at: Vector3, dimensions: Vector3, finish: StandardMaterial3D) -> MeshInstance3D:
	var mesh := BoxMesh.new()
	mesh.size = dimensions
	return _piece(parent,item_name,mesh,at,finish)

func _round(parent: Node3D, item_name: String, at: Vector3, radius: float, finish: StandardMaterial3D) -> MeshInstance3D:
	var mesh := CylinderMesh.new()
	mesh.top_radius = radius
	mesh.bottom_radius = radius
	mesh.height = .002
	mesh.radial_segments = 10
	var item := _piece(parent,item_name,mesh,at,finish)
	item.rotation.x = PI*.5
	return item

func _piece(parent: Node3D, item_name: String, mesh: Mesh, at: Vector3, finish: StandardMaterial3D) -> MeshInstance3D:
	var item := MeshInstance3D.new()
	item.name = item_name
	item.position = at
	item.mesh = mesh
	item.material_override = finish
	item.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	parent.add_child(item)
	return item
