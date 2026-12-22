extends SceneTree
## Geometry of the teaching specimens, independently of the main farm.
const Samples := preload("res://scripts/lapidary_optical_samples.gd")
var checks := 0
var failed := 0

func check(ok: bool, label: String) -> void:
	checks += 1
	if not ok:
		failed += 1
		push_error(label)

func _initialize() -> void:
	call_deferred("_run")

func _run() -> void:
	var started := Time.get_ticks_usec()
	var total := 0
	for kind in 6:
		var rock := Samples.node(kind,205405+kind)
		var box := Samples.bounds(rock)
		check(absf(box.position.y)<.00001 and box.size.x>.17 and box.size.x<.34
			and box.size.y>.13 and box.size.y<.26 and box.size.z>.08 and box.size.z<.27,
			"physical station envelope and actual contact y=0 kind %d: %s" % [kind,box])
		var outer := PackedVector3Array()
		var quartz := PackedVector3Array()
		var before_meshes := {}
		var before_mats := {}
		var facets := 0
		for part: MeshInstance3D in rock.get_children():
			var f := part.mesh.get_faces()
			before_meshes[part.name] = part.mesh
			before_mats[part.name] = part.material_override
			facets += f.size()/3
			if part.name == "CrystalCluster":
				check(_closed(f) and _components(f).size() == 7,"seven separate watertight prism crystals")
			elif part.name == "IndependentRutile":
				quartz = f
				var needles := _components(f)
				check(_closed(f) and needles.size() == 7,"seven separate watertight rutile inclusions")
				for i in range(0,f.size(),3):
					if is_equal_approx(f[i].z,.075) and is_equal_approx(f[i+1].z,.075) and is_equal_approx(f[i+2].z,.075):
						outer.append(f[i])
						outer.append(f[i+1])
						outer.append(f[i+2])
			else:
				outer.append_array(f)
		check(_closed(outer),"outer host closed, degenerate-free and oriented kind "+str(kind))
		check(facets>40 and facets<=340,"bounded real triangle count %d: %d" % [kind,facets])
		total += facets
		if not quartz.is_empty():
			var exposed := 0
			var enclosed := 0
			var valid := true
			for piece in _components(quartz):
				var touches := false
				for vertex: Vector3 in piece:
					if is_equal_approx(vertex.z,.075):
						touches = true
					elif not _inside(outer,vertex):
						valid = false
				if touches:
					exposed += 1
				else:
					enclosed += 1
			check(exposed == 3 and enclosed == 4 and valid,"three actual surface openings and four wholly enclosed needles without sticking out")
			var window: MeshInstance3D = rock.get_node("OpticalSurface")
			var transparent := window.material_override
			Samples.set_quartz_opaque(rock,true)
			check(window.material_override != transparent and window.mesh == before_meshes[window.name],
				"quartz fallback changes only material")
			Samples.set_quartz_opaque(rock,false)
		Samples.apply_lighting(rock,true)
		var deliberate_lighting := true
		for part: MeshInstance3D in rock.get_children():
			deliberate_lighting = deliberate_lighting and part.mesh == before_meshes[part.name]
			deliberate_lighting = deliberate_lighting and ((part.material_override == before_mats[part.name]) == (part.name == "IndependentRutile"))
		check(deliberate_lighting and Samples.bounds(rock) == box,"front/back comparison keeps pose and mesh kind "+str(kind))
		print("Specimen %d: %d triangles, %s meters, %d draws" % [kind,facets,box.size,rock.get_child_count()])
		rock.free()
	print("J2 shapes: %d/%d verified, six specimens and %d triangles; wall %.2f ms, no render" %
		[checks-failed,checks,total,float(Time.get_ticks_usec()-started)/1000.0])
	quit(1 if failed else 0)

func _point(v: Vector3) -> Vector3i:
	return Vector3i(roundi(v.x*100000),roundi(v.y*100000),roundi(v.z*100000))

func _edge(a: Vector3i, b: Vector3i) -> String:
	return "%d,%d,%d|%d,%d,%d" % [a.x,a.y,a.z,b.x,b.y,b.z]

func _closed(faces: PackedVector3Array) -> bool:
	if faces.is_empty():
		return false
	var tally := {}
	for i in range(0,faces.size(),3):
		if (faces[i+1]-faces[i]).cross(faces[i+2]-faces[i]).length_squared() < 1.e-15:
			return false
		for j in 3:
			var key := _edge(_point(faces[i+j]),_point(faces[i+(j+1)%3]))
			tally[key] = int(tally.get(key,0))+1
			if tally[key] > 1:
				return false
	for i in range(0,faces.size(),3):
		for j in 3:
			var key := _edge(_point(faces[i+(j+1)%3]),_point(faces[i+j]))
			if not tally.has(key):
				return false
	return true

func _components(faces: PackedVector3Array) -> Array:
	var map := {}
	for i in range(0,faces.size(),3):
		for j in 3:
			var id := _point(faces[i+j])
			if not map.has(id):
				map[id] = []
			map[id].append(i)
	var parts := []
	var visited := {}
	for i in range(0,faces.size(),3):
		if visited.has(i):
			continue
		var body := []
		var pending := [i]
		while not pending.is_empty():
			var next: int = pending.pop_back()
			if visited.has(next):
				continue
			visited[next] = true
			for j in 3:
				body.append(faces[next+j])
				pending.append_array(map[_point(faces[next+j])])
		parts.append(body)
	return parts

func _inside(faces: PackedVector3Array, p: Vector3) -> bool:
	var hits: Array[Vector3] = []
	var direction := Vector3(1,.371,.281).normalized()
	for i in range(0,faces.size(),3):
		var result: Variant = Geometry3D.ray_intersects_triangle(p,direction,faces[i],faces[i+1],faces[i+2])
		if result is Vector3:
			var duplicate := false
			for hit in hits:
				if hit.distance_squared_to(result)<1.e-10:
					duplicate = true
			if not duplicate:
				hits.append(result)
	return hits.size()%2 == 1
