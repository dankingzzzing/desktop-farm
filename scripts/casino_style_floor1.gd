extends RefCounted
## Ground floor fit-out: a low neighborhood arcade built into the shell.
## Only physical furniture receives collision. Text, carpet and lamps are scenery.

const OPEN_WALL := preload("res://assets/casino_psx/wall_panel.tscn")
const OPEN_SCONCE := preload("res://assets/casino_psx/wall_sconce.tscn")
const PALETTE := {
	"tar": Color("302c33"), "walnut": Color("69503b"), "putty": Color("a39473"),
	"oxide": Color("835146"), "ceramic": Color("456c65"), "edge": Color("b38a53"),
	"amber": Color("f7c277"), "sea": Color("83d4bd"), "linen": Color("ead5a6"),
	"carpet": Color("354747"), "pile": Color("495f51"), "stitch": Color("a9ab75"),
	"rubber": Color("2c3235"), "brass": Color("a88a56"), "steel": Color("737f82"),
	"painted": Color("394e52"), "parchment": Color("bea272")
}

var _root: Node3D
var _solid: StaticBody3D
var _pieces: Dictionary = {}
var _round_pieces: Dictionary = {}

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
	kit._equipment()
	kit._service_bank()
	kit._register_wall()
	kit._parcel_bench()
	kit._flush()

func _box(at: Vector3, size: Vector3, tint: String, rotation := Basis.IDENTITY) -> void:
	_batch(_pieces,at,size,tint,rotation)

func _round(at: Vector3, size: Vector3, tint: String, rotation := Basis.IDENTITY) -> void:
	_batch(_round_pieces,at,size,tint,rotation)

func _batch(group: Dictionary, at: Vector3, size: Vector3, tint: String, rotation: Basis) -> void:
	if not group.has(tint):
		group[tint] = []
	(group[tint] as Array).append(Transform3D(rotation.scaled_local(size),at))

func _rod(a: Vector3, b: Vector3, diameter: float, tint: String) -> void:
	var tangent := (b-a).normalized()
	var normal := Vector3.BACK if absf(tangent.dot(Vector3.BACK)) < .94 else Vector3.UP
	var cross := tangent.cross(normal).normalized()
	_round(a.lerp(b,.5),Vector3(diameter,a.distance_to(b),diameter),tint,Basis(cross,tangent,cross.cross(tangent)))

func _solid_box(id: String, at: Vector3, size: Vector3) -> void:
	var body := CollisionShape3D.new()
	body.name = id
	var shape := BoxShape3D.new()
	shape.size = size
	body.shape = shape
	body.position = at
	_solid.add_child(body)

func _finish(tint: String) -> StandardMaterial3D:
	var mat := StandardMaterial3D.new()
	mat.albedo_color = PALETTE[tint]
	mat.roughness = .88
	if tint in ["amber","sea","edge","brass","steel"]:
		mat.roughness = .58
	if tint in ["edge","brass","steel"]:
		mat.metallic = .30
	if tint in ["amber","sea"]:
		mat.emission_enabled = true
		mat.emission = PALETTE[tint]
		mat.emission_energy_multiplier = .52
	return mat

func _flush() -> void:
	_render_group(_pieces,BoxMesh.new(),"Trim_")
	var cylinder := CylinderMesh.new()
	cylinder.radial_segments = 12
	cylinder.rings = 1
	cylinder.height = 1.0
	_render_group(_round_pieces,cylinder,"Hardware_")

func _render_group(group: Dictionary, unit: PrimitiveMesh, prefix: String) -> void:
	for tint: String in group:
		var transforms: Array = group[tint]
		var layer := MultiMeshInstance3D.new()
		layer.name = prefix + tint
		var mesh := MultiMesh.new()
		mesh.transform_format = MultiMesh.TRANSFORM_3D
		mesh.mesh = unit
		mesh.instance_count = transforms.size()
		for i in transforms.size():
			mesh.set_instance_transform(i,transforms[i])
		if tint in ["amber","sea"]:
			# Diffusers are a visible housing for the genuine key lights.
			layer.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		layer.multimesh = mesh
		layer.material_override = _finish(tint)
		_root.add_child(layer)
	group.clear()

# An octagonal cut plate routed through thickness, not a decal or an
# octagonal cylinder pretending to be a rectangular sheet.
func _plate(id: String, at: Vector3, width: float, height: float, cut: float, depth: float, tint: String, orient := Basis.IDENTITY) -> void:
	var x := width * .5
	var y := height * .5
	var d := depth * .5
	var outline := PackedVector2Array([
		Vector2(-x+cut,-y),Vector2(x-cut,-y),Vector2(x,-y+cut),Vector2(x,y-cut),
		Vector2(x-cut,y),Vector2(-x+cut,y),Vector2(-x,y-cut),Vector2(-x,-y+cut)
	])
	var surface := SurfaceTool.new()
	surface.begin(Mesh.PRIMITIVE_TRIANGLES)
	for j in outline.size():
		var p := outline[j]
		var q := outline[(j+1)%outline.size()]
		var p0 := Vector3(p.x,p.y,-d)
		var q0 := Vector3(q.x,q.y,-d)
		var p1 := Vector3(p.x,p.y,d)
		var q1 := Vector3(q.x,q.y,d)
		_triangle(surface,Vector3(0,0,d),q1,p1,Vector3.BACK)
		_triangle(surface,Vector3(0,0,-d),p0,q0,Vector3.FORWARD)
		var edge := q-p
		var outward := Vector3(edge.y,-edge.x,0).normalized()
		_triangle(surface,p0,q1,q0,outward)
		_triangle(surface,p0,p1,q1,outward)
	var plate := MeshInstance3D.new()
	plate.name = id
	plate.mesh = surface.commit()
	plate.material_override = _finish(tint)
	plate.position = at
	plate.basis = orient
	_root.add_child(plate)

func _triangle(mesh: SurfaceTool, a: Vector3, b: Vector3, c: Vector3, facing: Vector3) -> void:
	mesh.set_normal(facing)
	mesh.add_vertex(a)
	mesh.set_normal(facing)
	mesh.add_vertex(b)
	mesh.set_normal(facing)
	mesh.add_vertex(c)

func _floor_identity() -> void:
	var text := Label3D.new()
	text.name = "ArcadeFloorIdentity"
	text.text = "青 玉   ·   游戏厅"
	text.font_size = 72
	text.pixel_size = .132 / 72.
	text.outline_size = 0
	text.modulate = PALETTE["amber"]
	text.double_sided = false
	text.position = Vector3(-.35,3.608,3.978)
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
	# Keep one shared floor identity at its threshold, not one title per prop.
	_floor_identity()
	_dice_task_light()
	# Soft relight from the actual diffuser; the production TableKey remains
	# the sole shadow-casting light. The rest of the room keeps its ambient fill.
	_key("DiceCounterKey",Vector3(.0,2.834,.36),Vector3(.0,1.14,.04),Color("ffdda3"),1.38,3.95,54.)
	_cashier_reading_lamp()

# The long west wall is a service wall, not another machine bank. Mount a
# shallow reception pigeonhole case beyond the exchange desk. The real wall
# is x=-14.80: the back is flush with the plaster, the shelf lip stops at
# x=-14.41, and nothing stands on the public floor. All joinery and hardware
# share the existing static fit-out batches; no new lamp, label, or button.
const REGISTER_ORIGIN := Vector3(-14.794,1.888,1.34)
const REGISTER_FACE := Basis(Vector3.UP, PI*.5)

func _case_box(local: Vector3, size: Vector3, tint: String, tilt := Basis.IDENTITY) -> void:
	_box(REGISTER_ORIGIN+REGISTER_FACE*local,size,tint,REGISTER_FACE*tilt)

func _case_rod(a: Vector3, b: Vector3, diameter: float, tint: String) -> void:
	_rod(REGISTER_ORIGIN+REGISTER_FACE*a,REGISTER_ORIGIN+REGISTER_FACE*b,diameter,tint)

func _register_wall() -> void:
	# Two unequal bays under one cap: open receipt pockets and a fob rail.
	_case_box(Vector3(0,.03,.043),Vector3(4.10,1.64,.078),"walnut")
	_case_box(Vector3(-.66,.04,.09),Vector3(2.64,1.42,.045),"tar")
	_case_box(Vector3(1.36,.04,.09),Vector3(1.19,1.42,.047),"painted")
	for x: float in [-2.025,.695,2.025]:
		_case_box(Vector3(x,.025,.200),Vector3(.085,1.60,.39),"walnut")
		_case_box(Vector3(x,.02,.398),Vector3(.054,1.55,.011),"edge")
	for y: float in [-.79,.84]:
		_case_box(Vector3(0,y,.198),Vector3(4.17,.115,.395),"walnut")
		_case_box(Vector3(0,y+.028,.401),Vector3(4.19,.040,.019),"edge")
	# Timber returns and narrow stepped cornice. Not a glowing marquee.
	_case_box(Vector3(0,.934,.16),Vector3(4.27,.082,.323),"walnut")
	_case_box(Vector3(0,.984,.12),Vector3(4.32,.026,.242),"brass")
	for x: float in [-1.77,1.78]:
		_case_rod(Vector3(x,-.807,.326),Vector3(x,-.983,.064),.061,"walnut")
	# Three piles of collected dockets, not a uniform wall of identical books.
	# The contiguous pockets intentionally retain empty spaces.
	for y: float in [-.285,.221]:
		_case_box(Vector3(-.659,y,.216),Vector3(2.637,.059,.36),"walnut")
		_case_box(Vector3(-.659,y+.015,.397),Vector3(2.633,.032,.010),"edge")
	for i in 3:
		_case_box(Vector3(-1.346+i*.655,.018,.199),Vector3(.041,1.51,.323),"walnut")
	var filed := [Vector2i(0,0),Vector2i(1,0),Vector2i(3,0),Vector2i(0,1),Vector2i(2,1),Vector2i(1,2)]
	for i in filed.size():
		var cell: Vector2i=filed[i]
		var x := -1.667+.655*cell.x
		var y := -.75+.50*cell.y
		var tilt := Basis(Vector3.RIGHT,-.20+.028*(i%3))*Basis(Vector3.BACK,.04*((i%3)-1))
		var center := Vector3(x,y+.14,.262)
		match i:
			0,3,5:
				var wide:float = [.41,.35,.46][[0,3,5].find(i)]
				var paper_tint: String = "parchment" if i==3 else "linen"
				_case_box(center,Vector3(wide,.239,.047),paper_tint,tilt)
				for s: float in [-1.,1.]:
					_case_rod(center+tilt*Vector3(s*wide*.46,.108,.030),center+tilt*Vector3(0,-.01,.030),.010,"walnut")
				if i==3:
					_case_box(center+tilt*Vector3(0,-.018,.035),Vector3(.059,.045,.01),"oxide",tilt)
			1:
				# A horizontal maroon account book: paper block sits between
				# covers; the rounded bound spine faces out towards the clerk.
				_case_box(Vector3(x,y+.074,.204),Vector3(.480,.109,.227),"parchment")
				for dy:float in [.012,.135]:
					_case_box(Vector3(x,y+dy,.211),Vector3(.514,.027,.251),"oxide")
				_case_box(Vector3(x,y+.072,.332),Vector3(.50,.126,.036),"oxide")
				for dx:float in [-.175,.148]:
					_case_box(Vector3(x+dx,y+.072,.352),Vector3(.024,.118,.008),"edge")
			2:
				# Loose rolled slips vary in diameter and depth. The folds at
				# the mouths are dark paper, not three closed metal cylinders.
				for j in 3:
					var radius:float=[.057,.066,.047][j]
					var cx:=x-.086+j*.086
					var cy:=y+radius+(.060 if j==1 else 0.)
					var front:=.349-j*.018
					_case_rod(Vector3(cx,cy,.105),Vector3(cx,cy,front),radius*2.,"parchment" if j==1 else "linen")
					_case_rod(Vector3(cx,cy,front),Vector3(cx,cy,front+.006),radius*.84,"walnut")
			4:
				# Filed chits are banded upright. Plies end at different
				# heights; the dyed paper wrapper crosses the bundle only.
				for j in 3:
					var h := .245+.032*j
					var part := Vector3(x-.086+j*.079,y+h*.5,.264-.022*j)
					_case_box(part,Vector3(.175,h,.025),"parchment" if j==2 else "linen",Basis(Vector3.BACK,.08*(j-1)))
				_case_box(Vector3(x-.017,y+.140,.288),Vector3(.305,.052,.020),"oxide")
		if i not in [1,2]:
			_case_box(Vector3(x,y+.040,.37),Vector3(.506,.055,.026),"painted")
	# Brass keys and differently shaped plain claim tags hang from the rail.
	# An intentionally bare peg separates the small pairs.
	_case_box(Vector3(1.369,.43,.131),Vector3(1.16,.122,.073),"walnut")
	for i in 4:
		var x := .94+i*.28
		_case_rod(Vector3(x,.425,.154),Vector3(x,.417,.246),.034,"brass")
		_case_rod(Vector3(x,.417,.246),Vector3(x,.456,.268),.032,"brass")
		if i==2:continue
		var y := .265 if i==0 else .196 if i==1 else .303
		_case_rod(Vector3(x,.432,.236),Vector3(x,y,.239),.020,"brass")
		if i==1:
			_case_rod(Vector3(x,y,.239),Vector3(x,y-.22,.242),.037,"brass")
			_case_box(Vector3(x+.032,y-.19,.242),Vector3(.085,.056,.039),"brass")
		else:
			_case_box(Vector3(x,y-.094,.246),Vector3(.139,.156,.036),"edge" if i==0 else "oxide",Basis(Vector3.BACK,-.17 if i==0 else .14))
	# One shallow collision volume for the body of the case. The tiny
	# corbels are beyond the rim but flush under it and inside the wall buffer.
	_solid_box("WestReceiptRegister",REGISTER_ORIGIN+Vector3(.201,.01,0),Vector3(.416,1.90,4.32))

# The peg machine already has a focused canopy and a local wash; use the
# third lamp for a real working person instead. Short-throw cross-light
# catches the clerk's hands and the opening ledger without washing the hall.
func _cashier_reading_lamp() -> void:
	var source := Vector3(-9.47,2.235,1.945)
	var target := Vector3(-8.79,1.44,1.355)
	var shade := Basis.looking_at(target-source,Vector3.UP)
	var mount := Vector3(-9.66,2.416,1.84)
	var elbow := Vector3(-9.66,2.265,1.84)
	_box(mount,Vector3(.145,.030,.113),"painted",Basis(Vector3.RIGHT,.11))
	_rod(mount,elbow,.027,"brass")
	_rod(elbow,source+shade.z*.090,.026,"brass")
	# A bent green-enamel shade: a back, rolled lips and an inset warm
	# diffuser. All use existing batches, with no new collision or material.
	_box(source+shade.z*.066,Vector3(.35,.088,.034),"ceramic",shade)
	for side: float in [-1.,1.]:
		var fold := shade * Basis(Vector3.RIGHT,side*.53)
		_box(source+shade*Vector3(0,side*.055,.044),Vector3(.39,.069,.022),"ceramic",fold)
		_box(source+shade*Vector3(0,side*.081,.026),Vector3(.392,.010,.014),"brass",shade)
	_box(source+shade.z*.035,Vector3(.299,.059,.014),"amber",shade)
	_key("CashierReadingKey",source,target,Color("ffdcaa"),1.05,2.55,35.)

# A salvaged twin-tube shade rather than two luminous tiles. Each side is
# folded sheet with a distinct painted reflector and a rolled lower edge.
# The timber battens, ceiling clamps and conduit tell how it hangs together.
func _dice_task_light() -> void:
	var z := .36
	for x: float in [-.78,.78]:
		_box(Vector3(x,3.459,z),Vector3(.27,.074,.19),"tar")
		_rod(Vector3(x,3.446,z),Vector3(x,3.095,z),.045,"steel")
		_round(Vector3(x,3.132,z),Vector3(.087,.072,.087),"brass")
	_box(Vector3(0,3.082,z),Vector3(2.38,.086,.223),"painted")
	_box(Vector3(0,3.026,z),Vector3(2.30,.033,.227),"linen")
	for side: float in [-1.,1.]:
		var pitch := Basis(Vector3.RIGHT,side*.61)
		var center := Vector3(0,2.976,z+side*.244)
		_box(center,Vector3(2.40,.037,.355),"painted",pitch)
		_box(center+pitch*Vector3.DOWN*.023,Vector3(2.359,.014,.338),"linen",pitch)
		var hem := Vector3(0,2.871,z+side*.389)
		_rod(hem+Vector3.LEFT*1.195,hem+Vector3.RIGHT*1.195,.044,"brass")
		for x: float in [-1.06,1.06]:
			_box(Vector3(x,2.966,z+side*.087),Vector3(.082,.124,.075),"tar")
		var centerline := Vector3(0,2.942,z+side*.088)
		_rod(centerline+Vector3.LEFT*1.062,centerline+Vector3.RIGHT*1.062,.057,"amber")
	# Bail straps across the two open ends keep the two folded halves square.
	for x: float in [-1.152,1.152]:
		_rod(Vector3(x,2.89,z-.37),Vector3(x,2.89,z+.37),.036,"steel")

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
	# Side elevation of the actual peg cabinet, stamped into the joinery.
	# No new interactable marker, even when the machine is idle.
	_peg_crest(Vector3(6.48,2.894,-6.030),1.54,"linen")
	# Tools and spare components mount to the back wall. These have no
	# emissive play indicators or false interaction targets.
	_spare_reel(Vector3(5.10,1.52,-6.106))
	_parts_organizer(Vector3(7.88,1.51,-6.108))

func _equipment() -> void:
	_dice_bench_joinery()
	_dealers_tools()
	_cash_slide()
	_peg_service()

func _dice_bench_joinery() -> void:
	var forward := Basis(Vector3.RIGHT,PI/2.0)
	# Slim rounded forearm rail follows the existing table edge and stops
	# short of both aisle corners. Face bolts remain out of the felt.
	_rod(Vector3(-2.094,1.107,1.184),Vector3(2.094,1.107,1.184),.074,"rubber")
	for side: float in [-1.,1.]:
		var x := side * 1.72
		_plate("DiceTrestleJoinerL" if side<0. else "DiceTrestleJoinerR",Vector3(x,.976,1.179),.42,.176,.032,.026,"painted")
		for dx: float in [-.145,.145]:
			_round(Vector3(x+dx,.98,1.198),Vector3(.044,.018,.044),"steel",forward)
			_box(Vector3(x+dx,.98,1.210),Vector3(.022,.006,.003),"rubber",Basis(Vector3.BACK,side*.31))
		_box(Vector3(x,.946,1.197),Vector3(.077,.023,.008),"brass")
	# Routed inlay on the long apron marks this as an adapted carpenter's
	# trestle. It sits below the player-facing lip and behind all input hints.
	_plate("DiceApronMakersMark",Vector3(0,.956,1.182),.79,.147,.035,.025,"walnut")
	_box(Vector3(0,.912,1.198),Vector3(.627,.012,.009),"brass")
	_die_stamp(Vector3(-.066,.977,1.201),.075,-.18,"brass",false)
	_die_stamp(Vector3(.061,.973,1.201),.075,.14,"linen",true)
	for side: float in [-1.,1.]:
		_medallion_dot(Vector3(side*.322,.974,1.198),.019,"steel")
	for i in 4:
		var x := -.9+i*.6
		_box(Vector3(x,.34,.098),Vector3(.36,.011,.013),"brass")
		_box(Vector3(x+.1,.31,.099),Vector3(.22,.008,.012),"painted")

# Low fixtures, on the dealer's half only: the two stacks that already exist
# now sit inside fitted chip rails. Existing rules/pips and player edge stay free.
func _dealers_tools() -> void:
	for side: float in [-1.,1.]:
		var at := Vector3(side*1.16,1.155,-.60)
		for dz: float in [-.124,.124]:
			_box(at+Vector3(0,.023,dz),Vector3(.696,.047,.036),"walnut")
			_box(at+Vector3(0,.050,dz),Vector3(.698,.009,.027),"edge")
		for dx: float in [-.333,.333]:
			_box(at+Vector3(dx,.023,0),Vector3(.035,.048,.226),"walnut")
		for dx: float in [-.105,.105]:
			_box(at+Vector3(dx,.013,0),Vector3(.015,.026,.223),"brass")
	# A shallow hooked collecting stick parked on two leather-free rubber
	# rests. The curve faces away from the dice and both printed outcomes.
	var grip := Vector3(-1.72,1.204,-.968)
	var neck := Vector3(-.47,1.204,-.811)
	var tip := Vector3(-.309,1.204,-.737)
	for t: float in [.18,.80]:
		var rest := grip.lerp(neck,t)
		_box(Vector3(rest.x,1.172,rest.z),Vector3(.094,.046,.102),"rubber")
	_rod(grip,neck,.031,"walnut")
	_rod(grip,grip.lerp(neck,.217),.044,"rubber")
	_rod(grip.lerp(neck,.22),grip.lerp(neck,.24),.045,"brass")
	_rod(neck,tip,.035,"walnut")
	_rod(tip,tip+Vector3(-.025,0,.133),.034,"walnut")

# A real-looking handover tray under the existing clerk's grille. The opening
# faces the approach (+Z), not the clerk; the bell and clerk silhouette stay free.
func _cash_slide() -> void:
	var tray := Vector3(-9.24,1.112,2.292)
	_box(tray,Vector3(.914,.024,.350),"steel")
	_box(tray+Vector3(.0,.017,.015),Vector3(.848,.012,.278),"rubber")
	for side: float in [-1.,1.]:
		var wall := tray+Vector3(side*.442,.046,-.006)
		_box(wall,Vector3(.028,.081,.318),"painted")
		_rod(wall+Vector3(0,.043,-.159),wall+Vector3(0,.043,.159),.019,"steel")
	_box(tray+Vector3(0,.041,-.162),Vector3(.859,.071,.030),"painted")
	# Worn lip and loose tokens cue the exchange without marking an extra
	# button or promising a payout. No amount here encodes player money.
	_box(tray+Vector3(0,.019,.166),Vector3(.857,.018,.027),"brass")
	for c: Vector2 in [Vector2(-.219,.021),Vector2(-.105,-.044),Vector2(.173,.033)]:
		_round(tray+Vector3(c.x,.033,c.y),Vector3(.099,.018,.099),"brass")
		_round(tray+Vector3(c.x,.044,c.y),Vector3(.067,.005,.067),"painted")

func _peg_service() -> void:
	var sideplate := Basis(Vector3.UP,PI/2.)
	var c := Vector3(7.475,.826,-2.745)
	# Flush service gear cover on the big wooden side of the actual cabinet.
	# Follow the existing cabinet envelope; never cover ball, rails or crank.
	_plate("PegGearboxServiceDoor",c,.76,.285,.054,.017,"rubber",sideplate)
	_plate("PegGearboxEnamel",c+Vector3.RIGHT*.011,.695,.235,.044,.013,"painted",sideplate)
	var axle := c+Vector3(.022,.009,-.095)
	var facing := Basis(Vector3.BACK,-PI/2.0)
	_round(axle,Vector3(.168,.017,.168),"brass",facing)
	_round(axle+Vector3.RIGHT*.012,Vector3(.109,.012,.109),"rubber",facing)
	_round(axle+Vector3.RIGHT*.021,Vector3(.054,.017,.054),"steel",facing)
	for j in 5:
		_box(c+Vector3(.021,-.048+j*.023,.215),Vector3(.008,.008,.161),"steel")
	for y: float in [-.084,.084]:
		for z: float in [-.282,.282]:
			_round(c+Vector3(.023,y,z),Vector3(.027,.014,.027),"brass",facing)
	# Cabinet enamel emboss repeats the silhouette in the pocket header.
	var stamp := Vector3(7.02,2.100,-3.471)
	_plate("PegCabinetEnamelBadge",stamp,.35,.142,.022,.013,"rubber")
	_peg_crest(stamp+Vector3.BACK*.010,.48,"parchment")

# Raised marks share the same unlit hardware finish. They do not pulse or
# show fabricated scores, and never compete with live interaction prompts.
func _medallion_dot(at: Vector3, diameter: float, tint: String) -> void:
	_round(at,Vector3(diameter,.009,diameter),tint,Basis(Vector3.RIGHT,PI*.5))

func _die_stamp(at: Vector3, size: float, angle: float, tint: String, add_corners: bool) -> void:
	var tilt := Basis(Vector3.BACK,angle)
	_box(at,Vector3(size,size,.009),tint,tilt)
	var dots := [Vector2(-1.,-1.),Vector2.ZERO,Vector2(1.,1.)]
	if add_corners:
		dots.append(Vector2(-1.,1.))
		dots.append(Vector2(1.,-1.))
	for corner: Vector2 in dots:
		_medallion_dot(at+tilt*Vector3(corner.x*size*.269,corner.y*size*.269,.008),size*.151,"rubber")

func _stamp_stroke(at: Vector3, p: Vector2, q: Vector2, width: float, scale_factor: float, tint: String) -> void:
	var a := at+Vector3(p.x,p.y,0)*scale_factor
	var b := at+Vector3(q.x,q.y,0)*scale_factor
	_rod(a,b,width*scale_factor,tint)

func _peg_crest(at: Vector3, scale_factor: float, tint: String) -> void:
	var toe := Vector2(-.219,-.022)
	var heel := Vector2(.221,.090)
	var base_left := Vector2(-.219,-.073)
	var base_right := Vector2(.221,-.073)
	_stamp_stroke(at,toe,heel,.025,scale_factor,tint)
	_stamp_stroke(at,heel,base_right,.025,scale_factor,tint)
	_stamp_stroke(at,base_right,base_left,.023,scale_factor,tint)
	_stamp_stroke(at,base_left,toe,.025,scale_factor,tint)
	_stamp_stroke(at,Vector2(-.163,-.071),Vector2(-.163,-.137),.021,scale_factor,tint)
	_stamp_stroke(at,Vector2(.163,-.071),Vector2(.163,-.137),.021,scale_factor,tint)
	for peg: Vector2 in [Vector2(-.163,.013),Vector2(-.075,.039),Vector2(.025,.068)]:
		_stamp_stroke(at,peg,peg+Vector2(0,.028),.016,scale_factor,tint)
	_medallion_dot(at+Vector3(.111,.111,.007)*scale_factor,.055*scale_factor,tint)

func _spare_reel(at: Vector3) -> void:
	var facing := Basis(Vector3.RIGHT,PI/2.0)
	_plate("SpareDriveCradle",at,1.01,1.35,.14,.097,"walnut")
	_plate("SpareDriveInset",at+Vector3.BACK*.051,.87,1.196,.115,.026,"painted")
	var hub := at+Vector3(0,.067,.100)
	# Ring with genuine open spaces between spokes. Axle and keeper show
	# how this replacement part is carried by its wall-mounted cradle.
	var ring := TorusMesh.new()
	ring.inner_radius = .283
	ring.outer_radius = .325
	ring.rings = 24
	ring.ring_segments = 8
	var rim_mesh := MeshInstance3D.new()
	rim_mesh.name = "SpareDriveContinuousRim"
	rim_mesh.mesh = ring
	rim_mesh.material_override = _finish("steel")
	rim_mesh.position = hub
	rim_mesh.basis = facing
	_root.add_child(rim_mesh)
	for j in 5:
		var theta := TAU * j / 5.0
		var rim := hub+Vector3(cos(theta),sin(theta),0)*.304
		_rod(hub,rim,.035,"brass")
	_round(hub,Vector3(.157,.056,.157),"steel",facing)
	_round(hub+Vector3.BACK*.029,Vector3(.079,.028,.079),"brass",facing)
	_box(at+Vector3(0,-.395,.093),Vector3(.76,.074,.145),"walnut")
	_box(at+Vector3(0,-.364,.165),Vector3(.70,.027,.017),"edge")
	# The overhead keeper really overlaps the stored wheel's rim; the parts
	# tell the story, not a 'spare wheel' text label.
	_box(at+Vector3(.031,.470,.08),Vector3(.298,.096,.041),"rubber")
	_box(at+Vector3(.031,.429,.110),Vector3(.068,.165,.033),"steel")
	_rod(at+Vector3(-.018,.358,.145),at+Vector3(.080,.358,.145),.027,"brass")
	for x: float in [-.072,.134]:
		_medallion_dot(at+Vector3(x,.469,.104),.033,"steel")

func _parts_organizer(at: Vector3) -> void:
	_plate("PartsBoard",at,.94,1.26,.128,.094,"walnut")
	_plate("PartsBoardLacquer",at+Vector3.BACK*.052,.806,1.136,.098,.023,"oxide")
	for j in 3:
		var y := -.356+j*.229
		var shift := -.024 if j%2==0 else .037
		_plate("PartsOrganizerDrawer"+str(j),at+Vector3(shift,y,.076),.67,.175,.032,.035,"painted")
		for x: float in [-.075,.075]:
			_rod(at+Vector3(shift+x,y,.102),at+Vector3(shift+x,y,.141),.023,"brass")
		_rod(at+Vector3(shift-.075,y,.141),at+Vector3(shift+.075,y,.141),.025,"brass")
		# A captured spare of each type identifies its own drawer without text.
		var sample := at+Vector3(shift+.214,y,.11)
		_box(sample-Vector3.BACK*.006,Vector3(.097,.073,.010),"tar")
		match j:
			0:
				_medallion_dot(sample,.052,"steel")
				_medallion_dot(sample+Vector3.BACK*.008,.024,"tar")
			1:
				_rod(sample+Vector3.LEFT*.029,sample+Vector3.RIGHT*.029,.022,"brass")
				_rod(sample+Vector3(-.028,-.018,0),sample+Vector3(-.028,.018,0),.018,"brass")
			2:
				for pin: float in [-.020,.020]:
					_rod(sample+Vector3(pin,-.018,0),sample+Vector3(pin,.018,0),.013,"steel")
	# A spare drive pin sits in its holder above the drawers.
	_box(at+Vector3(.02,.452,.083),Vector3(.44,.107,.038),"walnut")
	for dx: float in [-.13,.17]:
		_box(at+Vector3(dx,.451,.115),Vector3(.052,.089,.044),"rubber")
	_rod(at+Vector3(-.214,.453,.146),at+Vector3(.201,.453,.146),.037,"steel")
	_round(at+Vector3(-.184,.453,.146),Vector3(.078,.048,.078),"brass",Basis(Vector3.BACK,PI*.5))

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
	# Shadowed steel tool rail joins the open repair counter. Actual tools
	# hanging on pins explain what happens here without labeling the decor.
	var rail := Vector3(x+.35,1.805,z+.257)
	_box(rail,Vector3(1.26,.084,.036),"painted")
	for dx: float in [-.505,-.163,.162,.501]:
		_medallion_dot(rail+Vector3(dx,.018,.027),.033,"brass")
	var jaw := rail+Vector3(-.41,.047,.042)
	var handle := rail+Vector3(-.096,-.136,.047)
	_rod(jaw+Vector3(.059,-.041,0),handle,.036,"steel")
	_rod(jaw+Vector3(-.053,.028,0),jaw+Vector3(-.016,-.042,0),.026,"steel")
	_rod(jaw+Vector3(-.016,-.042,0),jaw+Vector3(.059,-.041,0),.026,"steel")
	_rod(jaw+Vector3(.059,-.041,0),jaw+Vector3(.086,.035,0),.026,"steel")
	var driver := rail+Vector3(.270,-.011,.063)
	_rod(driver+Vector3(-.049,.134,0),driver+Vector3(.009,-.051,0),.026,"steel")
	_rod(driver+Vector3(.009,-.051,0),driver+Vector3(.046,-.153,0),.052,"oxide")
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

# The original solid bench and its two visitors are the anchor. All fittings
# stay within the plan of its 2.45 x .81 m base: the view from the entrance
# to the peg machine stays open and the lift aisle keeps its original width.
func _parcel_bench() -> void:
	var p := Vector3(4.55,0,6.80)
	var top := 1.88
	# Uprights are let into the existing seat, not planted in the footpath.
	for s: float in [-1.,1.]:
		var post := p+Vector3(s*1.105,1.243,-.302)
		_box(post,Vector3(.114,1.473,.12),"walnut")
		_solid_box("ParcelBenchPostL" if s<0. else "ParcelBenchPostR",post,Vector3(.114,1.473,.12))
		_box(post+Vector3(0,-.549,.005),Vector3(.134,.155,.136),"painted")
		_box(post+Vector3(0,.683,.060),Vector3(.14,.044,.018),"edge")
		# Under-shelf triangle fastens the cantilever to the post; it does
		# not project beyond the shelf lip or stand between the two guests.
		var low := p+Vector3(s*1.105,1.53,-.239)
		_rod(low,p+Vector3(s*1.105,top-.066,.270),.045,"steel")
		_box(p+Vector3(s*1.105,top-.071,-.015),Vector3(.100,.081,.618),"walnut")
	# Earlier slatted backboard survives on one end. The rest of the bench
	# is open to the room; this reads as a station bench rather than a kiosk.
	var panel := p+Vector3(-.66,1.444,-.319)
	for dx: float in [-.418,.418]:
		_box(panel+Vector3(dx,0,-.029),Vector3(.058,.816,.056),"tar")
	for i in 6:
		_box(panel+Vector3(0,-.32+i*.128,0),Vector3(.841,.094,.052),"putty" if i==1 else "walnut",Basis(Vector3.RIGHT,.17))
	_solid_box("ParcelBenchSlattedReturn",panel,Vector3(.865,.782,.088))
	# This luggage rack is built of spaced corded battens; the front edge
	# is a bent tubular retaining rail, not another drawer or control.
	for j in 4:
		_box(p+Vector3(0,top,-.27+j*.165),Vector3(2.365,.063,.119),"walnut")
	var bar_start := p+Vector3(-1.142,top+.141,.279)
	var bar_end := p+Vector3(1.142,top+.141,.279)
	_rod(bar_start,bar_end,.047,"edge")
	for s: float in [-1.,1.]:
		var head := p+Vector3(s*1.142,top+.141,.279)
		_rod(head,head+Vector3(0,-.061,-.078),.047,"edge")
		_rod(head+Vector3(0,-.061,-.078),head+Vector3(0,-.129,-.078),.047,"edge")
	_solid_box("ParcelBenchShelf",p+Vector3(0,top,-.014),Vector3(2.365,.074,.62))
	# A single squat riveted overnight case. Cut corners, external straps,
	# and the lifted handle read from the approach; the center stays empty.
	var c := p+Vector3(-.571,top+.235,-.042)
	_plate("ParcelBenchFibreCase",c,.824,.400,.070,.396,"oxide")
	_solid_box("ParcelBenchCaseBody",c,Vector3(.80,.395,.385))
	for sx: float in [-.247,.247]:
		_box(c+Vector3(sx,0,.202),Vector3(.056,.385,.014),"tar")
		_box(c+Vector3(sx,0,-.202),Vector3(.056,.385,.014),"tar")
		_box(c+Vector3(sx,.202,0),Vector3(.056,.010,.395),"tar")
		_box(c+Vector3(sx,.036,.214),Vector3(.088,.070,.017),"edge")
		_box(c+Vector3(sx,.036,.226),Vector3(.047,.032,.008),"walnut")
	for s: float in [-1.,1.]:
		var foot := c+Vector3(s*.117,.202,0)
		_rod(foot,foot+Vector3(-s*.032,.081,0),.029,"rubber")
	_rod(c+Vector3(-.085,.283,0),c+Vector3(.085,.283,0),.040,"rubber")
	# One folded railway blanket, not a repeated pile of suitcases. Its two
	# bands and off-centre exposed fold distinguish soft cloth from wood.
	var roll := p+Vector3(.665,top+.167,-.064)
	_rod(roll-Vector3.RIGHT*.335,roll+Vector3.RIGHT*.335,.270,"linen")
	for dx: float in [-.187,.182]:
		_rod(roll+Vector3.RIGHT*(dx-.018),roll+Vector3.RIGHT*(dx+.018),.279,"painted")
	var fold := roll-Vector3.RIGHT*.337
	_rod(fold-Vector3.RIGHT*.006,fold,.158,"putty")
	_rod(fold-Vector3.RIGHT*.013+Vector3(0,-.007,.009),fold-Vector3.RIGHT*.007+Vector3(0,-.007,.009),.076,"linen")
	_solid_box("ParcelBenchBlanket",roll,Vector3(.670,.263,.263))
