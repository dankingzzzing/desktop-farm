extends RefCounted
## Simple station uses the actual existing cap meshes. Faces are relabelled;
## hidden capabilities never participate in the pointer hit / keyboard list.
const Pro=preload("res://scripts/lapidary_free_saw_rig.gd")
const ACTIONS:=["Recommend","Along","Across","Mode","Feed","PiecePrev","PieceNext","Exit"]
const KEYS:={"Recommend":"AngleMinus","Along":"AnglePlus","Across":"OffsetMinus","Mode":"OffsetPlus","Feed":"Feed","PiecePrev":"PiecePrev","PieceNext":"PieceNext","Exit":"Exit"}
const LABELS:={"Recommend":"推荐","Along":"顺切","Across":"横切","Mode":"精调","Feed":"按住","PiecePrev":"上件","PieceNext":"下件","Exit":"离台"}
const STOCK=preload("res://scripts/mesh_craft.gd")

static func relabel(rig:Node3D,advanced:bool,selected:String)->void:
 var caps:Dictionary=rig.get_meta("controls",{})
 for key:String in caps:
  var label:Label3D=caps[key].get_node("CapLegend")
  if advanced:
   label.text=Pro.KEY_NAMES[key]
   label.modulate=Pro.CREAM if key in ["Feed","Clamp"] else Pro.INK
  else:
   var action:String=str(KEYS.find_key(key))
   label.text="自动" if key=="Clamp" else str(LABELS.get(action,""))
   label.modulate=Color("fff2c1") if key in ["Feed","Clamp"] else (Color("98482d") if selected==action else Pro.INK)

## The guide uses the longest horizontal extent of the selected real workpiece.
## Recommended conservatively offsets from centre, not an oracle for money or grade.
static func configure(which:String,points:PackedVector3Array)->Vector3:
 if points.size()<4:return Vector3.ZERO
 var center:=Vector2.ZERO
 for p:Vector3 in points:center+=Vector2(p.x,p.z)
 center/=float(points.size())
 var xx:=0.;var zz:=0.;var xz:=0.
 for p:Vector3 in points:
  var d:=Vector2(p.x,p.z)-center
  xx+=d.x*d.x;zz+=d.y*d.y;xz+=d.x*d.y
 var length_axis:=.5*atan2(2.*xz,xx-zz)
 var rad:=length_axis if which=="Across" else length_axis+PI*.5
 var plane:=Vector3(cos(rad),0,sin(rad)).normalized()
 var lo:=INF;var hi:=-INF
 for p:Vector3 in points:
  lo=minf(lo,p.dot(plane));hi=maxf(hi,p.dot(plane))
 var offset:=lerpf(lo,hi,.39 if which=="Recommend" else .5)
 return Vector3(rad_to_deg(rad),0.,snappedf(offset,.001))

## A preset may skim a tiny notch. For V5, validate the actual quantised receipt
## plane and try only a few visible, millimetre-scale offsets without changing
## direction. Advanced planes and old saved cuts never enter this path.
static func choose_plane(which:String,data:Dictionary)->Vector3:
 var plan:=configure(which,data.get("vertices",PackedVector3Array()))
 if int(data.get("geometry_version",1))!=5:return plan
 var angle:=deg_to_rad(plan.x);var n:=Vector3(cos(angle),0.,sin(angle)).normalized()
 var q:=Vector3(roundf(n.x*100000.),0.,roundf(n.z*100000.)).normalized()
 for shift:float in [0.,.001,-.001,.002,-.002,.004,-.004]:
  var offset:=snappedf(plan.z+shift,.001)
  if not Pro.FreeCut.split(data,q,offset).is_empty():
   return Vector3(plan.x,0.,offset)
 return Vector3.INF # No acceptable closed two-piece result: never feign a cut.

## Three low-contrast water streaks and a few dark grit grains follow the
## real blade. No particles when stopped; no fake second half or hidden hull.
static func wet_contact(rig:Node3D)->Node3D:
 var fx:=Node3D.new();fx.name="WaterAndGrit";rig.add_child(fx)
 var c=STOCK.new()
 for i in 3:
  var k:=float(i)
  c.rod(Vector3(-.014+k*.005,.060+k*.009,-.002),Vector3(.006+k*.004,.002+k*.003,.004),.00085,"Water",Color("90b0ac"),.00057,5)
 for i in 4:
  var k:=float(i)
  c.egg(Vector3(.017+k*.008,.009+.014*sin(k),.008+k*.006),Vector3(.004,.003,.0035),"StoneDust",Color("8b8878"),Basis.IDENTITY,6)
 c.mount(fx);fx.hide();return fx

## Three chords of the real steel disk against the unsmoothed machining mesh.
## No hit means no chip/splash, even when advance has a valid checkpoint.
static func touch_point(piece:MeshInstance3D,head:Node3D,shape:Dictionary)->Vector3:
 var vs:PackedVector3Array=shape.vertices
 var ix:PackedInt32Array=shape.indices
 var b:=piece.get_aabb()
 var inv:=piece.transform.affine_inverse()
 for x:float in [0.,.072,-.072]:
  var dy:=sqrt(Pro.BLADE_RADIUS*Pro.BLADE_RADIUS-x*x)
  var ra:=inv*(head.transform*Vector3(x,dy,0))
  var rb:=inv*(head.transform*Vector3(x,-dy,0))
  if not b.intersects_segment(ra,rb):continue
  var best:=Vector3.INF;var dist:=INF
  for k in range(0,ix.size(),3):
   var v:Variant=Geometry3D.segment_intersects_triangle(ra,rb,vs[ix[k]],vs[ix[k+1]],vs[ix[k+2]])
   if v==null:continue
   var q:Vector3=v
   var d:=ra.distance_squared_to(q)
   if d<dist:dist=d;best=q
  if best.is_finite():return piece.transform*best
 return Vector3.INF

## Derive two separate resting presentations from the exact retained vertices,
## not from generic cutaway props. Side-by-side silhouettes leave a center gap.
## Interpolate the real orientation then solve contact on the deck at EACH
## step; interpolating Y or adding a parabolic bounce made the children hover.
static func deck_pose(home:Transform3D,dest:Transform3D,t:float,points:PackedVector3Array)->Transform3D:
 var pose:=home.interpolate_with(dest,t)
 var low:=INF
 var y_axis:=pose.basis.transposed().y
 for p in points:low=minf(low,y_axis.dot(p))
 if is_finite(low):pose.origin.y=Pro.DECK_TOP-low
 return pose

static func display_pose(points:PackedVector3Array,cut_normal:Vector3,side:float)->Transform3D:
 var basis:=Basis(Quaternion(cut_normal.normalized(),Vector3(-side*.16,.86,.58).normalized()))
 var lo:=Vector3(INF,INF,INF);var hi:=Vector3(-INF,-INF,-INF)
 for p:Vector3 in points:
  var r:=basis*p;lo=lo.min(r);hi=hi.max(r)
 var x:=.010-lo.x if side>0. else -.010-hi.x
 return Transform3D(basis,Vector3(x,Pro.DECK_TOP-lo.y,-.047-(lo.z+hi.z)*.5))
