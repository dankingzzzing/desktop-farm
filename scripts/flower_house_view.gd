extends RefCounted

const Craft=preload("res://scripts/mesh_craft.gd")
const Trim=preload("res://scripts/homestead_trim.gd")
const BotanyArt=preload("res://scripts/flower_house_botany_art.gd")
const OAK:=Color("89543a")
const BIRCH:=Color("e2b67b")
const PAINT:=Color("357669")
const LIGHT:=Color("fbe7b7")
const COPPER:=Color("cd813e")
const LEAF:=Color("52844b")
const ROSE:=Color("dd5268")
const STONE:=Color("c7bd9e")
const BLUE:=Color("64beb8")
var c:=Craft.new()
var glass:=Craft.new()
var water:=Craft.new()
var plants:=BotanyArt.PlantCraft.new()

func build(root: Node3D,key: String) -> void:
 if key=="glasshouse":_house()
 elif key=="garland":_wagon()
 else:_fountain()
 Trim._mount(root,c,"FlowerCraft")
 if not plants.groups.is_empty():Trim._mount(root,plants,"NurseryPlants")
 if not water.groups.is_empty():
  var ripples:=ShaderMaterial.new()
  ripples.shader=preload("res://shaders/yard_fountain.gdshader")
  for mesh in water.mount(root,{"Pool":ripples}):mesh.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
 if not glass.groups.is_empty():
  var panes:=StandardMaterial3D.new()
  panes.transparency=BaseMaterial3D.TRANSPARENCY_ALPHA
  panes.albedo_color=Color(.58,.91,.87,.22)
  panes.roughness=.18
  panes.metallic=.16
  for mesh in glass.mount(root,{"Panes":panes}):mesh.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
 if key=="glasshouse" and Farm.yard.nursery.phase()==3:
  var label:=Label3D.new()
  label.name="ReadyFlowers"
  label.text="收花  ·  G"
  label.position.y=1.42 if Farm.yard.nursery.state().level==1 else 2.7
  label.pixel_size=.0048
  label.font=preload("res://assets/ui/fonts/LXGWWenKaiScreen.ttf")
  label.billboard=BaseMaterial3D.BILLBOARD_ENABLED
  label.font_size=37
  label.outline_size=11
  label.modulate=Color("ffedbb")
  label.outline_modulate=Color("354842")
  root.add_child(label)

func _house() -> void:
 var nursery: RefCounted=Farm.yard.nursery
 var tier: int=nursery.state().level
 var stage: int=nursery.phase()
 var flower: String=nursery.state().flower
 c.box(Vector3.ZERO,Vector3(2.04,.23,1.57),"Footing",STONE)
 for i in 11:
  c.box(Vector3((i-5)*.181,.126,0),Vector3(.174,.065,1.55),"Birch",BIRCH)
 for side in [-1.,1.]:
  var x: float=side*.606
  for z in [-.47,.47]:
   c.box(Vector3(x,.371,z),Vector3(.15,.51,.094),"Oak",OAK)
   c.box(Vector3(x,.21,z),Vector3(.197,.128,.157),"Paint",PAINT)
  c.box(Vector3(x,.592,0),Vector3(.536,.122,1.32),"Paint",PAINT)
  for i in 4:
   var p:=Vector3(x,.65,(i-1.5)*.316)
   c.rod(p,p+Vector3.UP*.224,.101,"Clay",Color("b85e42"),.148,10)
   c.rod(p+Vector3.UP*.173,p+Vector3.UP*.224,.155,"Lip",Color("e4875b"),.155,10)
   c.rod(p+Vector3.UP*.213,p+Vector3.UP*.229,.135,"Soil",Color("4f3728"))
   if stage>0:BotanyArt.build(plants,p+Vector3.UP*.23,flower,stage,i+(4 if side>0. else 0))
 if tier==1:
  for x in [-.864,.864]:
   c.rod(Vector3(x,.15,-.66),Vector3(x,1.24,-.66),.038,"Oak",OAK)
  c.box(Vector3(0,1.158,-.66),Vector3(1.87,.143,.069),"Paint",PAINT)
  return
 for z in [-.74,0.,.74]:
  for s in [-1.,1.]:
   var knee:=Vector3(s*.967,1.48,z)
   c.rod(knee-Vector3.UP*1.34,knee,.05,"Lime",LIGHT,-1.,4)
   c.rod(knee,Vector3(0,2.02,z),.059,"Paint",PAINT,-1.,4)
   c.box(knee-Vector3.UP*1.15,Vector3(.103,.355,.103),"Paint",PAINT)
 for s in [-1.,1.]:
  c.box(Vector3(s*.966,.355,0),Vector3(.053,.39,1.51),"Paint",PAINT)
  c.box(Vector3(s*.967,1.45,0),Vector3(.106,.078,1.60),"Lime",LIGHT)
  glass.box(Vector3(s*.966,1.,0),Vector3(.016,.903,1.456),"Panes",BLUE)
  for z in [-.74,.74]:
   var x: float=s*.683
   c.box(Vector3(s*.389,.811,z),Vector3(.058,1.314,.066),"Lime",LIGHT)
   c.box(Vector3(x,.36,z),Vector3(.55,.40,.068),"Paint",PAINT)
   glass.box(Vector3(x,.99,z),Vector3(.525,.91,.016),"Panes",BLUE)
  var pane:=BoxMesh.new()
  pane.size=Vector3(1.092,.018,1.46)
  glass.add(pane,Transform3D(Basis(Vector3.BACK,-.507*s),Vector3(.485*s,1.75,0)),"Panes",BLUE)
  c.box(Vector3(s*.48,1.753,0),Vector3(.036,.038,1.535),"Lime",LIGHT)
 c.box(Vector3(0,1.49,.74),Vector3(1.982,.106,.102),"Lime",LIGHT)
 c.box(Vector3(0,2.037,0),Vector3(.10,.091,1.70),"Paint",PAINT)
 c.box(Vector3(0,.057,.846),Vector3(.831,.123,.213),"Footing",STONE)
 if tier<3:return
 c.box(Vector3(0,2.142,-.18),Vector3(.43,.254,.736),"Paint",PAINT)
 for i in 5:
  c.box(Vector3(0,2.139,-.431+i*.123),Vector3(.447,.139,.072),"Lime",LIGHT)
 c.box(Vector3(0,2.284,-.18),Vector3(.549,.098,.838),"Copper",COPPER)
 for s in [-1.,1.]:
  for j in 7:
   var p:=Vector3(s*(.965+.049*sin(j*1.87)),.43+j*.193,.79)
   _rose(p,j)
  for j in 4:_rose(Vector3(s*(.80-j*.202),1.568+j*.112,.785),j)
  c.rod(Vector3(0,2.06,s*.762),Vector3(0,2.297,s*.762),.038,"Copper",COPPER,.021)
  c.egg(Vector3(0,2.32,s*.762),Vector3(.124,.162,.124),"Brass",Color("efbf58"),Basis.IDENTITY,8)

func _bloom(p: Vector3,color: Color,stage: int,n: int) -> void:
 var bud:=p+Vector3(.033*sin(n),.084+stage*.11+.043*cos(n*2.),.047*cos(n))
 c.rod(p,bud,.016,"Leaf",LEAF,.009,6)
 for s in [-1.,1.]:
  var at:=p.lerp(bud,.33)+Vector3(s*.069,0,.01)
  c.egg(at,Vector3(.186,.067,.097),"Green",Color("88ad59"),Basis(Vector3.BACK,s*.5),6)
 if stage<2:return
 if stage==2:
  c.egg(bud,Vector3(.105,.133,.104),"Bloom",color,Basis.IDENTITY,8)
  return
 for i in 6:
  var angle:=i*TAU/6.
  var basis:=Basis(Vector3.RIGHT,.91)*Basis(Vector3.UP,angle)
  c.egg(bud+basis*Vector3.RIGHT*.087,Vector3(.143,.069,.092),"Bloom",color,basis,8)
 c.egg(bud+Vector3(0,.027,.038),Vector3.ONE*.102,"Center",Color("ffc14e"),Basis.IDENTITY,8)

func _rose(p: Vector3,n: int) -> void:
 c.egg(p,Vector3(.276,.263,.188),"Leaf",LEAF,Basis.IDENTITY,7)
 c.egg(p+Vector3(0,.053,.089),Vector3(.142,.138,.139),"Rose" if n%3 else "Lime",ROSE if n%3 else LIGHT,Basis.IDENTITY,8)
 c.egg(p+Vector3(.017,.058,.144),Vector3.ONE*.076,"Heart",Color("ff9f98"),Basis.IDENTITY,6)

func _wagon() -> void:
 for side in [-1.,1.]:
  var p:=Vector3(side*.30,.254,0)
  c.rod(p-Vector3.BACK*.344,p+Vector3.BACK*.344,.041,"Oak",OAK)
  for end in [-1.,1.]:
   var wheel: Vector3=p+Vector3.BACK*end*.32
   c.rod(wheel,wheel+Vector3.BACK*end*.054,.246,"Oak",OAK,-1.,12)
   c.rod(wheel,wheel+Vector3.BACK*end*.072,.18,"Birch",BIRCH,-1.,12)
   c.rod(wheel,wheel+Vector3.BACK*end*.079,.065,"Paint",PAINT)
 c.box(Vector3(0,.464,0),Vector3(1.13,.284,.524),"Paint",PAINT)
 c.box(Vector3(0,.573,0),Vector3(1.18,.061,.589),"Lime",LIGHT)
 for i in 6:
  _rose(Vector3((i-2.5)*.182,.64,.17),i)
  _bloom(Vector3((i-2.5)*.18,.54,-.074),ROSE,3,i)

func _fountain() -> void:
 c.rod(Vector3.DOWN*.09,Vector3.UP*.22,.81,"Footing",STONE,.87,12)
 c.rod(Vector3.UP*.215,Vector3.UP*.265,.892,"Lime",LIGHT,.90,12)
 water.rod(Vector3.UP*.261,Vector3.UP*.274,.798,"Pool",BLUE,.789,24)
 c.rod(Vector3.UP*.25,Vector3.UP*.827,.25,"Paint",PAINT,.093,10)
 c.rod(Vector3.UP*.756,Vector3.UP*.942,.123,"Lime",LIGHT,.413,12)
 water.rod(Vector3.UP*.933,Vector3.UP*.962,.413,"Pool",BLUE,.397,20)
 for i in 6:
  var dir:=Vector3.RIGHT.rotated(Vector3.UP,i*TAU/6.)
  var previous:=Vector3.UP*.96+dir*.388
  for j in range(1,6):
   var t:=j/5.
   var at:=dir*(.388+.217*t)+Vector3.UP*(.96-.69*t*t)
   water.rod(previous,at,.017,"Pool",BLUE,.022,6)
   previous=at
  _bloom(Vector3.UP*.27+dir.rotated(Vector3.UP,.52)*.58,Color("a698fa"),3,i)
