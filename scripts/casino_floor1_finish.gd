extends RefCounted
## Hand-finished fixtures for the public jade arcade. The original
## stations own gameplay; added solid backs have matching fixed hitboxes.

static func build(a: Node3D) -> void:
	_grain_machine(a, Vector3(6.5, 0, -3.0))
	_ticket_shelf(a, Vector3(-7.5, 0, 6.6))
	_linen_shades(a)
	_dice_felt(a)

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

static func _linen_shades(a: Node3D) -> void:
	# Two runs of retractable cream linen follow only the *outer* roof slope.
	# The garden consequently has a silhouette; the player-facing arcade
	# stays open. Deliberately stop the second blind short of its next rib.
	for bay in 2:
		var near_z := -9.94 + bay*4.0
		var length := 3.84 if bay == 0 else 2.73
		var previous := Vector3.ZERO
		for j in 5:
			var angle := (6+j)*PI/12.0
			var pt := Vector3(-7.75+2.85*cos(angle),2.82+1.62*sin(angle),near_z+length*0.5)
			if j > 0:
				var d := pt-previous
				var mid := (pt+previous)*0.5
				var lean := atan2(d.y,d.x)
				a._draw("box","ivory",mid,Vector3(d.length(),0.03,length),Basis(Vector3.BACK,lean))
				if j == 4:
					a._beam(pt+Vector3.FORWARD*length*0.5,pt+Vector3.BACK*length*0.5,0.051,"copper")
			previous = pt

# The two choices and neutral seven are printed in the felt, not game triggers.
static func _dice_felt(a: Node3D) -> void:
	for s: float in [-1.0,1.0]:
		var panel := Vector3(s*1.03,1.144,0.40)
		for d: float in [-1.0,1.0]:
			a._box(panel+Vector3(d*0.40,0,0.008),Vector3(0.014,0.002,0.23),"mint")
			a._box(panel+Vector3(d*0.35,0,0.121),Vector3(0.11,0.002,0.013),"mint")
			a._box(panel+Vector3(d*0.35,0,-0.106),Vector3(0.11,0.002,0.013),"mint")
		_felt_type(a,"2–6" if s<0.0 else "8–12",panel+Vector3.UP*0.004,0.14,"DiceLow" if s<0.0 else "DiceHigh")
	_felt_type(a,"7  ·  和",Vector3(0,1.148,0.79),0.078,"DicePush")
	# The original tops are five/four and their front faces one. Complete their
	# other upright faces: opposite faces sum to seven; pips sit on the lacquer.
	_die_faces(a,Vector3(-0.18,1.309,0.18),3)
	_die_faces(a,Vector3(0.24,1.309,-0.14),2)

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
					a._draw("oct","ink",p+Vector3(side*0.1556,y*0.077,z*0.077),Vector3(0.052,0.0035,0.052),Basis(Vector3.BACK,PI/2.0))
	for x: float in [-0.077,0.077]:
		for y: float in [-0.077,0.0,0.077]:
			a._draw("oct","ink",p+Vector3(x,y,-0.1556),Vector3(0.052,0.0035,0.052),Basis(Vector3.RIGHT,PI/2.0))
