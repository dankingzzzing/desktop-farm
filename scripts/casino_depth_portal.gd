extends RefCounted
## Human-scale edge between the common foyer and each playing room.
## One end is set into the actual left jamb, the other opens toward the table.
## No partition crosses the entrance axis or the right turn to the lift.
## Local x goes from the existing jamb toward the tables. Local z faces the aisle.
const ORIGIN := Vector3(-2.91, 0.0, 10.00)
const TIP := Vector3(-2.15, 0.0, 6.65)
const LENGTH := 3.435

static func build(art: Node3D, n: int) -> void:
	var direction := (TIP - ORIGIN).normalized()
	var frame := Basis(direction, Vector3.UP, direction.cross(Vector3.UP))
	match n:
		1: _wood_hatch(art, frame)
		2: _parlor_reveal(art, frame)
		3: _meridian_chancel(art, frame)

## Reuse the salon's existing static batches. Each blocking piece uses exactly
## the same transform and dimensions as its mesh; never close a decorative void.
static func _part(art: Node3D, f: Basis, at: Vector3, size: Vector3, mat: String, hit := "", local_basis := Basis.IDENTITY) -> void:
	var p := ORIGIN + f * at
	var world_basis := f * local_basis
	art._draw("box", mat, p, size, world_basis)
	if not hit.is_empty():
		art._collision(p, size, "ApproachWing" + hit)
		var shape := art._body.get_child(-1) as CollisionShape3D
		shape.transform = Transform3D(world_basis, p)

## A rail or splat in the vertical longitudinal plane. Endpoints are actual
## mitres/contact points, not detached ornamental sticks.
static func _rail(art: Node3D, f: Basis, p: Vector2, q: Vector2, z: float, h: float, w: float, mat: String, hit := "") -> void:
	var d := q - p
	var c := (p + q) * .5
	_part(art, f, Vector3(c.x, c.y, z), Vector3(d.length(), h, w), mat, hit, Basis(Vector3.BACK, d.angle()))

static func _post(art: Node3D, f: Basis, x: float, bottom: float, top: float, sx: float, sz: float, mat: String, hit: String) -> void:
	_part(art, f, Vector3(x, (bottom + top) * .5, 0), Vector3(sx, top - bottom, sz), mat, hit)

## Timber ticket hatch overlooking the main aisle. The original cashier
## diagonal stays an actual walk-through under the lintel, even when jumping.
static func _wood_hatch(a: Node3D, f: Basis) -> void:
	# The cashier line is x-z+12=0 across the near end of the wing (s=.76).
	# Start all waist-high work at s>=1.44; leave the span open to y=2.35.
	_part(a, f, Vector3(.775, 2.466, 0), Vector3(1.55, .232, .225), "oak_dark", "ExchangeLintel")
	_part(a, f, Vector3(.79, 2.574, .100), Vector3(1.54, .065, .066), "utility_trim")
	_part(a, f, Vector3(2.44, .355, 0), Vector3(2.00, .71, .204), "wood", "WoodBase")
	_part(a, f, Vector3(2.44, .10, 0), Vector3(2.00, .17, .244), "utility_trim", "WoodSkirting")
	for i in 7:
		var x := 1.59 + .28 * i
		_part(a, f, Vector3(x, .405, .106), Vector3(.259, .42, .020), "oak_mid" if i % 4 else "oak_dark")
	_part(a, f, Vector3(2.44, .746, .026), Vector3(2.00, .075, .368), "oak_light", "Counter")
	_post(a, f, 1.524, .78, 2.574, .134, .169, "oak_dark", "HatchJamb")
	_post(a, f, 2.68, .78, 1.94, .099, .152, "oak_dark", "HatchUpright")
	_rail(a, f, Vector2(1.55,2.466),Vector2(2.70,1.911),0.,.122,.220,"oak_mid","HatchLintel")
	_rail(a, f, Vector2(1.55,1.96),Vector2(1.91,2.294),0.,.067,.093,"utility_trim","HatchBrace")
	_rail(a, f, Vector2(2.68,1.411),Vector2(3.40,.836),0.,.108,.139,"oak_mid","HatchReturn")
	_part(a, f, Vector3(2.77, .752, .182), Vector3(1.12, .030, .013), "utility_trim")

## Three descending upholstered leaves, each with its own bearing frame and
## shaped crest. No second curtain, added arch over the aisle, or extra light.
static func _parlor_reveal(a: Node3D, f: Basis) -> void:
	var bounds := PackedFloat32Array([.02, 1.03, 2.18, 3.36])
	var heights := PackedFloat32Array([1.86, 1.54, 1.16, .88])
	_part(a, f, Vector3(1.71, .109, 0), Vector3(3.42, .218, .273), "oak_dark", "ParlorSocle")
	for i in 3:
		var x0: float = bounds[i]
		var x1: float = bounds[i+1]
		var h0: float = heights[i]
		var h1: float = heights[i+1]
		var center := (x0 + x1) * .5
		var span := x1 - x0
		# All upholstered masses stop at the lower end; the raked crest and
		# pierced upper corners read as furniture construction from either side.
		_part(a, f, Vector3(center, (.21+h1-.10)*.5, 0), Vector3(span-.083, h1-.31, .154), "oak_mid", "ParlorPanel%d"%i)
		for face: float in [-1., 1.]:
			_part(a, f, Vector3(center, (.28+h1-.17)*.5, face*.080), Vector3(span-.185, h1-.45, .023), "deepwine")
			_part(a, f, Vector3(center, (.33+h1-.22)*.5, face*.093), Vector3(span-.248, h1-.55, .014), "parlor_rug")
		_post(a, f, x0, .205, h0+.025, .094, .20, "oak_dark", "ParlorStile%d"%i)
		_rail(a, f, Vector2(x0,h0),Vector2(x1,h1),0.,.078,.215,"oak_dark","ParlorCrest%d"%i)
		_rail(a, f, Vector2(x0+.015,h0+.038),Vector2(x1-.015,h1+.038),0.,.025,.142,"rug_stitch")
	_post(a, f, bounds[3], .205, heights[3]+.017, .097, .20, "oak_dark", "ParlorEnd")

## A continuous stone upstand and two descending, open brass arcs. The wheel
## and its original armillary remain the distant focal point between the ribs.
static func _meridian_chancel(a: Node3D, f: Basis) -> void:
	_part(a, f, Vector3(1.72, .079, 0), Vector3(3.44, .158, .346), "stone_border", "ChancelFoot")
	_part(a, f, Vector3(1.72, .268, 0), Vector3(3.38, .228, .258), "limestone", "ChancelBody")
	_part(a, f, Vector3(1.72, .408, 0), Vector3(3.43, .067, .309), "stone_border", "ChancelCap")
	for i in 2:
		var x0 := .10 if i == 0 else 1.80
		var x1 := 1.80 if i == 0 else LENGTH-.09
		var rise := 1.28 if i == 0 else .73
		var base := .52
		# Each arc begins high on the jamb and falls onto the next stone pier.
		# Four sprung facets per curved side keep a crisp Q-style silhouette.
		for j in 5:
			var t0 := float(j)/5.
			var t1 := float(j+1)/5.
			var x_start := lerpf(x0,x1,t0)
			var x_end := lerpf(x0,x1,t1)
			var h_start := base + rise * cos(t0*PI*.5)
			var h_end := base + rise * cos(t1*PI*.5)
			_rail(a,f,Vector2(x_start,h_start),Vector2(x_end,h_end),0.,.079,.110,"gold","ChancelArc%d_%d"%[i,j])
		_post(a, f, x0, .442, base+rise, .084, .113, "copper", "ChancelStanchion%d"%i)
		# One slim spoke divides each otherwise open quarter circle.
		var q := Vector2(lerpf(x0,x1,.54),base+rise*cos(.54*PI*.5))
		_rail(a,f,Vector2(x0+.04,.452),q,0.,.043,.066,"copper","ChancelSpoke%d"%i)
	_post(a, f, LENGTH-.09, .441, .555, .091, .120, "copper", "ChancelEnd")
