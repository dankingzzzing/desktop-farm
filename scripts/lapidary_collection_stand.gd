extends RefCounted
## Original counters and physically seated displays. All displayed meshes are
## caller-provided replays; this module creates no example gems or owned records.
const Craft=preload("res://scripts/mesh_craft.gd")
const OAK:=Color("9c6b4f")
const DARK:=Color("66483a")
const FELT:=Color("425c53")
const ENAMEL:=Color("527c70")
const BRASS:=Color("c99863")
const IVORY:=Color("efe3c3")
const INK:=Color("374845")
const CLAY:=Color("aa6856")
const BTN_HALF:=Vector3(.044,.036,.036)
const TRAY_POINT:=Vector3(.004,.078,-.073)
const BENCH_LIMIT:=Vector3(.522,.48,.425)
const ARCHIVE_LIMIT:=Vector3(.952,.353,.318)
const LOWER_LIMIT:=Vector3(.539,.365,.339)
const LOWER_AT:=Vector3(.443,1.278,-.520)
const PLACES:Dictionary={
 "PiecePrev":Vector3(-.326,.072,.298),"PieceNext":Vector3(-.210,.072,.298),
 "Collect":Vector3(-.077,.072,.298),"Sell":Vector3(.055,.072,.298),
 "Confirm":Vector3(.190,.072,.298),"Exit":Vector3(.327,.072,.298),
 "ArchivePrev":Vector3(-.226,.062,.407),"ArchiveNext":Vector3(-.097,.062,.407),
 "Current":Vector3(.105,.062,.407)}
const NAMES:Dictionary={"PiecePrev":"上件","PieceNext":"下件","Collect":"收藏","Sell":"出售",
 "Confirm":"长按确认","Exit":"离台","ArchivePrev":"上藏","ArchiveNext":"下藏","Current":"在手"}

static func _box(c,p:Vector3,size:Vector3,key:String,col:Color,tilt:float=0.)->void:
 var mesh:=BoxMesh.new()
 mesh.size=size
 c.add(mesh,Transform3D(Basis(Vector3.RIGHT,tilt),p),key,col)

static func _rod(c,a:Vector3,b:Vector3,r:float,key:String,col:Color,segments:int=7)->void:
 var delta:=b-a
 if delta.length_squared()<.00000001:return
 var mesh:=CylinderMesh.new()
 mesh.bottom_radius=r
 mesh.top_radius=r
 mesh.height=delta.length()
 mesh.radial_segments=segments
 mesh.rings=0
 c.add(mesh,Transform3D(Basis(Quaternion(Vector3.UP,delta.normalized())),(a+b)*.5),key,col)

static func _mat(col:Color,roughness:float,metal:float=0.)->StandardMaterial3D:
 var m:=StandardMaterial3D.new()
 m.albedo_color=col
 m.roughness=roughness
 m.metallic=metal
 return m

static func _node(parent:Node3D,key:String,pos:Vector3=Vector3.ZERO)->Node3D:
 var node:=Node3D.new()
 node.name=key
 node.position=pos
 parent.add_child(node)
 return node

static func label(parent:Node3D,key:String,text_:String,at:Vector3,scale_:float,tilt:float=0.,color:Color=INK)->Label3D:
 var l:=Label3D.new()
 l.name=key
 l.font=preload("res://assets/ui/fonts/LXGWWenKaiScreen.ttf")
 l.font_size=28
 l.outline_size=0
 l.pixel_size=scale_
 l.modulate=color
 l.rotation.x=tilt
 l.position=at
 l.text=text_
 l.double_sided=false
 parent.add_child(l)
 return l

static func _tray(c,at:Vector3,wide:float,deep:float)->void:
 _box(c,at-Vector3.UP*.032,Vector3(wide+.035,.047,deep+.030),"TrayWood",OAK)
 _box(c,at-Vector3.UP*.007,Vector3(wide,.014,deep),"FeltBed",FELT)
 for z:float in [-1.,1.]:
  _box(c,at+Vector3(0,-.003,z*(deep*.5+.008)),Vector3(wide+.033,.027,.016),"TrayRim",DARK)
 for x:float in [-1.,1.]:
  _box(c,at+Vector3(x*(wide*.5+.009),-.003,0),Vector3(.018,.027,deep),"TrayRim",DARK)
  _rod(c,at+Vector3(x*(wide*.5+.013),.014,-.071),at+Vector3(x*(wide*.5+.013),.014,.071),.005,"Inlay",BRASS)
 for x:float in [-1.,1.]:
  for z:float in [-1.,1.]:
   var p:=at+Vector3(x*(wide*.5+.009),.010,z*(deep*.5+.006))
   _rod(c,p-Vector3.UP*.002,p+Vector3.UP*.005,.008,"Inlay",BRASS,10)

static func mount(parent:Node3D)->Node3D:
 var stand:=_node(parent,"CollectionStand")
 var c=Craft.new()
 _box(c,Vector3(0,.030,.015),Vector3(.799,.033,.566),"CounterSole",DARK)
 _box(c,Vector3(0,.050,.012),Vector3(.779,.017,.552),"CounterTop",OAK)
 _tray(c,TRAY_POINT,.535,.435)
 _box(c,Vector3(0,.041,.299),Vector3(.770,.035,.119),"ConsoleEnamel",ENAMEL,-.08)
 _box(c,Vector3(-.070,.031,.403),Vector3(.510,.030,.083),"CounterTop",OAK)
 # A stamped reading plate sits behind the specimen. It doesn't state a
 # quote until the person selects an action and never hides behind that mesh.
 _box(c,Vector3(.267,.124,-.224),Vector3(.227,.149,.035),"LedgerCopper",BRASS,-.12)
 _box(c,Vector3(.267,.123,-.200),Vector3(.197,.124,.015),"LedgerCover",INK,-.12)
 label(stand,"DisplayKind","交割簿",Vector3(.267,.135,-.191),.00138,-.12,IVORY)
 var controls:=_node(stand,"Controls")
 var index:Dictionary={}
 for action:String in PLACES:
  var at:Vector3=PLACES[action]
  var anchor:=_node(controls,action,at)
  anchor.set_meta("j6_exchange_action",action)
  anchor.set_meta("j6_exchange_hit_half",BTN_HALF)
  index[action]=anchor
  _box(c,at-Vector3.UP*.016,Vector3(.092 if action=="Confirm" else .082,.024,.055),"Inlay",BRASS)
  var cap:=_node(anchor,"CapMotion")
  var shape=Craft.new()
  var color:Color=CLAY if action=="Confirm" else (ENAMEL if action=="Collect" else IVORY)
  _box(shape,Vector3.DOWN*.004,Vector3(.083 if action=="Confirm" else .072,.012,.048),"Cap",color)
  shape.mount(cap)
  label(cap,"CapLegend",NAMES[action],Vector3.UP*.005,.00056 if action=="Confirm" else .00076,-PI*.5,IVORY if action in ["Confirm","Collect"] else INK)
 stand.set_meta("controls",index)
 c.mount(stand,{"LedgerCopper":_mat(BRASS,.48,.44),"ConsoleEnamel":_mat(ENAMEL,.42,.12),"Inlay":_mat(BRASS,.45,.37)})
 _node(stand,"TradeTray",TRAY_POINT)
 return stand

static func mount_lower(archive_root:Node3D)->Node3D:
 var lower:=_node(archive_root,"LowerArchiveTray",LOWER_AT)
 var c=Craft.new()
 _tray(c,Vector3.ZERO,.553,.351)
 for x:float in [-.217,.217]:
  _box(c,Vector3(x,-.202,-.073),Vector3(.036,.376,.057),"ShelfPosts",DARK)
  _rod(c,Vector3(x,-.279,-.073),Vector3(x,-.063,.078),.013,"Inlay",BRASS,7)
 _box(c,Vector3(0,-.408,-.037),Vector3(.499,.033,.168),"TrayWood",OAK)
 c.mount(lower,{"Inlay":_mat(BRASS,.45,.37)})
 return lower

static func marker(rig:Node3D,key:String)->Vector3:
 var controls:Dictionary=rig.get_meta("controls",{})
 var n:=controls.get(key) as Node3D
 return n.global_position if is_instance_valid(n) else Vector3.INF

static func hold(rig:Node3D,pressed:bool)->void:
 if not is_instance_valid(rig):return
 var cap:=rig.get_node_or_null("Controls/Confirm/CapMotion") as Node3D
 if cap:cap.position.y=-.004 if pressed else 0.

static func _bounds(points:PackedVector3Array,basis:Basis)->AABB:
 var lo:=Vector3.INF
 var hi:=-Vector3.INF
 for p:Vector3 in points:
  var v:=basis*p
  lo=lo.min(v)
  hi=hi.max(v)
 return AABB(lo,hi-lo)

static func seat(child:MeshInstance3D,mesh:Mesh,face_normal:Vector3,extent:Vector3)->bool:
 # Full size, same mesh. Choose a readable placement that fits and put the
 # exact lowest vertex on the pad; never author a proxy specimen if it can't.
 if mesh==null:return false
 var points:=mesh.get_faces()
 if points.is_empty():return false
 var bases:Array[Basis]=[]
 if face_normal.length_squared()>.0001:
  for target:Vector3 in [Vector3(0,.43,.903),Vector3(0,.66,.751),Vector3(0,.89,.456),Vector3(0,.259,.966)]:
   var v:=target.normalized()
   var face:=Basis(Quaternion(face_normal.normalized(),v))
   for turn:float in [0.,.31,-.31,PI*.5,-PI*.5]:bases.append(Basis(v,turn)*face)
 for tip:float in [0.,PI*.5,-PI*.5]:
  for turn:float in [0.,PI*.5,-PI*.5,.30,-.30]:
   bases.append(Basis(Vector3.UP,turn)*Basis(Vector3.RIGHT,tip))
 for basis:Basis in bases:
  var bounds:=_bounds(points,basis)
  if bounds.size.x>extent.x or bounds.size.y>extent.y or bounds.size.z>extent.z:continue
  var center:=bounds.get_center()
  child.mesh=mesh
  child.transform=Transform3D(basis,Vector3(-center.x,-bounds.position.y,-center.z))
  return true
 return false
