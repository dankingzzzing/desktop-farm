extends RefCounted
## Frontage and vestibule finish for the existing 30.4 x 36.4 m shell.
## Attached to the measured facade, never to an interaction anchor or walk collider.
## All geometry goes into casino_art.gd's existing material/primitive batches.

static func apply(a: Node3D) -> void:
	_facade_relief(a, a.EXTERIOR_FRONT)
	_marquee(a)
	_vestibule(a, a.EXTERIOR_FRONT)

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
