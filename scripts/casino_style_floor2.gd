extends RefCounted
## F2's enclosed card salon: a suspended timber-and-cloth ceiling inside the
## common shell, plus working furniture. Original tables, lifts and routes stay put.

const WALNUT := Color("38272d")
const POLISHED := Color("65434a")
const BRASS := Color("b8865b")
const BRASS_LIGHT := Color("e4b584")
const VELVET := Color("74404e")
const VELVET_EDGE := Color("532d40")
const IVORY := Color("f7d8ab")

static func build(root: Node3D) -> void:
	var suite := Node3D.new()
	suite.name = "VelvetCardSuite"
	root.add_child(suite)

	# Stepped closed end sections and side wings bound an actual pocket of space.
	# The aperture reveals the original light and leaves its path to the table open.
	var fabric := _surface(0.91, 0.0)
	var wood := _surface(0.68, 0.0)
	var metal := _surface(0.51, 0.45)
	_barrel(fabric, 0.0, 4.42, 2.78, 1.73, 2.64, 4.062, -8, 8, VELVET)
	_barrel(fabric, 0.0, 4.42, 2.78, 1.73, -3.93, -2.00, -8, 8, VELVET)
	_barrel(fabric, 0.0, 4.42, 2.78, 1.73, -2.00, 2.64, -8, -4, VELVET)
	_barrel(fabric, 0.0, 4.42, 2.78, 1.73, -2.00, 2.64, 4, 8, VELVET)
	for z: float in [4.062, 2.64, -2.00, -3.93]:
		_rib(wood, metal, 0.0, 4.42, 2.78, 1.73, z, 0.12 if z == 4.062 else 0.092)
	for end: float in [-1.0, 1.0]:
		var side_x := end * 4.42
		_beam(wood, Vector3(side_x, 2.80, -3.93), Vector3(side_x, 2.80, 4.062), 0.20, WALNUT)
		_beam(metal, Vector3(side_x, 2.68, -3.88), Vector3(side_x, 2.68, 4.020), 0.030, BRASS)
		var lip := _barrel_point(0.0, 4.42, 2.78, 1.73, int(end * 4.0), 0.0)
		_beam(wood, lip + Vector3(0, 0, -2.0), lip + Vector3(0, 0, 2.64), 0.115, WALNUT)
		_beam(metal, lip + Vector3(0, -0.066, -1.99), lip + Vector3(0, -0.066, 2.63), 0.025, BRASS)
		for z: float in [3.73, -3.55]:
			_beam(metal, Vector3(side_x, 2.87, z), Vector3(side_x, 6.73, z), 0.052, BRASS)
			_mount(wood, metal, Vector3(side_x, 3.02, z), 0.25)
			_mount(wood, metal, Vector3(side_x, 6.64, z), 0.26)

	# The narrower bay is a shallow cloth canopy set back under the existing beam,
	# not an extra facade across the side-game entrance. Its eaves meet the side posts.
	var tea_color := Color("995e65")
	_barrel(fabric, 6.48, 2.52, 2.74, 0.42, -5.70, -1.02, -8, 8, tea_color)
	for z: float in [-1.02, -3.28, -5.70]:
		_rib(wood, metal, 6.48, 2.52, 2.74, 0.42, z, 0.071)
	for side: float in [-1.0, 1.0]:
		_beam(wood, Vector3(6.48 + side * 2.52, 2.74, -5.70), Vector3(6.48 + side * 2.52, 2.74, -0.82), 0.10, WALNUT)
		_beam(metal, Vector3(6.48 + side * 2.52, 2.67, -5.65), Vector3(6.48 + side * 2.52, 2.67, -1.03), 0.021, BRASS)
		_beam(wood, Vector3(6.48 + side * 2.52, 2.74, -5.70), Vector3(6.48 + side * 2.52, 3.41, -5.70), 0.07, WALNUT)
		# Twin furniture-scale milk-glass lamps illuminate the cups, not the whole hall.
		_fixture(suite, Vector3(6.50 + side * 1.12, 2.80, -2.10), Vector3(6.50 + side * 0.38, 1.24, -2.96))

	# A small west-wing proscenium frames the existing piano without a new path
	# obstruction. Unlike the continuous card canopy this one has an open facade.
	_barrel(fabric, -6.85, 2.78, 3.77, 0.53, -7.68, -4.65, -8, 8, VELVET_EDGE)
	for z: float in [-4.65, -7.68]:
		_rib(wood, metal, -6.85, 2.78, 3.77, 0.53, z, 0.102)
	for side: float in [-1.0, 1.0]:
		var x := -6.85 + side * 2.78
		_beam(wood, Vector3(x, 3.77, -7.68), Vector3(x, 3.77, -4.65), 0.13, WALNUT)
		_beam(metal, Vector3(x, 3.85, -4.65), Vector3(x, 6.71, -4.65), 0.043, BRASS)
		_mount(wood, metal, Vector3(x, 6.62, -4.65), 0.19)
	_commit(suite, fabric, "PleatedCanopies")
	_commit(suite, wood, "SuspendedWalnutRibs")
	_commit(suite, metal, "BrassInlaysAndTies")
	_fitout(root)

static func _surface(roughness: float, metallic: float) -> SurfaceTool:
	var result := SurfaceTool.new()
	result.begin(Mesh.PRIMITIVE_TRIANGLES)
	var mat := StandardMaterial3D.new()
	mat.vertex_color_use_as_albedo = true
	mat.vertex_color_is_srgb = true
	mat.roughness = roughness
	mat.metallic = metallic
	# The frame and textile must read when viewed from the adjoining rooms too.
	mat.cull_mode = BaseMaterial3D.CULL_DISABLED
	result.set_material(mat)
	return result

static func _commit(parent: Node3D, builder: SurfaceTool, label: String, cast_shadows := false) -> void:
	var mesh := MeshInstance3D.new()
	mesh.name = label
	mesh.mesh = builder.commit()
	# The existing table key is deliberately aimed through the centre opening.
	# Avoid casting a hard lower roof shadow from the fake directional fill.
	if not cast_shadows:
		mesh.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	parent.add_child(mesh)

static func _quad(builder: SurfaceTool, a: Vector3, b: Vector3, c: Vector3, d: Vector3, normal: Vector3, tint: Color) -> void:
	for p: Vector3 in [a, c, b, a, d, c]:
		builder.set_color(tint)
		builder.set_normal(normal)
		builder.add_vertex(p)

static func _barrel_point(center: float, width: float, spring: float, rise: float, i: int, z: float) -> Vector3:
	var phi := float(i) * PI / 16.0
	return Vector3(center + sin(phi) * width, spring + cos(phi) * rise, z)

static func _barrel(builder: SurfaceTool, center: float, width: float, spring: float, rise: float, z0: float, z1: float, lo: int, hi: int, tint: Color) -> void:
	for i in range(lo,hi):
		var a := _barrel_point(center, width, spring, rise, i, z0)
		var b := _barrel_point(center, width, spring, rise, i + 1, z0)
		var c := Vector3(b.x, b.y, z1)
		var d := Vector3(a.x, a.y, z1)
		var normal := Vector3(b.y - a.y, a.x - b.x, 0).normalized()
		var facet_color := tint.lerp(VELVET_EDGE, 0.18 if i % 2 == 0 else 0.03)
		_quad(builder, a, b, c, d, normal, facet_color)

static func _rib(wood: SurfaceTool, metal: SurfaceTool, center: float, width: float, spring: float, rise: float, z: float, thick: float) -> void:
	for i in range(-8, 8):
		var a := _barrel_point(center, width, spring, rise, i, z)
		var b := _barrel_point(center, width, spring, rise, i + 1, z)
		_beam(wood, a, b, thick, POLISHED)
		_beam(metal, a + Vector3(0, -0.63 * thick, 0.18 * thick), b + Vector3(0, -0.63 * thick, 0.18 * thick), thick * 0.17, BRASS)

static func _beam(builder: SurfaceTool, origin: Vector3, target: Vector3, width: float, color: Color) -> void:
	var along := target - origin
	var direction := along.normalized()
	var up := Vector3.UP if absf(direction.dot(Vector3.UP)) < 0.95 else Vector3.BACK
	var u := direction.cross(up).normalized() * width * 0.5
	var v := u.cross(direction).normalized() * width * 0.5
	var offsets: Array[Vector3] = [u+v, -u+v, -u-v, u-v]
	for i in 4:
		var j := (i + 1) % 4
		var norm := (offsets[i] + offsets[j]).normalized()
		_quad(builder, origin+offsets[i], origin+offsets[j], target+offsets[j], target+offsets[i], norm, color)
	_quad(builder, origin+offsets[3], origin+offsets[2], origin+offsets[1], origin+offsets[0], -direction, color)
	_quad(builder, target+offsets[0], target+offsets[1], target+offsets[2], target+offsets[3], direction, color)

static func _mount(wood: SurfaceTool, metal: SurfaceTool, at: Vector3, width: float) -> void:
	_beam(wood, at - Vector3.UP * 0.049, at + Vector3.UP * 0.049, width, WALNUT)
	_beam(metal, at - Vector3.UP * 0.066, at - Vector3.UP * 0.049, width * 0.78, BRASS_LIGHT)

static func _fixture(parent: Node3D, at: Vector3, target: Vector3) -> void:
	var shade := MeshInstance3D.new()
	shade.name = "MilkGlassDrop"
	var shape := CylinderMesh.new()
	shape.radial_segments = 10
	shape.top_radius = 0.085
	shape.bottom_radius = 0.16
	shape.height = 0.19
	shade.mesh = shape
	var glass := StandardMaterial3D.new()
	glass.albedo_color = IVORY
	glass.emission_enabled = true
	glass.emission = IVORY
	glass.emission_energy_multiplier = 0.49
	glass.roughness = 0.83
	shade.material_override = glass
	shade.position = at
	shade.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	parent.add_child(shade)
	var light := SpotLight3D.new()
	light.name = "TeaTaskLight"
	light.position = at - Vector3.UP * 0.14
	light.basis = Basis.looking_at(target-light.position,Vector3.UP)
	light.light_color = Color("ffddb5")
	light.light_energy = 0.82
	light.spot_range = 2.66
	light.spot_attenuation = 1.29
	light.spot_angle = 38.0
	light.shadow_enabled = false
	parent.add_child(light)

# Three eye-level reads: dressed sitting nook, compact dealer workstation,
# and the tea crew's cart. Every object is on existing furniture, except the
# cart in the east service bay, which has one bounded body of its own.
static func _fitout(root: Node3D) -> void:
	var suite := Node3D.new()
	suite.name = "VelvetSalonFurniture"
	root.add_child(suite)
	var cloth := _surface(0.90, 0.0)
	var wood := _surface(0.66, 0.0)
	var metal := _surface(0.52, 0.48)
	var porcelain := _surface(0.37, 0.0)
	_wingback(cloth, wood, metal)
	_listening_loge(suite, cloth, wood, metal)
	_shoe(wood, metal, porcelain)
	_players_rail(cloth, metal)
	_dealers_lamp(suite, metal, porcelain)
	_cart(wood, metal, porcelain)
	_tea_serving_tray(wood, metal, cloth)
	_commit(suite, cloth, "WingbackVelvetAndWelting", true)
	_commit(suite, wood, "WalnutFurnitureAndDealingShoe", true)
	_commit(suite, metal, "CarvedMountsAndWorkingHardware", true)
	_commit(suite, porcelain, "PorcelainTeaServiceAndPaper", true)

	var body := StaticBody3D.new()
	body.name = "TeaCartFurnitureBody"
	body.collision_mask = 0
	body.position = Vector3(10.80, 0.61, -4.17)
	var shape := BoxShape3D.new()
	shape.size = Vector3(1.49, 1.22, 0.85)
	var collider := CollisionShape3D.new()
	collider.shape = shape
	body.add_child(collider)
	suite.add_child(body)

# A small loge for the existing west cushions. Its front faces the piano
# (negative Z), opposite the east settee; the surrounding aisle stays open.
static func _listening_loge(parent: Node3D, cloth: SurfaceTool, walnut: SurfaceTool, brass: SurfaceTool) -> void:
	var p := Vector3(-10.8, 0.0, 4.26)
	var body := StaticBody3D.new()
	body.name = "WestListeningLoge"
	body.position = p
	body.collision_mask = 0
	parent.add_child(body)

	# The inherited cushions bottom out at .754 m; seat deck and arm risers
	# meet their upholstery, instead of adding a second set of cushions.
	_cuboid(walnut,p+Vector3(0,.133,.05),Vector3(2.86,.266,.90),WALNUT)
	_cuboid(walnut,p+Vector3(0,.45,.05),Vector3(3.02,.43,1.00),POLISHED)
	_cuboid(cloth,p+Vector3(0,.708,.03),Vector3(3.02,.094,1.00),VELVET_EDGE)
	_loge_stop(body,Vector3(0,.428,.045),Vector3(3.01,.856,.99))
	for side: float in [-1.0,1.0]:
		_cuboid(walnut,p+Vector3(side*1.46,.775,-.02),Vector3(.183,.286,.97),WALNUT)
		_cuboid(walnut,p+Vector3(side*1.73,1.30,.76),Vector3(.17,2.60,.19),POLISHED)
		_loge_stop(body, Vector3(side*1.73,1.30,.76), Vector3(.17,2.60,.19))
		# The paired rear uprights carry the canopy. Front corners remain
		# unsupported at eye level; the short knee braces carry its overhang.
		_beam(walnut,p+Vector3(side*1.73,1.99,.75),p+Vector3(side*1.73,2.63,-.32),.11,POLISHED)
	for j in 3:
		var x := (j-1)*.966
		var forward_tilt := Basis(Vector3.RIGHT,.105)
		_cuboid(cloth,p+Vector3(x,1.097,.565),Vector3(.924,.592,.157),Color("95646a"),forward_tilt)
	_cuboid(walnut,p+Vector3(0,.79,.70),Vector3(3.54,1.42,.15),WALNUT)
	_cuboid(walnut,p+Vector3(0,1.50,.70),Vector3(3.57,.088,.23),POLISHED)
	_loge_stop(body, Vector3(0,.774,.70), Vector3(3.53,1.548,.19))

	# An OPEN fan transom rather than another blank wall: the hinge grows
	# from the back rail; the slats follow an elliptical top rail on both sides.
	var hinge := p+Vector3(0,1.56,.71)
	var arch_start := p+Vector3(-1.64,1.61,.71)
	for i in range(1,17):
		var phi := PI*float(i)/16.0
		var edge := p+Vector3(-1.64*cos(phi),1.61+.859*sin(phi),.71)
		_beam(walnut,arch_start,edge,.091,POLISHED)
		if i%2!=0:
			_beam(walnut,hinge,edge,.044,Color("805b53"))
		arch_start=edge
	_lathe(brass,hinge+Vector3(0,0,-.035),[Vector2(.092,-.04),Vector2(.094,0),Vector2(.061,.019),Vector2(.004,.022)],BRASS,Basis(Vector3.RIGHT,-PI/2.))

	# One low return protects the outer end. The end toward the main room
	# is intentionally open to the piano: no bottleneck or duplicate bench.
	var return_x := -1.73
	for j in 7:
		var z := lerpf(-.61,.68,float(j)/6.)
		var h := lerpf(.99,1.52,float(j)/6.)
		_beam(walnut,p+Vector3(return_x,.38,z),p+Vector3(return_x,h,z),.080,POLISHED)
	_loge_stop(body,Vector3(return_x,.69,.03),Vector3(.125,1.38,1.28))
	_beam(walnut,p+Vector3(return_x,.38,-.61),p+Vector3(return_x,.38,.68),.121,WALNUT)
	_beam(walnut,p+Vector3(return_x,.99,-.61),p+Vector3(return_x,1.52,.68),.128,POLISHED)

	# Three pitched, fabric-lined sections meet above the original seating;
	# each box follows its real pitch, including a matching overhead collider.
	# Z- ends are free, so the edge and underside can be read from the aisle.
	var profile := PackedVector2Array([Vector2(-2.01,2.57),Vector2(-1.23,2.90),
			Vector2(1.23,2.90),Vector2(2.01,2.57)])
	for i in range(profile.size()-1):
		var left := profile[i]
		var right := profile[i+1]
		var delta := right-left
		var roof_basis := Basis(Vector3.BACK,delta.angle())
		var at := Vector3((left.x+right.x)*.5,(left.y+right.y)*.5,-.02)
		var thickness := Vector3(delta.length(),.118,1.99)
		_cuboid(walnut,p+at,thickness,POLISHED,roof_basis)
		_loge_stop(body,at,thickness,roof_basis)
		_cuboid(cloth,p+at-roof_basis.y*.067,Vector3(delta.length()-.07,.021,1.85),Color("80535b"),roof_basis)
		_beam(walnut,p+Vector3(left.x,left.y-.06,-1.02),p+Vector3(right.x,right.y-.06,-1.02),.109,WALNUT)
		_beam(brass,p+Vector3(left.x,left.y-.083,-1.08),p+Vector3(right.x,right.y-.083,-1.08),.020,BRASS)

static func _loge_stop(body: StaticBody3D, center: Vector3, size: Vector3, axes := Basis.IDENTITY) -> void:
	var collision := CollisionShape3D.new()
	var shape := BoxShape3D.new()
	shape.size = size
	collision.shape = shape
	collision.transform = Transform3D(axes,center)
	body.add_child(collision)


static func _wingback(cloth: SurfaceTool, wood: SurfaceTool, metal: SurfaceTool) -> void:
	# New material wraps the existing east bench instead of installing another
	# sofa into its circulation. A rounded crown and small swept wings read in
	# silhouette; tall piece remains at the original backrest z-plane.
	var p := Vector3(10.80, 0.0, 3.79)
	_cuboid(wood, p + Vector3.UP * 1.11, Vector3(2.68, 0.41, 0.38), WALNUT)
	for i in 18:
		var x0 := lerpf(-1.354, 1.354, float(i) / 18.0)
		var x1 := lerpf(-1.354, 1.354, float(i+1) / 18.0)
		for j in 8:
			var v0 := float(j) / 8.0
			var v1 := float(j+1) / 8.0
			var a := _wing_pt(x0, v0) + p
			var b := _wing_pt(x1, v0) + p
			var c := _wing_pt(x1, v1) + p
			var d := _wing_pt(x0, v1) + p
			var normal := (b-a).cross(d-a).normalized()
			var lift := 0.19 + 0.06 * cos(((x0+x1)*0.5 + (v0+v1)*0.24)*TAU*2.0) + 0.05 * normal.y
			_quad(cloth, a, b, c, d, normal, VELVET_EDGE.lerp(Color("9a5364"), lift + 0.26))
		var edge_a := p + _wing_pt(x0, 1.0) - Vector3.BACK * 0.032
		var edge_b := p + _wing_pt(x1, 1.0) - Vector3.BACK * 0.032
		_beam(wood, edge_a + Vector3.UP*0.002, edge_b + Vector3.UP*0.002, 0.079, POLISHED)
		_beam(metal, edge_a + Vector3.BACK*0.043, edge_b + Vector3.BACK*0.043, 0.019, BRASS_LIGHT)
		var back_a := edge_a - Vector3.BACK*0.167
		var back_b := edge_b - Vector3.BACK*0.167
		_quad(wood, back_a - Vector3.UP*0.79, back_b - Vector3.UP*0.79, back_b, back_a, Vector3.FORWARD, WALNUT)
		_quad(wood, back_a, back_b, edge_b, edge_a, Vector3.UP, POLISHED)
	for side: float in [-1., 1.]:
		var edge_x := 1.345*side
		var b := p + Vector3(edge_x, 1.18, 0.32)
		var m := p + Vector3(edge_x, 1.32, 0.22)
		var t := p + _wing_pt(edge_x, 1.0) - Vector3.BACK*0.026
		_beam(wood, b, m, 0.076, POLISHED)
		_beam(wood, m, t, 0.076, POLISHED)
		_quad(cloth, b - Vector3.UP*0.19, b, m, p+Vector3(edge_x, 1.13, .12), Vector3.RIGHT*side, VELVET)
		_quad(cloth, p+Vector3(edge_x, 1.13, .12), m, t, t-Vector3.UP*0.63, Vector3.RIGHT*side, VELVET_EDGE)
	for i in 7:
		var xx := (i-3)*0.337
		for v: float in [0.43, 0.68]:
			var q := p + _wing_pt(xx+(0.13 if v < 0.6 else 0.0), v) + Vector3.BACK*.009
			_beam(metal, q, q+Vector3.BACK*0.015, 0.027, BRASS)

static func _wing_pt(x: float, v: float) -> Vector3:
	var y := lerpf(1.06, 1.72 + 0.24 * cos(x / 1.355 * PI * .50), v)
	var z := 0.22 + 0.048 * sin(v*PI) - 0.028 * cos((x*2.9+v*0.5)*TAU) * cos(v*TAU*2.)
	return Vector3(x, y, z)

static func _shoe(wood: SurfaceTool, metal: SurfaceTool, paper: SurfaceTool) -> void:
	# Hollow draw end and inset card edges, never a solid painted wedge.
	var p := Vector3(0.548, 1.157, -0.510)
	var b := Basis(Vector3.UP, -0.19)
	_cuboid(wood, p+Vector3.UP*.028, Vector3(.376,.055,.608), WALNUT, b)
	var floor_f := p+b*Vector3(0,.045,.24)
	var floor_r := p+b*Vector3(0,.145,-.248)
	_ramp(wood, floor_f, floor_r, b.x, .282, WALNUT)
	for side: float in [-1.0, 1.0]:
		var f := p+b*Vector3(side*.173,.061,.271)
		var r := p+b*Vector3(side*.173,.186,-.278)
		_quad(wood, f-Vector3.UP*.04, r-Vector3.UP*.157, r, f, b.x*side, POLISHED)
		_beam(metal, f,f.lerp(r,.66)-Vector3.UP*.006,.019,BRASS)
		_beam(wood, f-Vector3.UP*.039, r-Vector3.UP*.143, .027, WALNUT)
	_cuboid(wood, p+b*Vector3(0,.102,-.265), Vector3(.345,.180,.043), WALNUT, b)
	# Twelve separate visible paper leaves across the exposed belly of the shoe.
	var deck_basis := b*Basis(Vector3.RIGHT, -0.18)
	for i in 12:
		var off := float(i)
		_cuboid(paper, p+b*Vector3(0,.089+off*.0051,-.003-off*.0023), Vector3(.229,.0044,.311), Color("dbcea9") if i%3 else Color("b9a488"), deck_basis)
	_cuboid(paper, p+b*Vector3(0,.149,-.026), Vector3(.229,.009,.310), Color("67394c"), deck_basis)
	_ramp(metal, p+b*Vector3(0,.054,.282),p+b*Vector3(0,.057,.215), b.x, .252, BRASS_LIGHT)

static func _cart(wood: SurfaceTool, metal: SurfaceTool, china: SurfaceTool) -> void:
	var p := Vector3(10.80, 0.0, -4.17)
	# Visible open side and lower shelf. Wheels, posts and carry rail shape one
	# service silhouette; all fit outside the footpath to both game tables.
	for sx: float in [-1.0, 1.0]:
		for sz: float in [-1.0, 1.0]:
			var x := .452*sx
			var z := .294*sz
			_beam(metal, p+Vector3(x,.19,z), p+Vector3(x,.962,z), .041, BRASS)
			var wheel := p+Vector3(x,.119,z)
			var axle := Basis(Vector3.RIGHT, PI/2.)
			_lathe(wood, wheel, [Vector2(.093,-.034),Vector2(.116,-.023),Vector2(.116,.028),Vector2(.093,.040)], WALNUT, axle)
			_lathe(metal, wheel, [Vector2(.004,.043),Vector2(.089,.043),Vector2(.092,.031)], BRASS, axle)
			_cuboid(metal,wheel+Vector3(0,.090,0),Vector3(.060,.115,.051),BRASS)
	for h: float in [.339,.906]:
		_cuboid(wood, p+Vector3.UP*h, Vector3(1.086,.079,.668), WALNUT)
		_cuboid(wood, p+Vector3.UP*(h+.045), Vector3(1.019,.022,.598), POLISHED)
		for side: float in [-1.0,1.0]:
			_beam(metal, p+Vector3(-.52,h+.047,.319*side),p+Vector3(.52,h+.047,.319*side),.035,BRASS)
		_beam(metal,p+Vector3(.536,h+.046,-.29),p+Vector3(.536,h+.046,.29),.034,BRASS)
	for s: float in [-1.0,1.0]:
		_beam(metal,p+Vector3(-.455,.895,s*.254),p+Vector3(-.651,1.069,s*.254),.043,BRASS)
	_beam(wood,p+Vector3(-.651,1.069,-.254),p+Vector3(-.651,1.069,.254),.061,WALNUT)

	var pot := p+Vector3(.13,.962,-.039)
	_lathe(china,pot,[Vector2(.075,0),Vector2(.130,.030),Vector2(.153,.086),Vector2(.149,.141),Vector2(.126,.182),Vector2(.077,.195),Vector2(.085,.204),Vector2(.017,.230)],Color("e9c7a8"))
	_lathe(china,pot,[Vector2(.028,.228),Vector2(.029,.242),Vector2(.009,.264)],Color("e9c7a8"))
	_lathe(metal,pot,[Vector2(.151,.104),Vector2(.152,.117)],Color("496278"))
	var lip := pot+Vector3(.140,.099,0)
	var throat := pot+Vector3(.190,.102,0)
	var tip := pot+Vector3(.245,.168,0)
	_beam(china,lip,throat,.078,Color("e9c7a8"))
	_beam(china,throat,tip,.050,Color("e9c7a8"))
	_beam(wood,tip,tip+Vector3(.009,.009,0),.025,WALNUT)
	var prev := pot+Vector3(-.129,.043,0)
	for i in range(1,10):
		var theta := float(i)*PI/9.0
		var q := pot+Vector3(-.142-.070*sin(theta), .105-.062*cos(theta),0)
		_beam(china,prev,q,.028,Color("e9c7a8"))
		prev = q
	_beam(china,prev,pot+Vector3(-.129,.161,0),.028,Color("e9c7a8"))

	for x: float in [-.32, -.145]:
		var q := p+Vector3(x,.964,.14 if x < -.2 else .17)
		_lathe(china,q,[Vector2(.003,0),Vector2(.076,0),Vector2(.087,.013),Vector2(.042,.021),Vector2(.037,.028),Vector2(.054,.079),Vector2(.055,.092),Vector2(.046,.093),Vector2(.041,.085),Vector2(.030,.041),Vector2(.004,.041)],Color("e9c7a8"))
		_lathe(metal,q,[Vector2(.052,.075),Vector2(.054,.083)],Color("496278"))
		for k in 2:
			_cuboid(wood,p+Vector3(x+.027,.408+.043*k,-.023),Vector3(.227,.041,.232), VELVET if k else VELVET_EDGE,Basis(Vector3.UP,k*.09))
	# A ledger on the lower shelf, visually paired with the usher's worn book.
	_cuboid(wood,p+Vector3(.205,.404,.011),Vector3(.293,.045,.200),WALNUT)
	_cuboid(china,p+Vector3(.205,.425,.011),Vector3(.270,.036,.189),Color("c5ae91"))
	_cuboid(wood,p+Vector3(.203,.448,.010),Vector3(.293,.011,.205),VELVET_EDGE)

static func _cuboid(out: SurfaceTool, p: Vector3, dim: Vector3, color: Color, b := Basis.IDENTITY) -> void:
	var x := b.x*dim.x*0.5
	var y := b.y*dim.y*0.5
	var z := b.z*dim.z*0.5
	_quad(out,p-x-y+z,p+x-y+z,p+x+y+z,p-x+y+z,b.z,color)
	_quad(out,p+x-y-z,p-x-y-z,p-x+y-z,p+x+y-z,-b.z,color)
	_quad(out,p+x-y+z,p+x-y-z,p+x+y-z,p+x+y+z,b.x,color)
	_quad(out,p-x-y-z,p-x-y+z,p-x+y+z,p-x+y-z,-b.x,color)
	_quad(out,p-x+y+z,p+x+y+z,p+x+y-z,p-x+y-z,b.y,color)
	_quad(out,p-x-y-z,p+x-y-z,p+x-y+z,p-x-y+z,-b.y,color)

static func _ramp(out: SurfaceTool, from: Vector3, to: Vector3, axis: Vector3, width: float, color: Color) -> void:
	var edge := axis*width*.5
	var normal := axis.cross(to-from).normalized()
	_quad(out,from-edge,from+edge,to+edge,to-edge,normal,color)

static func _lathe(out: SurfaceTool, p: Vector3, profile: Array[Vector2], color: Color, basis := Basis.IDENTITY) -> void:
	for i in range(profile.size()-1):
		var lo := profile[i]
		var hi := profile[i+1]
		for j in 12:
			var t := float(j)*TAU/12.0
			var u := float(j+1)*TAU/12.0
			var a := Vector3(cos(t)*lo.x,lo.y,sin(t)*lo.x)
			var b := Vector3(cos(u)*lo.x,lo.y,sin(u)*lo.x)
			var c := Vector3(cos(u)*hi.x,hi.y,sin(u)*hi.x)
			var d := Vector3(cos(t)*hi.x,hi.y,sin(t)*hi.x)
			var normal := basis*((c-b).cross(b-a).normalized())
			_quad(out,p+basis*a,p+basis*b,p+basis*c,p+basis*d,normal,color)

# The edge nearest the entering visitor has a padded cross-section, not just a
# recoloured stripe: three piped pads follow the ellipse, with tiny panel gaps.
static func _players_rail(cloth: SurfaceTool, metal: SurfaceTool) -> void:
	var profile: Array[Vector2] = [Vector2(-.072,0),Vector2(-.067,.031),Vector2(-.041,.051),Vector2(.018,.056),Vector2(.059,.039),Vector2(.073,.012),Vector2(.069,-.016)]
	for panel in 3:
		var a := .07 + (PI-.14)*panel/3.0 + .003
		var b := .07 + (PI-.14)*(panel+1)/3.0 - .003
		for seg in 14:
			var t := lerpf(a,b,seg/14.0)
			var u := lerpf(a,b,(seg+1)/14.0)
			for edge in range(profile.size()-1):
				var lo := profile[edge]
				var hi := profile[edge+1]
				var p := _rail_point(t,lo)
				var q := _rail_point(u,lo)
				var r := _rail_point(u,hi)
				var s := _rail_point(t,hi)
				var normal := (q-p).cross(s-p).normalized()
				_quad(cloth,p,q,r,s,normal,Color("653d40") if edge < 4 else VELVET_EDGE)
			var cord := Vector2(.063,.032)
			_beam(cloth,_rail_point(t,cord),_rail_point(u,cord),.010,Color("ae7968"))
		for t: float in [a,b]:
			var cap_dir := Vector3(-2.10*sin(t),0,1.256*cos(t)).normalized() * (-1.0 if t==a else 1.0)
			var mid := _rail_point(t,Vector2(0,.010))
			for i in profile.size():
				# Triangle fan with a paper-thin end facing the stitch gap.
				for point: Vector3 in [mid,_rail_point(t,profile[i]),_rail_point(t,profile[(i+1)%profile.size()])]:
					cloth.set_color(VELVET_EDGE)
					cloth.set_normal(cap_dir)
					cloth.add_vertex(point)
	# Single discreet maker's cartouche on the apron, never a player control.
	_cuboid(metal,Vector3(0,.988,1.373),Vector3(.20,.038,.014),BRASS)

static func _rail_point(t: float, v: Vector2) -> Vector3:
	var n := Vector3(cos(t)/2.10,0,sin(t)/1.256).normalized()
	return Vector3(2.10*cos(t),1.139+v.y,1.256*sin(t))+n*v.x

# A dealer's shaded task lamp is low enough to see the host behind it. The
# pool falls on cards, not the player; no new shadows, timers or input targets.
static func _dealers_lamp(parent: Node3D, brass: SurfaceTool, enamel: SurfaceTool) -> void:
	var base := Vector3(-.48,1.156,-.68)
	var axis := Basis(Vector3.UP,-.24)
	_lathe(brass,base,[Vector2(.125,0),Vector2(.126,.018),Vector2(.104,.033),Vector2(.062,.040),Vector2(.038,.071)],BRASS)
	var stem := base+Vector3.UP*.071
	var elbow := base+Vector3.UP*.311
	_beam(brass,stem,elbow,.033,BRASS)
	for s: float in [-1.,1.]:
		var arm := base+axis*Vector3(s*.138,.325,.034)
		var pin := base+axis*Vector3(s*.156,.390,.079)
		_beam(brass,elbow,arm,.023,BRASS)
		_beam(brass,arm,pin,.023,BRASS_LIGHT)
	var hinge := base+axis*Vector3(0,.390,.079)
	for face in 10:
		var t := PI*face/10.0
		var u := PI*(face+1)/10.0
		var lo := Vector3(0,.078*sin(t),.093*cos(t))
		var hi := Vector3(0,.078*sin(u),.093*cos(u))
		var half := Vector3.RIGHT*.181
		var n := axis*Vector3(0,sin((t+u)*.5),cos((t+u)*.5)).normalized()
		_quad(enamel,hinge+axis*(lo-half),hinge+axis*(lo+half),hinge+axis*(hi+half),hinge+axis*(hi-half),n,Color("365b56"))
		for s: float in [-1.,1.]:
			_beam(brass,hinge+axis*(lo+half*s),hinge+axis*(hi+half*s),.009,BRASS)
	_cuboid(enamel,hinge+Vector3.UP*.007,Vector3(.345,.012,.164),IVORY,axis)
	var light := SpotLight3D.new()
	light.name = "ShadedDealingLamp"
	light.position = hinge - Vector3.UP*.012
	var target := base+Vector3(.12,-.04,.48)
	light.basis = Basis.looking_at(target-light.position,Vector3.UP)
	light.light_color = Color("ffdfaa")
	light.light_energy = .59
	light.spot_range = 1.15
	light.spot_angle = 49.0
	light.shadow_enabled = false
	parent.add_child(light)


# Fitted into the existing tea cabinet: the three porcelain cups sit together
# on a shallow serving mat, with the flower outside it and all cups unchanged.
static func _tea_serving_tray(wood: SurfaceTool, brass: SurfaceTool, cloth: SurfaceTool) -> void:
	var center := Vector3(6.50, 1.229, -3.035)
	var levels := [0.002, 0.012, 0.024, 0.018]
	var dimensions: Array[Vector2] = [Vector2(1.004,.337),Vector2(1.042,.357),Vector2(1.038,.351),Vector2(.999,.332)]
	var rounds: Array[PackedVector3Array] = []
	for i in levels.size():
		var p := center + Vector3.UP * float(levels[i])
		var x := dimensions[i].x
		var z := dimensions[i].y
		const CUT := .106
		rounds.append(PackedVector3Array([
			p+Vector3(-x+CUT,0,-z), p+Vector3(x-CUT,0,-z),
			p+Vector3(x,0,-z+CUT), p+Vector3(x,0,z-CUT),
			p+Vector3(x-CUT,0,z), p+Vector3(-x+CUT,0,z),
			p+Vector3(-x,0,z-CUT), p+Vector3(-x,0,-z+CUT)]))
	for step in rounds.size()-1:
		for i in 8:
			var j := (i+1)%8
			var a := rounds[step][i]
			var b := rounds[step][j]
			var c := rounds[step+1][j]
			var d := rounds[step+1][i]
			var n := (d-a).cross(b-a).normalized()
			if step == 1:
				_quad(brass,a,b,c,d,n,Color("a57858"))
			else:
				_quad(wood,a,b,c,d,n,POLISHED)
	# Flat centre follows the bevel. No lines above a cup or simulated status lights.
	var textile := center + Vector3.UP*.018
	for i in 8:
		for p: Vector3 in [textile, rounds[3][i], rounds[3][(i+1)%8]]:
			cloth.set_color(Color("526761"))
			cloth.set_normal(Vector3.UP)
			cloth.add_vertex(p)
	# A low foot rail and angled brackets stay between the original legs.
	var foot_left := Vector3(5.58,.27,-2.50)
	var foot_right := Vector3(7.42,.27,-2.50)
	_beam(wood,foot_left,foot_right,.059,WALNUT)
	_beam(brass,foot_left+Vector3(0,.010,.033),foot_right+Vector3(0,.010,.033),.018,BRASS)
	for p: Vector3 in [foot_left,foot_right]:
		_beam(brass,p+Vector3(0,0,.006),p-Vector3(0,.16,.044),.033,BRASS)
