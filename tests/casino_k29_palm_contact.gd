extends SceneTree
## A visible socket is not contact. Intersect real hand triangle edges with the
## rendered prop in animated world space, including rest, work and handover.
const Staff := preload("res://scripts/casino_staff.gd")
var checks := 0
var failures := 0

func _initialize() -> void:
	call_deferred("_test")

func check(ok: bool, label: String) -> void:
	checks += 1
	if not ok:
		failures += 1
		print("PALM_FAIL ", label)

func _test() -> void:
	for level in range(1,4):
		var staff := Staff.new().build(level)
		root.add_child(staff)
		for worker in staff.get_children():
			var role := String(worker.get_meta("role"))
			var left := worker.get_node("MotionLeft/TaskPalm") as MeshInstance3D
			var right := worker.get_node("MotionRight/TaskPalm") as MeshInstance3D
			var hand := left if role in Staff.LEFT_ROLES else right
			var tool := worker.get_node("WorkProp_"+role) as MeshInstance3D
			var motion := worker.get_node("RoleMotion")
			var bvh := TriangleMesh.new()
			check(bvh.create_from_faces(tool.mesh.get_faces()),role+" prop BVH")
			check(left.mesh.get_surface_count()==1 and right.mesh.get_surface_count()==1 and hand.mesh!=null,role+" two single-surface palms")
			check(left.get_aabb().size.x>=.10 and right.get_aabb().size.x>=.10 and left.get_aabb().size.z>=.08 and right.get_aabb().size.z>=.08,role+" palms have volume in both axes")
			for palm: MeshInstance3D in [left,right]:
				var arm := palm.get_parent().get_node("CreasedTendril") as MeshInstance3D
				var wrist := TriangleMesh.new()
				wrist.create_from_faces(arm.mesh.get_faces())
				check(touches(arm.global_transform.affine_inverse()*palm.global_transform,palm.mesh.get_faces(),wrist),role+" wrist tissue joins "+palm.get_parent().name)
			var forearm := hand.get_parent().get_node("CreasedTendril") as MeshInstance3D
			var forearm_bvh := TriangleMesh.new()
			if role=="cashier":forearm_bvh.create_from_faces(forearm.mesh.get_faces())
			var faces := hand.mesh.get_faces()
			for sample in 32:
				motion.advance_pose(.27)
				if sample==17:motion.cue()
				if sample==24 and role=="cashier":motion.service_completed("membership")
				staff._process(0.)
				check(touches(tool.global_transform.affine_inverse()*hand.global_transform,faces,bvh),"%s at sample %d"%[role,sample])
				if role=="cashier":
					check(touches(forearm.global_transform.affine_inverse()*hand.global_transform,faces,forearm_bvh),"cashier wrist joined at sample %d"%sample)
					var protrusion := max_page_height(tool.global_transform.affine_inverse()*hand.global_transform,faces)
					check(protrusion<.0125,"cashier page free of fingers at sample %d (height %.4f)"%[sample,protrusion])
		staff.free()
	print("CASINO_PALM_CONTACT_RESULT ",checks-failures,"/",checks)
	quit(0 if failures==0 else 1)

func touches(rel: Transform3D, faces: PackedVector3Array, target: TriangleMesh) -> bool:
	var v := rel*faces
	for i in range(0,v.size(),3):
		for j in 3:
			if not target.intersect_segment(v[i+j],v[i+(j+1)%3]).is_empty():
				return true
	return false


# The two leaves slope independently. Interior page tops are 13.5 mm
# above the local cover centre: allow contact below but no visible poke-through.
func max_page_height(rel: Transform3D, faces: PackedVector3Array) -> float:
	var tilt := Basis(Vector3.RIGHT,deg_to_rad(44.))
	var value := -INF
	for side: float in [-1.,1.]:
		var leaf := tilt*Basis(Vector3.FORWARD,-side*.11)
		var centre := Vector3(0,.045,.022)+tilt*Vector3(side*.067,0,0)
		var local := Transform3D(leaf,centre).affine_inverse()*rel*faces
		for p in local:
			if absf(p.x)<.065 and absf(p.z)<.083:
				value = maxf(value,p.y)
	return value
