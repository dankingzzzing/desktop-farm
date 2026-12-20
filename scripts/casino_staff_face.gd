extends RefCounted
## The dark eyes and their bead highlights are part of the existing single
## crown surface. UV2 marks the pivot only while authoring; it is removed
## before upload. Spectacles, props, faces and the rest of the crest stay put.

# Different species keep their two-eyed face even when the material and crown
# are reused by other instances. Work-glance direction follows the role's hand.
const LEFT_WORK := ["cashier","tea_server","usher","steward"]
const BLINK := 0
const WORK := 1
const WELCOME := 2

static func finish_eyes(original: ArrayMesh, role: String) -> ArrayMesh:
	var arrays:=original.surface_get_arrays(0)
	var coords:PackedVector2Array=arrays[Mesh.ARRAY_TEX_UV2]
	var points:PackedVector3Array=arrays[Mesh.ARRAY_VERTEX]
	var norms:PackedVector3Array=arrays[Mesh.ARRAY_NORMAL]
	arrays[Mesh.ARRAY_TEX_UV2]=null
	# No tangent-space textures on this vertex-coloured crest.
	arrays[Mesh.ARRAY_TANGENT]=null
	var targets:Array[Array]=[]
	var side:=1. if role in LEFT_WORK else -1.
	# These are work personalities, never a smile tied to the result.
	var librarian:=role in ["mechanic","curator"]
	var welcoming:=role in ["cashier","tea_server","usher"]
	var formal:=role in ["croupier","steward"]
	var welcome_height:=1.23 if formal else (.52 if welcoming else .72)
	var welcome_curve:=.001 if formal else (.006 if welcoming else .004)

	for pose in 3:
		var shape:Array=[]
		shape.resize(Mesh.ARRAY_MAX)
		var moved:=points.duplicate()
		var turned:=norms.duplicate()
		for i in points.size():
			var anchor:=coords[i]
			if anchor.is_zero_approx():continue
			var d:=Vector2(points[i].x-anchor.x,points[i].y-anchor.y)
			var normal:=norms[i]
			match pose:
				BLINK:
					# Flatten the visible bead around its own local eye, not the
					# cheeks/crown; keep a narrow legible lash arc and its highlight.
					moved[i].y=anchor.y+d.y*.10-.003+(.002*(1.-clampf(absf(d.x)/.020,0.,1.)))
					turned[i]=Vector3(normal.x,normal.y/.10,normal.z).normalized()
				WORK:
					moved[i].x+=side*.010
					moved[i].y-=.006
					if librarian and signf(anchor.x)==side:
						moved[i].y-=d.y*.29
						turned[i]=Vector3(normal.x,normal.y/.71,normal.z).normalized()
				WELCOME:
					# Soft, slightly curved lids, never a big painted-on grin.
					moved[i].x+=d.x*.10
					moved[i].y=anchor.y+.004+d.y*welcome_height+welcome_curve*(1.-clampf(absf(d.x)/.021,0.,1.))
					turned[i]=Vector3(normal.x/1.10,normal.y/welcome_height,normal.z).normalized()
		shape[Mesh.ARRAY_VERTEX]=moved
		shape[Mesh.ARRAY_NORMAL]=turned
		targets.append(shape)
	var mesh:=ArrayMesh.new()
	mesh.blend_shape_mode=Mesh.BLEND_SHAPE_MODE_NORMALIZED
	for name:StringName in [&"LidClose",&"TaskGlance",&"Acknowledge"]:
		mesh.add_blend_shape(name)
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,arrays,targets)
	mesh.surface_set_material(0,original.surface_get_material(0))
	return mesh

static func sample(crest: MeshInstance3D, phase: float, period: float, seed_value: int, acknowledgement: float, still:bool=false) -> void:
	if crest==null or crest.get_blend_shape_count()!=3:return
	if still:
		for i in 3:crest.set_blend_shape_value(i,0.)
		return
	var close:=0.
	var toward_task:=0.
	var respond:=0.
	# Perform one brief unsynchronised blink in the existing work cycle;
	# absolute time is independent of money, random results, and user input.
	var seconds:=fposmod(phase*period+float(posmod(seed_value,41))*.137,period)
	close=smoothstep(.0,.055,seconds)*(1.-smoothstep(.080,.185,seconds))
	respond=clampf(acknowledgement,0.,1.)*(1.-close)
	var task:=fposmod(phase+float(posmod(seed_value,7))*.041,1.)
	toward_task=smoothstep(.06,.19,task)*(1.-smoothstep(.49,.68,task))*(1.-close-respond)
	if not is_equal_approx(crest.get_blend_shape_value(BLINK),close):crest.set_blend_shape_value(BLINK,close)
	if not is_equal_approx(crest.get_blend_shape_value(WORK),toward_task):crest.set_blend_shape_value(WORK,toward_task)
	if not is_equal_approx(crest.get_blend_shape_value(WELCOME),respond):crest.set_blend_shape_value(WELCOME,respond)
