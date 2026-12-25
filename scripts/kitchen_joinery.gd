extends RefCounted

# Build the joinery around the real cooking line, in local metres. No colliders,
# game state or decorative recipes: clear deck in front and working sink on right.
const Craft:=preload("res://scripts/mesh_craft.gd")
const Trim:=preload("res://scripts/homestead_trim.gd")
const OAK:=Color("925936")
const HONEY:=Color("d59852")
const PORCELAIN:=Color("fff0cc")
const IRON:=Color("424a47")
const SHADOW:=Color("503c31")
const JADE:=Color("356b62")
const BRASS:=Color("e3aa55")
const CLAY:=Color("b45635")
const MORTAR:=Color("dbb991")
const COPPER:=Color("ce713d")
const NAMES:=["OakTrestles","BrickHearth","BanquetPass"]

var craft:=Craft.new()

func build(parent: Node3D,tier: int) -> MeshInstance3D:
 var slab: Color=[Color("daac71"),Color("f2d9b2"),Color("cfe1cf")][tier-1]
 # Stone and butcher-block tops share an actual opening for the basin.
 _box(-.445,1.05,-.60,2.19,.10,.97,slab)
 _box(1.385,1.05,-.60,.31,.10,.97,slab)
 _box(.94,1.05,-.990,.58,.10,.19,slab)
 _box(.94,1.05,-.240,.58,.10,.25,slab)
 _box(0,1.023,-.107,3.10,.039,.024,[OAK,CLAY,BRASS][tier-1])
 match tier:
  1:_trestles()
  2:_hearth()
  3:_banquet()
 _wing_cupboards(tier)
 var label: String=NAMES[tier-1]
 Trim._mount(parent,craft,label)
 return parent.get_node(NodePath(label)) as MeshInstance3D

func _box(x: float,y: float,z: float,width: float,height: float,depth: float,tint: Color) -> void:
 craft.box(Vector3(x,y,z),Vector3(width,height,depth),tint.to_html(),tint)

func _disc(x: float,y: float,z: float,r: float,h: float,tint: Color,top: float=-1.) -> void:
 var p:=Vector3(x,y,z)
 _rod(p,p+Vector3.UP*h,r,tint.to_html(),tint,top,12)

func _plate(x: float,y: float,z: float,r: float) -> void:
 _disc(x,y,z,r*.66,.035,PORCELAIN,r)
 _disc(x,y+.035,z,r,.014,JADE)
 _disc(x,y+.049,z,r,.012,PORCELAIN,r*.85)

func _jar(x: float,y: float,z: float,h: float,tint: Color) -> void:
 _disc(x,y,z,.087,h-.044,tint,.10)
 _disc(x,y+h-.044,z,.10,.027,OAK)
 _disc(x,y+h-.018,z,.032,.018,HONEY)

func _trestles() -> void:
 # A workbench with daylight below it, cross-bracing and a single crock shelf.
 for x in [-1.396,-.41,.56,1.396]:
  for z in [-.936,-.225]:_box(x,.56,z,.108,.879,.112,OAK)
  _box(x,.91,-.588,.12,.18,.864,HONEY)
 for z in [-.91,-.22]:_box(0,.92,z,2.94,.16,.113,OAK)
 for x in [-1.396,-.41,.56,1.396]:
  _rod(Vector3(x,.916,-.184),Vector3(x,.916,-.143),.024,"Pegs",BRASS)
 for i in 3:_box(.49,.309,-.825+i*.228,1.95,.064,.21,HONEY)
 for dir in [-1.,1.]:
  _rod(Vector3(-.90-.45*dir,.19,-.267),Vector3(-.90+.45*dir,.86,-.267),.046,"Brace",HONEY)
 for i in 3:_plate(.027,.341+.059*i,-.454,.236)
 for i in 2:_jar(.84+.289*i,.341,-.407,.31-.07*i,[JADE,PORCELAIN][i])
 _box(.47,1.653,-.951,1.85,.081,.30,HONEY)
 for x in [-.32,1.33]:_box(x,1.526,-.98,.076,.22,.208,OAK)
 for i in 3:_jar(-.16+i*.305,1.693,-.954,.23-.036*i,[PORCELAIN,JADE,PORCELAIN][i])
 _hanging_tools(-.18,1.614,3)

func _hanging_tools(x: float,y: float,count: int) -> void:
 for i in count:
  var p:=Vector3(x+i*.286,y,-.856)
  var tip:=p-Vector3.UP*.273
  _rod(p,tip,.014,"Handles",OAK)
  if i%2==0:
   _rod(tip-Vector3.BACK*.014,tip+Vector3.BACK*.018,.039,"Ladles",IRON,.056,10)
  else:
   for k in 3:
    var tine:=tip+Vector3((k-1)*.026,0,0)
    _rod(tine,tine-Vector3.UP*.083,.007,"Forks",IRON)
   _box(tip.x,tip.y,tip.z,.068,.019,.015,IRON)

func _hearth() -> void:
 # Brick piers frame a deep wood-burning arch; the sink now has a cupboard.
 _box(-.925,.554,-.913,1.198,.86,.265,SHADOW)
 _box(-.925,.206,-.547,1.198,.164,.808,MORTAR)
 _box(-.925,.949,-.547,1.198,.11,.808,CLAY)
 for side in [-1.,1.]:
  var x: float=-.925+side*.458
  _box(x,.591,-.562,.28,.68,.746,MORTAR)
  for i in 5:_box(x,.35+i*.126,-.56,.291,.115,.794,CLAY.lightened(.054*float(i%2)))
 # A segmented voussoir ring, not a graphic painted onto cupboard doors.
 for i in 9:
  var angle: float=(float(i)+.5)*PI/9.
  var block:=BoxMesh.new()
  block.size=Vector3(.121,.142,.658)
  var at:=Vector3(-.925+.356*cos(angle),.472+.356*sin(angle),-.461)
  var tint:=MORTAR if i==4 else Color("cf8153").lightened(float(i%2)*.105)
  craft.add(block,Transform3D(Basis(Vector3.BACK,angle-PI*.5),at),tint.to_html(),tint)
 for side in [-1.,1.]:_box(-.925+side*.355,.38,-.46,.141,.194,.656,Color("c9754c"))
 for i in 3:
  var p:=Vector3(-1.09+.158*i,.364,-.683)
  _rod(p,p+Vector3(.008,.011*i,.435),.078,"Logs",OAK,.072,9)
  _rod(p+Vector3(.008,.011*i,.435),p+Vector3(.008,.011*i,.442),.058,"Cuts",HONEY,.062,9)
 _box(.58,.565,-.976,1.83,.87,.127,OAK)
 for x in [-.296,.505,1.433]:_box(x,.562,-.553,.081,.882,.803,OAK)
 for y in [.225,.564,.959]:_box(.102,y,-.541,.771,.07,.816,HONEY)
 for i in 2:_plate(-.073+i*.336,.599,-.37,.152)
 _jar(-.047,.26,-.437,.214,JADE)
 _jar(.217,.26,-.431,.241,PORCELAIN)
 for i in 2:
  var x:=.748+.443*i
  _box(x,.574,-.19,.43,.799,.095,Color("789676"))
  _box(x,.575,-.136,.34,.64,.02,Color("8fac7a"))
  _box(x,.698,-.108,.134,.028,.034,BRASS)
 _box(-.915,1.515,-1.034,1.19,.85,.10,MORTAR)
 for row in 5:
  for col in 4:
   _box(-1.36+.294*col,1.184+.161*row,-.975,.279,.147,.047,CLAY.lightened(.06*float((row+col)%3)))
 _box(.56,1.68,-.966,1.778,.086,.309,OAK)
 for x in [-.281,1.392]:_box(x,1.438,-.951,.075,.677,.169,HONEY)
 _hanging_tools(-.118,1.637,4)
 for i in 4:_jar(-.106+i*.303,1.723,-.96,.19+.026*float(i%2),[JADE,PORCELAIN,CLAY,PORCELAIN][i])

func _banquet() -> void:
 # Wide copper range, pull-out linen drawers and four distinct places to stack
 # the banquet dishes. The frame above the pass aligns with the rear prep wing.
 _box(0,.184,-.57,2.97,.127,.809,JADE)
 _box(-.934,.605,-.593,1.106,.753,.812,Color("32504b"))
 _box(-.934,.625,-.178,1.024,.649,.094,COPPER)
 for i in 2:
  var y:=.481+.296*i
  _box(-.934,y,-.127,.906,.227,.052,IRON)
  _box(-.934,y-.032,-.099,.719,.091,.016,Color("243232"))
  _box(-.934,y+.062,-.084,.62,.037,.045,BRASS)
  for sign_x in [-1.,1.]:
   var pivot:=Vector3(-.934+sign_x*.392,y+.058,-.109)
   _rod(pivot,pivot+Vector3.BACK*.043,.032,"Rivets",BRASS,.023,8)
 _box(.566,.608,-.987,1.853,.763,.097,Color("547e70"))
 for i in 3:
  var x:=.546+(i-1)*.604
  _box(x,.387,-.562,.59,.263,.807,JADE)
  _box(x,.389,-.145,.49,.185,.038,Color("569284"))
  _box(x,.389,-.11,.159,.036,.044,BRASS)
 for y in [.55,.956]:
  _box(.552,y,-.577,1.897,.068,.85,JADE)
  _box(.552,y,-.145,1.917,.028,.022,BRASS)
 for i in 5:
  var divider: float=-.356+i*.46
  _box(divider,.742,-.536,.057,.503,.796,JADE)
  _box(divider,.752,-.126,.039,.357,.033,Color("91b6a2"))
  _box(divider,.588,-.123,.059,.041,.043,BRASS)
 for i in 4:
  for j in [2,3,1,2][i]:_plate(-.126+i*.46,.584+.06*j,-.397,.183)
 _box(-.06,1.558,-1.058,2.844,.91,.099,JADE)
 _box(.529,1.543,-1.007,1.793,.745,.017,Color("42615b"))
 for x in [-.393,1.429]:
  _box(x,1.573,-.91,.101,.946,.201,OAK)
  for y in [1.153,1.904]:_box(x,y,-.899,.122,.075,.222,BRASS)
 for i in 3:_box(-.036+i*.561,1.621,-.990,.522,.554,.012,Color("84a99a"))
 _box(.523,1.516,-.91,1.774,.092,.263,JADE)
 _box(.523,1.510,-.771,1.792,.031,.025,BRASS)
 for i in 3:_jar(-.167+i*.234,1.562,-.886,.168+.026*float(i%2),[PORCELAIN,CLAY,PORCELAIN][i])
 for j in 3:_plate(.861,1.562+.06*j,-.885,.137)
 _box(.50,1.969,-.881,1.918,.125,.259,JADE)
 _box(.50,1.91,-.739,1.936,.03,.045,BRASS)
 # Clad the fixed extractor on three faces, clear of lid, spoon and smoke.
 for side in [-1.,1.]:_box(-1.+side*.401,1.953,-.625,.061,.259,.635,COPPER)
 _box(-1.,1.953,-.312,.863,.259,.056,COPPER)
 for y in [1.841,2.050]:_box(-1.,y,-.272,.90,.04,.047,BRASS)
 for i in 4:_box(-1.322+.214*i,1.948,-.274,.023,.192,.03,Color("f1a56b"))

## Real-height additional cabinetry at the two ends of the original counter.
## Storage is clearly distinct from the clickable cooking pot and serving desk.
func _wing_cupboards(tier:int)->void:
 var edge:=.918
 var tint:Color=[OAK,Color("809577"),JADE][tier-1]
 for side:float in [-1.,1.]:
  var x:=side*1.93
  _box(x,.92,-.68,.74,.10,.97,HONEY if tier==1 else MORTAR)
  for a:float in [-.294,.294]:
   _box(x+a,.501,-.68,.069,.743,.87,tint)
  _box(x,.31,-.68,.62,.063,.86,HONEY)
  _box(x,.50,-1.062,.65,.72,.061,tint)
  if tier>=2:
   _box(x,.655,-.229,.63,.40,.047,tint)
   _box(x,.667,-.195,.145,.03,.04,BRASS)
  else:
   _disc(x,.35,-.64,.116,.18,CLAY)
   _plate(x,.35,-.35,.139)
  _box(x,1.53,-1.064,.70,.056,.25,tint)
  _box(x,1.46,-1.143,.055,.15,.074,tint)
  if side<0:
   for i in 2:_jar(x-.15+.30*i,1.558,-1.037,.19+.035*i,Color("e7c995") if i==0 else JADE)
   for i in 3:_plate(x,edge+.052+.046*i,-.66,.173)
  else:
   _jar(x-.16,edge+.052,-.72,.241,CLAY)
   _jar(x+.15,edge+.052,-.72,.19,JADE)
   if tier>=3:
    for i in 2:_plate(x,1.558+.047*i,-.99,.14)

## Straight cookware cylinders have no axial curvature. Keep the same radial
## silhouette, endpoints, cap normals and color; avoid unused longitudinal rings.
func _rod(a:Vector3,b:Vector3,r:float,label:String,tint:Color,top:float=-1.,detail:int=8)->void:
 var d:=b-a
 if d.length()<.0001:return
 var m:=CylinderMesh.new()
 m.bottom_radius=r
 m.top_radius=r if top<0. else top
 m.height=d.length()
 m.radial_segments=detail
 m.rings=0
 craft.add(m,Transform3D(Basis(Quaternion(Vector3.UP,d.normalized())),(a+b)*.5),label,tint)