extends RefCounted

# The shared mesh keeps the authored rig and coat. Individual animals only
# animate a single weight, from full fleece (0) to freshly sheared (1).
static var cache: Dictionary={}
var actor: Node3D
var targets: Array[MeshInstance3D]=[]
var _last_amount:=-1.

func setup(a: Node3D) -> void:
 actor=a
 var alpaca: bool=actor.data["type"]=="alpaca"
 for mesh in actor.visual.find_children("*","MeshInstance3D",true,false):
  if not mesh.mesh is ArrayMesh:continue
  var source: ArrayMesh=mesh.mesh
  var key: String="%s:%s"%[source.get_instance_id(),actor.data["type"]]
  if not cache.has(key):cache[key]=_make(source,alpaca)
  mesh.mesh=cache[key];targets.append(mesh)
 tick()

# Smoothstep together with its slope, so the silhouette and the shading
# transition at the same rate along the leg and collar seams.
static func _ramp(start: float,finish: float,value: float) -> Vector2:
 var t:=clampf((value-start)/(finish-start),0.,1.)
 return Vector2(t*t*(3.-2.*t),6.*t*(1.-t)/(finish-start))

func _make(source: ArrayMesh,alpaca: bool) -> ArrayMesh:
 # Use absolute targets: the renderer packs normals as unit directions, so
 # a zero relative normal is not a reliable way to keep a face unchanged.
 var result:=ArrayMesh.new()
 result.blend_shape_mode=Mesh.BLEND_SHAPE_MODE_NORMALIZED
 result.add_blend_shape("FreshlySheared")
 var box:=source.get_aabb()
 var size:=box.size.max(Vector3.ONE*.00001)
 var center:=box.position+size*(Vector3(.5,.29,.40) if alpaca else Vector3(.5,.52,.39))
 var trim:=Vector3(.18,.18 if alpaca else .14,.04)
 for surface in source.get_surface_count():
  var arrays:=source.surface_get_arrays(surface)
  var points: PackedVector3Array=arrays[Mesh.ARRAY_VERTEX]
  var shape:=[];shape.resize(Mesh.ARRAY_MAX)
  var sheared:=points.duplicate()
  var normals:=PackedVector3Array()
  var tangents:=PackedFloat32Array()
  if arrays[Mesh.ARRAY_NORMAL]!=null:normals=arrays[Mesh.ARRAY_NORMAL].duplicate()
  if arrays[Mesh.ARRAY_TANGENT]!=null:tangents=arrays[Mesh.ARRAY_TANGENT].duplicate()
  var coat:=PackedFloat32Array();coat.resize(points.size()*4)
  for i in points.size():
   var p: Vector3=(points[i]-box.position)/size
   # Both are in bind space. Sheep carry the head in front of the chest;
   # alpacas carry it above the back, so a common Z cutoff clips their ears.
   var legs:=_ramp(.14,.26,p.y) if alpaca else _ramp(.23,.39,p.y)
   var collar:=_ramp(.40,.64,p.y) if alpaca else _ramp(.58,.71,p.z)
   var weight:=legs.x*(1.-collar.x)
   coat[4*i]=p.x;coat[4*i+1]=p.y;coat[4*i+2]=p.z;coat[4*i+3]=weight
   if weight==0.:continue
   var offset: Vector3=(center-points[i])*trim
   sheared[i]+=offset*weight
   # Jacobian of P + offset(P) * weight(P) in the mesh's native units.
   var jacobian:=Basis.from_scale(Vector3.ONE-trim*weight)
   jacobian.y+=offset*(legs.y*(1.-collar.x)/size.y)
   if alpaca:jacobian.y-=offset*(legs.x*collar.y/size.y)
   else:jacobian.z-=offset*(legs.x*collar.y/size.z)
   if not normals.is_empty():
    normals[i]=(jacobian.inverse().transposed()*normals[i]).normalized()
   if not tangents.is_empty():
    var j:=i*4
    var tangent: Vector3=(jacobian*Vector3(tangents[j],tangents[j+1],tangents[j+2])).normalized()
    tangents[j]=tangent.x;tangents[j+1]=tangent.y;tangents[j+2]=tangent.z
  shape[Mesh.ARRAY_VERTEX]=sheared
  if not normals.is_empty():shape[Mesh.ARRAY_NORMAL]=normals
  if not tangents.is_empty():shape[Mesh.ARRAY_TANGENT]=tangents
  arrays[Mesh.ARRAY_CUSTOM0]=coat
  var flags:=source.surface_get_format(surface)&Mesh.ARRAY_FLAG_USE_8_BONE_WEIGHTS
  flags|=Mesh.ARRAY_CUSTOM_RGBA_FLOAT<<Mesh.ARRAY_FORMAT_CUSTOM0_SHIFT
  result.add_surface_from_arrays(source.surface_get_primitive_type(surface),arrays,[shape],{},flags)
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
