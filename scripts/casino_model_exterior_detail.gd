extends RefCounted
## Frontage and vestibule finish for the existing 30.4 x 36.4 m shell.
## Attached to the measured facade, never to an interaction anchor or walk collider.
## All geometry goes into casino_art.gd's existing material/primitive batches.

static func apply(a: Node3D) -> void:
	_facade_relief(a, a.EXTERIOR_FRONT)
	_marquee(a)
	_vestibule(a, a.EXTERIOR_FRONT)
	_night_marquee(a)
	_casino_blade(a, a.EXTERIOR_FRONT)
	_lit_transoms(a, a.EXTERIOR_FRONT)
	_door_fanlight(a)

static func _facade_relief(a: Node3D, front: float) -> void:
	for side: float in [-1., 1.]:
		# Continuous knee wall: these blocks read as the foundation, not loose props.
		a._box(Vector3(side*8.78,.62,front+.263),Vector3(12.22,1.22,.15),"utility_trim")
		a._box(Vector3(side*8.78,1.29,front+.347),Vector3(12.37,.145,.19),"limestone")
		a._box(Vector3(side*8.78,.19,front+.35),Vector3(12.37,.205,.12),"stone_border")
		for i in range(7):
			var x:=side*(3.12+i*1.82)
			a._box(Vector3(x,.735,front+.343),Vector3(.038,.875,.024),"slate")
		# Give the flanking balconies a front face and a deep base below the rail.
		var wing:=side*9.20
		a._box(Vector3(wing,7.17,front+1.77),Vector3(6.64,.25,.08),"stone_border")
		a._box(Vector3(wing,7.12,front+1.824),Vector3(6.51,.068,.04),"copper")
		for i: float in [-2.,-1.,0.,1.,2.]:
			var foot:=wing+i*1.43
			a._beam(Vector3(foot,6.45,front+.337),Vector3(foot,7.0,front+1.68),.14,"stone","box")
		# Match the compact awning direction of the entry down the ground floor.
		# The upper floor instead keeps its bare limestone lintels and open crown.
		for x0: float in [4.70,8.78,12.75]:
			var x:=side*x0
			a._box(Vector3(x,4.85,front+.49),Vector3(2.83,.18,.62),"stone_border")
			a._box(Vector3(x,4.84,front+.823),Vector3(2.62,.073,.055),"copper")
		# Heavier end piers, lighter recessed center bays, no new exterior walls.
		for k in range(3):
			var deck: float = a.STOREY*k
			a._box(Vector3(side*14.72,deck+3.40,front+.319),Vector3(.28,6.33,.19),"limestone")
			for y: float in [deck+.47, deck+6.25]:
				a._box(Vector3(side*14.72,y,front+.452),Vector3(.43,.15,.14),"limestone_b")
		# Two recessed shadow fields break up the central stack of glass bays.
		for y: float in [11.96,18.38]:
			a._box(Vector3(side*1.45,y,front+.94),Vector3(2.64,.515,.051),"stone_border")
			a._box(Vector3(side*1.45,y-.165,front+.979),Vector3(2.44,.032,.035),"copper")

static func _marquee(a: Node3D) -> void:
	# Dark front lip and ribs make the portico read at both car and visitor height.
	a._box(Vector3(0,4.125,11.375),Vector3(9.88,.295,.098),"stone_border")
	a._box(Vector3(0,4.247,11.437),Vector3(9.63,.057,.039),"copper")
	a._box(Vector3(0,4.007,11.432),Vector3(9.68,.068,.039),"gold")
	for x: float in [-3.53,-2.26,2.26,3.53]:
		a._box(Vector3(x,3.939,7.98),Vector3(.165,.127,6.26),"oak_dark")
		a._box(Vector3(x,3.866,7.98),Vector3(.085,.025,6.22),"copper")
	for z: float in [5.14,8.16,10.53]:
		a._box(Vector3(0,3.945,z),Vector3(8.55,.115,.17),"slate")
	for side: float in [-1.,1.]:
		a._box(Vector3(side*4.93,4.124,8.02),Vector3(.081,.295,6.7),"stone_border")
		a._box(Vector3(side*4.98,4.245,8.02),Vector3(.031,.052,6.51),"copper")
		for z: float in [5.55,10.60]:
			var p:=Vector3(side*4.25,3.59,z)
			a._box(p+Vector3.UP*.26,Vector3(.57,.15,.61),"slate")
			for off: float in [-.54,.54]:
				a._beam(p,p+Vector3(0,.48,off),.094,"copper","box")

static func _vestibule(a: Node3D, front: float) -> void:
	# Metal reveals at the true passable opening; no posts enter the center line.
	for side: float in [-1.,1.]:
		a._box(Vector3(side*2.52,1.69,front+.79),Vector3(.12,3.36,.13),"ink")
		a._box(Vector3(side*2.46,1.66,front+.872),Vector3(.039,3.21,.061),"copper")
		a._box(Vector3(side*2.074,.43,1.47),Vector3(.069,.83,4.1),"oak_dark")
		a._box(Vector3(side*2.032,.874,1.47),Vector3(.040,.10,4.06),"copper")
		# A lamp housing, not a luminous cube alone.
		var mount:=Vector3(side*1.93,1.75,2.96)
		a._box(mount,Vector3(.20,.53,.30),"ink")
		a._box(mount+Vector3(-side*.102,0,0),Vector3(.034,.353,.202),"lamp")
		a._box(mount+Vector3(-side*.131,0,0),Vector3(.054,.045,.235),"copper")
		# Slim reveal and rail on the visible interior face of both open leaves.
		for z: float in [front-1.24,front-.26]:
			a._box(Vector3(side*2.080,1.54,z),Vector3(.040,2.59,.061),"copper")
		a._box(Vector3(side*2.076,1.14,front-.71),Vector3(.064,.075,.91),"copper")
	# Twilight-colored linoleum and narrow hand-set border, kept flush visually.
	a._box(Vector3(0,.041,1.68),Vector3(3.34,.012,3.93),"slate")
	for side: float in [-1.,1.]:
		a._box(Vector3(side*1.61,.052,1.68),Vector3(.055,.007,3.84),"copper")
		for z: float in [-.13,3.52]:
			a._box(Vector3(side*1.61,.058,z),Vector3(.12,.009,.12),"gold",PI*.25)

	# The inner screen remains the real threshold plane; reveal the door in it.
	a._box(Vector3(0,1.63,-.163),Vector3(3.61,3.00,.052),"ink")
	for side: float in [-1.,1.]:
		var x:=side*.845
		a._box(Vector3(x,1.65,-.122),Vector3(1.65,2.87,.043),"copper")
		a._box(Vector3(x,1.66,-.088),Vector3(1.55,2.74,.046),"oak_dark")
		a._box(Vector3(x,2.04,-.056),Vector3(1.38,1.63,.043),"slate")
		a._box(Vector3(x,.66,-.054),Vector3(1.38,.69,.046),"oak_mid")
		for y: float in [1.33,2.22]:
			a._box(Vector3(x,y,-.019),Vector3(1.40,.042,.056),"copper")
		a._round(Vector3(side*.20,1.45,.025),Vector3(.11,.30,.077),"gilt","oct")
	a._box(Vector3(0,3.175,-.097),Vector3(3.56,.22,.113),"stone_border")
	a._box(Vector3(0,3.186,-.025),Vector3(3.32,.103,.038),"lamp")
	for z: float in [.22,1.44,2.69,3.74]:
		a._box(Vector3(0,3.71,z),Vector3(4.12,.127,.146),"oak_dark")

# A farm-made theatre marquee, not a generic row of LEDs. The existing sign,
# lamps and screen stay in place. The crest has a recognisable stepped
# silhouette at car distance; its grain motif returns at arm's length.
static func _night_marquee(a: Node3D) -> void:
	var face := Vector3(0, 5.13, 10.35)
	for side: float in [-1.0, 1.0]:
		for j in 3:
			var wing_height := 0.60 - 0.13 * j
			var end := 2.94 + 0.46 * j
			var span := 0.48
			var boss := face + Vector3(side * (end + span * 0.5), -0.11, 0)
			a._box(boss, Vector3(span, wing_height, 0.19), "navy")
			a._box(boss + Vector3(0, wing_height * 0.5, 0), Vector3(span, 0.047, 0.22), "copper")
			a._box(boss + Vector3(0, 0, 0.112), Vector3(span - 0.045, 0.055, 0.04), "lamp")
		# Wide shoulders tie a stepped, porcelain-enamel crown to the sign.
		for j in 2:
			var run := 0.90 - j * 0.42
			a._box(face + Vector3(side*(0.49+run*0.5), 0.65+j*0.12, -0.016),
					Vector3(run, 0.16, 0.18), "deepjade")
			a._box(face + Vector3(side*(0.49+run*0.5), 0.735+j*0.12, -0.008),
					Vector3(run, 0.043, 0.21), "gilt")
	# Use the existing text board's top edge as the foot of the sheaf.
	a._box(face + Vector3(0, 0.89, -0.035), Vector3(1.015, 0.75, 0.26), "navy")
	a._box(face + Vector3(0, 1.24, -0.034), Vector3(0.74, 0.19, 0.23), "deepjade")
	var tip := face + Vector3(0, 0.60, 0.13)
	a._beam(tip, tip + Vector3(0, 0.73, 0), 0.060, "lamp", "box")
	for side: float in [-1.0, 1.0]:
		for j in 2:
			var foot := tip + Vector3(0, 0.13 + j*0.27, 0)
			a._beam(foot, foot + Vector3(side*(0.36-j*0.09), 0.27, 0), 0.067, "lamp", "box")

# Three storefronts show the light from within, rather than outlining every
# wall. Fit pane inserts behind the original transoms and central mullion;
# deliberately leave the neighbours cold so the doorway remains brightest.
static func _lit_transoms(a: Node3D, front: float) -> void:
	for bay: Vector2 in [Vector2(-8.78, 0), Vector2(4.70, 0), Vector2(12.75, 0),
			Vector2(-4.70, 1), Vector2(8.78, 1), Vector2(-12.75, 2)]:
		var y := 3.40 + bay.y * float(a.STOREY)
		for side: float in [-1.0, 1.0]:
			var cx := bay.x + side * 0.585
			var color := "lamp" if bay.y < 1.5 else "paper"
			a._box(Vector3(cx, y + 0.951, front + 0.403), Vector3(1.026, 0.350, 0.024), color)
			# Inset leading splits only the panes, never the structural bay.
			a._box(Vector3(cx, y + 0.951, front + 0.427), Vector3(0.048, 0.361, 0.026), "copper")

static func _door_fanlight(a: Node3D) -> void:
	# Narrow channels sit on glass and do not project into the actual opening.
	# Both halves meet as a single fan seen when the player approaches 'enter'.
	for side: float in [-1.0, 1.0]:
		var hub := Vector3(side*0.17, 1.54, -0.004)
		for i in 3:
			var end := Vector3(side*(0.42 + 0.43*i), 2.73-0.14*i, -0.004)
			a._beam(hub, end, 0.036, "gilt", "box")
		var strip := Vector3(side * 1.44, 1.90, -0.005)
		a._box(strip, Vector3(0.052, 0.85, 0.036), "gold")

# A double-bracket, channel-letter blade occupies the blank pier between
# two window bays. The loose approach shot should say "casino", not "hotel".
# One multiline label, not six draw calls or a blinking animated billboard.
static func _casino_blade(a: Node3D, front: float) -> void:
	var at := Vector3(-6.70, 11.13, front + 2.13)
	for y: float in [-1.64, 1.56]:
		var root := Vector3(at.x, at.y + y, front + 0.36)
		a._box(root, Vector3(0.35, 0.48, 0.21), "ink")
		a._beam(root, Vector3(at.x, root.y, at.z), 0.14, "copper", "box")
		a._beam(root + Vector3.DOWN * 0.47, Vector3(at.x, root.y, at.z-0.22), 0.094, "ink", "box")
	a._box(at, Vector3(1.12, 4.86, 0.36), "copper")
	a._box(at + Vector3(0, 0, 0.161), Vector3(1.02, 4.74, 0.080), "deepwine")
	for side: float in [-1.0, 1.0]:
		a._box(at + Vector3(side*0.455, 0.09, 0.211), Vector3(0.043, 4.25, 0.027), "lamp")
	a._text("C\nA\nS\nI\nN\nO", at + Vector3(0, -0.03, 0.23), 0.49, "gilt")
	# Enamel dice finial: real thickness, five illuminated inlays and an
	# exposed frame instead of a generic icon texture facing the camera.
	var die := at + Vector3(0, 2.71, 0.0)
	var tilt := Basis(Vector3.BACK, PI * 0.25)
	a._draw("box", "copper", die, Vector3(0.96, 0.96, 0.33), tilt)
	a._draw("box", "deepjade", die + Vector3.BACK*0.176, Vector3(0.835, 0.835, 0.09), tilt)
	for local: Vector2 in [Vector2.ZERO, Vector2(-1, -1), Vector2(1, -1), Vector2(-1, 1), Vector2(1, 1)]:
		var center := die + tilt * Vector3(local.x*0.216, local.y*0.216, 0) + Vector3.BACK*0.232
		a._round(center, Vector3(0.151, 0.151, 0.038), "lamp", "orb")
