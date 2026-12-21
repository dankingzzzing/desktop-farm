extends RefCounted
## The shell is cut from the very same mesh/transform used for the unsawn stock.
## All motion is a view of an already stored cut. No simulation RNG or inventory.
const Art=preload("res://scripts/lapidary_carpentry.gd")
const Craft=preload("res://scripts/mesh_craft.gd")
const ROUGH:=Vector3(-.82,.94,.30)
const PAD:=Vector3(.98,1.075,.26)
const SHOW_NORMAL:=Vector3(0,.61,.79)
const DURATION:=1.12
const PLANE:=.006
const TINT:=[Color("66c3ad"),Color("e6a267"),Color("ad85c6")]
const SKIN:=[Color("858777"),Color("a18468"),Color("857b82")]
# Only six legal meshes; the probe/readbacks need no per-frame geometry.
static var library:Dictionary={}
static func profile_key(lot:String,face:String)->String:return lot+"/"+face
static func axis(long:bool)->Vector3:
 return (Vector3(0,.25,1) if long else Vector3(1,.25,0)).normalized()
static func presentation(long:bool)->Basis:
 var n:=axis(long)
 var u:=Vector3.RIGHT if long else Vector3.FORWARD
 var basis0:=Basis(u,n.cross(u),n)
 var show:=SHOW_NORMAL.normalized()
 return Basis(Vector3.RIGHT,show.cross(Vector3.RIGHT),show)*basis0.transposed()

static func _mesh_face(builder:SurfaceTool,a:Vector3,b:Vector3,c:Vector3)->void:
 var cross:=(c-a).cross(b-a)
 if cross.length_squared()<1e-16:return
 var normal:=cross.normalized()
 for p:Vector3 in [a,b,c]:
  builder.set_normal(normal);builder.add_vertex(p)

static func _clip(input:Array[Vector3],normal:Vector3,keep_top:bool,ring:Array[Vector3])->Array[Vector3]:
 var out:Array[Vector3]=[]
 var prev:Vector3=input.back()
 var prev_d:=normal.dot(prev)-PLANE
 for next in input:
  var next_d:=normal.dot(next)-PLANE
  if (next_d>=0.)!=(prev_d>=0.):
   var cross:=prev.lerp(next,prev_d/(prev_d-next_d))
   out.append(cross)
   if keep_top:
    var fresh:=true
    for q in ring:
     if q.distance_squared_to(cross)<1e-10:fresh=false;break
    if fresh:ring.append(cross)
  if (next_d>=0.)==keep_top:out.append(next)
  prev=next;prev_d=next_d
 return out

static func _surface(key:String,mesh:Mesh,color:Color,rough:float)->Dictionary:
 var m:=StandardMaterial3D.new();m.albedo_color=color;m.roughness=rough;m.resource_name=key
 return {"key":key,"mesh":mesh,"material":m}

static func _pieces(lot:String,face:String)->Dictionary:
 var key:=profile_key(lot,face)
 if library.has(key):return library[key]
 var seed:=maxi(0,Art.NAMES.find(lot))
 var long:=face=="along"
 var n:=axis(long);var u:=Vector3.RIGHT if long else Vector3.FORWARD;var v:=n.cross(u)
 var shape:=SphereMesh.new();shape.radius=.5;shape.height=1.;shape.radial_segments=7;shape.rings=4
 var source:=shape.get_faces()
 var skin_basis:=Basis(Vector3.UP,.41*seed).scaled_local(Vector3(.40,.26,.29))
 var skin_tools:Array[SurfaceTool]=[];var ring:Array[Vector3]=[]
 for b in 2:
  var t:=SurfaceTool.new();t.begin(Mesh.PRIMITIVE_TRIANGLES);skin_tools.append(t)
 for k in range(0,source.size(),3):
  var triangle:Array[Vector3]=[skin_basis*source[k],skin_basis*source[k+1],skin_basis*source[k+2]]
  for b in 2:
   var clipped:=_clip(triangle,n,b==1,ring)
   for j in range(1,clipped.size()-1):_mesh_face(skin_tools[b],clipped[0],clipped[j],clipped[j+1])
 var origin:=n*PLANE
 ring.sort_custom(func(a:Vector3,b:Vector3):return atan2(v.dot(a-origin),u.dot(a-origin))<atan2(v.dot(b-origin),u.dot(b-origin)))
 var result:={"slice":[],"cap":[]}
 for side in 2:
  var parts:Array=result.slice if side==0 else result.cap
  var st:=skin_tools[side];st.index()
  parts.append(_surface("StoneRind",st.commit(),SKIN[seed],.91))
  var art=Craft.new()
  Art.exterior_marks(art,Vector3.ZERO,seed,-1 if side==0 else 1,n,PLANE)
  var col:Color=TINT[seed]
  var rcol:Color=SKIN[seed].lerp(col,.29)
  var ridge:Color=SKIN[seed].lightened(.34).lerp(col,.37)
  var fill:Color=col if side==0 else col.lerp(SKIN[seed],.28)
  var half_u:=0.;var half_v:=0.
  for i in ring.size():
   var a:=ring[i]-origin;var b:=ring[(i+1)%ring.size()]-origin
   half_u=maxf(half_u,absf(u.dot(a)));half_v=maxf(half_v,absf(v.dot(a)))
   var ra:=.74+.065*sin(i*.8+seed);var rb:=.74+.065*sin(((i+1)%ring.size())*.8+seed)
   # A thin pale mineral lip follows the actual irregular polygon, rather
   # than enclosing the specimen with a circular gold/glass shader.
   for band in [[1.,1.,.89,.89,"NaturalLip",rcol],[.89,.89,ra,rb,"MineralBand",ridge]]:
    var a0:=origin+a*float(band[0]);var b0:=origin+b*float(band[1])
    var a1:=origin+a*float(band[2]);var b1:=origin+b*float(band[3])
    Art.tri(art,a0,b0,b1,band[4],band[5]);Art.tri(art,a0,b1,a1,band[4],band[5])
   Art.tri(art,origin+a*ra,origin+b*rb,origin,"LithicCore",fill)
  if side==0:
   Art.engrave(art,origin+n*.00048,u*half_u*.94,v*half_v*.94,col,seed,long)
  for part in art.surfaces():
   parts.append(_surface(part.key,part.mesh,part.color,.48 if part.key=="LithicCore" else .67))
 library[key]=result
 return result

static func _mount(parent:Node3D,label:String,parts:Array)->Node3D:
 var body:=Node3D.new();body.name=label;parent.add_child(body)
 for part in parts:
  var mi:=MeshInstance3D.new();mi.name=part.key;mi.mesh=part.mesh;mi.material_override=part.material;body.add_child(mi)
 return body

static func mount_cut(parent:Node3D,lot:String,face:String,with_cap:bool)->void:
 var pieces:=_pieces(lot,face)
 _mount(parent,"Slice",pieces.slice)
 if with_cap:_mount(parent,"RindCap",pieces.cap)

static func _ease(a:float,b:float,t:float)->float:return smoothstep(a,b,t)
static func pose(parent:Node3D,face:String,t:float)->void:
 var slice:=parent.get_node_or_null("Slice") as Node3D
 var cap:=parent.get_node_or_null("RindCap") as Node3D
 if not slice or not cap:return
 var long:=face=="along"
 var lift:=_ease(.09,.46,t)
 var travel:=_ease(.49,.97,t)
 var n:=axis(long)
 # The remainder tips away and stays at the saw; the one marked specimen
 # opens in place, then transfers once across the table to the examiner.
 var tilt:=Quaternion(Vector3.UP,-.55 if long else .35)*Quaternion(Vector3.RIGHT,-.55)
 cap.quaternion=Quaternion.IDENTITY.slerp(tilt,lift)
 cap.position=ROUGH+Vector3(-.115,.035,.040)*lift+n*.029*lift
 var shown:=presentation(long).get_rotation_quaternion()
 slice.quaternion=Quaternion.IDENTITY.slerp(shown,_ease(.15,.68,t))
 var opened:=ROUGH+Vector3(.115,.029,-.012)*lift
 slice.position=opened.lerp(PAD,travel)+Vector3.UP*.036*sin(PI*travel)
 # No coplanar cut surfaces at t=0: one hidden open cap is exposed only
 # when the two matching pieces really separate.
 for half in [slice,cap]:
  for mesh in half.get_children():
   if mesh.name!="StoneRind" and not str(mesh.name).begins_with("Outer"):mesh.visible=t>.105

static func mount_last(parent:Node3D,lot:String,face:String)->void:
 mount_cut(parent,lot,face,false)
 var slab:=parent.get_node("Slice") as Node3D
 slab.basis=presentation(face=="along");slab.position=Vector3(1.32,1.62,-.60)

# The travelling enamel carriage is a fictional bench control. Its stroke is
# reversible until the desk has committed; the saw has no access to receipts.
static func tool(parent:Node3D,face:String)->Node3D:
 var long:=face=="along";var n:=axis(long);var u:=Vector3.RIGHT if long else Vector3.FORWARD
 var v:=n.cross(u)
 var base:=Node3D.new();base.name="ManualCutGuide";parent.add_child(base)
 base.position=ROUGH;base.basis=Basis(u,v,n)
 var rail=Craft.new()
 var half:=.247 if long else .20
 rail.rod(Vector3(-half,.045,-.123),Vector3(half,.045,-.123),.013,"GuideRail",Art.BRASS,-1.,8)
 for sign_:float in [-1.,1.]:
  Art.bb(rail,Vector3(sign_*half,.018,-.123),Vector3(.039,.064,.050),"GuideFeet",Art.INK)
 rail.mount(base)
 var frame:=Node3D.new();frame.name="Carriage";base.add_child(frame)
 var head=Craft.new()
 Art.bb(head,Vector3(0,-.105,-.123),Vector3(.066,.033,.048),"SlideBlock",Art.TILE)
 head.rod(Vector3(0,-.095,-.123),Vector3(0,0,-.103),.014,"Arm",Art.INK,-1.,7)
 head.rod(Vector3(0,0,-.103),Vector3(0,0,.012),.012,"Axle",Art.BRASS,-1.,7)
 for i in 7:
  var a:=PI*i/7.;var b:=PI*(i+1)/7.
  head.rod(Vector3(cos(a)*.086,sin(a)*.086,.001),Vector3(cos(b)*.086,sin(b)*.086,.001),.019,"EnamelGuard",Art.TILE,-1.,6)
 head.mount(frame)
 var disc:=Node3D.new();disc.name="TravellingDisc";frame.add_child(disc)
 var blade=Craft.new()
 blade.rod(Vector3(0,0,-.003),Vector3(0,0,.004),.077,"CutSteel",Color("a2a7a2"),-1.,18)
 blade.rod(Vector3(0,0,.005),Vector3(0,0,.010),.022,"Pin",Art.BRASS,-1.,8)
 for i in 3:
  var a:=TAU*i/3.
  blade.rod(Vector3(cos(a)*.030,sin(a)*.030,.007),Vector3(cos(a)*.056,sin(a)*.056,.007),.003,"AirSlot",Art.INK,-1.,5)
 blade.mount(disc)
 # A pinstripe hugs the rough shell instead of floating above its crown.
 var chalk=Craft.new();var range_x:=.142 if long else .102
 var top:=.125
 for i in 6:
  var x0:=range_x*(2.*i/6.-1.);var x1:=range_x*(2.*(i+1)/6.-1.)
  var y0:=top*sqrt(maxf(0.,1.-pow(x0/(.2 if long else .145),2)))
  var y1:=top*sqrt(maxf(0.,1.-pow(x1/(.2 if long else .145),2)))
  chalk.rod(Vector3(x0,y0,PLANE+.002),Vector3(x1,y1,PLANE+.002),.0036,"ChalkGuide",Color("f1dab2"),-1.,5)
 chalk.mount(base)
 return base

static func stroke(guide:Node3D,face:String,t:float)->void:
 var half:=.247 if face=="along" else .20
 var head:=guide.get_node("Carriage") as Node3D
 head.position=Vector3(lerpf(-half,half,t),.152,PLANE)
 var disc:=head.get_node("TravellingDisc") as Node3D
 disc.rotation.z=0. if DisplayServer.accessibility_should_reduce_animation()==1 else -TAU*t*1.75
