extends SceneTree
## Pure geometry only, no farm scene, transaction, save read or save write.
const Rough = preload("res://scripts/lapidary_rough_v1.gd")
const RAYS := [
	Vector3(1,1,1), Vector3(-1,2,1), Vector3(1,-1,-2), Vector3(1,0,2),
	Vector3(2,1,0), Vector3(2,-2,1), Vector3(-1,1,-3), Vector3(1,3,2)
]
const FIXTURES := [1,2,49,641,42087,4194303,753190479,2147483647]
var checks := 0
var failures := 0

func check(ok: bool, name: String) -> void:
	checks += 1
	if not ok:
		failures += 1
		push_error(name)

func _initialize() -> void:
	call_deferred("_run")

func _run() -> void:
	check(Rough.profile(0,"dew").is_empty() and Rough.profile(-1,"dew").is_empty()
		and Rough.profile(2147483648,"dew").is_empty() and Rough.profile(1,"").is_empty(), "reject invalid seed or family")
	var times := PackedFloat64Array()
	var max_triangles := 0
	var count := 0
	var per_lot := {}
	for lot: String in Rough.LOTS:
		per_lot[lot] = Rough.profile(42087,lot)
		var small := INF
		var large := 0.0
		var lowest := Vector3(INF,INF,INF)
		var highest := Vector3.ZERO
		for i in 85:
			var seed: int = int(FIXTURES[i]) if i < FIXTURES.size() else (914531+(i-8)*1234511)
			var begin := Time.get_ticks_usec()
			var shape := Rough.profile(seed,lot)
			times.append(float(Time.get_ticks_usec()-begin)/1000.0)
			count += 1
			check(not shape.is_empty(), "%s/%d must generate" % [lot,seed])
			if shape.is_empty():
				continue
			if i < FIXTURES.size():
				var repeat := Rough.profile(seed,lot)
				check(shape.version == 1 and shape.seed == seed and shape.lot == lot
					and shape.vertices == repeat.vertices and shape.indices == repeat.indices
					and shape.planes == repeat.planes and shape.volume == repeat.volume, "stable V1 replay %s/%d" % [lot,seed])
			var v: PackedVector3Array = shape.vertices
			var faces: PackedInt32Array = shape.indices
			var extent: Vector3 = shape.extent
			var bounds: AABB = shape.aabb
			var volume: float = shape.volume
			var planes: Array[Plane] = shape.planes
			check(v.size() >= 15 and v.size() <= 47 and faces.size()/3 == 2*v.size()-4
				and planes.size()*3 == faces.size(), "expected closed triangular topology %s/%d" % [lot,seed])
			check(bounds.get_center().length() < .00002 and extent.x <= Rough.LIMITS_M.x
				and extent.y <= Rough.LIMITS_M.y and extent.z <= Rough.LIMITS_M.z
				and extent.x >= .111 and extent.y >= .064 and extent.z >= .079, "ceiling, width and center %s/%d" % [lot,seed])
			check(volume >= .002 and volume < .030 and Rough.depth(shape,Vector3.ZERO) > .05
				and Rough.depth(shape,Vector3(extent.x+.020,0,0)) < -.008, "positive bounded volume and signed depth %s/%d" % [lot,seed])
			_verify_hull(v,faces,planes,lot,seed)
			max_triangles = maxi(max_triangles,faces.size()/3)
			small = minf(small,volume)
			large = maxf(large,volume)
			lowest = lowest.min(extent)
			highest = highest.max(extent)
			if i < 3:
				var mesh := Rough.mesh(shape)
				var arrays := mesh.surface_get_arrays(0)
				var actual: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
				var normals: PackedVector3Array = arrays[Mesh.ARRAY_NORMAL]
				var uv2: PackedVector2Array = arrays[Mesh.ARRAY_TEX_UV2]
				var matches := mesh.get_surface_count() == 1 and actual.size() == faces.size() and uv2.size() == actual.size()
				if matches:
					for k in actual.size():
						matches = matches and actual[k] == v[faces[k]] and normals[k].dot(planes[k/3].normal)>0.999 and uv2[k] == Vector2.ZERO
				check(matches, "render reuses the exact solid and clockwise normals %s/%d" % [lot,seed])
		check(large/small > 1.7 and (highest-lowest).length() > .05, "visible per-piece size variation %s" % lot)
		check(_silhouette_distance(per_lot[lot],Rough.profile(641,lot)) > .036, "normalized per-piece shape differs %s" % lot)
		print("%s: half-extents %s to %s m, volume %.3f to %.3f L" % [lot,lowest,highest,small*1000.0,large*1000.0])
	for pair in [["dew","apricot"],["apricot","violet"],["dew","violet"]]:
		check(_silhouette_distance(per_lot[pair[0]],per_lot[pair[1]]) > .045, "different family silhouettes, not recolor: "+str(pair))
	times.sort()
	print("Rough V1 matrix: %d specimens, max %d triangles, generation p50 %.3f ms and p95 %.3f ms" %
		[count,max_triangles,times[times.size()/2],times[int(times.size()*.95)]])
	print("Rough V1: %d/%d verified" % [checks-failures,checks])
	quit(1 if failures else 0)

func _verify_hull(v: PackedVector3Array, faces: PackedInt32Array, planes: Array[Plane], lot: String, seed: int) -> void:
	var edges := {}
	var direction := {}
	var all_triangles := true
	var supports := true
	for i in range(0,faces.size(),3):
		var a := faces[i]
		var b := faces[i+1]
		var c := faces[i+2]
		var pa := v[a]
		var pb := v[b]
		var pc := v[c]
		var plane := planes[i/3]
		var n := (pc-pa).cross(pb-pa)
		all_triangles = all_triangles and n.length_squared() > 1.0e-13 and n.normalized().dot(plane.normal) > .999
		for p: Vector3 in v:
			if plane.distance_to(p) > .000007:
				supports = false
		for e: Vector2i in [Vector2i(a,b),Vector2i(b,c),Vector2i(c,a)]:
			var id := Vector2i(mini(e.x,e.y),maxi(e.x,e.y))
			edges[id] = int(edges.get(id,0))+1
			direction[id] = int(direction.get(id,0)) + (1 if e.x < e.y else -1)
	var sealed := true
	for id in edges:
		sealed = sealed and edges[id] == 2 and direction[id] == 0
	check(all_triangles and sealed and supports, "watertight, oriented, nondegenerate and convex %s/%d" % [lot,seed])

func _silhouette_distance(a: Dictionary, b: Dictionary) -> float:
	var difference := 0.0
	for ray: Vector3 in RAYS:
		var direction := ray.normalized()
		var max_a := -INF
		var max_b := -INF
		for p: Vector3 in a.vertices:
			max_a = maxf(max_a, (p/a.extent).dot(direction))
		for p: Vector3 in b.vertices:
			max_b = maxf(max_b, (p/b.extent).dot(direction))
		difference = maxf(difference,absf(max_a-max_b))
	return difference
