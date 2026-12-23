extends RefCounted
## +30 pumpkin castle, oriented vertically along local +X.
const Craft=preload("res://scripts/mesh_craft.gd")
const Lantern=preload("res://shaders/forge_pumpkin_castle_lantern.gdshader")
const F:=Vector3(0.,.625,.7806)
const S:=Vector3(0.,-.7806,.625)
const UP:=Vector3.RIGHT
const GOURD:=Color("ed7415")
const PLUM:=Color("532269")
const TAN:=Color("d58f38")
const PALE:=Color("ffd447")
const LEAF:=Color("566929")

static func build(root: Node3D,stage: int,broken: bool=false) -> void:
 if stage!=7:return
 var keep:=Node3D.new()
 keep.name="PumpkinCastle"
 root.add_child(keep)
 _lantern_keep(keep,broken)
 _towers(keep,broken)
 _foundation(keep)
 _bridge(keep,broken)
 _bats(keep,broken)
 if not broken:
  var glow:=OmniLight3D.new()
  glow.name="DoorFirelight"
  glow.position=_p(-.176,0.,.276)
  glow.light_color=Color("ff8e33")
  glow.light_energy=.25
  glow.omni_range=.56
  keep.add_child(glow)
  if glow.is_inside_tree():
   var t:=glow.create_tween().set_loops()
   t.tween_property(glow,"light_energy",.38,1.2).set_trans(Tween.TRANS_SINE)
   t.tween_property(glow,"light_energy",.21,1.5).set_trans(Tween.TRANS_SINE)

static func _p(x: float,u: float,d: float) -> Vector3:
 return UP*x+S*u+F*d

# Broad eating-pumpkin meridian. Both ends curl back to their dimples instead
# of resolving to tall spherical poles; cutouts sample this exact geometry.
const CASTLE_RIND: Array[Vector3]=[
 Vector3(0.,-.806,.003),Vector3(.017,-.834,.130),Vector3(.036,-.907,.241),
 Vector3(.059,-.970,.366),Vector3(.091,-1.,.492),Vector3(.139,-.945,.654),
 Vector3(.187,-.835,.778),Vector3(.244,-.690,.880),Vector3(.312,-.498,.944),
 Vector3(.396,-.270,.988),Vector3(.50,0.,1.),Vector3(.604,.270,.988),
 Vector3(.688,.498,.944),Vector3(.756,.690,.880),Vector3(.813,.835,.778),
 Vector3(.861,.945,.654),Vector3(.909,1.,.492),Vector3(.941,.970,.366),
 Vector3(.964,.907,.241),Vector3(.983,.834,.130),Vector3(1.,.806,.003)
]

static func _rind_profile(t: float) -> Vector2:
 for i in range(1,CASTLE_RIND.size()):
  var first:=CASTLE_RIND[i-1]
  var last:=CASTLE_RIND[i]
  if t<=last.x:
   var blend:=inverse_lerp(first.x,last.x,t)
   return Vector2(lerpf(first.y,last.y,blend),lerpf(first.z,last.z,blend))
 return Vector2(CASTLE_RIND[-1].y,CASTLE_RIND[-1].z)

static func _ripe_gourd(center: Vector3,extent: Vector3,t: float,angle: float,inner: float=0.) -> Vector3:
 var profile:=_rind_profile(t)
 var rib:=pow(maxf(0.,.5+.5*cos(angle*10.+.21*sin((t-.5)*PI))),.60)
 var volume:=profile.y*(.843+.220*rib+.013*cos(angle*2.+.42)+.006*cos(angle*3.-.51))
 var shoulder:=pow(absf(profile.x),4.)*rib*.008*signf(profile.x)
 var side:=maxf(.001,extent.y*volume-inner)*sin(angle)
 var depth:=maxf(.001,extent.z*volume-inner)*cos(angle)
 return center+_p(extent.x*profile.x+shoulder,side,depth)

static func _surface(angle: float,h: float,inner: float=0.) -> Vector3:
 var t:=clampf(inverse_lerp(-.422,.434,h),0.,1.)
 return _ripe_gourd(_p(.016,0.,0.),Vector3(.285,.373,.293),t,angle,inner)


static func _face(st: SurfaceTool,a: Vector3,b: Vector3,c: Vector3,out: Vector3,col: Color) -> void:
 var normal:=(c-a).cross(b-a)
 if normal.length_squared()<.0000000002:return
 normal=normal.normalized()
 var order: Array[Vector3]=[a,b,c]
 if normal.dot(out)<0.:
  order=[a,c,b]
  normal=-normal
 for v in order:
  st.set_normal(normal)
  st.set_color(col)
  st.set_uv(Vector2(v.dot(S)*1.6+.5,v.x+.38))
  st.add_vertex(v)

static func _install(parent: Node3D,name: String,st: SurfaceTool,rough: float=.74,two_sided: bool=false,fire: Material=null) -> MeshInstance3D:
 st.index()
 var n:=MeshInstance3D.new()
 n.name=name
 n.mesh=st.commit()
 if fire:
  n.material_override=fire
 else:
  var m:=StandardMaterial3D.new()
  m.vertex_color_use_as_albedo=true
  m.vertex_color_is_srgb=true
  m.roughness=rough
  if two_sided:m.cull_mode=BaseMaterial3D.CULL_DISABLED
  n.material_override=m
 parent.add_child(n)
 return n

static func _cavities() -> Array[PackedVector2Array]:
 var eyes_left:=PackedVector2Array([Vector2(-.793,.232),Vector2(-.248,.128),Vector2(-.574,.112)])
 var eyes_right:=PackedVector2Array([Vector2(.793,.232),Vector2(.248,.128),Vector2(.574,.112)])
 var nose:=PackedVector2Array([Vector2(-.124,.064),Vector2(.124,.064),Vector2(0.,.179)])
 var smile:=PackedVector2Array([Vector2(-.856,.061),Vector2(-.515,.017),Vector2(-.384,-.005),Vector2(-.306,.019),Vector2(-.248,-.026),Vector2(-.061,-.043),Vector2(.061,-.043),Vector2(.248,-.026),Vector2(.306,.019),Vector2(.384,-.005),Vector2(.515,.017),Vector2(.856,.061),Vector2(.691,-.071),Vector2(.443,-.111),Vector2(.309,-.136),Vector2(.209,-.101),Vector2(.101,-.114),Vector2(0.,-.109),Vector2(-.101,-.114),Vector2(-.209,-.101),Vector2(-.309,-.136),Vector2(-.443,-.111),Vector2(-.691,-.071)])
 var door:=PackedVector2Array([Vector2(-.397,-.374),Vector2(.397,-.374),Vector2(.397,-.239),Vector2(.337,-.199),Vector2(.235,-.158),Vector2(.118,-.137),Vector2(0.,-.127),Vector2(-.118,-.137),Vector2(-.235,-.158),Vector2(-.337,-.199),Vector2(-.397,-.239)])
 return [eyes_left,eyes_right,nose,smile,door]



static func _lantern_keep(parent: Node3D,broken: bool) -> void:
 var skin:=SurfaceTool.new()
 skin.begin(Mesh.PRIMITIVE_TRIANGLES)
 var walls:=SurfaceTool.new()
 walls.begin(Mesh.PRIMITIVE_TRIANGLES)
 var lit:=SurfaceTool.new()
 lit.begin(Mesh.PRIMITIVE_TRIANGLES)
 var door:=SurfaceTool.new()
 door.begin(Mesh.PRIMITIVE_TRIANGLES)
 var holes:=_cavities()
 var bounds: Array[Rect2]=[]
 for poly in holes:
  var rect:=Rect2(poly[0],Vector2.ZERO)
  for position in poly:rect=rect.expand(position)
  bounds.append(rect)
 var cols:=92
 var rows:=53
 for col in cols:
  var a:=lerpf(-PI,PI,float(col)/cols)
  var b:=lerpf(-PI,PI,float(col+1)/cols)
  for row in rows:
   var x:=lerpf(-.422,.434,float(row)/rows)
   var y:=lerpf(-.422,.434,float(row+1)/rows)
   var orig:=PackedVector2Array([Vector2(a,x),Vector2(b,x),Vector2(b,y),Vector2(a,y)])
   var clips: Array[PackedVector2Array]=[orig]
   var cell:=Rect2(a,x,b-a,y-x)
   for h in holes.size():
    if not cell.intersects(bounds[h],true):continue
    var next: Array[PackedVector2Array]=[]
    for piece in clips:
     for clipped in Geometry2D.clip_polygons(piece,holes[h]):
      next.append(clipped)
    clips=next
   var mid:=(a+b)*.5
   var out:=S*sin(mid)+F*cos(mid)+UP*((x+.010)*1.95)
   var bright:=.28+.38*cos(mid*10.)+.10*sin(x*22.+mid*6.)
   var color:=Color("b84b0c").lerp(GOURD,clampf(.64+bright,0.,1.))
   for poly in clips:
    var t:=Geometry2D.triangulate_polygon(poly)
    for i in range(0,t.size(),3):
     var p:=poly[t[i]]
     var q:=poly[t[i+1]]
     var r:=poly[t[i+2]]
     _face(skin,_surface(p.x,p.y),_surface(q.x,q.y),_surface(r.x,r.y),out,color)
 for i in holes.size():
  var poly:=holes[i]
  var centre:=Vector2.ZERO
  for p in poly:centre+=p
  centre/=poly.size()
  for j in poly.size():
   var a:=poly[j]
   var b:=poly[(j+1)%poly.size()]
   # Subdivide border edges along the pumpkin's ribbed skin to prevent gaps.
   for k in 6:
    var p:=a.lerp(b,float(k)/6.)
    var q:=a.lerp(b,float(k+1)/6.)
    var out:=S*(centre.x-(p.x+q.x)*.5)+UP*(centre.y-(p.y+q.y)*.5)
    var skin_p:=_surface(p.x,p.y)
    var skin_q:=_surface(q.x,q.y)
    var recess:=.026 if i<4 else .031
    var in_p:=_surface(p.x,p.y,recess)
    var in_q:=_surface(q.x,q.y,recess)
    var inside:=Color("9b451a") if i<4 else Color("52344d")
    _face(walls,skin_p,skin_q,in_q,out,inside)
    _face(walls,skin_p,in_q,in_p,out,inside.lightened(.12))
  if i<4:
   var idx:=Geometry2D.triangulate_polygon(poly)
   for j in range(0,idx.size(),3):
    var p:=centre+(poly[idx[j]]-centre)*1.16
    var q:=centre+(poly[idx[j+1]]-centre)*1.16
    var r:=centre+(poly[idx[j+2]]-centre)*1.16
    _curved_glow(lit,p,q,r,3)
  else:
   var idx:=Geometry2D.triangulate_polygon(poly)
   for j in range(0,idx.size(),3):
    var p:=centre+(poly[idx[j]]-centre)*1.055
    var q:=centre+(poly[idx[j+1]]-centre)*1.055
    var r:=centre+(poly[idx[j+2]]-centre)*1.055
    _curved_door(door,p,q,r,3)
 _install(parent,"TenRibPumpkinShell",skin,.69)
 _install(parent,"DeepCarvingSideWalls",walls,.76,true)
 _install(parent,"RecessedWoodenDoor",door,.89,true)
 var fire:=ShaderMaterial.new()
 fire.shader=Lantern
 fire.set_shader_parameter("cooling",1. if broken else 0.)
 _install(parent,"InnerAmberLantern",lit,.59,true,fire)

static func _curved_glow(st: SurfaceTool,p: Vector2,q: Vector2,r: Vector2,steps: int) -> void:
 if steps==0:
  _face(st,_surface(p.x,p.y,.032),_surface(q.x,q.y,.032),_surface(r.x,r.y,.032),F,PALE)
  return
 var pq:=p.lerp(q,.5)
 var qr:=q.lerp(r,.5)
 var rp:=r.lerp(p,.5)
 _curved_glow(st,p,pq,rp,steps-1)
 _curved_glow(st,pq,q,qr,steps-1)
 _curved_glow(st,qr,r,rp,steps-1)
 _curved_glow(st,pq,qr,rp,steps-1)
static func _curved_door(st: SurfaceTool,p: Vector2,q: Vector2,r: Vector2,n: int) -> void:
 if n==0:
  var mid:=(p+q+r)/3.
  var grain:=.12*sin(mid.x*43.+.9)+.045*sin(mid.x*118.+mid.y*19.)
  var color:=Color("301a13").lightened(.039+grain*.18)
  _face(st,_surface(p.x,p.y,.033),_surface(q.x,q.y,.033),_surface(r.x,r.y,.033),F,color)
  return
 var pq:=p.lerp(q,.5)
 var qr:=q.lerp(r,.5)
 var rp:=r.lerp(p,.5)
 _curved_door(st,p,pq,rp,n-1)
 _curved_door(st,pq,q,qr,n-1)
 _curved_door(st,qr,r,rp,n-1)
 _curved_door(st,pq,qr,rp,n-1)
static func _towers(parent: Node3D,broken: bool) -> void:
 var c:=Craft.new()
 var warm:=Color("b34c22")
 # Small faceted shared earth shelf; no foreground ashlar wall blocks the pumpkin houses.
 c.egg(_p(-.307,0.,-.051),Vector3(.104,1.019,.338),"BakedEarthFoundation",Color("69422e"),Basis(UP,-S,F),10)
 c.egg(_p(-.267,0.,-.067),Vector3(.038,.978,.319),"FoundationMoss",Color("716039"),Basis(UP,-S,F),12)
 for i in 19:
  var a:=float(i)*2.399
  var u:=cos(a)*(.39+.057*sin(i*1.73))
  var d:=.111+sin(a)*.112
  if absf(u)<.144 and d>.11:continue
  c.egg(_p(-.278+.016*sin(i*2.1),u,d),Vector3(.044,.035+.017*absf(sin(a)),.031),"SporadicFoundationStones",Color("a37e53"),Basis.IDENTITY,6)
 # Two main pumpkin houses feed into short spires, divided by nearby miniature turrets.
 for side:float in [-1.,1.]:
  var u:=side*.343
  _gourd_home(c,_p(-.065,u,-.053),Vector3(.181,.188,.133),"BulbousOrangeHouse")
  _gourd_home(c,_p(-.161,side*.432,-.081),Vector3(.124,.121,.106),"LittlePumpkinLeanTo")
  _arched_window(c,_p(-.025,side*.403,.074),.078,.094)
  _arched_window(c,_p(-.139,side*.506,.012),.039,.046)
  _spire(c,.107,u,-.080,.103,.135,.218,side*.016)
  _spire(c,.272,side*.198,-.111,.067,.071,.157,-side*.016)
  # Deep purple joining gables: walls visibly meet underneath, not towers set on top.
  _gable(c,.136,side*.221,-.003,.263,.194,.092,warm,"ConnectingHippedEaves")
  _gable(c,.219,side*.105,-.104,.247,.198,.097,Color("a34d2d"),"ConnectingHippedEaves")
  var fence_pos:=_p(-.258,side*.294,.094)
  for k in 4:
   var d:=fence_pos+S*(float(k)*.044-.066)
   c.rod(d,d+UP*.031,.007,"EntryFencePosts",Color("77503c"),.004,6)
  c.rod(fence_pos-S*.075+UP*.014,fence_pos+S*.075+UP*.014,.005,"EntryFenceRails",Color("a86d40"),.005,6)
 # The central attic is a short, broad building with its own three-dimensional
 # golden front window, sand-coloured plaster, framing and slightly asymmetric roof.
 var attic:=_p(.373,0.,-.018)
 _box(c,attic,Vector3(.266,.181,.209),"CentralAtticWalls",Color("cd6f28"))
 _arched_window(c,_p(.398,0.,.089),.062,.092)
 for side:float in [-1.,1.]:
  _box(c,_p(.373,side*.105,.094),Vector3(.016,.177,.021),"AtticPurpleHalfTimber",PLUM)
  _box(c,_p(.312,side*.065,.094),Vector3(.071,.017,.017),"AtticPurpleHalfTimber",PLUM)
 _gable(c,.446,0.,-.018,.328,.257,.125,Color("c46a29"),"CentralPurpleGable")
 _arched_window(c,_p(.483,0.,.115),.040,.051)
 _spire(c,.477,0.,-.071,.124,.022,.209,.025)
 for node in c.mount(parent):
  if node.name=="LitWindows":
   var m:=ShaderMaterial.new()
   m.shader=Lantern
   m.set_shader_parameter("cooling",.83 if broken else .11)
   m.set_shader_parameter("muted",.44)
   node.material_override=m

static func _spire(c: RefCounted,x: float,u: float,d: float,r: float,wall_h: float,h: float,hook: float) -> void:
 var base:=_p(x,u,d)
 # Towers are pumpkin shoulders or compact lantern attics, not long tubes.
 c.rod(base,base+UP*wall_h,r*.80,"ShortAmberLanternTowers",GOURD,r*.79,11)
 var sill:=base+UP*wall_h
 c.rod(sill-UP*.009,sill+UP*.012,r*1.13,"DeepPurpleEaves",Color("3e2052"),r*1.10,12)
 c.rod(sill+UP*.012,sill+UP*(h*.42),r*1.10,"PurpleSpireClayTiles",PLUM,r*.61,12)
 c.rod(sill+UP*(h*.42),sill+UP*(h*.72)+S*hook*.39,r*.61,"PurpleSpireClayTiles",PLUM.lightened(.07),r*.29,12)
 c.rod(sill+UP*(h*.72)+S*hook*.39,sill+UP*h+S*hook,r*.29,"PurpleSpireClayTiles",PLUM.lightened(.14),.003,11)
 for i in range(1,4):
  var v:=float(i)/5.
  var ring:=sill+UP*(h*v)+S*hook*v*.38
  var radius:=r*(1.13-v*1.12)
  c.rod(ring,ring+UP*.005,radius,"TileBands",Color("744685"),radius*.96,12)
 if wall_h>.058:
  _arched_window(c,_p(x+wall_h*.51,u,d+r*.77),r*.52,minf(wall_h*.79,.079))
 c.egg(sill+UP*h+S*hook,Vector3.ONE*r*.16,"CopperFinials",Color("dd9e40"),Basis.IDENTITY,7)

static func _gable(c: RefCounted,base_x: float,u: float,d: float,width: float,deep: float,h: float,wall: Color,label: String) -> void:
 var a:=_p(base_x,u-width*.5,d-deep*.5)
 var b:=_p(base_x,u+width*.5,d-deep*.5)
 var r:=_p(base_x+h,u+width*.04,d-deep*.5)
 var delta:=F*deep
 var st:=SurfaceTool.new()
 st.begin(Mesh.PRIMITIVE_TRIANGLES)
 _face(st,a,r,r+delta,-S,Color.WHITE)
 _face(st,a,r+delta,a+delta,-S,Color.WHITE)
 _face(st,b,r+delta,r,S,Color.WHITE)
 _face(st,b,b+delta,r+delta,S,Color.WHITE)
 st.index()
 c.add(st.commit(),Transform3D.IDENTITY,label,PLUM)
 var gable:=SurfaceTool.new()
 gable.begin(Mesh.PRIMITIVE_TRIANGLES)
 _face(gable,a+delta-F*.008,b+delta-F*.008,r+delta-F*.008,F,Color.WHITE)
 _face(gable,a,b,r,-F,Color.WHITE)
 gable.index()
 c.add(gable.commit(),Transform3D.IDENTITY,"GablePlaster",wall)
 c.rod(a+delta,r+delta,.010,"GablePurpleFascias",PLUM.darkened(.18),.008,7)
 c.rod(b+delta,r+delta,.010,"GablePurpleFascias",PLUM.darkened(.18),.008,7)
 for j in 3:
  var f:=(float(j)+1.)/4.
  var l:=a.lerp(r,f)
  var q:=b.lerp(r,f)
  c.rod(l+S*.003,l+delta+S*.003,.003,"TileBands",Color("744685"),.003,5)
  c.rod(q-S*.003,q+delta-S*.003,.003,"TileBands",Color("744685"),.003,5)

static func _gourd_home(c: RefCounted,origin: Vector3,sizes: Vector3,label: String) -> void:
 var st:=SurfaceTool.new()
 st.begin(Mesh.PRIMITIVE_TRIANGLES)
 for i in 14:
  var t:=PI*float(i)/14.
  var u:=PI*float(i+1)/14.
  for j in 40:
   var a:=TAU*float(j)/40.
   var b:=TAU*float(j+1)/40.
   var out:=UP*cos((t+u)*.5+PI)+S*sin((a+b)*.5)+F*cos((a+b)*.5)
   var p:=_pod_point(origin,sizes,t,a)
   var q:=_pod_point(origin,sizes,u,a)
   var r:=_pod_point(origin,sizes,u,b)
   var v:=_pod_point(origin,sizes,t,b)
   _face(st,p,q,r,out,Color.WHITE)
   _face(st,p,r,v,out,Color.WHITE)
 st.index()
 c.add(st.commit(),Transform3D.IDENTITY,label,Color("dd6b1a"))

static func _pod_point(origin: Vector3,sizes: Vector3,t: float,a: float) -> Vector3:
 return _ripe_gourd(origin,sizes,clampf(t/PI,0.,1.),a+.098)


static func _box(c: RefCounted,p: Vector3,size: Vector3,label: String,color: Color) -> void:
 var b:=BoxMesh.new()
 b.size=size
 c.add(b,Transform3D(Basis(S,UP,F),p),label,color)
static func _arched_window(c: RefCounted,center: Vector3,width: float,height: float) -> void:
 _arch(c,center,width*1.24,height*1.14,"ArchedWindowPurpleTrim",Color("532269"),.012)
 _arch(c,center+F*.012,width,height,"LitWindows",PALE,.007)
 _box(c,center+F*.018-UP*.005,Vector3(.005,height*.72,.005),"WindowMullions",Color("a14f24"))
 _box(c,center+F*.013-UP*(height*.53),Vector3(width*1.28,.012,.028),"PurpleWindowSills",Color("734385"))

static func _arch(c: RefCounted,center: Vector3,width: float,height: float,label: String,tint: Color,depth: float) -> void:
 _box(c,center-UP*height*.13,Vector3(width,height*.72,depth),label,tint)
 var dome:=center+UP*height*.21
 c.rod(dome-F*depth*.49,dome+F*depth*.49,width*.50,label,tint,width*.50,14)


static func _foundation(parent: Node3D) -> void:
 var c:=Craft.new()
 var origin:=_p(-.428,0.,-.010)
 c.rod(origin-UP*.053,origin+UP*.145,.066,"StemCollar",Color("5a4821"),.153,12)
 for i in 11:
  var a:=float(i)*TAU/11.
  var side:=S*cos(a)+F*sin(a)
  var start:=origin-UP*.025
  var mid:=origin+UP*.052+side*.064
  var tip:=origin+UP*(.109+.016*(i%3))+side*(.172+.012*(i%4))
  c.leaf(start,mid,tip,.031,"PumpkinFoundationLeaves",LEAF.lerp(Color("91a23c"),float(i%3)*.19),1.24)
  c.rod(start,mid,.011,"RootJoin",Color("765833"),.009,6)
 c.mount(parent)

static func _bridge(parent: Node3D,broken: bool) -> void:
 var c:=Craft.new()
 for i in 3:
  var f:=float(i)
  var x:=-.283-.024*f
  var depth:=.157+.040*f
  var w:=.209+.016*f
  _box(c,_p(x,0.,depth),Vector3(w,.032,.061),"StairSandstone",Color("ad7655"))
  _box(c,_p(x+.017,0.,depth+.005),Vector3(w-.022,.006,.054),"StairAmberNosing",Color("dd9e44"))
 var doorway:=_cavities()[4]
 for i in range(1,doorway.size()):
  var p:=doorway[i]
  var q:=doorway[(i+1)%doorway.size()]
  var a:=_surface(p.x*1.07,p.y,-.003)
  var b:=_surface(q.x*1.07,q.y,-.003)
  c.rod(a,b,.009,"AmberDoorArch",Color("d67d35"),.007,8)
 for side:float in [-1.,1.]:
  var pos:=_p(-.219,side*.140,.241)
  _box(c,pos,Vector3(.023,.040,.035),"LanternDarkFrames",Color("56324c"))
  _box(c,pos+F*.020,Vector3(.019,.027,.008),"LanternPosts",PALE)
 # A dark wood strap and bronze knob read as a door rather than an empty hole.
 # The wood panel itself follows the pumpkin surface at recessed depth.
 for i in 5:
  var a:=(float(i)-2.)*.096
  var p:=_surface(a,-.340,.024)
  var q:=_surface(a,-.186-.027*absf(a)*3.8,.024)
  c.rod(p,q,.0013,"WoodPlankJoints",Color("39241b"),.0018,5)
 for h:float in [-.301,-.230]:
  var a:=_surface(-.222,h,.019)
  var b:=_surface(.225,h+.002,.019)
  c.rod(a,b,.004,"DoorIronwoodStraps",Color("603420"),.004,7)
 c.egg(_surface(.109,-.260,.014),Vector3(.012,.013,.013),"BronzeDoorKnob",Color("d49338"),Basis.IDENTITY,9)
 for node in c.mount(parent):
  if node.name in ["LanternPosts","StairAmberNosing"]:
   var m:=ShaderMaterial.new()
   m.shader=Lantern
   m.set_shader_parameter("cooling",.81 if broken else .08)
   m.set_shader_parameter("muted",.83 if node.name=="StairAmberNosing" else .53)
   node.material_override=m



static func _bat_wing(parent: Node3D,side: float) -> Node3D:
 var pin:=Node3D.new()
 pin.name="BatWingLeft" if side<0. else "BatWingRight"
 parent.add_child(pin)
 var st:=SurfaceTool.new()
 st.begin(Mesh.PRIMITIVE_TRIANGLES)
 var vertices: Array[Vector3]=[Vector3.ZERO,_p(.014,side*.019,0.),_p(.024,side*.047,0.),_p(.012,side*.064,-.002),_p(-.012,side*.050,0.),_p(-.005,side*.036,0.),_p(-.023,side*.027,-.001),_p(-.009,side*.018,0.),_p(-.015,side*.009,0.)]
 for i in range(1,vertices.size()-1):
  _face(st,Vector3.ZERO,vertices[i],vertices[i+1],F,Color("321b43").lerp(Color("56406d"),float(i%2)*.21))
 _install(pin,"BatWingMembrane",st,.84,true)
 return pin

static func _bats(parent: Node3D,broken: bool) -> void:
 if broken:return
 for i in 2:
  var facing: float=-1. if i==0 else 1.
  var turn:=Node3D.new()
  turn.name="BattlementPatrol%02d"%i
  turn.position=_p(.411+.057*float(i),facing*.553,.093)
  parent.add_child(turn)
  var bat:=Node3D.new()
  bat.name="FlyingBat"
  bat.rotation.x=facing*.18
  bat.scale=Vector3.ONE*1.27
  turn.add_child(bat)
  var c:=Craft.new()
  c.egg(Vector3.ZERO,Vector3(.030,.012,.017),"BatBody",Color("321b43"),Basis.IDENTITY,7)
  for side:float in [-1.,1.]:
   c.rod(_p(.006,side*.004,0.),_p(.023,side*.010,0.),.005,"BatEars",PLUM,.001,5)
  c.mount(bat)
  for side:float in [-1.,1.]:
   var flap:=_bat_wing(bat,side)
   if flap.is_inside_tree():
    var swing:=flap.create_tween().set_loops()
    swing.tween_property(flap,"rotation:x",side*.71,.145+.010*i).from(side*-.68)
    swing.tween_property(flap,"rotation:x",side*-.68,.159+.008*i)
  if turn.is_inside_tree():
   var at:=turn.position
   var motion:=turn.create_tween().set_loops()
   motion.tween_property(turn,"position",at+_p(.047,facing*.042,.040),1.02+.16*i).set_trans(Tween.TRANS_SINE)
   motion.tween_property(turn,"position",at+_p(-.035,facing*.021,-.026),1.14+.12*i).set_trans(Tween.TRANS_SINE)
   motion.tween_property(turn,"position",at,.88+.09*i).set_trans(Tween.TRANS_SINE)

