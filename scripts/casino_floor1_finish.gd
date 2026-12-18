extends RefCounted
## Hand-finished fixtures for the public jade arcade. The original
## stations own gameplay; added solid backs have matching fixed hitboxes.

static func build(a: Node3D) -> void:
	_grain_machine(a, Vector3(6.5, 0, -3.0))
	_ticket_shelf(a, Vector3(-7.5, 0, 6.6))
	_loading_shelter(a)
	_dice_felt(a)
	_arcade_roof(a)
	_loading_bay(a)
	_clerk_booth(a)

static func _grain_machine(a: Node3D, foot: Vector3) -> void:
	# A mechanical bagatelle backbox: lacquer, a shallow lip and an enamel
	# badge. Keep the bright ball, all three feed ports and all bottom bays clear.
	var head := foot + Vector3(0, 1.94, -0.67)
	a._box(head, Vector3(1.80, 0.66, 0.20), "wood")
	a._collision(head, Vector3(1.80, 0.66, 0.20), "JadeBackglass")
	a._box(head + Vector3(0, 0.005, 0.119), Vector3(1.70, 0.56, 0.043), "gold")
	a._box(head + Vector3(0, 0.003, 0.148), Vector3(1.61, 0.475, 0.034), "ink")
	a._box(head + Vector3(0, 0.34, -0.01), Vector3(1.90, 0.06, 0.25), "copper")
	for side: float in [-1.0, 1.0]:
		a._box(head + Vector3(side*0.84, -0.35, -0.028), Vector3(0.083, 0.43, 0.15), "wood")
		a._box(head + Vector3(side*0.61, -0.07, 0.176), Vector3(0.26, 0.027, 0.013), "gold")
		a._box(head + Vector3(side*0.54, -0.13, 0.177), Vector3(0.13, 0.022, 0.013), "gold")
	# Grain in the club's name becomes a single, readable maker's crest.
	# A vertical spindle and alternating grain kernels are embossed, not text.
	var crest := head + Vector3(0, 0.00, 0.184)
	a._beam(crest+Vector3(0,-0.18,0), crest+Vector3(0,0.17,0), 0.029, "gilt")
	for i in 3:
		for side: float in [-1.0, 1.0]:
			var kernel := crest+Vector3(side*0.052,-0.081+i*0.087,0.012)
			a._draw("orb","gilt",kernel,Vector3(0.119,0.058,0.034),Basis(Vector3.BACK,side*0.53))
	a._round(crest+Vector3(0,0.16,0.009),Vector3(0.048,0.083,0.033),"gilt","orb")
	# The deck is pitched; rails follow it, rather than clipping through the
	# surface. The three little brass collars make the input lanes legible.
	var tilt := Basis(Vector3.RIGHT, 0.46)
	var deck := foot + Vector3(0, 1.24, -0.05)
	for side: float in [-1.0, 1.0]:
		a._draw("box", "gold", deck + tilt*Vector3(side*0.96,0.322,0), Vector3(0.060,0.028,1.58), tilt)
	for i in 3:
		var x := (i-1)*0.243
		for side: float in [-1.0, 1.0]:
			a._draw("box","gold", deck+tilt*Vector3(x+side*0.096,0.20,-0.66),Vector3(0.035,0.075,0.15),tilt)
	# Seven pockets carry the actual gross-return marks: 3,1,1,dash,1,1,3.
	# These are inlays, not live scores or promises of a win.
	for cell in 7:
		var x := -0.85 + 0.243*(cell+0.5)
		if cell == 3:
			a._draw("box","ink",deck+tilt*Vector3(x,0.172,0.62),Vector3(0.11,0.018,0.025),tilt)
		else:
			var count := 3 if cell == 0 or cell == 6 else 1
			for mark in count:
				var dx := (mark-(count-1)*0.5)*0.052
				a._draw("oct","ivory",deck+tilt*Vector3(x+dx,0.173,0.62),Vector3(0.035,0.018,0.035),tilt)
	# Recessed return tray with one partly issued ticket; crank on the right.
	var front := foot + Vector3(0, 0.82, 0.748)
	a._box(front + Vector3(-0.25,0,0), Vector3(0.82,0.19,0.045), "copper")
	a._box(front + Vector3(-0.25,0.012,0.03), Vector3(0.70,0.105,0.027), "ink")
	a._box(front + Vector3(-0.25,-0.055,0.068), Vector3(0.78,0.038,0.11), "gold")
	a._box(front + Vector3(-0.16,-0.030,0.072), Vector3(0.145,0.006,0.117), "paper")
	a._box(front + Vector3(-0.16,-0.0255,0.106), Vector3(0.092,0.002,0.011), "berry")
	var axle := front + Vector3(0.59,0.023,0.036)
	a._draw("oct","gold",axle,Vector3(0.154,0.066,0.154),Basis(Vector3.RIGHT,PI/2.0))
	a._beam(axle+Vector3(0,0,0.043),axle+Vector3(0.088,-0.058,0.062),0.032,"copper")
	a._round(axle+Vector3(0.093,-0.059,0.074),Vector3(0.067,0.067,0.07),"wood","orb")

static func _ticket_shelf(a: Node3D, foot: Vector3) -> void:
	# Rear wall and a scalloped service hood turn three shallow token trays
	# into one clerk's hutch. Leave the low work surface readable from +Z.
	a._box(foot+Vector3(0,1.30,-0.513),Vector3(1.76,0.52,0.095),"deepjade")
	a._collision(foot+Vector3(0,1.30,-0.513),Vector3(1.76,0.52,0.095),"TokenShelfBack")
	a._box(foot+Vector3(0,1.714,-0.36),Vector3(2.25,0.06,0.50),"copper")
	a._box(foot+Vector3(0,1.754,-0.36),Vector3(2.18,0.037,0.44),"jade")
	a._box(foot+Vector3(0,1.66,-0.116),Vector3(2.16,0.083,0.047),"deepjade")
	for side: float in [-1.0,1.0]:
		a._beam(foot+Vector3(side*0.96,1.43,-0.46),foot+Vector3(side*0.96,1.68,-0.14),0.045,"gold")
	# Sliding enamel drawers with inset label-holders and half-moon handles.
	for i in 2:
		var x := -0.43 + i*0.86
		a._box(foot+Vector3(x,0.46,0.548),Vector3(0.76,0.26,0.033),"wood")
		a._box(foot+Vector3(x,0.49,0.57),Vector3(0.27,0.086,0.024),"gold")
		a._box(foot+Vector3(x,0.49,0.587),Vector3(0.20,0.045,0.014),"paper")
		a._beam(foot+Vector3(x-0.11,0.38,0.586),foot+Vector3(x+0.11,0.38,0.586),0.038,"copper")

static func _loading_shelter(a: Node3D) -> void:
	# A repurposed materials awning, not the glazed conservatory upstairs.
	# Shallow, single-pitch sheets with short overlaps drain to the *outer*
	# gutter; this leaves the higher inner eave open to the public aisle.
	var lo := -10.60
	var hi := -4.90
	var y_lo := 2.55
	var y_hi := 3.16
	var pitch := atan2(y_hi-y_lo,hi-lo)
	for z: float in [-10.0,-6.0,-2.0]:
		for x: float in [lo,hi]:
			var h := y_lo if x==lo else y_hi
			a._box(Vector3(x,h/2,z),Vector3(0.14,h,0.15),"wood")
			a._collision(Vector3(x,h/2,z),Vector3(0.18,h,0.19),"GardenPost")
			a._box(Vector3(x,0.16,z),Vector3(0.26,0.32,0.26),"slate")
			var sign_x := 1.0 if x==lo else -1.0
			a._beam(Vector3(x,h-0.52,z),Vector3(x+sign_x*0.54,h-0.05,z),0.10,"wood","box")
		a._beam(Vector3(lo-0.17,y_lo,z),Vector3(hi+0.16,y_hi,z),0.14,"wood","box")
	for x: float in [lo,hi]:
		var h := y_lo if x==lo else y_hi
		a._box(Vector3(x,h-0.02,-6.0),Vector3(0.16,0.22,8.44),"wood")
	# Ribs run up the fall of the roof. A half-length patched strip shows
	# the canopy has been repaired rather than using a pristine repeating kit.
	var width := Vector2(hi-lo+0.64,y_hi-y_lo).length()
	for i in 6:
		var z := -9.76+i*1.49
		var metal := "stone" if i!=4 else "slate"
		var y := (y_lo+y_hi)*0.5+0.11+i*0.002
		var orient := Basis(Vector3.BACK,pitch)
		a._draw("box",metal,Vector3((lo+hi)*0.5,y,z),Vector3(width,0.054,1.53),orient)
		for j in 5:
			a._draw("box",metal,Vector3((lo+hi)*0.5,y+0.042,z-0.59+j*0.295),Vector3(width,0.052,0.048),orient)
	a._box(Vector3(lo-0.25,y_lo+0.025,-6.03),Vector3(0.18,0.13,8.79),"slate")
	a._beam(Vector3(lo-0.24,0.20,-9.92),Vector3(lo-0.24,y_lo+0.04,-9.92),0.12,"slate")
	# The salvaged stock is stacked on spaced bearers, with banding across
	# alternate courses. One compact collision shape covers the actual stack.
	var stack := Vector3(-9.22,0,-6.53)
	for z: float in [-1.77,1.64]:
		a._box(stack+Vector3(0,0.12,z),Vector3(1.43,0.24,0.17),"wood")
	for row in 4:
		for col in 3:
			var length := 4.70-0.13*((row*2+col*3)%5)
			var dx := (col-1)*0.40
			a._box(stack+Vector3(dx,0.31+row*0.19,0.055*((row+col)%3)),Vector3(0.376,0.17,length),"wood" if (row+col)%3!=1 else "copper")
		if row<3:
			for z: float in [-1.78,1.61]:
				a._box(stack+Vector3(0,0.41+row*0.19,z),Vector3(1.20,0.027,0.079),"ink")
	a._collision(stack+Vector3.UP*0.49,Vector3(1.37,0.98,4.69),"ReclaimedTimberRack")
	# A low retaining lip at one end holds folded canvas and its spare roll.
	var pad := Vector3(-6.17,0,-8.91)
	a._wall(pad+Vector3.UP*0.14,Vector3(1.21,0.28,1.18),"wood","CanvasStore")
	for j in 3:
		a._draw("box","ivory" if j!=1 else "stone",pad+Vector3(0.02*j,0.33+0.095*j,0),Vector3(0.88-0.05*j,0.094,0.84),Basis(Vector3.UP,0.02*j))
	a._draw("disc","stone",pad+Vector3(-0.07,0.70,-0.03),Vector3(0.31,0.84,0.31),Basis(Vector3.FORWARD,PI/2.0))
	a._collision(pad+Vector3(0,0.52,0),Vector3(0.90,0.48,0.85),"FoldedCanvas")

# The two choices and neutral seven are printed in the felt, not game triggers.
static func _dice_felt(a: Node3D) -> void:
	for s: float in [-1.0,1.0]:
		var panel := Vector3(s*1.03,a.ARCADE_FELT_TOP+.0025,0.40)
		for d: float in [-1.0,1.0]:
			a._box(panel+Vector3(d*0.40,0,0.008),Vector3(0.014,0.002,0.23),"mint")
			a._box(panel+Vector3(d*0.35,0,0.121),Vector3(0.11,0.002,0.013),"mint")
			a._box(panel+Vector3(d*0.35,0,-0.106),Vector3(0.11,0.002,0.013),"mint")
		_felt_type(a,"2–6" if s<0.0 else "8–12",panel+Vector3.UP*0.003,0.14,"DiceLow" if s<0.0 else "DiceHigh")
	_felt_type(a,"7  ·  和",Vector3(0,a.ARCADE_FELT_TOP+.0055,0.79),0.078,"DicePush")
	# The original tops are five/four and their front faces one. Complete their
	# other upright faces: opposite faces sum to seven; pips sit on the lacquer.
	_die_faces(a,a.ARCADE_DICE[0],3)
	_die_faces(a,a.ARCADE_DICE[1],2)

static func _felt_type(a: Node3D, value: String, p: Vector3, height: float, id: String) -> void:
	var label := Label3D.new()
	label.name = id
	label.text = value
	label.font_size = 64
	label.pixel_size = height/64.
	label.outline_size = 0
	label.modulate = Color("c3d6b3")
	label.double_sided = false
	label.rotation.x = -PI/2.
	label.position = p
	a._stage.add_child(label)

static func _die_faces(a: Node3D, p: Vector3, right: int) -> void:
	var half_face: float = a.ARCADE_DIE_SIZE*.5 + .0007
	var row: float = a.ARCADE_DIE_SIZE*.245
	const PIP := Vector3(.032,.002,.032)
	for side: float in [-1.0,1.0]:
		var n := right if side > 0.0 else 7-right
		for y: int in [-1,0,1]:
			for z: int in [-1,0,1]:
				var exists := false
				if n <= 3:
					exists = (y == z and (y != 0 or n == 3))
				else:
					exists = (y != 0 and z != 0) or (n == 5 and y == 0 and z == 0)
				if exists:
					a._draw("oct","ink",p+Vector3(side*half_face,y*row,z*row),PIP,Basis(Vector3.BACK,PI/2.0))
	for x: float in [-row,row]:
		for y: float in [-row,0.0,row]:
			a._draw("oct","ink",p+Vector3(x,y,-half_face),PIP,Basis(Vector3.RIGHT,PI/2.0))


# Inexpensive market-hall joinery: trusses bear on corbels, with the
# machinery along a service wall, rather than suspended ornaments in an atrium.
static func _arcade_roof(a: Node3D) -> void:
	for z: float in [4.75,-4.15,-11.75]:
		for side: float in [-1.0,1.0]:
			var shoe := Vector3(side*11.90,4.01,z)
			var crown := Vector3(0,6.08,z)
			a._box(shoe+Vector3(side*1.49,0,0), Vector3(3.10,0.24,0.28),"wood")
			a._beam(shoe+Vector3(side*2.60,-0.68,0),shoe,0.18,"wood","box")
			a._collision(shoe+Vector3(0,-0.31,0),Vector3(0.38,0.66,0.32),"ArcadeRoofCorbel")
			a._box(shoe+Vector3(0,-0.24,0),Vector3(0.38,0.78,0.32),"wood")
			a._beam(shoe,crown,0.24,"wood","box")
			a._beam(shoe,shoe+Vector3(-side*11.9,0,0),0.21,"wood","box")
			for bay in 3:
				var x1 := side*11.9*(1.0-(bay+1.0)/4.0)
				var upper := Vector3(x1,lerpf(4.01,6.08,(bay+1.0)/4.0),z)
				var lower := Vector3(x1,4.01,z)
				a._beam(lower,upper,0.088,"ink","box")
				a._beam(Vector3(x1+side*2.975,4.01,z),upper,0.112,"wood","box")
				a._box(lower+Vector3(0,0,0.12),Vector3(0.29,0.24,0.039),"slate")
		a._beam(Vector3(0,4.01,z),Vector3(0,6.08,z),0.135,"ink","box")
		a._box(Vector3(0,4.05,z),Vector3(0.45,0.22,0.32),"slate")
	for x: float in [-6.0,0.0,6.0]:
		var y := lerpf(6.08,4.01,absf(x)/11.9)+0.13
		a._box(Vector3(x,y,-3.5),Vector3(0.14,0.16,17.0),"wood")
	# Two cheap enamel reflectors above the service side, not another chandelier.
	for x: float in [-4.15,3.65]:
		a._beam(Vector3(x,4.02,-4.15),Vector3(x,3.52,-4.15),0.031,"ink")
		a._round(Vector3(x,3.48,-4.15),Vector3(0.70,0.24,0.70),"slate","cone")
		a._round(Vector3(x,3.353,-4.15),Vector3(0.64,0.022,0.64),"paper")
		a._round(Vector3(x,3.33,-4.15),Vector3(0.15,0.105,0.15),"lamp","orb")

static func _loading_bay(a: Node3D) -> void:
	var z := -10.55
	# The closed, ribbed roller door belongs to the old goods depot. Its two
	# flanking bays are unequal: a cut-down repair stall and a boarded store.
	a._wall(Vector3(3.0,1.63,z),Vector3(4.34,3.26,0.22),"slate","LoadingBayShutter")
	for i in 15:
		var y := 0.12+0.204*i
		a._box(Vector3(3.0,y,z+0.134),Vector3(4.17,0.142,0.088),"stone")
		a._box(Vector3(3.0,y+0.060,z+0.183),Vector3(4.17,0.019,0.025),"ivory")
	for side: float in [-1.0,1.0]:
		a._box(Vector3(3.0+side*2.21,1.70,z+0.06),Vector3(0.16,3.40,0.36),"ink")
	a._box(Vector3(3.0,3.36,z+0.04),Vector3(4.72,0.35,0.47),"slate")
	a._box(Vector3(3.0,0.11,z+0.189),Vector3(4.20,0.10,0.09),"ink")
	for x: float in [2.65,3.35]:
		a._box(Vector3(x,0.50,z+0.25),Vector3(0.04,0.04,0.14),"slate")
	a._box(Vector3(3,0.50,z+0.32),Vector3(0.74,0.057,0.057),"slate")
	# Cladding is genuine overlapping boardwork. The five uprights carry the
	# front eave; a handcart can be read separately against the boarded panel.
	for section: Vector3 in [Vector3(-1.35,4.32,3.16),Vector3(7.20,3.80,2.79)]:
		var cx := section.x
		var w := section.y
		var h := section.z
		a._wall(Vector3(cx,h*0.5,z),Vector3(w,h,0.21),"wood","FreightBayBoarding")
		for j in 11:
			var board_y := (j+0.5)*(h/11)
			a._draw("box","wood" if j%4!=2 else "copper",Vector3(cx,board_y,z+0.125),Vector3(w-0.04,h/11-0.014,0.049),Basis(Vector3.RIGHT,-0.072))
		for side: float in [-1.0,1.0]:
			a._box(Vector3(cx+side*(w/2-0.09),h/2,z+0.17),Vector3(0.16,h,0.12),"wood")
		a._box(Vector3(cx,h+0.09,z+0.13),Vector3(w+0.14,0.19,0.35),"wood")

	# The bay has occupied depth all the way to the actual rear wall. From the
	# sides you see walls, vents and a sheet roof, never a floating stage flat.
	var rear := -17.80
	var half_z := (z+rear)*0.5
	for face: Vector2 in [Vector2(-3.57,3.17),Vector2(9.18,2.80)]:
		var x := face.x
		var h := face.y
		a._wall(Vector3(x,h*0.5,half_z),Vector3(0.20,h,z-rear),"wood","FreightBayReturn")
		for j in 8:
			a._box(Vector3(x,h, rear+0.24+j*0.93),Vector3(0.29,0.15,0.14),"wood")
		for y: float in [0.27,1.09,1.95]:
			a._box(Vector3(x,y,half_z),Vector3(0.234,0.08,z-rear),"wood")
	var roof_center := Vector3(2.80,3.54,half_z-0.02)
	a._draw("box","slate",roof_center,Vector3(12.96,0.14,z-rear+0.17),Basis(Vector3.BACK,-0.031))
	a._box(Vector3(2.80,3.28,z-0.10),Vector3(12.85,0.38,0.22),"wood")
	a._box(Vector3(-1.30,3.53,z-0.10),Vector3(4.84,0.35,0.22),"wood")
	a._box(Vector3(7.15,3.09,z-0.10),Vector3(4.00,0.34,0.22),"wood")
	# Restricted lean-to roof over the bench and gate, not over the arcade.
	var canopy := Basis(Vector3.RIGHT,0.135)
	a._draw("box","slate",Vector3(0.54,3.60,z+0.52),Vector3(8.28,0.095,1.42),canopy)
	for j in 33:
		a._draw("box","slate",Vector3(-3.5+j*0.249,3.656,z+0.51),Vector3(0.048,0.05,1.42),canopy)
	for x: float in [-3.3,-0.42,4.45]:
		a._beam(Vector3(x,2.90,z+0.21),Vector3(x,3.48,z+1.13),0.092,"ink","box")
	a._box(Vector3(0.54,3.45,z+1.22),Vector3(8.35,0.108,0.11),"slate")
	_repair_bench(a,Vector3(-1.61,0,z+0.72))
	_handtruck(a,Vector3(6.41,0,z+0.74))
	_loading_vent(a,Vector3(7.44,2.22,z+0.159))

static func _loading_vent(a: Node3D, vent: Vector3) -> void:
	# A recessed-looking, stamped louver breaks up the old freight boarding.
	# Low-contrast hardware belongs to the building, not the playable machines.
	const APERTURE := 0.315
	var face := Basis(Vector3.RIGHT,PI*0.5)
	a._draw("disc","wood",vent,Vector3(0.84,0.092,0.84),face)
	a._draw("disc","utility_trim",vent+Vector3.BACK*0.052,Vector3(0.77,0.036,0.77),face)
	a._draw("disc","ink",vent+Vector3.BACK*0.077,Vector3(2.0*APERTURE,0.021,2.0*APERTURE),face)
	var pitch := Basis(Vector3.RIGHT,-0.31)
	for row in range(-2,3):
		var y := row*0.109
		var half_span := sqrt(APERTURE*APERTURE-pow(absf(y)+0.04,2.0))
		var slat := vent+Vector3(0,y,0.101)
		a._draw("box","slate",slat,Vector3(half_span*2.0,0.032,0.095),pitch)
		a._draw("box","cement_seam",slat+pitch*Vector3(0,0.009,0.055),Vector3(half_span*1.94,0.011,0.015),pitch)
	for j in 4:
		var theta := (j+0.5)*PI*0.5
		var bolt := vent+Vector3(cos(theta)*0.352,sin(theta)*0.352,0.074)
		a._draw("oct","stone_joint",bolt,Vector3(0.036,0.017,0.036),face)

static func _repair_bench(a: Node3D, p: Vector3) -> void:
	# Metric, CC0 Kenney bench: hammer and folded plan already belong to the
	# authored mesh. Leave them unobstructed; don't reproduce them with primitives.
	var bench: Node3D = preload("res://assets/casino_open/service_bench.tscn").instantiate()
	bench.name = "ServiceBenchCC0"
	bench.position = p+Vector3.BACK*0.10
	a._stage.add_child(bench)
	a._collision(bench.position+Vector3.UP*0.455,Vector3(1.80,0.91,0.96),"ArcadeRepairBench")
	# Hooks attach to a real cleat behind the bench, rather than floating belts.
	a._box(p+Vector3(0,1.98,-0.50),Vector3(1.87,0.12,0.19),"wood")
	for x: float in [-0.72,0.18,0.59]:
		a._beam(p+Vector3(x,1.98,-0.48),p+Vector3(x,1.98,-0.39),0.041,"slate")
	a._box(p+Vector3(-0.72,1.80,-0.40),Vector3(0.055,0.43,0.031),"ink")
	a._box(p+Vector3(-0.62,1.60,-0.40),Vector3(0.24,0.05,0.031),"ink")
	for i in 2:
		var c := p+Vector3(0.18+i*0.41,1.78,-0.40)
		for j in 12:
			var t := TAU*j/12.0
			var s := TAU*(j+1)/12.0
			a._beam(c+Vector3(0.13*sin(t),0.21*cos(t),0),c+Vector3(0.13*sin(s),0.21*cos(s),0),0.034,"black")

static func _handtruck(a: Node3D,p: Vector3) -> void:
	a._collision(p+Vector3(0,0.72,0.04),Vector3(0.98,1.44,0.62),"WorkshopSackBarrow")
	for side: float in [-1.0,1.0]:
		var x := side*0.30
		a._beam(p+Vector3(x,0.16,0.17),p+Vector3(x,1.43,-0.12),0.075,"wood","box")
		a._beam(p+Vector3(x,1.43,-0.12),p+Vector3(x,1.49,-0.28),0.065,"ink")
		var hub := p+Vector3(side*0.43,0.24,0.11)
		var wheel := Basis(Vector3.BACK,PI/2.0)
		a._draw("disc","black",hub,Vector3(0.47,0.12,0.47),wheel)
		a._draw("oct","stone",hub+Vector3.RIGHT*side*0.065,Vector3(0.20,0.018,0.20),wheel)
	for y: float in [0.41,0.74,1.07]:
		a._box(p+Vector3(0,y,lerpf(0.17,-0.12,(y-0.16)/1.27)),Vector3(0.64,0.104,0.058),"wood")
	a._box(p+Vector3(0,0.088,0.31),Vector3(0.77,0.105,0.43),"slate")

static func _clerk_booth(a: Node3D) -> void:
	# Mounted to the existing cashier desk. A hand-over opening remains
	# under the grille; no new empty "service" prompt and no blocked approach.
	var r := Vector3(-9,0,1.62)
	for side: float in [-1.0,1.0]:
		a._box(r+Vector3(side*1.22,1.69,0),Vector3(0.12,1.28,0.13),"wood")
		a._collision(r+Vector3(side*1.22,1.69,0),Vector3(0.12,1.28,0.13),"CashierWindowJamb")
	a._box(r+Vector3(0,2.34,0),Vector3(2.62,0.16,0.18),"wood")
	# Keep the clerk's face clear at the visitor's standing eye height.
	a._box(r+Vector3(0,1.81,0),Vector3(2.42,0.057,0.08),"ink")
	a._collision(r+Vector3.UP*2.055,Vector3(2.42,0.52,0.089),"TicketClerkScreen")
	for j in 15:
		a._box(r+Vector3(-1.10+j*0.157,2.066,0),Vector3(0.025,0.507,0.029),"slate")
	for y: float in [1.98,2.15,2.27]:
		a._box(r+Vector3(0,y,-0.018),Vector3(2.40,0.025,0.025),"slate")
	# Shelf canopy is deliberately offset towards the counting end.
	a._draw("box","wood",r+Vector3(-0.17,2.47,0.12),Vector3(3.08,0.092,0.86),Basis(Vector3.RIGHT,0.11))
	a._box(r+Vector3(-0.17,2.40,0.545),Vector3(3.11,0.10,0.075),"deepjade")
