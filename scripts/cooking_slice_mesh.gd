extends RefCounted

const Worktop := preload("res://scripts/cooking_worktop.gd")
const SIDES := 24
const RINGS := 22
const LENGTH := 1.65
const EPS := .0002
const MIN_VOLUME := .003

# Each face stores a clockwise polygon and whether its surface is exposed flesh.
static func whole(item: String) -> Array:
 var faces: Array=[]
 var rings: Array[PackedVector3Array]=[]
 var squash:=.75 if item in ["beef","fish","pork","rabbit_meat","chicken_meat","duck_meat"] else .88
 var length: float={"tomato":1.15,"strawberry":1.13,"starberry":1.08,"cabbage":1.29,"pumpkin":1.40}.get(item,LENGTH)
 var ridges:=.055 if item in ["pumpkin","moonpumpkin"] else .009
 for row in range(RINGS+1):
  var phase:=float(row)/RINGS
  var ring:=PackedVector3Array()
  for column in SIDES:
   var angle:=float(column)*TAU/SIDES
   var radius:=Worktop._slice_radius(item,phase)*(1.-ridges*cos(7.*angle))
   ring.append(Vector3((phase-.5)*length,cos(angle)*radius*squash,sin(angle)*radius))
  rings.append(ring)
 for row in RINGS:
  for column in SIDES:
   var after:=(column+1)%SIDES
   var a:=rings[row][column]
   var b:=rings[row+1][column]
   var c:=rings[row+1][after]
   var d:=rings[row][after]
   faces.append([PackedVector3Array([a,b,c]),false])
   faces.append([PackedVector3Array([a,c,d]),false])
 faces.append([rings.front(),false])
 var tip: PackedVector3Array=rings.back().duplicate()
 tip.reverse()
 faces.append([tip,false])
 return faces

static func split(faces: Array,plane: Plane,from: Vector3,to: Vector3) -> Array:
 var front: Array=[]
 var back: Array=[]
 var cut_points:=PackedVector3Array()
 for face in faces:
  var polygon: PackedVector3Array=face[0]
  var positive:=_clip(polygon,plane,1.,cut_points)
  var negative:=_clip(polygon,plane,-1.,cut_points)
  if positive.size()>=3:front.append([positive,face[1]])
  if negative.size()>=3:back.append([negative,face[1]])
 if cut_points.size()<3 or front.is_empty() or back.is_empty():return []
 var axis: Vector3=(to-from).normalized()
 var span:=Vector2(INF,-INF)
 var center:=Vector3.ZERO
 for vertex in cut_points:
  var along:=axis.dot(vertex-from)
  span.x=minf(span.x,along)
  span.y=maxf(span.y,along)
  center+=vertex
 if span.x>from.distance_to(to)+.035 or span.y<-.035:return []
 center/=float(cut_points.size())
 var contour:=Array(cut_points)
 contour.sort_custom(func(a: Vector3,b: Vector3) -> bool:
  var da:=a-center
  var db:=b-center
  return atan2(da.y,axis.dot(da))<atan2(db.y,axis.dot(db)))
 var cap:=PackedVector3Array(contour)
 if (cap[1]-center).cross(cap[0]-center).dot(plane.normal)>0.:cap.reverse()
 front.append([cap,true])
 var reverse_cap:=cap.duplicate()
 reverse_cap.reverse()
 back.append([reverse_cap,true])
 if volume(front)<MIN_VOLUME or volume(back)<MIN_VOLUME:return []
 return [front,back]

static func _clip(polygon: PackedVector3Array,plane: Plane,side: float,cut_points: PackedVector3Array) -> PackedVector3Array:
 var result:=PackedVector3Array()
 for i in polygon.size():
  var a:=polygon[i]
  var b:=polygon[(i+1)%polygon.size()]
  var u:=plane.distance_to(a)*side
  var v:=plane.distance_to(b)*side
  if u>=-EPS:result.append(a)
  if absf(u)<=EPS and side>0.:
   _add_unique(cut_points,a)
  if (u>EPS and v< -EPS) or (u< -EPS and v>EPS):
   var intersection:=a.lerp(b,u/(u-v))
   result.append(intersection)
   if side>0.:_add_unique(cut_points,intersection)
 return result

static func _add_unique(points: PackedVector3Array,at: Vector3) -> void:
 for point in points:
  if point.distance_squared_to(at)<EPS*EPS:return
 points.append(at)

static func volume(faces: Array) -> float:
 var sixfold:=0.
 for face in faces:
  var polygon: PackedVector3Array=face[0]
  for i in range(1,polygon.size()-1):
   sixfold+=polygon[0].dot(polygon[i].cross(polygon[i+1]))
 return absf(sixfold)/6.

static func model(table: Worktop,faces: Array,item: String,browning: float=0.) -> MeshInstance3D:
 var palette: Array=Worktop.CUT_ART.get(item,[Worktop.BAKED,Worktop.AMBER,Worktop.CREAM])
 var surface:=SurfaceTool.new()
 surface.begin(Mesh.PRIMITIVE_TRIANGLES)
 for face in faces:
  var polygon: PackedVector3Array=face[0]
  var fresh: bool=face[1]
  var tint: Color=palette[1] if fresh else palette[0]
  tint=tint.lerp(Color("92573a"),browning)
  var center:=Vector3.ZERO
  if fresh:
   for point in polygon:center+=point
   center/=float(polygon.size())
  for i in (polygon.size() if fresh else polygon.size()-2):
   var a:=center if fresh else polygon[0]
   var b:=polygon[i if fresh else i+1]
   var c:=polygon[(i+1)%polygon.size() if fresh else i+2]
   var normal: Vector3=(c-a).cross(b-a).normalized()
   if normal.length_squared()<.9:continue
   for point in [a,b,c]:
    surface.set_normal(normal)
    var color:=tint
    if fresh and point==center:color=color.lerp(palette[2],.29)
    surface.set_color(color.srgb_to_linear())
    surface.add_vertex(point)
 surface.index()
 var shape:=MeshInstance3D.new()
 shape.mesh=surface.commit()
 var paint:=StandardMaterial3D.new()
 paint.vertex_color_use_as_albedo=true
 paint.roughness=lerpf(.46,.72,browning)
 shape.material_override=paint
 table.world.add_child(shape)
 return shape

static func serve(table: Worktop,faces: Array,item: String,browning: float) -> Node3D:
 var serving:=table.holder(Vector3.ZERO)
 var piece:=model(table,faces,item,browning)
 var origin:=piece.get_aabb().get_center()
 piece.reparent(serving,false)
 for face in faces:
  if not face[1]:continue
  var rim: PackedVector3Array=face[0]
  var forward: Vector3=(rim[2]-rim[0]).cross(rim[1]-rim[0]).normalized()
  if forward.length_squared()<.9:continue
  piece.basis=Basis(Quaternion(forward,Vector3.UP))
  break
 piece.position=-(piece.basis*origin)
 return serving
