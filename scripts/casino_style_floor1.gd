extends RefCounted
## Ground floor fit-out: a low neighborhood arcade built into the shell.
## Only physical furniture receives collision. Text, carpet and lamps are scenery.

const OPEN_WALL := preload("res://assets/casino_psx/wall_panel.tscn")
const OPEN_SCONCE := preload("res://assets/casino_psx/wall_sconce.tscn")
const PALETTE := {
	"tar": Color("302c33"), "walnut": Color("69503b"), "putty": Color("a39473"),
	"oxide": Color("835146"), "ceramic": Color("456c65"), "edge": Color("b38a53"),
	"amber": Color("f7c277"), "sea": Color("83d4bd"), "linen": Color("ead5a6"),
	"carpet": Color("354747"), "pile": Color("495f51"), "stitch": Color("a9ab75")
}

var _root: Node3D
var _solid: StaticBody3D
var _pieces: Dictionary = {}

static func build(stage: Node3D) -> void:
	var kit := new()
	kit._root = Node3D.new()
	kit._root.name = "RetroArcadeFloor1"
	stage.add_child(kit._root)
	kit._solid = StaticBody3D.new()
	kit._solid.name = "ArcadeFitOutCollision"
	kit._root.add_child(kit._solid)
	kit._canopy()
	kit._play_pockets()
	kit._service_bank()
	kit._flush()

func _box(at: Vector3, size: Vector3, tint: String, rotation := Basis.IDENTITY) -> void:
	if not _pieces.has(tint):
		_pieces[tint] = []
	(_pieces[tint] as Array).append(Transform3D(rotation.scaled_local(size), at))

func _solid_box(id: String, at: Vector3, size: Vector3) -> void:
	var body := CollisionShape3D.new()
	body.name = id
	var shape := BoxShape3D.new()
	shape.size = size
	body.shape = shape
	body.position = at
	_solid.add_child(body)

func _flush() -> void:
	var unit := BoxMesh.new()
	for tint: String in _pieces:
		var transforms: Array = _pieces[tint]
		var layer := MultiMeshInstance3D.new()
		layer.name = "Trim_" + tint
		var mesh := MultiMesh.new()
		mesh.transform_format = MultiMesh.TRANSFORM_3D
		mesh.mesh = unit
		mesh.instance_count = transforms.size()
		for i in transforms.size():
			mesh.set_instance_transform(i, transforms[i])
		var mat := StandardMaterial3D.new()
		mat.albedo_color = PALETTE[tint]
		mat.roughness = .89 if tint not in ["amber","sea","edge"] else .58
		if tint in ["amber","sea"]:
			mat.emission_enabled = true
			mat.emission = PALETTE[tint]
			mat.emission_energy_multiplier = .52
			# Diffusers are a visible housing for the genuine key lights.
			layer.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		layer.multimesh = mesh
		layer.material_override = mat
		_root.add_child(layer)
	_pieces.clear()

func _title(copy: String, at: Vector3, height: float, angle := 0.0, tint := "linen") -> void:
	var text := Label3D.new()
	text.text = copy
	text.font_size = 72
	text.pixel_size = height / 72.
	text.outline_size = 0
	text.modulate = PALETTE[tint]
	text.double_sided = false
	text.position = at
	text.rotation.y = angle
	_root.add_child(text)

func _key(id: String, from: Vector3, onto: Vector3, tint: Color, power: float, radius: float, angle: float) -> void:
	var lamp := SpotLight3D.new()
	lamp.name = id
	lamp.position = from
	lamp.basis = Basis.looking_at(onto-from, Vector3.BACK)
	lamp.light_color = tint
	lamp.light_energy = power
	lamp.spot_range = radius
	lamp.spot_angle = angle
	lamp.spot_attenuation = .96
	lamp.shadow_enabled = false
	_root.add_child(lamp)

func _canopy() -> void:
	# Two staggered trays read as a ceiling, not a tiny decorative pavilion.
	# The original hall and vault remain above it; walk height >= 3.33 m.
	_box(Vector3(-.35,3.82,-1.40),Vector3(9.10,.16,10.78),"tar")
	_box(Vector3(-.35,3.65,-1.42),Vector3(8.13,.18,9.88),"ceramic")
	_box(Vector3(-.35,3.54,-1.42),Vector3(7.55,.061,9.28),"tar")
	_solid_box("ArcadeCanopy",Vector3(-.35,3.71,-1.42),Vector3(8.13,.31,9.88))
	for i in 8:
		var z := -5.55 + i * 1.15
		for x: float in [-2.81,-.35,2.11]:
			_box(Vector3(x,3.495,z),Vector3(2.407,.04,1.105),"putty" if (i in [1,7] and x<0.0) else "walnut")
	for side: float in [-1.,1.]:
		var x := -.35 + side*3.85
		_box(Vector3(x,3.46,-1.42),Vector3(.082,.087,9.42),"edge")
		_box(Vector3(x,3.40,-1.42),Vector3(.035,.019,9.32),"amber")
		var sx := -.35 + side*4.29
		for z: float in [-6.35,3.54]:
			# Hangers continue to the old trusses and do not invade walk lanes.
			_box(Vector3(sx,4.18,z),Vector3(.17,.81,.17),"walnut")
			_box(Vector3(sx,3.91,z),Vector3(.24,.19,.25),"edge")
	_box(Vector3(-.35,3.56,3.79),Vector3(9.16,.30,.31),"walnut")
	_box(Vector3(-.35,3.455,3.958),Vector3(9.01,.032,.024),"edge")
	_box(Vector3(-.35,3.60,3.960),Vector3(2.96,.185,.022),"tar")
	_title("青 玉   ·   游戏厅",Vector3(-.35,3.608,3.978),.132,0.0,"amber")
	# Separate compact pool under each zone. These lights work even though
	# the taller room's shadow-casting TableKey is above the opaque canopy.
	for x: float in [-1.30,1.30]:
		_box(Vector3(x,3.43,.35),Vector3(.93,.095,.39),"tar")
		_box(Vector3(x,3.372,.35),Vector3(.76,.025,.29),"amber")
	_key("DiceCounterKey",Vector3(-.65,3.32,1.20),Vector3(0,1.0,.02),Color("ffda91"),1.65,8.2,49.)
	_key("CabinetKey",Vector3(7.57,3.13,-2.88),Vector3(6.5,1.08,-3.64),Color("b6f3c6"),1.08,6.40,53.)

func _mat(at: Vector3, width: float, depth: float, base_y: float) -> void:
	# Small groups of woven diamonds stay readable in peripheral vision.
	# Separate heights avoid shimmer from the older cement and skirt inlays.
	_box(Vector3(at.x,base_y,at.z),Vector3(width,.015,depth),"tar")
	_box(Vector3(at.x,base_y+.012,at.z),Vector3(width-.16,.013,depth-.16),"carpet")
	for s: float in [-1.,1.]:
		for pad: float in [0.,.086]:
			_box(Vector3(at.x+s*(width/2.-.151-pad),base_y+.022,at.z),Vector3(.028,.005,depth-.35-pad),"stitch")
			_box(Vector3(at.x,base_y+.022,at.z+s*(depth/2.-.171-pad)),Vector3(width-.30-pad,.005,.028),"stitch")
	var tilt := Basis(Vector3.UP,PI/4.)
	for col in 8:
		for row in 10:
			if (col+row)%2!=0: continue
			var x := at.x+(col-3.5)*(width-.68)/8.0
			var z := at.z+(row-4.5)*(depth-.68)/10.0
			var size := .165 if (col + 3*row) % 4 == 0 else .100
			_box(Vector3(x,base_y+.024,z),Vector3(size,.006,size),"pile",tilt)

func _play_pockets() -> void:
	_mat(Vector3(.0,0,-.57),7.82,6.33,.027)
	# East pinboard corner joins the real structural return behind it. The
	# center remains clear for the peg game and the path leading to it.
	_mat(Vector3(6.48,0,-3.34),4.94,4.58,.027)
	for x: float in [4.55,8.43]:
		_box(Vector3(x,1.44,-6.114),Vector3(.12,2.83,.10),"walnut")
		_box(Vector3(x,2.49,-6.052),Vector3(.33,.10,.15),"edge")
		_box(Vector3(x,2.483,-5.955),Vector3(.21,.046,.030),"amber")
	_box(Vector3(6.48,2.89,-6.114),Vector3(4.06,.45,.14),"tar")
	_box(Vector3(6.48,3.112,-6.030),Vector3(4.14,.082,.077),"ceramic")
	_box(Vector3(6.48,2.682,-6.029),Vector3(4.14,.049,.071),"edge")
	_title("弹 珠 间",Vector3(6.48,2.901,-6.034),.232,0.0,"amber")
	# Two neighboring repair compartments explain the one playable cabinet.
	for x: float in [5.12,7.85]:
		_box(Vector3(x,1.54,-6.114),Vector3(1.01,1.41,.11),"oxide")
		_box(Vector3(x,1.52,-6.050),Vector3(.83,1.25,.051),"walnut")
		for j in 5:
			_box(Vector3(x,1.07+j*.165,-6.008),Vector3(.69,.052,.029),"edge")
		_box(Vector3(x,1.995,-6.004),Vector3(.60,.12,.031),"ceramic")

func _asset(id: String, scene: PackedScene, at: Vector3, scale_factor := 1.0) -> void:
	# Source license and original author are tracked with the packaged scenes.
	var prop := scene.instantiate() as Node3D
	prop.name = id
	prop.position = at
	prop.scale = Vector3.ONE * scale_factor
	_root.add_child(prop)

func _service_bank() -> void:
	# Short, asymmetric working wall in the existing west repair shelter.
	# Keep x >= -4.9 clear, as well as the loading-post line at z = -2.
	var x := -7.25
	var z := -5.03
	# Surface conduit turns the original stone left wall into an occupied
	# workshop. It lives on the wall, not in the public route or loading aisle.
	_box(Vector3(-14.57,1.19,-6.43),Vector3(.08,.091,11.17),"walnut")
	_box(Vector3(-14.52,1.198,-6.43),Vector3(.039,.022,11.07),"edge")
	for j in 5:
		_box(Vector3(-14.506,1.19,-11.52+2.52*j),Vector3(.075,.148,.132),"ceramic")
	_box(Vector3(x,1.26,z),Vector3(2.76,2.53,.22),"walnut")
	_solid_box("ArcadeRepairWall",Vector3(x,1.26,z),Vector3(2.76,2.53,.22))
	# Author's wall lamps are installed as part of the cabinet backsplash;
	# flanking panel does not cross the west exit or the playable Peg lane.
	_asset("LicensedArcadeWallSconce",OPEN_SCONCE,Vector3(x-.95,.08,z+.155))
	_asset("LicensedArcadeWallPanel",OPEN_WALL,Vector3(x+.56,.025,z+.099),.78)
	_box(Vector3(x,2.44,z+.14),Vector3(2.78,.12,.24),"tar")
	_box(Vector3(x,2.50,z+.30),Vector3(2.64,.041,.04),"sea")
	_box(Vector3(x+.35,1.79,z+.204),Vector3(1.42,.30,.092),"ceramic")
	_box(Vector3(x+.35,1.953,z+.266),Vector3(1.44,.038,.038),"edge")
	_title("零 件 与 维 修",Vector3(x+.35,1.796,z+.258),.139)
	for i in 2:
		var px := x-.63 + i*1.34
		var y := .94+i*.15
		_box(Vector3(px,y*.50,z+.53),Vector3(1.21,y,.88),"oxide" if i==0 else "ceramic")
		_solid_box("ArcadePartsCabinet" + str(i),Vector3(px,y*.50,z+.53),Vector3(1.21,y,.88))
		_box(Vector3(px,y+.02,z+.54),Vector3(1.27,.065,.93),"tar")
		for row in 2:
			var yrow := .33+row*.28
			_box(Vector3(px,yrow,z+.981),Vector3(1.06,.225,.052),"walnut")
			_box(Vector3(px+.04,yrow+.030,z+1.015),Vector3(.25,.05,.044),"edge")
		for unit in i+2:
			var item := Vector3(px-.29+unit*.28,y+.14,z+.49)
			_box(item,Vector3(.23,.18,.34),"putty")
			_box(item+Vector3(0,.018,.177),Vector3(.12,.042,.014),"linen")
	_key("ServiceBankKey",Vector3(x+.2,2.7,z+1.62),Vector3(x,1.16,z),Color("eaca89"),.74,4.2,46.)
