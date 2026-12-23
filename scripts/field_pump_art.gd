extends Node3D
## Compact field headworks. One pump only. Hydraulic points are shared by the
## model and the paid-water replay, rather than authored independently.
const Craft=preload("res://scripts/mesh_craft.gd")
const Art=preload("res://scripts/art_direction.gd")
const TANK:=Vector3(.454,0.,-.151)
const MOUTH:=Vector3(.49,.142,.004)
const FILTER:=Vector3(.274,.142,.319)
const EYE:=Vector3(.141,.142,.160)
const DISCHARGE:=Vector3(.115,.246,.160)
const OUT:=Vector3(.07,.05,-.005)
const CAST:=Color("61796f")
const IRON:=Color("42514b")
const COPPER:=Color("aa855a")
const FIELDSTONE:=Color("aca68e")
var _water:MeshInstance3D
var _escape:Node3D
var _tween:Tween
var _switch:Node3D
var _cock:Node3D

static func suction()->Array[Vector3]:
 # Cistern side outlet, cleanable strainer, removable union, axial pump inlet.
 return [MOUTH,Vector3(MOUTH.x,.142,FILTER.z),FILTER,Vector3(.030,.142,FILTER.z),Vector3(.030,.142,EYE.z),EYE]

static func discharge()->Array[Vector3]:
 return [DISCHARGE,Vector3(.115,.296,.16),Vector3(-.026,.296,.16),Vector3(-.026,.05,.16),Vector3(OUT.x,.05,.16),OUT]

static func _tube(k:RefCounted,points:Array[Vector3],r:float,group:String,col:Color)->void:
 for i in range(1,points.size()):
  k.rod(points[i-1],points[i],r,group,col,r,10)
  if i+1<points.size():k.egg(points[i],Vector3.ONE*r*2.06,group,col,Basis.IDENTITY,10)

static func _union(k:RefCounted,p:Vector3,axis:Vector3,r:float)->void:
 k.rod(p-axis*.009,p+axis*.009,r,"Unions",COPPER,r,8)

func build(tier:int)->void:
 var k:=Craft.new()
 # Four short stepped stones bed the control unit, a small settled sill rather
 # than a raised machinery pallet; the recessed well is built into its end.
 for i in 3:
  k.box(Vector3(.11+i*.186,-.046,.081),Vector3(.184,.105,.433),"Foundation",FIELDSTONE)
 k.rounded_box(Vector3(.260,-.054,.290),Vector3(.560,.108,.133),.014,"Foundation",FIELDSTONE)
 k.rounded_box(TANK+Vector3.DOWN*.055,Vector3(.410,.108,.400),.031,"Foundation",FIELDSTONE)
 # Open ten-sided stone-lined cistern, built as an actual cavity. Water cannot
 # escape through the side and the unfilled tank still reads as a hollow basin.
 var n:=12
 for j in n:
  var a:=TAU*j/n;var b:=TAU*(j+1)/n
  var u:=Vector3(cos(a)*.159,0.,sin(a)*.159)
  var v:=Vector3(cos(b)*.159,0.,sin(b)*.159)
  var basis:=Basis(Vector3.UP,-atan2(v.z-u.z,v.x-u.x))
  var panel:=BoxMesh.new();panel.size=Vector3(u.distance_to(v)+.006,.192,.038)
  k.add(panel,Transform3D(basis,TANK+(u+v)*.5+Vector3.UP*.080),"StoneWall",FIELDSTONE.darkened(.14))
  panel=BoxMesh.new();panel.size=Vector3(u.distance_to(v)-.002,.033,.050)
  k.add(panel,Transform3D(basis,TANK+(u+v)*.5+Vector3.UP*.189),"CutRim",FIELDSTONE)
 # Back grate leaves the near half open for a readable level and a service tool.
 for i in 3:
  var z:float=-.105+.036*i
  var width:=sqrt(.17*.17-z*z)*2.
  k.box(TANK+Vector3(0.,.215,z),Vector3(width,.020,.028),"OakCover",Color("92744f"))
 k.rod(MOUTH-Vector3.BACK*.014,MOUTH+Vector3.BACK*.024,.038,"IntakeFlange",IRON,.037,12)
 var foot:=TANK+Vector3(.035,.020,.069)
 _tube(k,[MOUTH,TANK+Vector3(.035,.142,.069),foot],.014,"Pipework",CAST)
 k.rod(foot-Vector3.UP*.006,foot+Vector3.UP*.011,.026,"IntakeFlange",IRON,.022,10)
 # Leaf basket stays below the lowest collectible water level.
 for j in 5:
  var a:=TAU*j/5.
  var rib:=foot+Vector3(cos(a)*.020,0.,sin(a)*.020)
  k.rod(rib-Vector3.UP*.008,rib+Vector3.UP*.012,.0025,"Unions",COPPER,.0025,5)
 var intake:=suction()
 _tube(k,intake,.024,"Pipework",CAST)
 # The source strainer is IN LINE, before the wet end, with a sloped accessible
 # basket. Its cap and hex unions read distinctly from the driven motor.
 k.rod(FILTER-Vector3.RIGHT*.044,FILTER+Vector3.RIGHT*.052,.042,"FilterHead",IRON,.040,12)
 var basket:=FILTER+Vector3(-.033,-.066,.065)
 k.rod(FILTER,basket,.041,"Strainer",Color("c7baa1"),.036,14)
 var stem:Vector3=(basket-FILTER).normalized()
 for prop:float in [.26,.68]:
  var ring:Vector3=FILTER.lerp(basket,prop)
  k.rod(ring-stem*.003,ring+stem*.003,.042,"FilterBands",Color("998569"),.042,12)
 k.rod(basket,basket+stem*.018,.044,"FilterBands",Color("998569"),.044,8)
 for x:float in [-.063,.063]:_union(k,FILTER+Vector3.RIGHT*x,Vector3.RIGHT,.035)
 # A low cast volute, guarded rear drive and broad feet. Same service scale in
 # all tiers, no second pump/cardboard machine; upgrades lengthen the casing.
 var mid:=EYE+Vector3.RIGHT*.021
 k.rod(EYE-Vector3.RIGHT*.022,EYE+Vector3.RIGHT*.020,.094,"Volute",CAST,.108,18)
 k.rod(EYE+Vector3.RIGHT*.020,EYE+Vector3.RIGHT*.054,.108,"Volute",CAST,.091,18)
 k.rod(EYE-Vector3.RIGHT*.050,EYE-Vector3.RIGHT*.021,.041,"Flanges",IRON,.064,12)
 _union(k,EYE-Vector3.RIGHT*.056,Vector3.RIGHT,.037)
 for j in 6:
  var a:=TAU*j/6.
  var b:=EYE+Vector3(-.025,cos(a)*.077,sin(a)*.077)
  k.rod(b,b-Vector3.RIGHT*.008,.007,"Unions",COPPER,.007,6)
 var m:=EYE+Vector3.RIGHT*.153
 k.rod(mid+Vector3.RIGHT*.023,m-Vector3.RIGHT*.065,.053,"Flanges",IRON,.055,14)
 var ext:=.015*float(tier-1)
 k.rod(m-Vector3.RIGHT*.075,m+Vector3.RIGHT*(.083+ext),.063,"Volute",CAST,.065,16)
 for j in 7:
  var a:=TAU*j/7.
  var off:=Vector3(0,cos(a)*.063,sin(a)*.063)
  k.rod(m+off-Vector3.RIGHT*.061,m+off+Vector3.RIGHT*(.065+ext),.009,"Enamel",CAST.darkened(.12),.008,6)
 k.rod(m+Vector3.RIGHT*(.083+ext),m+Vector3.RIGHT*(.108+ext),.065,"Flanges",IRON,.052,14)
 for x:float in [.161,.30]:
  k.box(Vector3(x,.036,.162),Vector3(.067,.051,.162),"Enamel",CAST)
  for z:float in [.100,.224]:
   k.rod(Vector3(x,.061,z),Vector3(x,.069,z),.012,"Unions",COPPER,.011,6)
 _tube(k,discharge(),.024,"Pipework",CAST)
 k.rod(DISCHARGE-Vector3.UP*.028,DISCHARGE+Vector3.UP*.002,.036,"Volute",CAST,.032,12)
 _union(k,Vector3(.032,.296,.16),Vector3.RIGHT,.035)
 _union(k,OUT+Vector3.BACK*.035,Vector3.BACK,.035)
 # Real spring intake: buried spur and lever enter the tank. Its position
 # reflects spring-assisted vs rain-only operation, never recycled cosmetic water.
 var spring:=TANK+Vector3(.124,.098,.015)
 _tube(k,[spring+Vector3.RIGHT*.102+Vector3.DOWN*.167,spring+Vector3.RIGHT*.102,spring],.019,"Pipework",CAST)
 _cock=Node3D.new();_cock.position=spring+Vector3(.071,.024,0.);add_child(_cock)
 var a:=Craft.new();a.rod(Vector3.ZERO,Vector3.RIGHT*.053,.009,"Cock",COPPER,.007,7);a.mount(_cock)
 _switch=Node3D.new();_switch.position=m+Vector3.UP*.084;add_child(_switch)
 k.rounded_box(m+Vector3(.005,.062,0.),Vector3(.077,.036,.061),.007,"Flanges",IRON)
 a=Craft.new();a.box(Vector3(0.,.002,0.),Vector3(.028,.016,.039),"Switch",Color("985e43"));a.mount(_switch)
 if tier>=2:k.rounded_box(m+Vector3(.031,.024,-.068),Vector3(.070,.054,.041),.009,"Enamel",CAST)
 if tier>=3:
  var q:=Vector3(-.026,.314,.16)
  k.rod(q,q+Vector3.UP*.054,.012,"Unions",COPPER,.010,10)
  k.rod(q+Vector3.UP*.055,q+Vector3.UP*.055+Vector3.BACK*.017,.031,"Flanges",IRON,.029,16)
  k.rod(q+Vector3.UP*.055+Vector3.BACK*.017,q+Vector3.UP*.055+Vector3.BACK*.019,.024,"Strainer",Color("bcb292"),.024,16)
 var fam:Dictionary={"Foundation":["stone",1],"StoneWall":["stone",1],"CutRim":["stone",2],"OakCover":["oak",1],"IntakeFlange":["iron",0],"Flanges":["iron",0],"Enamel":["painted_pump",0],"Volute":["painted_pump",1],"Pipework":["painted_pump",0],"Unions":["brass",1],"FilterHead":["iron",1]}
 var paints:Dictionary={}
 for key:String in fam:
  if k.groups.has(key):paints[key]=Art.family_material(fam[key][0],fam[key][1])
 # Aged metal and painted castings reflect diffusely, unlike polished brass in shade.
 for key:String in ["Flanges","Unions","FilterHead","IntakeFlange"]:
  if paints.has(key):
   paints[key].metallic=.32
   paints[key].roughness=.67
 k.mount(self,paints)
 var liquid:=CylinderMesh.new();liquid.bottom_radius=.138;liquid.top_radius=.138;liquid.height=.003;liquid.radial_segments=n;liquid.rings=0
 _water=MeshInstance3D.new();_water.name="StoredRainSurface";_water.mesh=liquid;_water.position=TANK
 var mat:=StandardMaterial3D.new();mat.albedo_color=Color("779b91");mat.roughness=.22;_water.material_override=mat
 add_child(_water)
 _escape=Node3D.new();_escape.name="LeakingSeal";add_child(_escape)
 var drops:=Craft.new()
 for i in 3:drops.egg(EYE+Vector3(.053,-.042-i*.019,.011),Vector3(.009,.016,.009),"SealDrops",Color("799c96"))
 drops.mount(_escape);_escape.hide()

func power_point()->Vector3:
 return _switch.global_position

func sync(volume:float,powered:bool=true,spring:bool=true)->void:
 var fill:=clampf(volume/160.,0.,1.)
 _water.visible=fill>.0001
 _water.position.y=.038+.130*fill
 _cock.rotation.y=0. if spring else PI*.5
 _switch.rotation.x=-.42 if powered else .42
 if not powered:_escape.hide()

func leak_receipt()->void:
 if _tween and _tween.is_valid():_tween.kill()
 _escape.show();_escape.position.y=.008
 _tween=create_tween()
 _tween.tween_property(_escape,"position:y",-.04,.14)
 _tween.tween_callback(_escape.hide)
