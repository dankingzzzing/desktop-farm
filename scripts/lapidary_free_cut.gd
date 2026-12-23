extends RefCounted
## Archived convex stock and versioned jade machining. Coordinates never move from the original specimen.
## The authoritative operation removes a 1 mm slab. The player's jig and
## animation may move both fragments; neither edits the solid nor awards value.
const Jade=preload("res://scripts/lapidary_jade_recipe.gd")
const Rough=preload("res://scripts/lapidary_rough_v1.gd")
const KERF_M:=.001
const MIN_DEPTH_M:=.006
const MIN_VOLUME_M3:=.000003
const MAX_VERTICES:=2048
const MAX_FACES:=4096
const RIND:=0
const SAWN:=1
const _EPS_M:=.0000002
const _MIN_AREA2:=1e-24

static func root(seed:int,lot:String,version:int=1)->Dictionary:
 if version!=1 and (version not in [2,3,4,5] or lot!="dew"):return {}
 var profile:=Jade.profile(seed,lot,version) if version>=2 else Rough.profile(seed,lot)
 if profile.is_empty():return {}
 var indices:PackedInt32Array=profile.indices
 var surfaces:=PackedInt32Array()
 surfaces.resize(indices.size()/3)
 var piece:={"vertices":profile.vertices,"indices":indices,"volume":profile.volume,"surfaces":surfaces}
 if version>=2:piece["geometry_version"]=version
 return piece

## 'normal' defines the orientation; 'offset_m' is signed in meters along
## the unit normal, even if the caller passes a non-unit vector.
## v2 accepts a connected, single-loop section; unsupported topologies fail closed.
static func split(piece:Dictionary,normal:Vector3,offset_m:float)->Dictionary:
 if not normal.is_finite() or not is_finite(offset_m) or absf(offset_m)>.50:return {}
 var nlen:=normal.length()
 if not is_finite(nlen) or nlen<.000001:return {}
 var n:=normal/nlen
 if not _shape_ok(piece):return {}
 var src:PackedVector3Array=piece.vertices
 var low:=INF
 var high:=-INF
 for p in src:
  var d:=n.dot(p)-offset_m
  low=minf(low,d)
  high=maxf(high,d)
 if -low<KERF_M*.5+MIN_DEPTH_M or high<KERF_M*.5+MIN_DEPTH_M:return {}
 var negative:=_half(piece,n,offset_m-KERF_M*.5,false)
 if negative.is_empty():return {}
 var positive:=_half(piece,n,offset_m+KERF_M*.5,true)
 if positive.is_empty():return {}
 var loss:=float(piece.volume)-float(negative.volume)-float(positive.volume)
 if loss<=0. or not is_finite(loss):return {}
 return {"negative":negative,"positive":positive,"loss_m3":loss}

## One-sided surface machining; unlike split(), dust is not a workpiece.
## The finishing adapter verifies that the tool is addressing an exposed
## plane. This helper only validates the surviving solid and its topology.
static func keep_finished_half(piece:Dictionary,normal:Vector3,offset_m:float)->Dictionary:
 if not normal.is_finite() or not is_finite(offset_m) or absf(offset_m)>.50:return {}
 var len:=normal.length()
 if not is_finite(len) or len<.000001 or not _shape_ok(piece):return {}
 var n:=normal/len
 var low:=INF
 var high:=-INF
 for point:Vector3 in piece.vertices:
  var d:=n.dot(point)-offset_m
  low=minf(low,d)
  high=maxf(high,d)
 if -low<MIN_DEPTH_M or high<=_EPS_M:return {}
 return _half(piece,n,offset_m,false)

static func _shape_ok(piece:Dictionary)->bool:
 if not piece.has_all(["vertices","indices","surfaces","volume"]):return false
 if not piece.vertices is PackedVector3Array or not piece.indices is PackedInt32Array or not piece.surfaces is PackedInt32Array:return false
 if not (piece.volume is float or piece.volume is int) or not is_finite(float(piece.volume)) or piece.volume<MIN_VOLUME_M3:return false
 var vertices:PackedVector3Array=piece.vertices
 var indices:PackedInt32Array=piece.indices
 var surfaces:PackedInt32Array=piece.surfaces
 if vertices.size()<4 or vertices.size()>MAX_VERTICES or indices.size()<12 or indices.size()>MAX_FACES*3 or indices.size()%3!=0 or surfaces.size()*3!=indices.size():return false
 for p in vertices:
  if not p.is_finite() or maxf(p.abs().x,maxf(p.abs().y,p.abs().z))>.40:return false
 for idx in indices:
  if idx<0 or idx>=vertices.size():return false
 for face in surfaces:
  if face!=RIND and face!=SAWN:return false
 # No externally supplied geometry is part of the save: even so, don't allow
 # a malformed receipt/test shape to acquire geometry volume through this API.
 var actual:=_solid_volume(vertices,indices)
 return actual>0. and absf(actual-float(piece.volume))<=maxf(.000000001,actual*.00002)

static func _edge_key(a:int,b:int)->Vector2i:
 return Vector2i(mini(a,b),maxi(a,b))

static func _point(out:PackedVector3Array,point_map:Dictionary,p:Vector3)->int:
 if point_map.has(p):return point_map[p]
 var idx:=out.size()
 out.append(p)
 point_map[p]=idx
 return idx

static func _half(piece:Dictionary,n:Vector3,offset:float,keep_positive:bool)->Dictionary:
 var src:PackedVector3Array=piece.vertices
 var previous_indices:PackedInt32Array=piece.indices
 var previous_surfaces:PackedInt32Array=piece.surfaces
 var signed:=PackedFloat32Array()
 var source_points:=PackedVector3Array()
 for p in src:
  var d:=n.dot(p)-offset
  if absf(d)<_EPS_M:
   source_points.append(p-n*d)
   signed.append(0.)
  else:
   source_points.append(p)
   signed.append(d)
 var points:=PackedVector3Array()
 var indices:=PackedInt32Array()
 var surfaces:=PackedInt32Array()
 var point_map:Dictionary={}
 var intersections:Dictionary={}
 for base in range(0,previous_indices.size(),3):
  var prev:=previous_indices[base+2]
  var contour:=PackedInt32Array()
  for delta in 3:
   var curr:=previous_indices[base+delta]
   var a:=signed[prev]
   var b:=signed[curr]
   if (a<0. and b>0.) or (a>0. and b<0.):
    var edge:=_edge_key(prev,curr)
    if not intersections.has(edge):
     var d:=signed[edge.x]
     var cross:=source_points[edge.x].lerp(source_points[edge.y],d/(d-signed[edge.y]))
     cross-=n*(n.dot(cross)-offset)
     intersections[edge]=_point(points,point_map,cross)
    _push_distinct(contour,intersections[edge])
   if b==0. or (b>0.)==keep_positive:
    _push_distinct(contour,_point(points,point_map,source_points[curr]))
   prev=curr
  if contour.size()>1 and contour[0]==contour[-1]:contour.remove_at(contour.size()-1)
  for j in range(1,contour.size()-1):
   _triangle(indices,surfaces,points,contour[0],contour[j],contour[j+1],previous_surfaces[base/3])
 if int(piece.get("geometry_version",1))>=2:
  if not _cap_jade(points,indices,surfaces,n,offset,keep_positive):return {}
 elif not _cap(points,indices,surfaces,n,offset,keep_positive):return {}
 if points.size()>MAX_VERTICES or indices.size()>MAX_FACES*3:return {}
 var m3:=_solid_volume(points,indices)
 if m3<MIN_VOLUME_M3:return {}
 var half:={"vertices":points,"indices":indices,"volume":m3,"surfaces":surfaces}
 if int(piece.get("geometry_version",1))>=2:half["geometry_version"]=int(piece.geometry_version)
 return half

static func _push_distinct(ids:PackedInt32Array,i:int)->void:
 if ids.is_empty() or ids[-1]!=i:ids.append(i)

static func _triangle(indices:PackedInt32Array,surfaces:PackedInt32Array,points:PackedVector3Array,a:int,b:int,c:int,kind:int)->bool:
 if a==b or b==c or c==a:return false
 if (points[c]-points[a]).cross(points[b]-points[a]).length_squared()<_MIN_AREA2:return false
 indices.append(a)
 indices.append(b)
 indices.append(c)
 surfaces.append(kind)
 return true

static func _cap(points:PackedVector3Array,indices:PackedInt32Array,surfaces:PackedInt32Array,n:Vector3,offset:float,keep_positive:bool)->bool:
 # Read exact unmatched rim edges from the real clipped topology. Sorting all
 # points by polar angle can reorder a nearly collinear rim or bridge a
 # malformed slit; tracing adjacency retains each tiny original shell edge.
 var rim:Dictionary={}
 for i in range(0,indices.size(),3):
  for j in 3:
   var a:=indices[i+j]
   var b:=indices[i+(j+1)%3]
   if absf(n.dot(points[a])-offset)>_EPS_M*2. or absf(n.dot(points[b])-offset)>_EPS_M*2.:continue
   var e:=_edge_key(a,b)
   rim[e]=int(rim.get(e,0))+(1 if a<b else -1)
 var next:Dictionary={}
 var previous:Dictionary={}
 for e:Vector2i in rim:
  var orientation:int=rim[e]
  if orientation==0:continue
  if absi(orientation)!=1:return false
  # Counter-orient precisely the boundary edge in the cap.
  var a:=e.y if orientation>0 else e.x
  var b:=e.x if orientation>0 else e.y
  if next.has(a) or previous.has(b):return false
  next[a]=b
  previous[b]=a
 if next.size()<3:return false
 var begin:int=next.keys().front()
 var cursor:=begin
 var order:=PackedInt32Array()
 var visited:Dictionary={}
 var center:=Vector3.ZERO
 while next.has(cursor) and not visited.has(cursor):
  visited[cursor]=true
  order.append(cursor)
  center+=points[cursor]
  cursor=next[cursor]
 if cursor!=begin or order.size()!=next.size():return false
 center/=float(order.size())
 center-=n*(n.dot(center)-offset)
 var middle:=points.size()
 points.append(center)
 var facing:=-n if keep_positive else n
 for i in order.size():
  var a:=order[i]
  var b:=order[(i+1)%order.size()]
  if (center-points[a]).cross(points[b]-points[a]).dot(facing)<=0.:return false
  if not _triangle(indices,surfaces,points,a,b,middle,SAWN):return false
 return true


## v2 single simple concave loop; never triangulate across a second rim/hole.
## Uses ear tests against actual clipped boundary, not its convex hull. The
## existing final opposite-edge/volume validator must still accept the mesh.
static func _cap_jade(points:PackedVector3Array,indices:PackedInt32Array,surfaces:PackedInt32Array,
 n:Vector3,offset:float,keep_positive:bool)->bool:
 var boundary:Dictionary={}
 for i in range(0,indices.size(),3):
  for j in 3:
   var a:=indices[i+j];var b:=indices[i+(j+1)%3]
   if absf(n.dot(points[a])-offset)>_EPS_M*2. or absf(n.dot(points[b])-offset)>_EPS_M*2.:continue
   var e:=_edge_key(a,b)
   boundary[e]=int(boundary.get(e,0))+(1 if a<b else -1)
 var next:Dictionary={};var prev:Dictionary={}
 for e:Vector2i in boundary:
  var dir:int=boundary[e]
  if dir==0:continue
  if absi(dir)!=1:return false
  var a:=e.y if dir>0 else e.x;var b:=e.x if dir>0 else e.y
  if next.has(a) or prev.has(b):return false
  next[a]=b;prev[b]=a
 if next.size()<3:return false
 var begin:int=next.keys().front();var cursor:=begin;var seen:Dictionary={}
 var ring:Array[int]=[]
 while next.has(cursor) and not seen.has(cursor):
  ring.append(cursor);seen[cursor]=true;cursor=next[cursor]
 if cursor!=begin or ring.size()!=next.size():return false
 var face:=-n if keep_positive else n
 # A nonconvex ring can still have a kernel. A fan is used only when its
 # centre is strictly inside every directed boundary half-plane.
 var center:=Vector3.ZERO
 for ix in ring:center+=points[ix]
 center/=float(ring.size())
 var admissible:=true
 for j in ring.size():
  var a:=points[ring[j]];var b:=points[ring[(j+1)%ring.size()]]
  if (center-a).cross(b-a).dot(face)<=1.e-14:admissible=false;break
 if admissible:
  var idx:=points.size()
  points.append(center)
  for j in ring.size():
   if not _triangle(indices,surfaces,points,ring[j],ring[(j+1)%ring.size()],idx,SAWN):return false
  return true
 # Large ears preferred for numerical stability; only convex corners and
 # triangles with no other loop vertices on/in them are eligible.
 while ring.size()>3:
  var best:=-1;var best_area:=0.
  for i in ring.size():
   var a:=points[ring[posmod(i-1,ring.size())]];var b:=points[ring[i]];var c:=points[ring[(i+1)%ring.size()]]
   var area:=(c-a).cross(b-a).dot(face)
   if area<=maxf(1.e-15,best_area):continue
   var clear:=true
   for j in ring.size():
    if j==i or j==posmod(i-1,ring.size()) or j==(i+1)%ring.size():continue
    var q:=points[ring[j]]
    if (q-a).cross(b-a).dot(face)>=-1.e-14 and (q-b).cross(c-b).dot(face)>=-1.e-14 and (q-c).cross(a-c).dot(face)>=-1.e-14:
     clear=false;break
   if clear:best_area=area;best=i
  if best<0:return false
  if not _triangle(indices,surfaces,points,ring[posmod(best-1,ring.size())],ring[best],ring[(best+1)%ring.size()],SAWN):return false
  ring.remove_at(best)
 if (points[ring[2]]-points[ring[0]]).cross(points[ring[1]]-points[ring[0]]).dot(face)<=0.:return false
 return _triangle(indices,surfaces,points,ring[0],ring[1],ring[2],SAWN)

## Positive signed volume for a closed clockwise mesh, 0 on edges that are
## not exactly matched in opposite directions. True manifold check before
## accepting each result, not just a numerical volume estimate.
static func _solid_volume(points:PackedVector3Array,indices:PackedInt32Array)->float:
 var uses:Dictionary={}
 var result:=0.
 for i in range(0,indices.size(),3):
  var a:=indices[i]
  var b:=indices[i+1]
  var c:=indices[i+2]
  if a==b or b==c or c==a:return 0.
  var p:=points[a]
  var q:=points[b]
  var r:=points[c]
  if (r-p).cross(q-p).length_squared()<_MIN_AREA2:return 0.
  result+=p.dot(r.cross(q))/6.
  for j in 3:
   var u:=indices[i+j]
   var v:=indices[i+(j+1)%3]
   var edge:=_edge_key(u,v)
   var direction:=1 if u<v else 2
   var known:=int(uses.get(edge,0))
   if (known&direction)!=0:return 0.
   uses[edge]=known|direction
 for count:int in uses.values():
  if count!=3:return 0.
 return result
