extends RefCounted
## +30: a horned pepper-dragon crouched on volcanic glass. Local +X is the tip.
const Craft=preload("res://scripts/mesh_craft.gd")
const SunWeather=preload("res://shaders/forge_pepper_emperor_sun.gdshader")
const RED:=Color("881921")
const RED_BRIGHT:=Color("cc2d24")
const RED_SHADOW:=Color("4e1422")
const CHITIN:=Color("51152a")
const HORN:=Color("ffc487")
const GOLD:=Color("e68a22")
const ORB_AT:=Vector3(.556,.399,.058)

static func dress(parent: Node3D,fractured: bool=false) -> void:
 var exhibit:=Node3D.new()
 exhibit.name="PepperEmperor"
 exhibit.rotation.x=.38
 parent.add_child(exhibit)
 _base(exhibit,fractured)
 var dragon:=Node3D.new()
 dragon.name="HornedPepperDragon"
 exhibit.add_child(dragon)
 if fractured:
  dragon.position=Vector3(.049,-.049,-.012)
  dragon.rotation.x=.16
 _body(dragon)
 _head(dragon)
 _arm(dragon,-1.)
 _arm(dragon,1.)
 _wing(dragon,-1.,fractured)
 _wing(dragon,1.,fractured)
 _sun(exhibit,fractured)
 _orbit(exhibit,fractured)

static func _tri(st: SurfaceTool,a: Vector3,b: Vector3,c: Vector3,out: Vector3,color: Color) -> void:
 var n:=(c-a).cross(b-a)
 if n.length_squared()<.000000001:return
 n=n.normalized()
 var loop: Array[Vector3]=[a,b,c]
 if n.dot(out)<0.:
  loop=[a,c,b]
  n=-n
 for v in loop:
  st.set_normal(n)
  st.set_color(color)
  st.add_vertex(v)

static func _mount(parent: Node3D,label: String,st: SurfaceTool,roughness: float,metal: float=0.,two_sided: bool=false) -> MeshInstance3D:
 st.index()
 var mesh:=MeshInstance3D.new()
 mesh.name=label
 mesh.mesh=st.commit()
 var mat:=StandardMaterial3D.new()
 mat.vertex_color_use_as_albedo=true
 mat.vertex_color_is_srgb=true
 mat.metallic=metal
 mat.roughness=roughness
 if two_sided:mat.cull_mode=BaseMaterial3D.CULL_DISABLED
 mesh.material_override=mat
 parent.add_child(mesh)
 return mesh

static func _base(parent: Node3D,broken: bool) -> void:
 var st:=SurfaceTool.new()
 st.begin(Mesh.PRIMITIVE_TRIANGLES)
 var slabs: Array=[[-.470,.030,.041],[-.395,.084,.082],[-.226,.179,.106],[-.073,.246,.147],[.102,.276,.163],[.268,.323,.173],[.463,.350,.152],[.629,.302,.169],[.811,.259,.145],[.961,.185,.131],[1.085,.114,.106],[1.172,.033,.030],[1.216,.003,.003]]
 var sections: Array=[]
 for i in slabs.size():
  var row: Array=slabs[i]
  var ring: Array[Vector3]=[]
  for j in 10:
   var a:=TAU*float(j)/10.
   var r:=1.+.14*sin(i*6.4+j*8.5)
   var x: float=row[0]+(.034*sin(j*5.1+i*4.15) if i>1 and i<11 else 0.)
   var y:=float(row[2])*cos(a)*r
   var z:=float(row[1])*sin(a)*r
   if j==0:y*=.67
   if broken and i>=6:
    x+=.079
    z+=.106
    y-=.039
   ring.append(Vector3(x,y,z))
  sections.append(ring)
 for i in range(sections.size()-1):
  if broken and i==5:continue
  for j in 10:
   var k:=(j+1)%10
   var n:=Vector3(0.,cos((float(j)+.5)*TAU/10.),sin((float(j)+.5)*TAU/10.))
   var shade:=Color("211d2a").lerp(Color("653235"),.22+.12*sin(j*4.3+i*1.3))
   _tri(st,sections[i][j],sections[i+1][j],sections[i+1][k],n,shade)
   _tri(st,sections[i][j],sections[i+1][k],sections[i][k],n,shade.lerp(Color("554650"),.19+.16*sin(j*7.1+i*1.05)))
 for i in [0,sections.size()-1]+([5,6] if broken else []):
  var loop:Array=sections[i]
  var center: Vector3=(loop[0]+loop[5])*.5
  var n:=Vector3.LEFT if i in [0,6] else Vector3.RIGHT
  for j in 10:
   _tri(st,center,loop[j],loop[(j+1)%10],n,Color("39212c"))
 _mount(parent,"ChippedObsidianCaldera",st,.79,.19)
 var c:=Craft.new()
 for i in 14:
  var t:=float(i)/13.
  var x:=lerpf(-.342,1.116,t)
  var z:=(.09+.18*sin(t*PI))*(1. if i%3 else -1.)
  var y:=.077+.064*sin(t*PI)
  var scale:=.043+.031*sin(t*PI)+.022*(i%3)
  var p:=Vector3(x,y,z)
  if broken and i>=8:p+=Vector3(.07,-.03,.095)
  c.egg(p,Vector3(1.,.62,.80)*scale,"ObsidianChips%d"%(i%3),Color("39303e").lerp(Color("722d47"),float(i%3)*.19),Basis.from_euler(Vector3(i*.43,i*.13,i*.77)),6)
 for side: float in [-1.,1.]:
  for i in 7:
   var t:=float(i)/7.
   if broken and i==3:continue
   var a:=Vector3(-.332+t*1.28,.07+.070*sin(t*PI),side*(.042+.102*sin(t*PI)+.025*sin(t*25.)))
   var next:=t+1./7.
   var b:=Vector3(-.332+next*1.28,.07+.070*sin(next*PI),side*(.042+.102*sin(next*PI)+.025*sin(next*25.)))
   c.rod(a,b,.009,"MagmaFissures",Color("de4722"),.006,6)
   if i in [1,2,5]:
    c.rod(a,b+Vector3(.026,-.015,side*.080),.005,"MagmaFissures",Color("de4722"),.0025,5)
 for node in c.mount(parent):
  if node.name=="MagmaFissures":
   var glow:=node.material_override as StandardMaterial3D
   glow.emission_enabled=true
   glow.emission=Color("fa4417")
   glow.emission_energy_multiplier=.24 if broken else .40

static func _body(dragon: Node3D) -> void:
 var c:=Craft.new()
 var chain: Array[Vector3]=[Vector3(-.351,.070,.038),Vector3(-.245,.093,.118),Vector3(-.156,.136,.208),Vector3(.031,.175,.275),Vector3(.264,.218,.189),Vector3(.393,.233,-.030),Vector3(.571,.284,-.136),Vector3(.745,.312,-.172),Vector3(.853,.405,-.153),Vector3(.933,.510,-.117)]
 var sizes:Array=[.007,.027,.047,.070,.112,.144,.159,.138,.096,.081]
 for i in range(chain.size()-1):
  c.rod(chain[i],chain[i+1],sizes[i],"PepperScale%d"%(i%3),[RED,RED_BRIGHT,RED_SHADOW][i%3],sizes[i+1],10)
  c.egg(chain[i],Vector3(1.70,1.66,1.66)*float(sizes[i]),"PepperScale%d"%(i%3),[RED,RED_BRIGHT,RED_SHADOW][i%3],Basis.IDENTITY,9)
  if i not in [0,1,9]:
   var root:=chain[i]+Vector3.UP*float(sizes[i])*.76
   var reach:=Vector3(lerpf(-.08,-.035,float(i)/9.),lerpf(.058,.092,float(i)/9.),-.017)
   c.rod(root,root+reach,.030 if i<4 else .039,"SweptBackSpines",CHITIN,.001,5)
  if i>4:
   var p:=chain[i]+Vector3(.022,.004,.080)
   c.egg(p,Vector3(.120,.057,.131),"RibScutes%d"%(i%2),Color("bf4b2a").lerp(Color("e68135"),float(i%2)*.35),Basis(Vector3.RIGHT,.42),8)
 var chest:=Vector3(.743,.312,-.174)
 for side:float in [-1.,1.]:
  var leg:=chest+Vector3(-.218,-.136,side*.185)
  var ankle:=leg+Vector3(.144,-.038,side*.006)
  c.egg(leg+Vector3(.015,.022,0.),Vector3(.209,.116,.126),"FoldedHaunches",RED,Basis(Vector3.UP,side*.47),10)
  c.rod(leg,ankle,.054,"FoldedHaunches",RED,.040,8)
  c.egg(ankle,Vector3(.121,.048,.095),"ObsidianFeet",CHITIN,Basis.IDENTITY,8)
  for j in 3:
   var a:=ankle+Vector3(.041,.005,(float(j)-1.)*.029)
   c.rod(a,a+Vector3(.037,-.013,0.),.012,"FootClaws",HORN,.001,5)
  for j in 6:
   var t:=float(j)*.057
   var p:=chest+Vector3(.032-t,.083+.020*sin(float(j)*.86),side*(.095+.016*sin(j*1.6)))
   c.egg(p,Vector3(.095,.036,.032),"ScalesAcrossShoulders",RED_BRIGHT,Basis(Vector3.UP,side*.35),7)
 c.mount(dragon)

static func _bend(c: RefCounted,a: Vector3,b: Vector3,d: Vector3,r1: float,r2: float,r3: float,label: String,tint: Color) -> void:
 c.rod(a,b,r1,label,tint,r2,8)
 c.egg(b,Vector3.ONE*r2*1.80,label,tint,Basis.IDENTITY,8)
 c.rod(b,d,r2,label,tint,r3,8)

static func _head(dragon: Node3D) -> void:
 var c:=Craft.new()
 var skull:=Vector3(.984,.518,-.097)
 var nose:=Vector3(1.146,.503,-.041)
 var yaw:=Basis(Vector3.UP,-.31)
 c.egg(skull,Vector3(.250,.161,.182),"DragonSkull",RED,basis_for(yaw,.07),10)
 c.egg(nose-Vector3(.020,.005,0.),Vector3(.173,.095,.126),"SnoutBridge",RED_BRIGHT,yaw,10)
 c.egg(nose+Vector3(.044,-.016,.005),Vector3(.087,.075,.111),"ChiseledNose",RED,yaw,9)
 c.egg(nose+Vector3(-.015,-.055,0.),Vector3(.190,.044,.132),"GarnetJaw",CHITIN,yaw,9)
 c.egg(nose+Vector3(.024,-.046,.009),Vector3(.147,.024,.133),"MouthShadow",Color("271421"),yaw,9)
 for side:float in [-1.,1.]:
  var eye:=skull+Vector3(.047,.036,side*.090)
  c.egg(eye,Vector3(.055,.037,.013),"EyeSockets",Color("391420"),yaw,9)
  c.egg(eye+Vector3(0.,0.,side*.008),Vector3(.039,.024,.010),"AmberDragonEyes",Color("ffb64e"),yaw,9)
  c.egg(eye+Vector3(.009,0.,side*.013),Vector3(.008,.023,.005),"VerticalPupils",Color("2b1721"),yaw,8)
  _bend(c,eye+Vector3(-.053,.005,-side*.010),eye+Vector3(-.012,.025,side*.006),eye+Vector3(.045,.000,-side*.002),.026,.018,.005,"AngledBrowScales",RED_BRIGHT)
  c.egg(nose+Vector3(.051,.004,side*.032),Vector3(.023,.011,.015),"Nostrils",Color("301827"),yaw,7)
  for i in 2:
   var tooth:=nose+Vector3(.019-float(i)*.045,-.038,side*.056)
   c.rod(tooth,tooth+Vector3(-.005,-.029,0.),.010,"VisibleFangs",Color("edd2a9"),.0015,6)
  var horn:=skull+Vector3(-.064,.061,side*.066)
  var hinge:=horn+Vector3(-.078,.089,side*.067)
  var tip:=horn+Vector3(-.182,.118,side*.104)
  _bend(c,horn,hinge,tip,.036,.023,.001,"CrownHorns",Color("673127"))
  c.rod(hinge.lerp(tip,.43),tip,.012,"CrownHornTips",HORN,.001,7)
  for i in 3:
   var b:=skull+Vector3(-.086+float(i)*.037,-.022+float(i)*.017,side*.076)
   c.rod(b,b+Vector3(-.056,.015,side*(.064-float(i)*.010)),.021,"CheekFins",RED_SHADOW,.001,5)
 c.mount(dragon)

static func basis_for(basis: Basis,tilt: float) -> Basis:
 return basis*Basis(Vector3.BACK,tilt)

static func _arm(dragon: Node3D,side: float) -> void:
 var c:=Craft.new()
 var shoulder:=Vector3(.800,.315,-.119)+Vector3(0.,0.,side*.093)
 var elbow:=Vector3(.694,.246,.038+side*.277)
 var wrist:=Vector3(.449,.312,.048+side*.237)
 _bend(c,shoulder,elbow,wrist,.078,.055,.034,"SolarClawArms",RED)
 c.egg(shoulder,Vector3(.149,.152,.132),"DragonShoulder",RED_BRIGHT,Basis(Vector3.BACK,side*.25),10)
 c.egg(wrist,Vector3(.106,.071,.093),"SolarPalm",RED_BRIGHT,Basis.IDENTITY,9)
 for i in 4:
  var f:=float(i)
  var a:=wrist+Vector3(.003-f*.016,.012+f*.014,-side*(.013+f*.003))
  var b:=a+Vector3(-.057+f*.013,.044+f*.020,-side*(.033+f*.003))
  var tip:=b+Vector3(.038,.026,-side*.057)
  _bend(c,a,b,tip,.018,.011,.003,"GraspingTalons",RED_BRIGHT)
  c.rod(tip-Vector3(.015,.011,-side*.015),tip+Vector3(.017,.003,-side*.038),.010,"GoldenClawTips",HORN,.001,7)
 c.mount(dragon)

static func _curve(a: Vector3,b: Vector3,c: Vector3,t: float) -> Vector3:
 return a.lerp(b,t).lerp(b.lerp(c,t),t)

static func _wing(dragon: Node3D,side: float,broken: bool) -> void:
 var wing:=Node3D.new()
 wing.name="LeftEmperorWing" if side<0. else "RightEmperorWing"
 wing.position=Vector3(.718,.302,-.125+side*.089)
 dragon.add_child(wing)
 var c:=Craft.new()
 var st:=SurfaceTool.new()
 st.begin(Mesh.PRIMITIVE_TRIANGLES)
 var hinge:=Vector3(.132,.123,side*.189)
 var tips: Array[Vector3]=[Vector3(.457,.212,side*.523),Vector3(.224,.149,side*.671),Vector3(-.023,.092,side*.649),Vector3(-.308,.034,side*.529),Vector3(-.468,-.048,side*.278)]
 _bend(c,Vector3.ZERO,hinge,tips[0],.057,.043,.009,"UpperWingSpars",RED_BRIGHT)
 c.rod(hinge-Vector3(.020,.006,0.),hinge+Vector3(.040,.066,side*.016),.025,"JointHooks",CHITIN,.001,6)
 for i in tips.size():
  var tip:=tips[i]
  if i not in [0]:
   var joint:=hinge.lerp(tip,.47)+Vector3(.028,.024,side*.002)
   _bend(c,hinge,joint,tip,.031,.017,.002,"WingFingerBones",RED)
  c.rod(tip-Vector3(.011,.005,side*.011),tip+Vector3(-.019,-.028,side*.035),.008,"WingHooks",HORN,.001,6)
  if i==tips.size()-1:continue
  var next:=tips[i+1]
  var hollow:=tip.lerp(next,.5).lerp(hinge,.38)+Vector3(.014,-.018,-side*.030)
  var a0:=tip
  var a1:=tip.lerp(hinge,.54)+Vector3(.011,.041,0.)
  for k in 1+12:
   if k==0:continue
   var t:=float(k)/12.
   var b0:=_curve(tip,hollow,next,t)
   var b1:=b0.lerp(hinge,.54)+Vector3(.011,.041,0.)
   var col:=Color("ac362d").lerp(Color("64192b"),.13+float(i)*.125)
   if broken and i==2 and k in [5,6,7]:continue
   _tri(st,a0,b0,b1,Vector3.UP,col)
   _tri(st,a0,b1,a1,Vector3.UP,col.lerp(Color("d4542b"),.40))
   _tri(st,hinge,a1,b1,Vector3.UP,col.lerp(Color("ef9f46"),.64))
   a0=b0
   a1=b1
 var membrane:=_mount(wing,"ScallopedMembrane",st,.74,.02,true)
 membrane.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_ON
 c.mount(wing)
 if not wing.is_inside_tree():return
 if broken:
  wing.rotation.x=side*.48
  return
 var show:=wing.create_tween()
 show.tween_property(wing,"rotation:x",side*.034,.84).from(side*.61).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
 show.tween_callback(_flap.bind(wing,side))

static func _flap(wing: Node3D,side: float) -> void:
 var cycle:=wing.create_tween().set_loops()
 cycle.tween_property(wing,"rotation:x",side*-.074,1.86 if side<0. else 2.05).set_trans(Tween.TRANS_SINE)
 cycle.tween_property(wing,"rotation:x",side*.086,1.98 if side<0. else 2.14).set_trans(Tween.TRANS_SINE)

static func _sun(exhibit: Node3D,broken: bool) -> void:
 var orb:=MeshInstance3D.new()
 orb.name="RotatingAmberSun"
 orb.position=ORB_AT
 if broken:orb.position+=Vector3(.010,-.067,0.)
 var mesh:=SphereMesh.new()
 mesh.radius=.211 if broken else .236
 mesh.height=mesh.radius*2.
 mesh.radial_segments=48
 mesh.rings=28
 orb.mesh=mesh
 var m:=ShaderMaterial.new()
 m.shader=SunWeather
 m.set_shader_parameter("cooling",1. if broken else 0.)
 orb.material_override=m
 exhibit.add_child(orb)
 if not broken and orb.is_inside_tree():
  orb.create_tween().set_loops().tween_property(orb,"rotation:y",TAU,16.).from(0.)

static func _orbit(exhibit: Node3D,broken: bool) -> void:
 var system:=Node3D.new()
 system.name="GoldenPepperSeedOrbit"
 system.position=ORB_AT+Vector3(-.121,-.061,0.)
 system.basis=Basis(Vector3.BACK,deg_to_rad(-17.))
 exhibit.add_child(system)
 var rot:=Node3D.new()
 rot.name="RevolvingSeedPlane"
 system.add_child(rot)
 for i in (4 if broken else 12):
  var a:=TAU*float(i)/(4. if broken else 12.)+.155
  var seed:=Node3D.new()
  seed.name="PepperSeed%02d"%i
  seed.position=Vector3(cos(a)*(.560+.021*sin(i*1.87)),.034*sin(a*2.)+(.007 if i%2 else -.019),sin(a)*(.597+.024*cos(i*2.2)))
  seed.rotation=Vector3(-.4+.79*sin(i*5.4),a+.33,.12*i+.09)
  rot.add_child(seed)
  var st:=SurfaceTool.new()
  st.begin(Mesh.PRIMITIVE_TRIANGLES)
  var s:=.81+.31*float(i%4)/3.
  var silhouette: Array[Vector2]=[Vector2(-.037,0.),Vector2(-.022,-.017),Vector2(.005,-.025),Vector2(.032,-.016),Vector2(.043,.004),Vector2(.028,.020),Vector2(.001,.024),Vector2(-.028,.015)]
  for side:float in [-1.,1.]:
   for j in silhouette.size():
    var p:=silhouette[j]*s
    var q:=silhouette[(j+1)%silhouette.size()]*s
    var crust:=Color("ee9b3e") if j%2==0 else Color("ce6b25")
    _tri(st,Vector3(p.x,0.,p.y),Vector3(q.x,0.,q.y),Vector3(-.001,side*.011*s,.002),Vector3.UP*side,crust.lightened(.18 if side>0. else .02))
  var instance:=_mount(seed,"FacetPepperSeed",st,.63,.16)
  instance.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
  instance.set_meta("forge_decoration",true)
  var mat:=instance.material_override as StandardMaterial3D
  mat.emission_enabled=not broken
  mat.emission=Color("ef922b")
  mat.emission_energy_multiplier=.24
 if not broken and rot.is_inside_tree():
  rot.create_tween().set_loops().tween_property(rot,"rotation:y",TAU,10.4).from(0.)

