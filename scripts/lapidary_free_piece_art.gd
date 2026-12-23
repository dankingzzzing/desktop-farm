extends RefCounted
## Render a real free-cut piece without changing its stone coordinates or
## owning any construction state. FieldV1 samples the intact stone's depth.
const Thickness=preload("res://scripts/lapidary_jade_thickness.gd")
const Jade=preload("res://scripts/lapidary_jade_recipe.gd")
const Rough = preload("res://scripts/lapidary_rough_v1.gd")
const Field = preload("res://scripts/lapidary_mineral_field_v1.gd")
const SURFACE_NAMES := ["OriginalRind","SawnSection","FinishedFacet"]
const FINISH_COPLANAR_M := .000020
const CUT_DEPTH_STEP_M := .065
const MAX_CUT_SUBDIVISION := 3

static func _depth(profile:Dictionary,points:Dictionary,p:Vector3)->float:
 if not points.has(p):
  points[p]=Jade.depth(profile,p) if profile.version>=2 else maxf(0.,Rough.depth(profile,p))
 return float(points[p])

static func _face(st:SurfaceTool,a:Vector3,b:Vector3,c:Vector3,normal:Vector3,
 profile:Dictionary,points:Dictionary,section:bool)->void:
 for p:Vector3 in [a,b,c]:
  if not section and profile.version>=2:
   if not profile.normal_by_vertex.has(p):profile.normal_by_vertex[p]=Jade.normal(profile,p)
   st.set_normal(profile.normal_by_vertex[p])
  else:st.set_normal(normal)
  var through:float=points["optics"].measure(p) if section and points.has("optics") and (points["optics"].normal as Vector3).dot(normal)>.99998 else 0.
  st.set_uv2(Vector2(_depth(profile,points,p) if section else 0.,through))
  st.add_vertex(p)

static func _section(st:SurfaceTool,a:Vector3,b:Vector3,c:Vector3,normal:Vector3,
 profile:Dictionary,points:Dictionary,levels:int)->void:
 # Subdivide inward by centroids, not along an input boundary. No shared
 # edge is ever split or moved, so a cut meets its rind without T-junctions.
 if levels<=0:
  _face(st,a,b,c,normal,profile,points,true)
  return
 var pivot:=(a+b+c)/3.
 _section(st,a,b,pivot,normal,profile,points,levels-1)
 _section(st,b,c,pivot,normal,profile,points,levels-1)
 _section(st,c,a,pivot,normal,profile,points,levels-1)

static func _finish_stage(finish:Dictionary)->int:
 var raw:Variant=finish.get("stage",0)
 if raw is int:return raw if raw>=1 and raw<=3 else 0
 if raw is String:
  match raw:
   "rough","coarse":return 1
   "fine":return 2
   "polish":return 3
 return 0

static func _on_facet(n:Vector3,d:float,front:Vector3,a:Vector3,b:Vector3,c:Vector3)->bool:
 return n.dot(front)>.9999 and absf(n.dot(a)-d)<=FINISH_COPLANAR_M and \
  absf(n.dot(b)-d)<=FINISH_COPLANAR_M and absf(n.dot(c)-d)<=FINISH_COPLANAR_M

static func _finish_material(base:ShaderMaterial,n:Vector3,stage:int)->ShaderMaterial:
 # One stable grinding direction in stone-local coordinates. Never reorient
 # scratches when the camera or presentation fixture moves.
 var reference:=Vector3.RIGHT if absf(n.x)<.75 else Vector3.FORWARD
 var along:=(reference-n*reference.dot(n)).normalized()
 var cross:=n.cross(along).normalized()
 var m:=base.duplicate() as ShaderMaterial
 var psh:Shader=null
 if stage==3:
  if base.shader==preload("res://shaders/lapidary_jade_field_v4.gdshader"):psh=preload("res://shaders/lapidary_jade_polished_v4.gdshader")
  if base.shader==preload("res://shaders/lapidary_jade_field_v5.gdshader"):psh=preload("res://shaders/lapidary_jade_polished_v5.gdshader")
 if psh!=null:
  m.shader=psh
  for prop:Dictionary in base.shader.get_shader_uniform_list():
   var val=base.get_shader_parameter(prop.name)
   if val!=null:m.set_shader_parameter(prop.name,val)
 m.resource_name="Finished stone facet · stage %d" % stage
 m.set_shader_parameter("finish_stage",stage)
 m.set_shader_parameter("finish_along",along)
 m.set_shader_parameter("finish_cross",cross)
 return m

## Geometry stays in original stone coordinates. Transform the MeshInstance3D
## for tabletop seating or presentation, never the vertices. Do not override
## the returned surface materials. Call only when a result mesh changes.
static func mesh(piece:Dictionary,seed:int,lot:String,finish:Dictionary={})->ArrayMesh:
 var result:=ArrayMesh.new()
 var vertices:Variant=piece.get("vertices")
 var indices:Variant=piece.get("indices")
 var surfaces:Variant=piece.get("surfaces")
 if not (vertices is PackedVector3Array and indices is PackedInt32Array and surfaces is PackedInt32Array):
  return result
 if vertices.is_empty() or indices.is_empty() or indices.size()%3!=0 or indices.size()!=surfaces.size()*3:
  return result
 for i:int in indices:
  if i<0 or i>=vertices.size():return result
 for tag:int in surfaces:
  if tag<0 or tag>1:return result
 var version:=int(piece.get("geometry_version",1))
 var profile:=Jade.profile(seed,lot,version) if version>=2 else Rough.profile(seed,lot)
 if profile.is_empty():return result
 var phase:=_finish_stage(finish)
 var direction:Variant=finish.get("normal")
 var offset_parameter:Variant=finish.get("offset_m")
 var facet_normal:=Vector3.ZERO
 var facet_offset:=0.
 if direction is Vector3 and direction.is_finite() and absf(direction.length_squared()-1.)<.0002 \
   and (offset_parameter is float or offset_parameter is int) and is_finite(float(offset_parameter)):
  facet_normal=direction
  facet_offset=float(offset_parameter)
 else:
  phase=0
 var out:Array[SurfaceTool]=[]
 var basic:=Jade.material(profile,1,true) if version>=2 else Field.material(seed,lot,profile.extent,1,true)
 for tag in (3 if phase>0 else 2):
  var tool:=SurfaceTool.new()
  tool.begin(Mesh.PRIMITIVE_TRIANGLES)
  if tag==0:
   tool.set_material(Jade.material(profile,0) if version>=2 else Field.material(seed,lot,profile.extent,0))
  elif tag==1:
   tool.set_material(basic)
  else:
   tool.set_material(_finish_material(basic,facet_normal,phase))
  out.append(tool)
 var points:Dictionary={}
 if version in [4,5] and phase>0:
  var optics:=Thickness.new();optics.setup(piece,facet_normal);points["optics"]=optics
 var seen:=PackedByteArray([0,0,0])
 var cut_depth_step_sq:=CUT_DEPTH_STEP_M*CUT_DEPTH_STEP_M
 for index:int in surfaces.size():
  var offset:int=index*3
  var a:Vector3=vertices[indices[offset]]
  var b:Vector3=vertices[indices[offset+1]]
  var c:Vector3=vertices[indices[offset+2]]
  var front:Vector3=(c-a).cross(b-a)
  if front.length_squared()<=1e-22:continue
  var normal:=front.normalized()
  var tag:int=surfaces[index]
  if tag==1 and phase>0 and _on_facet(facet_normal,facet_offset,normal,a,b,c):tag=2
  var tool:=out[tag]
  seen[tag]=1
  if tag>0:
   var long_edge:=maxf(a.distance_squared_to(b),maxf(b.distance_squared_to(c),c.distance_squared_to(a)))
   var levels:=1
   if long_edge>cut_depth_step_sq:levels=2
   if long_edge>4.*cut_depth_step_sq:levels=MAX_CUT_SUBDIVISION
   _section(tool,a,b,c,normal,profile,points,levels)
  else:
   _face(tool,a,b,c,normal,profile,points,false)
 for tag in out.size():
  if seen[tag]==0:continue
  out[tag].index()
  out[tag].commit(result)
  result.surface_set_name(result.get_surface_count()-1,SURFACE_NAMES[tag])
 return result
