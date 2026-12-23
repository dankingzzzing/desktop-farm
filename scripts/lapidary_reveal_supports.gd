extends RefCounted
## Retractable three-point brass/cork rests under the two freshly sawn pieces.
## Each stud ends on the LOWER triangle intersection of its own actual cut mesh.
## All calculations are in saw-table space; the shared crease never becomes a fake face.
const DECK=preload("res://scripts/lapidary_free_saw_rig.gd")
const Craft=preload("res://scripts/mesh_craft.gd")
const FOOT=Color("88684a")
const BRASS=Color("c1995b")
const CORK=Color("b08c68")

static func _cylinder(builder,xz:Vector2,start:float,end:float,lower:float,upper:float,key:String,color:Color)->void:
 if end-start<.000005:return
 var cylinder:=CylinderMesh.new()
 cylinder.radial_segments=10;cylinder.rings=0
 cylinder.bottom_radius=lower;cylinder.top_radius=upper;cylinder.height=end-start
 builder.add(cylinder,Transform3D(Basis.IDENTITY,Vector3(xz.x,(start+end)*.5,xz.y)),key,color)

static func _under(v:PackedVector3Array,idx:PackedInt32Array,target:Vector2)->float:
 var y:=INF
 for offset in range(0,idx.size(),3):
  var a:=v[idx[offset]];var ab:=v[idx[offset+1]]-a;var ac:=v[idx[offset+2]]-a
  var det:=ab.x*ac.z-ab.z*ac.x
  if absf(det)<.0000000001:continue
  var dx:=target.x-a.x;var dz:=target.y-a.z
  var wb:=(dx*ac.z-dz*ac.x)/det;var wc:=(ab.x*dz-ab.z*dx)/det
  if wb>=-.000001 and wc>=-.000001 and wb+wc<=1.000001:y=minf(y,a.y+wb*ab.y+wc*ac.y)
 return y

static func contacts(raw:Dictionary,destination:Transform3D)->Array[Vector3]:
 var local:PackedVector3Array=raw.vertices;var idx:PackedInt32Array=raw.indices
 var v:=destination*local;var result:Array[Vector3]=[]
 if v.is_empty() or idx.size()<3:return result
 var lo:=v[0];var hi:=v[0];var lowest:=v[0]
 for point in v:
  lo=lo.min(point);hi=hi.max(point)
  if point.y<lowest.y:lowest=point
 var span:=Vector2(hi.x-lo.x,hi.z-lo.z);var center:=Vector2(lo.x+hi.x,lo.z+hi.z)*.5
 for uv:Vector2 in [Vector2(-.31,.30),Vector2(.32,.31),Vector2(.0,-.27)]:
  var at:=center+span*uv
  var h:=_under(v,idx,at)
  for attempt in 8:
   if is_finite(h):break
   at=at.lerp(Vector2(lowest.x,lowest.z),.26);h=_under(v,idx,at)
  if is_finite(h):result.append(Vector3(at.x,h,at.y))
 return result

static func install(rig:Node3D,pair:Array)->Node3D:
 var stand:=Node3D.new();stand.name="SplitReceivingSaddles";stand.position.y=DECK.DECK_TOP;rig.add_child(stand)
 var build=Craft.new();var tips:Array[Vector3]=[]
 for part:Array in pair:
  for pt:Vector3 in contacts(part[1],part[0]):
   var at:=Vector2(pt.x,pt.z);var h:=maxf(0.,pt.y-DECK.DECK_TOP)
   var shoe:=minf(h,.004);var neck:=maxf(shoe,h-.003)
   _cylinder(build,at,0.,shoe,.015,.013,"Foot",FOOT)
   _cylinder(build,at,shoe,neck,.0075,.006,"Stem",BRASS)
   _cylinder(build,at,neck,h,.006,.0045,"Cork",CORK)
   tips.append(pt)
 stand.set_meta("contact_points",tips);build.mount(stand)
 return stand
