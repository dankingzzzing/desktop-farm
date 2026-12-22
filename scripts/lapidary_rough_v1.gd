extends RefCounted
## Versioned source solid. All vertices/depths are in original stone-local meters.
## This is a convex modelling approximation, not mineral fracture simulation.
## V1 must remain stable for persisted specimens. Change geometry by adding V2,
## not by replacing these parameters after specimens have been saved.

const VERSION := 1
const LOTS := ["dew", "apricot", "violet"]
const LIMITS_M := Vector3(.225, .145, .167)
const _EXTENTS := [Vector3(.189,.102,.135), Vector3(.188,.115,.134), Vector3(.158,.131,.137)]
const _MAX_SEED := 2147483647
const _RNG_MASK := 4294967295
const _GRID := 0.00001
const _EPS := 0.000004

## Dictionary contract: version, seed, lot, vertices, indices, extent, aabb,
## planes, volume. Indices clockwise as seen from outside (Godot front-face).
## A fresh profile is returned to avoid mutation of another specimen's buffers.
static func profile(seed: int, lot: String) -> Dictionary:
	var family := LOTS.find(lot)
	if family < 0 or seed < 1 or seed > _MAX_SEED:
		return {}
	var points := _candidates(seed, family)
	var faces := _hull(points)
	if faces.is_empty():
		return {}
	var used := {}
	for f in faces:
		used[f.x] = true
		used[f.y] = true
		used[f.z] = true
	var vertices := PackedVector3Array()
	var remap := {}
	var lo := points[faces[0].x]
	var hi := lo
	for i in points.size():
		if not used.has(i):
			continue
		var p := points[i]
		lo = lo.min(p)
		hi = hi.max(p)
		remap[i] = vertices.size()
		vertices.append(p)
	var indices := PackedInt32Array()
	var planes: Array[Plane] = []
	var volume := 0.0
	for f in faces:
		var a := points[f.x]
		var b := points[f.y]
		var c := points[f.z]
		var outward := (b - a).cross(c - a).normalized()
		planes.append(Plane(outward, outward.dot(a)))
		volume += a.dot(b.cross(c)) / 6.0
		indices.append(remap[f.x])
		indices.append(remap[f.z])
		indices.append(remap[f.y])
	return {
		"version": VERSION, "seed": seed, "lot": lot, "vertices": vertices, "indices": indices,
		"extent": lo.abs().max(hi.abs()), "aabb": AABB(lo, hi-lo),
		"planes": planes, "volume": volume
	}

## Positive inside, negative outside. Exact minimum plane distance in the
## convex interior; outside it is a signed plane bound, not full Euclidean SDF.
static func depth(solid: Dictionary, point: Vector3) -> float:
	var inward := INF
	for plane: Plane in solid.planes:
		inward = minf(inward, -plane.distance_to(point))
	return inward

## The rind is one surface. Preserve source coordinates for the shared field.
static func mesh(solid: Dictionary) -> ArrayMesh:
	var vertices: PackedVector3Array = solid.vertices
	var indices: PackedInt32Array = solid.indices
	var surface := SurfaceTool.new()
	surface.begin(Mesh.PRIMITIVE_TRIANGLES)
	for i in range(0, indices.size(), 3):
		var a := vertices[indices[i]]
		var b := vertices[indices[i+1]]
		var c := vertices[indices[i+2]]
		var n := (c-a).cross(b-a).normalized()
		for p: Vector3 in [a,b,c]:
			surface.set_normal(n)
			surface.set_uv2(Vector2.ZERO) # physical depth is zero on the boundary
			surface.add_vertex(p)
	return surface.commit()

static func _next(state: Array[int]) -> float:
	# Local integer stream: no engine rand/global state or runtime hash.
	state[0] = (state[0] * 1664525 + 1013904223) & _RNG_MASK
	return float(state[0]) / 4294967296.0

static func _candidates(seed: int, family: int) -> PackedVector3Array:
	var state: Array[int] = [seed + 65537*family]
	# A per-piece size and aspect draw, then separate broad and fine silhouette variation.
	var size := lerpf(.82, 1.095, _next(state))
	var target: Vector3 = _EXTENTS[family] * size * Vector3(
		lerpf(.90,1.10,_next(state)), lerpf(.91,1.09,_next(state)), lerpf(.89,1.11,_next(state)))
	var points := PackedVector3Array()
	var spin := TAU*_next(state)
	var grain := TAU*_next(state)
	var skew := lerpf(-.22,.22,_next(state))
	var phase := [0.65,1.10,1.53,1.95,2.43]
	for level in phase.size()+2:
		var count := 9 if level > 0 and level <= phase.size() else 1
		for j in count:
			var angle := spin + TAU*(float(j)+.50*float(level%2))/float(count) + lerpf(-.20,.20,_next(state))
			var polar := .17 if level == 0 else PI-.15
			if count > 1:
				polar = float(phase[level-1]) + lerpf(-.135,.135,_next(state))
			var direction := Vector3(cos(angle)*sin(polar),cos(polar),sin(angle)*sin(polar))
			var edge := lerpf(.86,1.13,_next(state))
			var p := direction * edge
			match family:
				0: # Water-worn asymmetric river pebble, not a perfect scaled sphere.
					p.x += skew*.50*p.z + .12*sin(angle+grain)*(1.0-p.y*p.y)
					p.y += .16*p.x - .10*p.z*p.z
				1: # Iron host wedge: a broad shoulder, then thinner towards one end.
					p.x = signf(p.x)*pow(absf(p.x),.79) + .13*p.y
					p.z = signf(p.z)*pow(absf(p.z),.72)*(1.0-.20*p.x)
					p.y = p.y*(1.0+.25*p.x) + skew*.58*p.z
				2: # Blocky taper with a leaning ridge / broken geode posture.
					p.z = signf(p.z)*pow(absf(p.z),.69) + .17*p.y
					p.x = signf(p.x)*pow(absf(p.x),.79)*(1.0-.21*p.y) + .19*p.y + skew*p.z
					p.y += .08*sin(3.0*angle+grain)*(1.0-absf(p.y)) - .07*p.x
			p.y = maxf(p.y, -.83 + .038*p.x - .055*p.z)
			points.append(p*target)
	# The bounds are part of the seating envelope, not a substitute for actual seats.
	var lo := points[0]
	var hi := lo
	for p in points:
		lo = lo.min(p)
		hi = hi.max(p)
	var dock := (lo+hi)*.5
	var half := (hi-lo)*.5
	var fit := (LIMITS_M - Vector3.ONE*_GRID)/half
	var scale := minf(1.0,minf(fit.x,minf(fit.y,fit.z)))
	for i in points.size():
		points[i] = ((points[i] - dock)*scale).snapped(Vector3.ONE*_GRID)
	return points

## Exact half-space tests on the quantized integer grid. Products and sums
## are scalar 64-bit (do not use Vector3i.cross; its components are 32-bit).
static func _plane(points: Array[Vector3i], f: Vector3i) -> PackedInt64Array:
	var a := points[f.x]
	var b := points[f.y]-a
	var c := points[f.z]-a
	var nx := int(b.y)*c.z-int(b.z)*c.y
	var ny := int(b.z)*c.x-int(b.x)*c.z
	var nz := int(b.x)*c.y-int(b.y)*c.x
	return PackedInt64Array([nx,ny,nz,nx*a.x+ny*a.y+nz*a.z])

static func _side(plane: PackedInt64Array, p: Vector3i) -> int:
	return plane[0]*p.x + plane[1]*p.y + plane[2]*p.z - plane[3]

static func _first_face(points: Array[Vector3i], x: int, y: int, z: int, opposite: int) -> Vector3i:
	var f := Vector3i(x,y,z)
	if _side(_plane(points,f),points[opposite]) > 0:
		return Vector3i(x,z,y)
	return f

static func _edge(horizon: Dictionary, u: int, v: int) -> void:
	var key := mini(u,v)*128 + maxi(u,v) # fewer than 128 input sites
	if horizon.has(key):
		horizon.erase(key)
	else:
		horizon[key] = Vector2i(u,v)

static func _hull(points: PackedVector3Array) -> Array[Vector3i]:
	var faces: Array[Vector3i] = []
	var b := 0
	var furthest := 0.0
	for i in points.size():
		var d := points[0].distance_squared_to(points[i])
		if d > furthest:
			b = i
			furthest = d
	if furthest < _EPS*_EPS:
		return faces
	var c := 0
	furthest = 0.0
	for i in points.size():
		var d := (points[b]-points[0]).cross(points[i]-points[0]).length_squared()
		if d > furthest:
			c = i
			furthest = d
	if furthest < _EPS*_EPS:
		return faces
	var d_index := 0
	var normal := (points[b]-points[0]).cross(points[c]-points[0]).normalized()
	furthest = 0.0
	for i in points.size():
		var d := absf(normal.dot(points[i]-points[0]))
		if d > furthest:
			d_index = i
			furthest = d
	if furthest < _EPS:
		return faces
	var lattice: Array[Vector3i] = []
	for p in points:
		lattice.append(Vector3i(roundi(p.x/_GRID),roundi(p.y/_GRID),roundi(p.z/_GRID)))
	faces = [
		_first_face(lattice,0,b,c,d_index), _first_face(lattice,0,b,d_index,c),
		_first_face(lattice,0,c,d_index,b), _first_face(lattice,b,c,d_index,0)
	]
	var planes: Array[PackedInt64Array] = []
	for f in faces:
		planes.append(_plane(lattice,f))
	for i in points.size():
		if i == 0 or i == b or i == c or i == d_index:
			continue
		var horizon := {}
		var kept: Array[Vector3i] = []
		var remaining: Array[PackedInt64Array] = []
		for idx in faces.size():
			var f := faces[idx]
			if _side(planes[idx],lattice[i]) > 0:
				_edge(horizon,f.x,f.y)
				_edge(horizon,f.y,f.z)
				_edge(horizon,f.z,f.x)
			else:
				kept.append(f)
				remaining.append(planes[idx])
		if horizon.is_empty():
			continue
		var keys := horizon.keys()
		keys.sort()
		for key in keys:
			var edge: Vector2i = horizon[key]
			var f := Vector3i(edge.x,edge.y,i)
			kept.append(f)
			remaining.append(_plane(lattice,f))
		faces = kept
		planes = remaining
	return faces
