extends RefCounted
## Only occupied arms of a true T, X or orthogonal bend get an inside shoulder.
## A four-vector stores the corner and the signed radius on its two axes.
## The fillet is one quarter-circle tangent to BOTH banks; parallel lanes,
## the curved garden ring, diagonal bridge and truck swept path are untouched.
const MIN_RUN:=.14
const OVERLAP:=.16
const BUCKET:=2.
const HALO:=.65

static func compile(routes:Array,partners:Array=[])->Array:
 var flat:Array=[];var upright:Array=[]
 for group in [routes,partners]:
  var local:=is_same(group,routes)
  for road in group:
   var half:=float(road[1])*.5
   if half>1.1251:continue
   var path:Array=road[0]
   for i in path.size()-1:
    var a:Vector2=path[i];var b:Vector2=path[i+1]
    if absf(a.y-b.y)<.0001 and absf(a.x-b.x)>.10:
     flat.append([a.y,minf(a.x,b.x),maxf(a.x,b.x),half,local])
    elif absf(a.x-b.x)<.0001 and absf(a.y-b.y)>.10:
     upright.append([a.x,minf(a.y,b.y),maxf(a.y,b.y),half,local])
 var by_corner:Dictionary={}
 for h in flat:
  for v in upright:
   if not (h[4] or v[4]):continue
   var p:=Vector2(v[0],h[0])
   if p.x<h[1]-.001 or p.x>h[2]+.001 or p.y<v[1]-.001 or p.y>v[2]+.001:continue
   for sx:float in [-1.,1.]:
    for sz:float in [-1.,1.]:
     var available_x:=float(h[2])-p.x if sx>0. else p.x-float(h[1])
     var available_z:=float(v[2])-p.y if sz>0. else p.y-float(v[1])
     var r:=minf(clampf(minf(h[3],v[3])*.78,.29,.62),minf(available_x-float(v[3]),available_z-float(h[3])))
     # A short entrance still needs a visibly straight usable neck. Reserve
     # five sixths of it instead of letting opposite or neighbouring flares grow together.
     r=minf(r,minf(available_x,available_z)/6.)
     if r<MIN_RUN:continue
     var k:=p+Vector2(sx*float(v[3]),sz*float(h[3]))
     var key:=Vector4i(roundi(k.x*1000.),roundi(k.y*1000.),int(sx),int(sz))
     if not by_corner.has(key) or r>absf(by_corner[key].z):by_corner[key]=Vector4(k.x,k.y,sx*r,sz*r)
 return by_corner.values()

static func area(j:Vector4)->Rect2:
 var p:=Vector2(j.x,j.y)
 var v:=Vector2(j.z,j.w);var a:=p-v.sign()*OVERLAP;var b:=p+v
 return Rect2(a.min(b),(b-a).abs())

static func edge(p:Vector2,j:Vector4)->float:
 var r:=absf(j.z)
 var q:=(p-Vector2(j.x,j.y))*Vector2(signf(j.z),signf(j.w))
 # Past either tangent the existing straight bank is always the nearer
 # boundary. Extending the quarter-circle formula there would produce a
 # second, detached halo of positive near-road distance in open meadow.
 if q.x>r+.000001 or q.y>r+.000001:return INF
 var box:Vector2=(q-Vector2.ONE*(r-OVERLAP)*.5).abs()-Vector2.ONE*(r+OVERLAP)*.5
 var box_d:=box.max(Vector2.ZERO).length()+minf(maxf(box.x,box.y),0.)
 return maxf(box_d,r-q.distance_to(Vector2.ONE*r))

static func intersects(rect:Rect2,j:Vector4)->bool:
 var b:=area(j)
 if not rect.intersects(b):return false
 var overlap:=rect.intersection(b)
 var inward:=Vector2(overlap.position.x if j.z>0. else overlap.end.x,overlap.position.y if j.w>0. else overlap.end.y)
 return edge(inward,j)<=.00001

static func index(pockets:Array)->Dictionary:
 var out:Dictionary={}
 for j:Vector4 in pockets:
  var b:=area(j).grow(HALO)
  var a:=Vector2i((b.position/BUCKET).floor());var z:=Vector2i((b.end/BUCKET).floor())
  for y in range(a.y,z.y+1):
   for x in range(a.x,z.x+1):
    var key:=Vector2i(x,y)
    if not out.has(key):out[key]=[]
    out[key].append(j)
 return out

static func nearby(p:Vector2,d:float,lookup:Dictionary)->float:
 var key:=Vector2i((p/BUCKET).floor())
 if not lookup.has(key):return d
 for j:Vector4 in lookup[key]:d=minf(d,edge(p,j))
 return d
