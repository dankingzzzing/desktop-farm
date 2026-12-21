extends RefCounted
## Render a real free-cut piece without changing its stone coordinates or
## owning any construction state. FieldV1 samples the intact stone's depth.
const Rough = preload("res://scripts/lapidary_rough_v1.gd")
const Field = preload("res://scripts/lapidary_mineral_field_v1.gd")
const SURFACE_NAMES := ["OriginalRind","SawnSection"]
const CUT_DEPTH_STEP_M := .065
const MAX_CUT_SUBDIVISION := 3

static func _depth(profile:Dictionary,points:Dictionary,p:Vector3)->float:
 if not points.has(p):
  points[p]=maxf(0.,Rough.depth(profile,p))
 return float(points[p])

static func _face(st:SurfaceTool,a:Vector3,b:Vector3,c:Vector3,normal:Vector3,
 profile:Dictionary,points:Dictionary,section:bool)->void:
 for p:Vector3 in [a,b,c]:
  st.set_normal(normal)
  st.set_uv2(Vector2(_depth(profile,points,p) if section else 0.,0.))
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

## Geometry stays in original stone coordinates. Transform the MeshInstance3D
## for tabletop seating or presentation, never the vertices. Do not override
## the returned surface materials. Call only when a result mesh changes.
static func mesh(piece:Dictionary,seed:int,lot:String)->ArrayMesh:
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
 var profile:=Rough.profile(seed,lot)
 if profile.is_empty():return result
 var out:Array[SurfaceTool]=[]
 for tag in 2:
  var tool:=SurfaceTool.new()
  tool.begin(Mesh.PRIMITIVE_TRIANGLES)
  tool.set_material(Field.material(seed,lot,profile.extent,tag,tag==1))
  out.append(tool)
 var points:Dictionary={}
 var seen:=PackedByteArray([0,0])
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
  var tool:=out[tag]
  seen[tag]=1
  if tag==1:
   var long_edge:=maxf(a.distance_squared_to(b),maxf(b.distance_squared_to(c),c.distance_squared_to(a)))
   var levels:=1
   if long_edge>cut_depth_step_sq:levels=2
   if long_edge>4.*cut_depth_step_sq:levels=MAX_CUT_SUBDIVISION
   _section(tool,a,b,c,normal,profile,points,levels)
  else:
   _face(tool,a,b,c,normal,profile,points,false)
 for tag in 2:
  if seen[tag]==0:continue
  out[tag].index()
  out[tag].commit(result)
  result.surface_set_name(result.get_surface_count()-1,SURFACE_NAMES[tag])
 return result
