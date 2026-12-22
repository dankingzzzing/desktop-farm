extends RefCounted
## Orthographic exit-distance sampler for a single machined facet. It is purely
## optical: never modifies a solid, certificate, recovery value or save.
const CELL:=.026
var normal:Vector3
var along:Vector3
var across:Vector3
var bins:Dictionary={}
var cache:Dictionary={}
func setup(piece:Dictionary,n:Vector3)->void:
 normal=n
 along=n.cross(Vector3.UP if absf(n.y)<.90 else Vector3.RIGHT).normalized()
 across=n.cross(along).normalized()
 var ix:PackedInt32Array=piece.indices
 var verts:PackedVector3Array=piece.vertices
 for i in range(0,ix.size(),3):
  var a:=verts[ix[i]];var b:=verts[ix[i+1]];var c:=verts[ix[i+2]]
  if (c-a).cross(b-a).dot(n)>=-1e-12:continue
  var a2:=Vector2(a.dot(along),a.dot(across));var b2:=Vector2(b.dot(along),b.dot(across));var c2:=Vector2(c.dot(along),c.dot(across))
  var e:=b2-a2;var f:=c2-a2
  var det:=e.cross(f)
  if absf(det)<1e-12:continue
  var z:=a.dot(n)
  var tri:=[a2,e,f,1./det,z,b.dot(n)-z,c.dot(n)-z]
  var lo:=Vector2i((a2.min(b2).min(c2)/CELL).floor());var hi:=Vector2i((a2.max(b2).max(c2)/CELL).floor())
  for x in range(lo.x,hi.x+1):
   for y in range(lo.y,hi.y+1):
    var key:=Vector2i(x,y)
    if not bins.has(key):bins[key]=[]
    bins[key].append(tri)
func measure(p:Vector3)->float:
 if cache.has(p):return cache[p]
 var uv:=Vector2(p.dot(along),p.dot(across))
 var z:=p.dot(normal);var best:=INF
 for tri:Array in bins.get(Vector2i((uv/CELL).floor()),[]):
  var q:Vector2=uv-tri[0];var u:float=q.cross(tri[2])*tri[3];var v:float=(tri[1] as Vector2).cross(q)*tri[3]
  if u<-.00002 or v<-.00002 or u+v>1.00002:continue
  var t:float=z-(tri[4]+u*tri[5]+v*tri[6])
  if t>=-.000001:best=minf(best,maxf(0.,t))
 var result:=best if is_finite(best) else 0.
 cache[p]=result
 return result
