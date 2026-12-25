extends RefCounted
## A small cast lid conforms to the *rendered* terrain triangles, including
## a translated field foundation. No physics body, displacement, or depth
## override. Its surface is clipped at real terrain triangle boundaries.
const RADIUS:=.110
const CROWN:=.009
const CACHE_KEY:="j17_junction_ground_triangles"
const EPS:=.000001

static func _bounds(a:Vector2,b:Vector2,c:Vector2)->Rect2:
 var lo:=a.min(b).min(c);var hi:=a.max(b).max(c)
 return Rect2(lo,hi-lo).grow(EPS)

static func _points(world:Node3D,center:Vector2)->Array:
 if not world.has_method("walk_height_at"):return []
 var meshes:Array[MeshInstance3D]=[]
 # Only actual visible terrain surfaces, never detail objects or test probes.
 for name:String in ["CompactFarmGround","FieldExtensionGround","WildsGround","DesktopBank"]:
  var n:=world.ground_root.get_node_or_null(name) as MeshInstance3D
  if is_instance_valid(n):meshes.append(n)
 if is_instance_valid(world.background_land):meshes.append(world.background_land)
 for id:String in world.buildings.sites:
  var n:MeshInstance3D=world.buildings.sites[id].get("foundation")
  if is_instance_valid(n):meshes.append(n)
 var block:=Vector2(floorf(center.x),floorf(center.y))
 var bucket:=Rect2(block-Vector2.ONE*.13,Vector2.ONE*1.26)
 var scope:=Rect2(center-Vector2.ONE*(RADIUS+.002),Vector2.ONE*(RADIUS+.002)*2.)
 var cache:Dictionary=world.get_meta(CACHE_KEY,{})
 if cache.size()>128:cache.clear()
 var result:Array=[]
 for n:MeshInstance3D in meshes:
  if not n.is_visible_in_tree() or n.mesh==null:continue
  var box:AABB=n.global_transform*n.mesh.get_aabb()
  if not Rect2(Vector2(box.position.x,box.position.z),Vector2(box.size.x,box.size.z)).grow(EPS).intersects(scope):continue
  var key:=[n.get_instance_id(),n.mesh.get_rid(),n.global_transform,block]
  if not cache.has(key):
   var rows:Array=[]
   for s:int in n.mesh.get_surface_count():
    if n.mesh.surface_get_primitive_type(s)!=Mesh.PRIMITIVE_TRIANGLES:continue
    var arrays:=n.mesh.surface_get_arrays(s)
    var v:PackedVector3Array=arrays[Mesh.ARRAY_VERTEX]
    var index:PackedInt32Array=arrays[Mesh.ARRAY_INDEX] if arrays[Mesh.ARRAY_INDEX]!=null else PackedInt32Array()
    var count:=index.size() if not index.is_empty() else v.size()
    var tx:=n.global_transform
    for i:int in range(0,count-2,3):
     var a:Vector3=tx*v[index[i] if not index.is_empty() else i]
     var b:Vector3=tx*v[index[i+1] if not index.is_empty() else i+1]
     var c:Vector3=tx*v[index[i+2] if not index.is_empty() else i+2]
     var p:=Vector2(a.x,a.z);var q:=Vector2(b.x,b.z);var r:=Vector2(c.x,c.z)
     var rect:=_bounds(p,q,r)
     if not rect.intersects(bucket):continue
     var area:float=(q-p).cross(r-p)
     if absf(area)<1e-10:continue
     var hx:=((b.y-a.y)*(r.y-p.y)-(c.y-a.y)*(q.y-p.y))/area
     var hz:=((q.x-p.x)*(c.y-a.y)-(r.x-p.x)*(b.y-a.y))/area
     rows.append({"xz":PackedVector2Array([p,q,r]),"plane":Vector3(hx,hz,a.y-hx*p.x-hz*p.y),"bounds":rect})
   cache[key]=rows
  for face:Dictionary in cache[key]:
   if face.bounds.intersects(scope):result.append(face)
 world.set_meta(CACHE_KEY,cache)
 return result

static func _height(plane:Vector3,p:Vector2)->float:
 return plane.x*p.x+plane.y*p.y+plane.z

static func _inside(face:Dictionary,p:Vector2)->bool:
 var v:PackedVector2Array=face.xz
 var d:float=(v[1]-v[0]).cross(v[2]-v[0])
 var u:float=(p-v[0]).cross(v[2]-v[0])/d
 var w:float=(v[1]-v[0]).cross(p-v[0])/d
 return u>=-EPS and w>=-EPS and u+w<=1.+EPS

static func height_at(faces:Array,point:Vector2)->float:
 var h:=-INF
 for face:Dictionary in faces:
  if _inside(face,point):h=maxf(h,_height(face.plane,point))
 return h

static func _centroid(poly:PackedVector2Array)->Vector2:
 var p:=Vector2.ZERO
 for pt:Vector2 in poly:p+=pt
 return p/maxi(1,poly.size())

# Split a convex polygon on a line p.x*line.x+p.y*line.y+line.z=0.
static func _split(poly:PackedVector2Array,line:Vector3)->Array:
 var pos:=PackedVector2Array();var neg:=PackedVector2Array()
 for i:int in poly.size():
  var a:Vector2=poly[i];var b:Vector2=poly[(i+1)%poly.size()]
  var da:=_height(line,a);var db:=_height(line,b)
  if da>=-EPS:pos.append(a)
  if da<=EPS:neg.append(a)
  if (da>EPS and db<-EPS) or (da<-EPS and db>EPS):
   var cross:=a.lerp(b,da/(da-db))
   pos.append(cross);neg.append(cross)
 if pos.size()<3 or neg.size()<3:return [poly]
 # Don't duplicate a polygon when its entire area lies on the line.
 if pos==poly and neg==poly:return [poly]
 return [pos,neg]

static func _slice_all(polys:Array,line:Vector3)->Array:
 if absf(line.x)+absf(line.y)<1e-12:return polys
 var next:Array=[]
 for p:PackedVector2Array in polys:next.append_array(_split(p,line))
 return next

static func _patch(st:SurfaceTool,actor:Node3D,faces:Array,poly:PackedVector2Array,lift:float)->int:
 # Split on actual ground edges. Each cell is wholly on one surface triangle
 # or overlapping ones; split on their plane crossings, choose the highest.
 var pieces:Array=[poly]
 for face:Dictionary in faces:
  var v:PackedVector2Array=face.xz
  for j:int in 3:
   var a:=v[j];var b:=v[(j+1)%3];var d:=b-a
   pieces=_slice_all(pieces,Vector3(-d.y,d.x,d.y*a.x-d.x*a.y))
 var count:=0
 for cell:PackedVector2Array in pieces:
  var mid:=_centroid(cell)
  var candidates:Array=[]
  for f:Dictionary in faces:
   if _inside(f,mid):candidates.append(f)
  if candidates.is_empty():continue
  var parts:Array=[cell]
  for i:int in candidates.size():
   for j:int in range(i+1,candidates.size()):
    parts=_slice_all(parts,Vector3(candidates[i].plane)-Vector3(candidates[j].plane))
  for fragment:PackedVector2Array in parts:
   var here:=_centroid(fragment)
   var best:float=-INF
   var plane:=Vector3.ZERO
   for f:Dictionary in candidates:
    var y:=_height(f.plane,here)
    if y>best:best=y;plane=f.plane
   for i:int in range(1,fragment.size()-1):
    var a:=fragment[0];var b:=fragment[i];var c:=fragment[i+1]
    var signed:float=(b-a).cross(c-a)
    if absf(signed)<1e-12:continue
    if signed<0.:var swap:=b;b=c;c=swap
    var va:=actor.to_local(Vector3(a.x,_height(plane,a)+lift,a.y))
    var vb:=actor.to_local(Vector3(b.x,_height(plane,b)+lift,b.y))
    var vc:=actor.to_local(Vector3(c.x,_height(plane,c)+lift,c.y))
    var normal:=(vc-va).cross(vb-va).normalized()
    for point:Vector3 in [va,vb,vc]:st.set_normal(normal);st.add_vertex(point)
    count+=3
 return count

static func _disc(center:Vector2,radius:float,sides:int)->PackedVector2Array:
 var p:=PackedVector2Array()
 for i:int in sides:p.append(center+Vector2.from_angle(TAU*i/sides)*radius)
 return p

static func install(kit:RefCounted,actor:Node3D,world:Node3D,at:Vector3,center:Vector3,ports:Array[Vector2i])->Dictionary:
 var cp:=Vector2(center.x,center.z)
 var faces:=_points(world,cp)
 var grade:=height_at(faces,cp)
 if not is_finite(grade) or actor.to_global(at).y>=grade+.010:return {}
 var rim:=SurfaceTool.new();rim.begin(Mesh.PRIMITIVE_TRIANGLES)
 var surface:=SurfaceTool.new();surface.begin(Mesh.PRIMITIVE_TRIANGLES)
 var marks:=SurfaceTool.new();marks.begin(Mesh.PRIMITIVE_TRIANGLES)
 var outline:=_disc(cp,RADIUS,16)
 var n:=_patch(rim,actor,faces,outline,.004)
 var m:=_patch(surface,actor,faces,_disc(cp,.096,16),.006)
 var k:=_patch(marks,actor,faces,_disc(cp,.026,10),CROWN)
 for step:Vector2i in ports:
  var d:=Vector2(step);var t:=Vector2(-d.y,d.x)*.006
  k+=_patch(marks,actor,faces,PackedVector2Array([cp+d*.021-t,cp+d*.083-t,cp+d*.083+t,cp+d*.021+t]),CROWN)
 if n<3 or m<3 or k<3:return {}
 # Sink the small peripheral skirt into the same ground. Top cap is already
 # exact at all terrain edges; there is no visible hovering disk.
 for i:int in outline.size():
  var a:=outline[i];var b:=outline[(i+1)%outline.size()]
  var ay:=height_at(faces,a);var by:=height_at(faces,b)
  if not is_finite(ay) or not is_finite(by):continue
  var top_a:=actor.to_local(Vector3(a.x,ay+.004,a.y));var top_b:=actor.to_local(Vector3(b.x,by+.004,b.y))
  var bottom_a:=actor.to_local(Vector3(a.x,ay-.005,a.y));var bottom_b:=actor.to_local(Vector3(b.x,by-.005,b.y))
  var normal:=Vector3((a.x+b.x)*.5-cp.x,0,(a.y+b.y)*.5-cp.y).normalized()
  for point:Vector3 in [top_a,bottom_a,top_b,top_b,bottom_a,bottom_b]:rim.set_normal(normal);rim.add_vertex(point)
 kit.add(rim.commit(),Transform3D.IDENTITY,"JunctionInspectionCover",Color("546157"))
 kit.add(surface.commit(),Transform3D.IDENTITY,"JunctionInspectionLid",Color("738075"))
 kit.add(marks.commit(),Transform3D.IDENTITY,"JunctionCoverMarks",Color("4e5b52"))
 return {"ports":ports.duplicate(),"center":actor.to_local(Vector3(cp.x,grade,cp.y)),"crown":CROWN,"terrain_faces":faces.size(),"mode":"rendered_terrain"}
