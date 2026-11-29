extends RefCounted

# One shared relative blend shape changes the actual skinned silhouette. No
# replacement actor, no lost rig, identity, feet or coat seed after shearing.
static var cache: Dictionary={}
var actor: Node3D
var targets: Array[MeshInstance3D]=[]
var _last_amount:=-1.

func setup(a: Node3D) -> void:
 actor=a
 for mesh in actor.visual.find_children("*","MeshInstance3D",true,false):
  if not mesh.mesh is ArrayMesh:continue
  var source: ArrayMesh=mesh.mesh
  var key:=source.get_instance_id()
  if not cache.has(key):cache[key]=_make(source)
  mesh.mesh=cache[key];targets.append(mesh)
 tick()

func _make(source: ArrayMesh) -> ArrayMesh:
 var result:=ArrayMesh.new();result.blend_shape_mode=Mesh.BLEND_SHAPE_MODE_RELATIVE;result.add_blend_shape("FreshlySheared")
 var box:=source.get_aabb()
 for surface in source.get_surface_count():
  var arrays:=source.surface_get_arrays(surface)
  var points: PackedVector3Array=arrays[Mesh.ARRAY_VERTEX]
  var delta:=PackedVector3Array();delta.resize(points.size())
  # In these imported rigs the original longest body axis is Z. Normalised
  # custom coordinates are the same stable bind-pose frame used by coats.
  for i in points.size():
   var p: Vector3=(points[i]-box.position)/box.size.max(Vector3.ONE*.00001)
   var torso: float=smoothstep(.16,.29,p.y)*(1.-smoothstep(.63,.78,p.z))
   var goal:=p
   goal.x=.5+(p.x-.5)*.82
   goal.y=.40+(p.y-.40)*.86
   goal.z=.37+(p.z-.37)*.96
   delta[i]=(goal-p)*box.size*torso
  var blend:=[];blend.resize(Mesh.ARRAY_MAX);blend[Mesh.ARRAY_VERTEX]=delta
  var normals: PackedVector3Array=arrays[Mesh.ARRAY_NORMAL]
  var normal_delta:=PackedVector3Array();normal_delta.resize(normals.size());blend[Mesh.ARRAY_NORMAL]=normal_delta
  if arrays[Mesh.ARRAY_TANGENT]!=null:
   var tangent_delta:=PackedFloat32Array();tangent_delta.resize(arrays[Mesh.ARRAY_TANGENT].size());blend[Mesh.ARRAY_TANGENT]=tangent_delta
  var flags:=source.surface_get_format(surface)&Mesh.ARRAY_FLAG_USE_8_BONE_WEIGHTS
  if arrays[Mesh.ARRAY_CUSTOM0]!=null:flags|=Mesh.ARRAY_CUSTOM_RGB_FLOAT<<Mesh.ARRAY_FORMAT_CUSTOM0_SHIFT
  result.add_surface_from_arrays(source.surface_get_primitive_type(surface),arrays,[blend],{},flags)
  result.surface_set_material(surface,source.surface_get_material(surface))
 result.custom_aabb=box
 return result

func tick() -> void:
 var period: float=Farm.CATALOG[actor.data["type"]]["period"]
 var regrowth:=smoothstep(0.,period,float(actor.data.get("fleece_age",period)))
 if absf(1.-regrowth-_last_amount)<.0001:return
 _last_amount=1.-regrowth
 for mesh in targets:
  mesh.set_blend_shape_value(0,_last_amount)
  mesh.set_instance_shader_parameter("sheared_amount",_last_amount)
