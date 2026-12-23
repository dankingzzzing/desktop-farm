extends RefCounted
## A felt whirlwind tends its own tiny farm. All parts use the same local +Z front.
const IVORY := Color("d7b9ab")
const PEACH := Color("cba89c")
const PEARL := Color("edd3b8")
const DUSK := Color("aa8592")
const SHADE := Color("715069")
const WOOD := Color("80512f")
const TEAL := Color("13817c")
const RED := Color("ac4135")

class MillWheel extends Node3D:
 func _process(dt:float) -> void: rotation.z += .68*dt

static func build(parent:Node3D,form:int) -> void:
 if form==4: _storm(parent)
 elif form==5: _barn_wave(parent)

static func _part(root:Node3D,n:String,geo:Mesh,c:Color,e:float=0.) -> MeshInstance3D:
 var obj:=MeshInstance3D.new()
 obj.name=n
 obj.mesh=geo
 var m:=StandardMaterial3D.new()
 m.albedo_color=c
 m.roughness=.94
 m.metallic_specular=.16
 m.cull_mode=BaseMaterial3D.CULL_DISABLED
 if e>0:
  m.emission_enabled=true
  m.emission=c
  m.emission_energy_multiplier=e
 obj.material_override=m
 root.add_child(obj)
 return obj

static func _box(root:Node3D,n:String,p:Vector3,s:Vector3,c:Color,rot:float=0.) -> MeshInstance3D:
 var m:=BoxMesh.new()
 m.size=s
 var obj:=_part(root,n,m,c)
 obj.position=p
 obj.rotation.z=rot
 return obj

static func _sphere(root:Node3D,n:String,p:Vector3,s:Vector3,c:Color) -> MeshInstance3D:
 var m:=SphereMesh.new()
 m.radius=.5
 m.height=1.
 m.radial_segments=12
 m.rings=5
 var obj:=_part(root,n,m,c)
 obj.position=p
 obj.scale=s
 return obj

static func _bar(root:Node3D,n:String,a:Vector3,b:Vector3,r:float,c:Color,end:float=-1.) -> MeshInstance3D:
 var m:=CylinderMesh.new()
 m.height=a.distance_to(b)
 m.bottom_radius=r
 m.top_radius=r if end<0 else end
 m.radial_segments=8
 var obj:=_part(root,n,m,c)
 obj.position=(a+b)*.5
 obj.quaternion=Quaternion(Vector3.UP,(b-a).normalized())
 return obj

static func _tri(st:SurfaceTool,a:Vector3,b:Vector3,c:Vector3,shade:Color) -> void:
 if (b-a).cross(c-a).length_squared()<1e-15: return
 var normal:Vector3=(c-a).cross(b-a).normalized()
 for p in [a,b,c]:
  st.set_normal(normal)
  st.set_color(shade)
  st.add_vertex(p)

static func _finish(root:Node3D,n:String,st:SurfaceTool) -> void:
 var o:=_part(root,n,st.commit(),Color.WHITE)
 var mat:=o.material_override as StandardMaterial3D
 mat.vertex_color_use_as_albedo=true
 mat.vertex_color_is_srgb=true

## An elliptical tapered lock, not a path of beads. Catmull spine / bevelled cross section.
static func _lock(root:Node3D,n:String,p:Array,w:Array,c:Color,depth:float=.65) -> void:
 var st:=SurfaceTool.new()
 st.begin(Mesh.PRIMITIVE_TRIANGLES)
 var path:=PackedVector3Array()
 var rw:=PackedFloat32Array()
 for i in range(p.size()-1):
  var a:Vector3=p[maxi(i-1,0)]
  var b:Vector3=p[i]
  var d:Vector3=p[i+1]
  var e:Vector3=p[mini(i+2,p.size()-1)]
  for k in 4:
   var t:=float(k)*.25
   path.append(b.cubic_interpolate(d,a,e,t))
   rw.append(lerpf(w[i],w[i+1],t))
 path.append(p[-1]);rw.append(w[-1])
 var rings:Array=[]
 var prev:=Vector3.RIGHT
 for i in path.size():
  var t:Vector3=(path[mini(i+1,path.size()-1)]-path[maxi(0,i-1)]).normalized()
  var side:=Vector3(t.y,-t.x,0).normalized()
  if side.length_squared()<.001: side=prev
  if i>0 and prev.dot(side)<0.:side=-side
  prev=side
  var thick:=side.cross(t).normalized()
  var ring:=PackedVector3Array()
  for j in 8:
   var a:=TAU*j/8.
   ring.append(path[i]+rw[i]*(side*cos(a)+thick*sin(a)*depth))
  rings.append(ring)
 for i in range(path.size()-1):
  for j in 8:
   var k:=(j+1)%8
   var tint:=c.lerp(DUSK,.13+.095*(1.-sin(TAU*(j+.5)/8.))+.055*sin(.71*i+.17*j))
   _tri(st,rings[i][j],rings[i][k],rings[i+1][k],tint)
   _tri(st,rings[i][j],rings[i+1][k],rings[i+1][j],tint.lightened(.013))
 for j in 8:
  var k:=(j+1)%8
  _tri(st,path[0],rings[0][k],rings[0][j],c)
  _tri(st,path[-1],rings[-1][j],rings[-1][k],c)
 _finish(root,n,st)

static func _spiral(root:Node3D,n:String,height:float,phase:float,c:Color) -> void:
 var p:Array=[];var w:Array=[]
 for i in 26:
  var t:=float(i)/25.
  var a:=TAU*(1.76*t)+phase
  var r:=.016+.23*pow(t,.72)
  p.append(Vector3(cos(a)*r+.045*sin(t*TAU),.026+t*height,.77*r*sin(a)))
  w.append(lerpf(.018,.102,pow(t,.63))*minf(1.,(1.-t)*11.+.012))
 _lock(root,n,p,w,c,.91)

static func _eye(root:Node3D,sg:float) -> void:
 var st:=SurfaceTool.new()
 st.begin(Mesh.PRIMITIVE_TRIANGLES)
 var a:=Vector3(.025*sg,.994,.185)
 var b:=Vector3(.166*sg,1.048,.176)
 var c:=Vector3(.110*sg,.982,.187)
 _tri(st,a,b,c,Color.WHITE)
 var nd:=_part(root,"SaffronEye",st.commit(),Color("ffac20"),1.1)
 nd.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF

static func _storm(root:Node3D) -> void:
 for j in 3:
  _spiral(root,"TwistedFleece",.885,TAU*j/3.,[PEARL,PEACH,IVORY][j])
 # A single broad scarf describes an outer orbit, catching and tying both props in the storm.
 _lock(root,"LowFleeceLoop",[Vector3(-.02,.20,-.03),Vector3(.20,.33,.15),Vector3(.44,.42,.14),Vector3(.47,.51,.09),Vector3(.424,.54,.05),Vector3(.392,.515,.04)],[.045,.052,.035,.023,.018,.006],PEARL)
 _lock(root,"LassoingCurl",[Vector3(-.025,.92,-.13),Vector3(.29,.97,-.12),Vector3(.49,.89,-.03),Vector3(.50,.78,.09),Vector3(.28,.72,.18),Vector3(-.09,.67,.24),Vector3(-.49,.66,.14),Vector3(-.66,.78,.015),Vector3(-.61,.88,-.017),Vector3(-.52,.865,.003)],[.045,.047,.039,.035,.043,.052,.037,.026,.019,.006],IVORY)
 _sphere(root,"FleeceHoodDepth",Vector3(0,1.007,-.016),Vector3(.57,.34,.37),SHADE)
 _sphere(root,"ShadowUnderHood",Vector3(0,1.009,.051),Vector3(.47,.215,.214),Color("29192d"))
 _eye(root,-1);_eye(root,1)
 _lock(root,"HeavyEyebrowHood",[Vector3(-.253,.92,.095),Vector3(-.257,1.035,.125),Vector3(-.174,1.135,.12),Vector3(.025,1.169,.103),Vector3(.198,1.136,.062),Vector3(.291,1.067,.002)],[.04,.073,.11,.105,.091,.045],PEARL)
 _lock(root,"FoldedTopKnot",[Vector3(-.302,1.08,-.012),Vector3(-.199,1.19,.031),Vector3(-.022,1.239,.041),Vector3(.18,1.213,-.01),Vector3(.253,1.151,-.06)],[.012,.052,.069,.056,.016],PEACH)
 _lock(root,"WrapUnderEyes",[Vector3(-.235,1.007,.018),Vector3(-.191,.93,.142),Vector3(-.043,.911,.154),Vector3(.159,.95,.143),Vector3(.251,1.025,.062)],[.045,.063,.073,.067,.027],IVORY)
 var gear:=Node3D.new()
 root.add_child(gear)
 gear.position=Vector3(.44,1.09,-.050)
 gear.rotation.z=-.33
 _bar(gear,"RakeShaft",Vector3(0,-.31,0),Vector3(0,.224,0),.022,WOOD,.014)
 _box(gear,"RakeBeam",Vector3(0,.222,0),Vector3(.30,.041,.038),Color("68452e"))
 for j in 6:
  _bar(gear,"RakeTine",Vector3(-.128+.051*j,.238,0),Vector3(-.128+.051*j,.292,.019),.009,Color("ae8758"),.006)
 _cart(root)

static func _cart(root:Node3D)->void:
 var cart:=Node3D.new()
 root.add_child(cart)
 cart.position=Vector3(-.383,.575,.017)
 cart.rotation=Vector3(-.09,-.32,-.23)
 var st:=SurfaceTool.new()
 st.begin(Mesh.PRIMITIVE_TRIANGLES)
 var top:=[Vector3(-.187,.102,.103),Vector3(.171,.102,.105),Vector3(.171,.102,-.105),Vector3(-.187,.102,-.103)]
 var bt:=[Vector3(-.128,-.066,.060),Vector3(.093,-.066,.060),Vector3(.093,-.066,-.060),Vector3(-.128,-.066,-.060)]
 for j in 4:
  var k:=(j+1)%4
  _tri(st,top[j],bt[j],bt[k],RED)
  _tri(st,top[j],bt[k],top[k],RED.darkened(.07))
  _bar(cart,"CartRim",top[j],top[k],.012,Color("ce7661"))
 _tri(st,bt[0],bt[1],bt[2],RED.darkened(.29))
 _tri(st,bt[0],bt[2],bt[3],RED.darkened(.29))
 _finish(cart,"EnamelTray",st)
 _bar(cart,"CartTire",Vector3(-.092,-.116,-.05),Vector3(-.092,-.116,.061),.074,Color("352d3a"))
 _bar(cart,"CartHub",Vector3(-.092,-.116,.062),Vector3(-.092,-.116,.072),.041,Color("a57d57"))
 for sg in [-1.,1.]:
  _bar(cart,"CartHandle",Vector3(-.095,-.10,.062*sg),Vector3(.24,.041,.095*sg),.012,WOOD)

static func _barn_wave(root:Node3D)->void:
 # The dark rear stratum gives the crop of bright separate fleece locks an actual body.
 _lock(root,"WaveFoundation",[Vector3(0,.012,-.017),Vector3(-.02,.21,-.065),Vector3(-.12,.395,-.095),Vector3(-.35,.58,-.13),Vector3(-.43,.835,-.16),Vector3(-.395,1.057,-.16),Vector3(-.251,1.206,-.15),Vector3(-.065,1.22,-.09),Vector3(.037,1.125,-.03)],[.035,.16,.265,.204,.16,.15,.14,.104,.025],DUSK,1.04)
 _lock(root,"OverhangingBreaker",[Vector3(-.44,.73,-.12),Vector3(-.46,.924,-.09),Vector3(-.372,1.137,-.047),Vector3(-.213,1.255,-.01),Vector3(-.065,1.266,.031),Vector3(.050,1.219,.054),Vector3(.096,1.098,.060)],[.047,.137,.147,.137,.108,.081,.011],PEARL)
 _lock(root,"FoldInWave",[Vector3(-.50,.644,.012),Vector3(-.502,.86,.010),Vector3(-.425,1.030,.046),Vector3(-.323,1.15,.086),Vector3(-.16,1.20,.105),Vector3(-.072,1.154,.114),Vector3(-.062,1.093,.091)],[.032,.094,.091,.085,.093,.057,.007],IVORY)
 _lock(root,"UpperCurlCrest",[Vector3(-.55,.88,-.14),Vector3(-.50,1.08,-.115),Vector3(-.368,1.249,-.10),Vector3(-.19,1.329,-.088),Vector3(-.005,1.294,-.044)],[.024,.057,.076,.063,.019],PEACH)
 var barn:=Node3D.new()
 root.add_child(barn)
 barn.position=Vector3(-.002,.410,-.010)
 barn.rotation=Vector3(.038,-.31,.125)
 _make_barn(barn)
 # Turquoise twisted tether crosses the building diagonally above the doors, not over their X.
 for j in 2:
  var pts:Array=[];var ws:Array=[]
  for k in 35:
   var t:=k/34.
   var a:=TAU*3.6*t+PI*j
   pts.append(Vector3(lerpf(-.552,.491,t),.495+t*.53+.008*sin(a),.091+.185*sin(t*PI)+.008*cos(a)))
   ws.append(.0135)
  _lock(root,"TwinedTealLashing",pts,ws,TEAL.darkened(j*.16),1.)
 _lock(root,"LowerBreak",[Vector3(.004,.006,.0),Vector3(-.012,.173,.06),Vector3(-.17,.301,.103),Vector3(-.385,.414,.14),Vector3(-.508,.563,.106),Vector3(-.522,.717,.061),Vector3(-.47,.755,.047),Vector3(-.424,.7,.078)],[.026,.15,.191,.141,.1,.073,.05,.011],IVORY)
 _lock(root,"RightBreakingWave",[Vector3(-.012,.103,-.055),Vector3(.066,.23,.045),Vector3(.204,.334,.141),Vector3(.415,.477,.169),Vector3(.527,.668,.138),Vector3(.543,.777,.079),Vector3(.473,.845,.069),Vector3(.423,.806,.060)],[.058,.172,.196,.166,.110,.073,.043,.01],PEARL)
 _lock(root,"CrestOverlay",[Vector3(-.09,.132,.08),Vector3(.053,.247,.201),Vector3(.24,.392,.239),Vector3(.439,.551,.213),Vector3(.507,.693,.156)],[.027,.080,.079,.068,.018],PEACH)
 _mill(root)
 
static func _make_barn(p:Node3D)->void:
 var trim:=Color("efd0a0")
 _box(p,"CrimsonTimberBarn",Vector3(0,.160,0),Vector3(.49,.32,.268),RED)
 # Gabled attic and complete pitched roof with overhang.
 var st:=SurfaceTool.new();st.begin(Mesh.PRIMITIVE_TRIANGLES)
 for sign_z in [-1.,1.]:
  var z:float=.134*sign_z
  _tri(st,Vector3(-.245,.315,z),Vector3(0,.525,z),Vector3(.245,.315,z),RED.lightened(.035))
 _finish(p,"GabledLoft",st)
 for sg in [-1.,1.]:
  var x:float=sg
  var a:=Vector3(0,.532,0);var b:=Vector3(x*.273,.30,0)
  _box(p,"SlateRoof",.5*(a+b),Vector3(a.distance_to(b),.029,.338),Color("563c47"),Vector2(b.x-a.x,b.y-a.y).angle())
  var c:=a;c.z=.171
  var d:=b;d.z=.171
  _bar(p,"RoofFascia",c,d,.015,trim)
  _box(p,"FrontCorner",Vector3(.223*x,.166,.141),Vector3(.020,.33,.022),trim)
  _box(p,"DoorPanel",Vector3(.082*x,.136,.146),Vector3(.154,.237,.019),Color("864632"))
  _bar(p,"DoorBrace",Vector3(.006*x,.029,.161),Vector3(.154*x,.24,.161),.009,trim)
  _bar(p,"DoorBrace",Vector3(.154*x,.029,.161),Vector3(.006*x,.24,.161),.009,trim)
  _box(p,"DoorPost",Vector3(.164*x,.137,.163),Vector3(.018,.244,.019),trim)
 _box(p,"DoorHead",Vector3(0,.264,.157),Vector3(.352,.021,.023),trim)
 _box(p,"HayWindow",Vector3(0,.373,.142),Vector3(.075,.076,.017),Color("392e38"))
 for sg in [-1.,1.]:
  _box(p,"LoftFrame",Vector3(.043*sg,.374,.156),Vector3(.008,.081,.010),trim)
 _box(p,"WindowLintel",Vector3(0,.416,.156),Vector3(.093,.009,.01),trim)
 _box(p,"WindowSill",Vector3(0,.330,.156),Vector3(.093,.009,.01),trim)

static func _mill(root:Node3D)->void:
 var p:=Node3D.new();root.add_child(p)
 p.position=Vector3(.313,.553,-.036)
 p.rotation.z=-.15
 var hub:=Vector3(0,.52,0)
 for sg in [-1.,1.]:
  _bar(p,"TimberTowerLeg",Vector3(.098*sg,0,.04),hub+Vector3(.036*sg,-.012,.042),.018,WOOD,.014)
  _bar(p,"RearTowerLeg",Vector3(.084*sg,0,-.06),hub+Vector3(.025*sg,-.012,-.06),.016,WOOD,.011)
 _bar(p,"TowerCross",Vector3(-.088,.09,.05),Vector3(.06,.32,.05),.010,WOOD)
 _bar(p,"TowerCross",Vector3(.088,.09,.05),Vector3(-.06,.32,.05),.010,WOOD)
 _bar(p,"MillAxle",hub+Vector3(0,0,-.02),hub+Vector3(0,0,.113),.031,WOOD)
 var wheel:=MillWheel.new();p.add_child(wheel)
 wheel.position=hub+Vector3(0,0,.12)
 for j in 4:
  var arm:=Node3D.new();wheel.add_child(arm);arm.rotation.z=TAU*j/4.+.416
  _bar(arm,"WindSpar",Vector3.ZERO,Vector3(.012,.198,0),.008,WOOD,.006)
  var st:=SurfaceTool.new();st.begin(Mesh.PRIMITIVE_TRIANGLES)
  var a:=Vector3(-.013,.054,.004);var b:=Vector3(.018,.066,.005)
  var c:=Vector3(.061,.19,.002);var d:=Vector3(-.011,.192,.002)
  _tri(st,a,b,c,Color("c69762"));_tri(st,a,c,d,Color("d8ab77"))
  _finish(arm,"WoodenSails",st)
  for k in 2:
   var q:=.46+.31*k
   _bar(arm,"WindSlat",a.lerp(d,q)+Vector3(0,0,.004),b.lerp(c,q)+Vector3(0,0,.004),.0033,WOOD)
 _sphere(wheel,"HubCap",Vector3(0,0,.015),Vector3(.064,.063,.045),Color("bf8754"))
