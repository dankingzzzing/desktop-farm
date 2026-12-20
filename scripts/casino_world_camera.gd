extends RefCounted
## Optional first-person table framing. This helper never moves the Visitor,
## starts a wager, captures input, starts a tween, or changes the camera lens.
## The caller snapshots view.transform and owns all interaction/restore paths.

const LOOKS := [
	[Vector3(-.02,1.19,.07),Vector3(6.50,1.38,-3.07)],
	[Vector3(.00,1.20,.10),Vector3(6.50,1.33,-2.97)],
	[Vector3(-.23,1.40,.02),Vector3(6.50,1.36,-2.96)],
]
const LOOK_EYE_HEIGHT := [
	[1.83,1.78], # dice / inclined pegboard
	[1.83,1.81], # card register / teacups
	[1.86,1.80], # roulette rim / stepped race lanes
]
const MAX_EYE_LIFT := .55
const SOLID_MASK := 1

## Returns {transform, focus, eye_lift} or {} if there is no safe view from here.
## `composition_uv` is in fractions of the visible viewport (not HUD coordinates).
## A cold click can pin the original world-space contact under the reticle.
## No camera motion or snap occurs unless the caller accepts this proposal.
static func plan(view: Camera3D, floor_id: int, station: String,
	composition_uv := Vector2(.50,.50), stand_tall := false, contact := Vector3.INF) -> Dictionary:
	if view == null or not view.is_inside_tree() or view.projection != Camera3D.PROJECTION_PERSPECTIVE:
		return {}
	if floor_id < 1 or floor_id > LOOKS.size() or station not in ["table","secondary"]:
		return {}
	var person := view.get_parent() as Node3D
	if person == null:
		return {}
	var lane := int(station == "secondary")
	var focus: Vector3 = LOOKS[floor_id-1][lane]
	var eye := view.global_position
	var flat_distance := Vector2(eye.x-focus.x, eye.z-focus.z).length()
	# Do not aim through the prop when inside its bounds, or rotate the visitor
	# to a distant table they have not walked close to. Interaction itself is
	# still decided by the visit controller, independently from this helper.
	if flat_distance < .48 or flat_distance > 3.0:
		return {}
	var space := view.get_world_3d().direct_space_state
	var excluded: Array[RID] = []
	if person is CollisionObject3D:
		excluded.append(person.get_rid())
	var lift := 0.
	if stand_tall:
		lift = clampf(person.global_position.y + float(LOOK_EYE_HEIGHT[floor_id-1][lane]) - eye.y,
			0., MAX_EYE_LIFT)
		if lift > .002 and not _clear_eye_lift(view, space, eye, lift, excluded):
			lift = 0.
	eye.y += lift
	if contact.is_finite():
		focus = contact
	var occlusion := PhysicsRayQueryParameters3D.create(eye,focus,SOLID_MASK,excluded)
	occlusion.hit_from_inside = true
	if not space.intersect_ray(occlusion).is_empty():
		return {}
	var viewport := view.get_viewport().get_visible_rect()
	if viewport.size.x < 1. or viewport.size.y < 1.:
		return {}
	var uv := composition_uv.clamp(Vector2(.24,.27),Vector2(.76,.73))
	var sightline := view.project_local_ray_normal(viewport.position+viewport.size*uv)
	var world_basis := upright_aim((focus-eye).normalized(),sightline)
	var posed := Transform3D(world_basis,eye)
	return {"transform":person.global_transform.affine_inverse()*posed,"focus":focus,"eye_lift":lift}

static func _clear_eye_lift(view: Camera3D,space: PhysicsDirectSpaceState3D,eye: Vector3,
	lift: float,excluded: Array[RID]) -> bool:
	# A near-plane enclosing sphere prevents lifting through scenery above the
	# top of the walking capsule. Sweep at exactly the old horizontal position.
	var frame := view.get_viewport().get_visible_rect()
	var corner := view.project_local_ray_normal(frame.end)
	var bubble := SphereShape3D.new()
	bubble.radius = maxf(.10,view.near/maxf(absf(corner.z),.1)+.015)
	var test := PhysicsShapeQueryParameters3D.new()
	test.shape = bubble
	test.exclude = excluded
	test.collision_mask = SOLID_MASK
	test.transform = Transform3D(Basis.IDENTITY,eye)
	if not space.intersect_shape(test,1).is_empty():
		return false
	test.motion = Vector3.UP*lift
	var sweep := space.cast_motion(test)
	return sweep.size() == 2 and sweep[0] >= .998

static func upright_aim(direction: Vector3, ray: Vector3) -> Basis:
	# Solve the off-centre camera ray directly. Rotating about X then Y keeps
	# the room horizon level, unlike aligning two camera bases by quaternion.
	var max_y := maxf(Vector2(ray.y,ray.z).length(),.01)
	var pitch := asin(clampf(direction.y/max_y,-1.,1.))-atan2(ray.y,-ray.z)
	var pitched := ray.rotated(Vector3.RIGHT,pitch)
	var yaw := atan2(-direction.x,-direction.z)-atan2(-pitched.x,-pitched.z)
	return Basis(Vector3.UP,yaw)*Basis(Vector3.RIGHT,pitch)
