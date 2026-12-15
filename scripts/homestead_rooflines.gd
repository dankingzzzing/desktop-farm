extends RefCounted

# Working details live on the movable site, never on an imported model.
# All opaque parts of each new roof or fitting share one painted surface.
const Craft := preload("res://scripts/mesh_craft.gd")
const Trim := preload("res://scripts/homestead_trim.gd")
const OAK := Color("825139")
const BRASS := Color("da9535")
const ROPE := Color("e6bd81")
const CREAM := Color("ffdfa2")
const METAL := Color("3f555c")
const COPPER := Color("bb5b39")

static func freight_rail(porch: Node3D,height: float,front: float,span: float) -> void:
 var c:=Craft.new()
 # A trolley parked off centre leaves both the walkway and the doors clear.
 var rail:=Vector3(0,height-.105,front+.008)
 c.box(rail,Vector3(span,.137,.11),"Track",METAL)
 for side in [-1.,1.]:
  c.box(rail+Vector3(0,.065*side,0),Vector3(span,.029,.149),"Lip",BRASS)
  c.box(rail+Vector3((span*.5-.14)*side,0,0),Vector3(.155,.19,.142),"Stop",OAK)
  for i in 4:
   var bolt:=rail+Vector3((.18+i*.41)*side,0,.05)
   c.rod(bolt,bolt+Vector3.BACK*.032,.026,"Bolt",CREAM,-1.,6)
 var pulley:=rail+Vector3(.93,-.17,0)
 c.box(pulley+Vector3.UP*.108,Vector3(.29,.205,.16),"Track",METAL)
 for side in [-1.,1.]:
  var wheel:=pulley+Vector3(.082*side,.18,.074)
  c.rod(wheel,wheel+Vector3.BACK*.028,.059,"Lip",BRASS,-1.,10)
  c.rod(pulley+Vector3(.078*side,0,0),pulley+Vector3(.049*side,-.275,0),.016,"Hemp",ROPE,-1.,6)
 for p in [pulley,pulley+Vector3.DOWN*.275]:
  c.rod(p-Vector3.BACK*.071,p+Vector3.BACK*.071,.108,"Wheel",OAK,-1.,10)
  c.rod(p+Vector3.BACK*.071,p+Vector3.BACK*.084,.067,"Lip",BRASS,-1.,10)
  c.rod(p+Vector3.BACK*.084,p+Vector3.BACK*.096,.029,"Track",METAL,-1.,6)
 var eye:=pulley+Vector3.DOWN*.424
 for i in 8:
  var a:=Vector2.from_angle(TAU*i/8.)*.055
  var b:=Vector2.from_angle(TAU*(i+1)/8.)*.055
  c.rod(eye+Vector3(a.x,a.y,0),eye+Vector3(b.x,b.y,0),.016,"Track",METAL,-1.,5)
 Trim._mount(porch,c,"LoadingTackle")

static func drying_rail(stack: Node3D) -> void:
 var c:=Craft.new()
 # Suspend herbs from the existing stove roof, behind the optional yard awning.
 var beam:=Vector3(1.74,-.652,.411)
 c.rod(beam-Vector3.RIGHT*.705,beam+Vector3.RIGHT*.705,.032,"Oak",OAK)
 for side in [-1.,1.]:
  var hook: Vector3=beam+Vector3.RIGHT*side*.603
  c.rod(hook,hook+Vector3.UP*.094,.024,"Brass",BRASS)
 for i in 3:
  var tie:=beam+Vector3((i-1)*.361,-.098-.029*float(i%2),0)
  c.rod(tie,Vector3(tie.x,beam.y,tie.z),.012,"Twine",ROPE)
  for j in 5:
   var tip:=tie+Vector3((j-2)*.042,-.151-.045*cos(i*1.7+j),sin(j*2.4)*.036)
   c.rod(tie,tip,.012,"Stems",Color("607343"),.027,5)
   c.rod(tip,tip+Vector3((j-2)*.007,-.083,0),.036,"Pepper" if i==1 else "Sage",COPPER if i==1 else Color("829b49"),.007,5)
  c.rod(tie-Vector3.UP*.033,tie+Vector3.UP*.012,.046,"Twine",ROPE)
 Trim._mount(stack,c,"DryingBundles")

# A profile is drawn in a local vertical plane. The same joinery closes the
# ends of the greenhouse, north-light sorting shed and tiled kitchen vault.
static func annex(anchor: Node3D,site: String,extent: Vector2,eave: float) -> void:
 var c:=Craft.new()
 var transverse: bool=site!="house"
 var axis:=Basis(Vector3.UP,PI*.5) if transverse else Basis.IDENTITY
 var half: float=(extent.y if transverse else extent.x)*.5+.08
 var depth: float=(extent.x if transverse else extent.y)+.14
 var profile: Array[Vector2]
 var label: String
 var edge: Color
 var skin: Color
 match site:
  "house":
   label="OrchardGlasshouse"
   profile=[Vector2(-1.,0.),Vector2(-.78,.19),Vector2(-.43,.296),Vector2(.08,.331),Vector2(.59,.27),Vector2(1.,0.)]
   edge=Color("436e61")
   skin=Color("80b4ae")
  "warehouse":
   label="SortingSkylights"
   profile=[Vector2(-1.,0.),Vector2(-.89,.317),Vector2(-.04,.018),Vector2(.07,.317),Vector2(1.,0.)]
   edge=BRASS
   skin=Color("466c80")
  "kitchen":
   label="CopperBakehouse"
   profile=[Vector2(-1.,0.),Vector2(-.71,.227),Vector2(-.33,.376),Vector2(.33,.376),Vector2(.71,.227),Vector2(1.,0.)]
   edge=Color("f4b073")
   skin=COPPER
  _:return
 var shoulder:=Vector3.UP*eave
 var end:=axis.z*(depth*.5-.087)
 var ribs:=4 if site=="house" else (2 if site=="warehouse" else 6)
 for i in range(1,profile.size()):
  var a:=shoulder+axis.x*(profile[i-1].x*half)+Vector3.UP*profile[i-1].y
  var b:=shoulder+axis.x*(profile[i].x*half)+Vector3.UP*profile[i].y
  var glass: bool=site=="warehouse" and i%2==1
  var tint:=Color("8dc2c4") if glass else skin.lightened(.055*float(i%2))
  var face:=BoxMesh.new()
  face.size=Vector3(a.distance_to(b)+.026,.052,depth)
  var basis:=Basis((b-a).normalized(),axis.z.cross((b-a).normalized()),axis.z)
  c.add(face,Transform3D(basis,(a+b)*.5),"Skin"+tint.to_html(),tint)
  for sign_z in [-1.,1.]:
   var p: Vector3=a+end*sign_z
   var q: Vector3=b+end*sign_z
   Trim._quad(c,p,q,Vector3(q.x,eave-.073,q.z),Vector3(p.x,eave-.073,p.z),skin.darkened(.18))
  for j in ribs+1:
   var shift:=axis.z*((depth-.04)*(float(j)/ribs-.5))
   c.rod(a+shift,b+shift,.041 if j==0 or j==ribs else .032,"Binding",edge,-1.,6)
  if site!="house" or i==3:
   c.rod(b-axis.z*depth*.5,b+axis.z*depth*.5,.036,"Binding",edge,-1.,6)
 for side in [-1.,1.]:
  c.box(shoulder+Vector3(0,-.044,side*extent.y*.45),Vector3(extent.x,.095,.087),"Frame",OAK)
 if site=="kitchen":
  # The prep room, unlike the stove, vents through a ribbed copper lantern.
  var base:=Vector3(.34,eave+.364,0)
  c.rod(base,base+Vector3.UP*.211,.244,"Vent",METAL,-1.,10)
  for i in 3:
   var p:=base+Vector3.UP*(.038+i*.071)
   c.rod(p,p+Vector3.UP*.042,.29,"Rim",CREAM,.264,10)
  c.rod(base+Vector3.UP*.20,base+Vector3.UP*.28,.372,"Pot",COPPER,.316,12)
  c.rod(base+Vector3.UP*.28,base+Vector3.UP*.383,.316,"Cap",Color("dc8050"),.129,12)
  c.rod(base+Vector3.UP*.377,base+Vector3.UP*.431,.046,"Knob",BRASS,.084,8)
  c.rod(base+Vector3.UP*.431,base+Vector3.UP*.467,.084,"Knob",BRASS,.041,8)
 Trim._mount(anchor,c,label)
