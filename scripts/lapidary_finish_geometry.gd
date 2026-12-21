extends RefCounted
## J4: work only a real, currently exposed sawn facet in the original stone
## coordinate system. Chips are measured material loss, not a new workpiece.
const Cut=preload("res://scripts/lapidary_free_cut.gd")
const MIN_TRIM_M:=.00001
const MAX_TRIM_M:=.003
const _COPLANAR_M:=.000003
const _LOOKUP_M:=.000018
const _LOOKUP_AXIS:=.999999
const _FACE_AREA_M2:=.00000001

## Returns a deterministic list of exposed SAWN planes. A triangular
## subdivision does not create extra facets. Outward normals use Godot
## winding; centroid is area-weighted inside the actual exposed polygon.
static func faces(piece:Dictionary)->Array[Dictionary]:
 var out:Array[Dictionary]=[]
 if not Cut._shape_ok(piece):return out
 var p:PackedVector3Array=piece.vertices
 var ix:PackedInt32Array=piece.indices
 var materials:PackedInt32Array=piece.surfaces
 var cut_faces:Array[Dictionary]=[]
 for t in materials.size():
  if materials[t]!=Cut.SAWN:continue
  var k:=t*3
  var a:=p[ix[k]]
  var b:=p[ix[k+1]]
  var c:=p[ix[k+2]]
  var cross:=(c-a).cross(b-a)
  var area:=cross.length()*.5
  if area<.000000000001:continue
  cut_faces.append({"id":t,"normal":cross.normalized(),"area_m2":area,"centroid":(a+b+c)/3.})
 if cut_faces.is_empty():return out
 cut_faces.sort_custom(func(a:Dictionary,b:Dictionary)->bool:
  return int(a.id)<int(b.id) if a.area_m2==b.area_m2 else float(a.area_m2)>float(b.area_m2))
 var assigned:Dictionary={}
 # Computed upon the previous trim, not accepted from player saves or used to
 # alter geometry. Keeping preferred planes prevents small normal-rounding
 # changes from renaming other facets when their triangulation changes.
 for preferred:Dictionary in piece.get("_finish_planes",[]):
  var hint:Vector3=preferred.normal
  var plane_d:float=preferred.offset_m
  if not _supports(p,hint,plane_d):continue
  var kept:=_gather(cut_faces,p,ix,assigned,hint,plane_d)
  if not kept.is_empty():out.append(kept)
 for candidate:Dictionary in cut_faces:
  if assigned.has(candidate.id):continue
  var n:Vector3=candidate.normal
  var d:=n.dot(candidate.centroid)
  if not _supports(p,n,d):continue
  var current:=_gather(cut_faces,p,ix,assigned,n,d)
  if not current.is_empty():out.append(current)
 out.sort_custom(func(a:Dictionary,b:Dictionary)->bool:return str(a.key)<str(b.key))
 return out

static func _supports(points:PackedVector3Array,n:Vector3,d:float)->bool:
 for q in points:
  if n.dot(q)-d>_COPLANAR_M:return false
 return true

static func _gather(tris:Array[Dictionary],p:PackedVector3Array,ix:PackedInt32Array,assigned:Dictionary,n:Vector3,d:float)->Dictionary:
 var center:=Vector3.ZERO
 var area:=0.
 var pending:=PackedInt32Array()
 for tri:Dictionary in tris:
  var id:int=tri.id
  if assigned.has(id) or n.dot(tri.normal)<.9998:continue
  var k:=id*3
  if absf(n.dot(p[ix[k]])-d)>_COPLANAR_M or absf(n.dot(p[ix[k+1]])-d)>_COPLANAR_M or absf(n.dot(p[ix[k+2]])-d)>_COPLANAR_M:continue
  var a:float=tri.area_m2
  var c:Vector3=tri.centroid
  area+=a
  center+=c*a
  pending.append(id)
 if area<_FACE_AREA_M2:return {}
 for id in pending:assigned[id]=true
 center/=area
 center-=n*(n.dot(center)-d)
 return {"normal":n,"offset_m":d,"key":_key(n,d),"area_m2":area,"centroid":center}

static func _key(n:Vector3,d:float)->String:
 return "%d:%d:%d:%d"%[roundi(n.x*10000.),roundi(n.y*10000.),roundi(n.z*10000.),roundi(d*100000.)]

static func _lookup(facets:Array[Dictionary],normal:Vector3,offset_m:float)->Dictionary:
 var best:Dictionary={}
 var minimum:=_LOOKUP_M
 for candidate:Dictionary in facets:
  if normal.dot(candidate.normal)<_LOOKUP_AXIS:continue
  var delta:=absf(float(candidate.offset_m)-offset_m)
  if delta<minimum:
   minimum=delta
   best=candidate
 return best

## On success returns the changed, closed model and actual measured loss.
## Returns {} when the old face was removed, the angle is wrong, or too little
## material would remain; does not mutate the caller's model on rejection.
static func trim(piece:Dictionary,normal:Vector3,offset_m:float,depth_m:float)->Dictionary:
 if not normal.is_finite() or not is_finite(offset_m) or not is_finite(depth_m):return {}
 var len:=normal.length()
 if not is_finite(len) or len<.000001 or depth_m<MIN_TRIM_M or depth_m>MAX_TRIM_M:return {}
 var facets:=faces(piece)
 var chosen:=_lookup(facets,normal/len,offset_m)
 if chosen.is_empty():return {}
 var n:Vector3=chosen.normal
 var d:=float(chosen.offset_m)-depth_m
 var body:=Cut.keep_finished_half(piece,n,d)
 if body.is_empty():return {}
 var loss:=float(piece.volume)-float(body.volume)
 if not is_finite(loss) or loss<=0.:return {}
 var preferred:Array[Dictionary]=[{"normal":n,"offset_m":d}]
 for f:Dictionary in facets:
  if f.key!=chosen.key:preferred.append({"normal":f.normal,"offset_m":f.offset_m})
 body["_finish_planes"]=preferred
 var target:=_lookup(faces(body),n,d)
 if target.is_empty():return {}
 return {"piece":body,"loss_m3":loss,"face":target}