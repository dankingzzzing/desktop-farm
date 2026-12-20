extends Node3D
## In-world, first-person tabletop presentation. Purely visual: no Timers,
## input, persistence, physics bodies, random rolls, or substitute outcomes.
## The caller owns a shared replay clock and holds the final frame or resets.

const Economy := preload("res://scripts/casino_economy.gd")
const GAMES := ["dice","cards","wheel"]
const PIP_NORMALS := [Vector3.UP,Vector3.BACK,Vector3.LEFT,Vector3.RIGHT,Vector3.FORWARD,Vector3.DOWN]
const WHEEL_ORDER := [0,32,15,19,4,21,2,25,17,34,6,27,13,36,11,30,8,23,10,5,24,16,33,1,20,14,31,9,22,18,29,7,28,12,35,3,26]
# Same brass wheel location and angular order as the existing observatory bowl.
const WHEEL_AT := Vector3(-.26,0,0)
const DIGIT_PIXELS := [
	"111101101101111", "010110010010111", "111001111100111", "111001111001111",
	"101101111001001", "111100111001111", "111100111101111", "111001001001001",
	"111101111101111", "111101111001111"
]

var _kind := ""
var _materials: Dictionary = {}
var _pieces: Array[Node3D] = []
var _pips: Array[MultiMeshInstance3D] = []
var _dice_tally: Node3D
var _card_faces: Array[Node3D] = []
var _card_backs: Array[Node3D] = []
var _card_suits: Array[Label3D] = []
var _card_ranks: Array[Label3D] = []
var _card_readout: Node3D
var _rotor: MeshInstance3D
var _pocket_index: Node3D
var _ball: MeshInstance3D
var _indicator: Node3D
var _indicator_label: Label3D

static func build(kind: String) -> Node3D:
	var actor := new()
	actor.name = "CasinoWorldMain"
	if kind not in GAMES:
		return actor
	actor._kind = kind
	actor._make_materials()
	match kind:
		"dice": actor._build_dice()
		"cards": actor._build_cards()
		"wheel": actor._build_wheel()
	actor.present({},1.0)
	return actor

func present(data: Dictionary, progress: float) -> void:
	if _kind.is_empty():
		return
	var time := clampf(progress,0.0,1.0) if is_finite(progress) else 1.0
	var values := _accepted_values(data)
	match _kind:
		"dice": _place_dice(values,time)
		"cards": _place_cards(values,time)
		"wheel": _place_wheel(values,time)

func _accepted_values(data: Dictionary) -> PackedInt32Array:
	var values: Variant = data.get("values")
	var out := PackedInt32Array()
	if not data.get("ok",true) or not values is Array:
		return out
	var count := 1 if _kind=="wheel" else 2
	var low := 1 if _kind=="dice" else 0
	var high := 6 if _kind=="dice" else (51 if _kind=="cards" else 36)
	if values.size()!=count:
		return out
	for value: Variant in values:
		if not value is int or value<low or value>high:
			return PackedInt32Array()
		out.append(value)
	if _kind=="cards" and out[0]==out[1]:
		return PackedInt32Array()
	return out

func _make_materials() -> void:
	var colors := {
		"walnut": "76573c", "ebony": "292d30", "felt": "3f6050", "wire": "9e8255",
		"brass": "bf9a61", "bone": "f4dfa9", "porcelain": "e8e7d1", "pip": "283b34",
		"velvet": "803e51", "paper": "f4e8c9", "oxblood": "a14f46", "rim": "e9bd78",
	}
	for key: String in colors:
		var material := StandardMaterial3D.new()
		material.albedo_color = Color(colors[key])
		material.roughness = .75
		if key in ["wire","brass","rim"]:
			material.metallic = .27
			material.roughness = .42
		elif key in ["bone","porcelain"]:
			material.roughness = .48
		_materials[key] = material

func _mesh(parent: Node3D, id: String, geometry: Mesh, at: Vector3, tint := "", cast := true) -> MeshInstance3D:
	var piece := MeshInstance3D.new()
	piece.name = id
	piece.mesh = geometry
	piece.position = at
	if not tint.is_empty():
		piece.material_override = _materials[tint]
	if not cast:
		piece.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	parent.add_child(piece)
	return piece

func _block(parent: Node3D,id: String,at: Vector3,dimensions: Vector3,tint: String, cast := true) -> MeshInstance3D:
	var box := BoxMesh.new()
	box.size = dimensions
	return _mesh(parent,id,box,at,tint,cast)

func _label(parent: Node3D,id: String,at: Vector3,metres_per_pixel: float) -> Label3D:
	var text := Label3D.new()
	text.name = id
	text.position = at
	text.font_size = 72
	text.pixel_size = metres_per_pixel
	text.outline_size = 0
	text.double_sided = false
	text.no_depth_test = false
	text.alpha_cut = Label3D.ALPHA_CUT_DISCARD
	parent.add_child(text)
	return text

func _build_indicator(at: Vector3, lift := 0.) -> void:
	_indicator = Node3D.new()
	_indicator.name = "RecordedValueTag"
	_indicator.position = at
	add_child(_indicator)
	_block(_indicator,"PegFoot",Vector3(0,.012,-.014),Vector3(.366,.024,.102),"walnut")
	if lift > 0.:
		for x: float in [-.114,.114]:
			_block(_indicator,"RaisedBrassStand",Vector3(x,.022+lift*.5,-.002),Vector3(.024,lift+.006,.031),"brass")
	_block(_indicator,"BrassLip",Vector3(0,.070+lift,0),Vector3(.34,.096,.022),"brass")
	_block(_indicator,"EbonyLeaf",Vector3(0,.070+lift,.012),Vector3(.322,.074,.010),"ebony")
	_indicator_label = _label(_indicator,"ActualValue",Vector3(0,.071+lift,.018),.00081)
	_indicator_label.modulate = Color("f3e6c0")

func _set_indicator(enabled: bool,copy := "",color := Color("f3e6c0")) -> void:
	_indicator.visible = enabled
	if _indicator_label.text != copy:
		_indicator_label.text = copy
	_indicator_label.modulate = color

func _build_dice() -> void:
	# Thin inlaid dice landing area. It stays well clear of the felt choices,
	# collecting stick and chip rails; the original table owns all collision.
	var tray := Node3D.new()
	tray.name = "DiceLandingTray"
	tray.position = Vector3(0,.0,.035)
	add_child(tray)
	_block(tray,"TrayBed",Vector3(0,.010,0),Vector3(.944,.020,.526),"walnut")
	_block(tray,"Mat",Vector3(0,.0215,0),Vector3(.901,.007,.484),"felt",false)
	for side: float in [-1.,1.]:
		_block(tray,"PressedLongRim",Vector3(0,.026,side*.251),Vector3(.943,.023,.021),"wire",false)
		_block(tray,"PressedEndRim",Vector3(side*.461,.026,0),Vector3(.022,.023,.485),"wire",false)
	var cube := _beveled_cube(.182)
	for i in 2:
		var die := Node3D.new()
		die.name = "Dice%d"%[i+1]
		add_child(die)
		_mesh(die,"PolishedBody",cube,Vector3.ZERO,"bone" if i==0 else "porcelain")
		_pieces.append(die)
		_pips.append(_pip_field(die,.182))
	# A fitted ledger sits to the right of the tray, not in the path of the dice or the keys.
	_dice_tally = preload("res://scripts/casino_dice_result.gd").new().build()
	add_child(_dice_tally)
	add_child(preload("res://scripts/casino_dice_controls.gd").new().build())

func _axis_side(normal: Vector3) -> Vector3:
	return Vector3.BACK if absf(normal.dot(Vector3.RIGHT))>.8 else Vector3.RIGHT

func _beveled_cube(length_: float) -> ArrayMesh:
	var tool := SurfaceTool.new()
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	var offsets := [-.5,-.470,-.44,0.0,.44,.470,.5]
	for normal: Vector3 in PIP_NORMALS:
		var u := _axis_side(normal)
		var v := normal.cross(u)
		for i in offsets.size()-1:
			for j in offsets.size()-1:
				var points: Array[Vector3] = []
				for xy in [Vector2i(i,j),Vector2i(i+1,j),Vector2i(i+1,j+1),Vector2i(i,j+1)]:
					points.append(normal*.5 + u*offsets[xy.x] + v*offsets[xy.y])
				for k in [0,2,1,0,3,2]:
					var core := points[k].clampf(-.44,.44)
					var rounded := (points[k]-core).normalized()
					tool.set_normal(rounded)
					tool.add_vertex((core+rounded*.06)*length_)
	tool.index()
	return tool.commit()

func _pip_field(parent: Node3D, span: float) -> MultiMeshInstance3D:
	var pip := CylinderMesh.new()
	pip.height = .0012
	pip.top_radius = .0128
	pip.bottom_radius = .0128
	pip.radial_segments = 12
	pip.rings = 0
	var dots := MultiMesh.new()
	dots.mesh = pip
	dots.transform_format = MultiMesh.TRANSFORM_3D
	dots.instance_count = 21
	var index := 0
	for face in range(1,7):
		var direction: Vector3 = PIP_NORMALS[face-1]
		var u := _axis_side(direction)
		var v := direction.cross(u)
		var locs: Array[Vector2] = []
		if face%2!=0: locs.append(Vector2.ZERO)
		if face>=2: locs.append_array([Vector2(-1,-1),Vector2(1,1)])
		if face>=4: locs.append_array([Vector2(-1,1),Vector2(1,-1)])
		if face==6: locs.append_array([Vector2(-1,0),Vector2(1,0)])
		for point: Vector2 in locs:
			var at := direction*(span*.5+.001) + (u*point.x+v*point.y)*span*.236
			dots.set_instance_transform(index,Transform3D(Basis(Quaternion(Vector3.UP,direction)),at))
			index+=1
	var field := MultiMeshInstance3D.new()
	field.name = "PhysicalFacePips"
	field.multimesh = dots
	field.material_override = _materials["pip"]
	field.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	parent.add_child(field)
	return field

func _place_dice(values: PackedInt32Array,time: float) -> void:
	var rolled := values.size()==2
	var face_up := rolled and time>=.25
	for i in 2:
		var die := _pieces[i]
		_pips[i].visible = face_up
		die.visible = rolled
		if not rolled:
			continue
		var settled := Vector3((i*2.-1.)*.237,.116,(-1.+i*2.)*.071+.025)
		if face_up:
			# The selected normal is the actual top, not just a numbered sticker.
			var yaw := (i*2.-1.)*.29
			die.basis = Basis(Vector3.UP,yaw)*Basis(Quaternion(PIP_NORMALS[values[i]-1],Vector3.UP))
			die.position = settled+Vector3.UP*(.042*(1.0-smoothstep(.25,.57,time)))
		else:
			var approach := smoothstep(0,.25,time)
			die.basis = Basis.from_euler(Vector3(approach*1.15,(i*2.-1.)*approach*.68,-approach*.83))
			die.position = settled+Vector3((i*2.-1.)*.123,.048+.072*sin(approach*PI),-.067)*(1.-approach*.4)
	_dice_tally.show_dice(values if face_up else PackedInt32Array())

func _build_cards() -> void:
	for i in 2:
		var card := Node3D.new()
		card.name = "DealtCard%d"%[i+1]
		add_child(card)
		_pieces.append(card)
		var front := Node3D.new()
		front.name = "Face"
		card.add_child(front)
		_card_faces.append(front)
		# A beveled-corner leaf has thickness even when it turns edge-on.
		_mesh(card,"LaminatedEdge",_card_leaf(),Vector3.ZERO,"rim")
		_block(front,"IvoryStock",Vector3(0,0,.005),Vector3(.164,.229,.005),"paper",false)
		var suit := _label(front,"Suit",Vector3(0,.026,.009),.00128)
		var rank := _label(front,"Rank",Vector3(0,-.057,.009),.00094)
		_card_suits.append(suit)
		_card_ranks.append(rank)
		var back := Node3D.new()
		back.name = "DamaskBack"
		back.rotation.y = PI
		card.add_child(back)
		_card_backs.append(back)
		_block(back,"OxideEngraving",Vector3(0,0,.005),Vector3(.164,.229,.005),"velvet",false)
		for side: float in [-1.,1.]:
			_block(back,"SideRule",Vector3(side*.067,0,.008),Vector3(.002,.190,.002),"rim",false)
			_block(back,"EndRule",Vector3(0,side*.094,.008),Vector3(.135,.002,.002),"rim",false)
		var mark := _block(back,"DamaskDiamond",Vector3(0,0,.009),Vector3(.065,.065,.002),"brass",false)
		mark.rotation.z = PI/4.0
		var inset := _block(back,"DiamondInset",Vector3(0,0,.011),Vector3(.050,.050,.002),"velvet",false)
		inset.rotation.z = PI/4.0
	_card_readout=preload("res://scripts/casino_card_readout.gd").new().build()
	add_child(_card_readout)
	add_child(preload("res://scripts/casino_card_controls.gd").new().build())

func _card_leaf() -> ArrayMesh:
	var tool := SurfaceTool.new()
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	var loop := [Vector2(-.08,-.125),Vector2(.08,-.125),Vector2(.091,-.114),
		Vector2(.091,.114),Vector2(.08,.125),Vector2(-.08,.125),Vector2(-.091,.114),Vector2(-.091,-.114)]
	for i in loop.size():
		var j := (i+1)%loop.size()
		var p := Vector3(loop[i].x,loop[i].y,.0041)
		var q := Vector3(loop[j].x,loop[j].y,.0041)
		_triangle(tool,Vector3(0,0,.0041),p,q,Vector3.BACK)
		var back := Vector3(0,0,-.0082)
		_triangle(tool,Vector3(0,0,-.0041),q+back,p+back,Vector3.FORWARD)
		var out := Vector3(q.y-p.y,p.x-q.x,0).normalized()
		_triangle(tool,p,q,q+back,out)
		_triangle(tool,p,q+back,p+back,out)
	return tool.commit()

func _place_cards(values: PackedInt32Array,time: float) -> void:
	var dealt := values.size()==2
	for i in 2:
		var card := _pieces[i]
		var turn_mid := .25+.18*i
		var face_up := dealt and time>=turn_mid
		var turned := smoothstep(turn_mid-.108,turn_mid+.108,time) if dealt else 0.0
		var spread := smoothstep(.0+i*.09,.82,time) if dealt else 1.0
		var at := Vector3((i*2.-1.)*.238,.062,.060-i*.089)
		card.position = at+Vector3((1.-2.*i)*.14,.017,-.175)*(1.-spread)
		card.basis = Basis(Vector3.UP,(i*2.-1.)*.13+(.22*(1.-spread))) * Basis(Vector3.RIGHT,-1.14) * Basis(Vector3.UP,PI*(1.-turned))
		_card_faces[i].visible = face_up
		_card_backs[i].visible = not face_up
		if face_up:
			var card_id := values[i]
			var label := Economy.card_label(card_id)
			_card_suits[i].text = label.substr(0,1)
			_card_ranks[i].text = label.substr(1)
			var tint := Color("9e3d46") if card_id>=13 and card_id<=38 else Color("233039")
			_card_suits[i].modulate = tint
			_card_ranks[i].modulate = tint
		else:
			if not _card_suits[i].text.is_empty():_card_suits[i].text=""
			if not _card_ranks[i].text.is_empty():_card_ranks[i].text=""
	# Reveal the comparator only when the dealer's physical face has turned
	# all the way toward the visitor. The first card still reveals on its own.
	var show_pair := dealt and time>=.43+.108
	_card_readout.present(values[0] if show_pair else -1,values[1] if show_pair else -1)

func _build_wheel() -> void:
	var surface := SurfaceTool.new()
	surface.begin(Mesh.PRIMITIVE_TRIANGLES)
	for i in 37:
		var angle := i*TAU/37.0
		var edge := PI/37.0
		var number: int = WHEEL_ORDER[i]
		var tone := Color("468873") if number==0 else (Color("994b4b") if number in Economy.RED_POCKETS else Color("303e4b"))
		var left := angle-edge
		var middle := left+.012
		_sector(surface,left,middle,Color("c29e67"))
		for j in 3:
			_sector(surface,lerpf(middle,angle+edge,j/3.0),lerpf(middle,angle+edge,(j+1)/3.0),tone)
		_wheel_digit(surface,number,angle)
	surface.index()
	var finish := StandardMaterial3D.new()
	finish.vertex_color_use_as_albedo = true
	finish.roughness = .55
	finish.metallic = .15
	surface.set_material(finish)
	_rotor = _mesh(self,"TurningPocketRing",surface.commit(),WHEEL_AT,"",false)
	var sphere := SphereMesh.new()
	sphere.radius = .033
	sphere.height = .066
	sphere.radial_segments = 16
	sphere.rings = 9
	_ball = _mesh(self,"ActualPocketBall",sphere,Vector3.ZERO,"porcelain",false)
	# Keep the result on a short brass stand above the rear edge of the telegraph,
	# to the right of the rolling ball; the near register is the selected wager.
	_build_indicator(Vector3(.99,0,.27),.139)
	var frame := _indicator.get_node("BrassLip") as MeshInstance3D
	var insert := _indicator.get_node("EbonyLeaf") as MeshInstance3D
	(frame.mesh as BoxMesh).size = Vector3(.414,.114,.022)
	(insert.mesh as BoxMesh).size = Vector3(.391,.091,.010)
	_indicator_label.pixel_size = .00108
	_build_pocket_index()
	add_child(preload("res://scripts/casino_wheel_controls.gd").new().build())

func _build_pocket_index() -> void:
	# A small raised inlay on the outer slope points inward, away from
	# the etched number and the ball. Geometry conveys the slot without color.
	_pocket_index = Node3D.new()
	_pocket_index.name = "SettledPocketIndex"
	_pocket_index.position = WHEEL_AT
	add_child(_pocket_index)
	var tip := Vector3(0.,.264,.663)
	for side:float in [-1.,1.]:
		var heel := Vector3(side*.026,.264,.700)
		var span := heel-tip
		var midpoint := (heel+tip)*.5
		var foot := _block(_pocket_index,"BrassSeatL" if side<0. else "BrassSeatR",midpoint,Vector3(.017,.015,span.length()),"brass",false)
		foot.rotation.y = atan2(span.x,span.z)
		var enamel := _block(_pocket_index,"IvoryEdgeL" if side<0. else "IvoryEdgeR",midpoint+Vector3.UP*.009,Vector3(.008,.005,span.length()-.004),"porcelain",false)
		enamel.rotation.y = foot.rotation.y

func _ring_point(radius: float,height: float,angle: float) -> Vector3:
	return Vector3(sin(angle)*radius,height,cos(angle)*radius)

func _sector(surface: SurfaceTool,a: float,b: float,tone: Color) -> void:
	var p := _ring_point(.477,.232,a)
	var q := _ring_point(.477,.232,b)
	var r := _ring_point(.716,.239,b)
	var s := _ring_point(.716,.239,a)
	surface.set_color(tone.srgb_to_linear())
	_triangle(surface,p,q,r,Vector3.UP)
	_triangle(surface,p,r,s,Vector3.UP)

func _wheel_digit(surface: SurfaceTool,number: int,angle: float) -> void:
	var label := str(number)
	var center := _ring_point(.627,.239,angle)
	var across := Vector3(cos(angle),0,-sin(angle))
	var outward := Vector3(sin(angle),0,cos(angle))
	surface.set_color(Color("ede3c5").srgb_to_linear())
	for i in label.length():
		var pattern: String = DIGIT_PIXELS[int(label[i])]
		var at := center+across*(i-(label.length()-1)*.5)*.025
		for pixel in 15:
			if pattern[pixel]=="0":
				continue
			var p := at+across*((pixel%3)-1)*.0065+outward*(floorf(pixel/3.0)-2)*.0088
			var u := across*.0033
			var v := outward*.0045
			_triangle(surface,p-u-v,p+u-v,p+u+v,Vector3.UP)
			_triangle(surface,p-u-v,p+u+v,p-u+v,Vector3.UP)

func _place_wheel(values: PackedInt32Array,time: float) -> void:
	var spun := values.size()==1
	_rotor.visible = spun
	# Only an accepted, already-settled round can put a ball on the track.
	# The printed (stationary) bowl is visible on an empty table; the live
	# ring takes its place during playback. Its final zero aligns with that bowl.
	var phase:=clampf(time/.84,0.,1.)
	_rotor.rotation.y=(1.-smoothstep(0.,1.,phase))*-TAU*1.42
	_ball.visible=spun
	var finish_angle:=float(WHEEL_ORDER.find(values[0]))*TAU/37. if spun else 0.
	if spun:
		var start_angle:=.93
		# Counter-rotate the ivory ball against the brass pocket ring.
		var travel:=TAU+fposmod(start_angle-finish_angle,TAU)
		var angle:=start_angle-travel*(1.-pow(1.-phase,1.65))
		var settle:=smoothstep(.57,.97,phase)
		_ball.position=WHEEL_AT+_ring_point(lerpf(.797,.560,settle),lerpf(.287,.267,settle),angle)
	var resolved:=spun and phase>=1.
	_pocket_index.visible = resolved
	if resolved:
		_pocket_index.rotation.y = finish_angle
		var tone := "绿" if values[0]==0 else ("红" if values[0] in Economy.RED_POCKETS else "黑")
		_set_indicator(true,"%d · %s"%[values[0],tone])
	else:
		_set_indicator(false)

func _triangle(surface: SurfaceTool,a: Vector3,b: Vector3,c: Vector3,normal: Vector3) -> void:
	surface.set_normal(normal)
	surface.add_vertex(a)
	if (b-a).cross(c-a).dot(normal)>0.0:
		surface.add_vertex(c)
		surface.add_vertex(b)
	else:
		surface.add_vertex(b)
		surface.add_vertex(c)
