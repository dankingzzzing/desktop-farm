extends Node3D
## Mechanical replay, never drives watering.
const Art=preload("res://scripts/art_direction.gd")
const Craft=preload("res://scripts/mesh_craft.gd")
const TEAL:=Color("50736b")
const BRASS:=Color("ab8553")
const IRON:=Color("40524c")
const AQUA:=Color("638d8e")
var _water:MeshInstance3D
var _escape:Node3D
var _tween:Tween

func build(tier:int)->void:
 var k:=Craft.new()
 # A bolted volute offset from its little motor; the bowls, spindle and boots
 # are distinct materials and silhouettes, not one tinted drum.
 k.rounded_box(Vector3(.27,-.020,.059),Vector3(.82,.072,.578),.027,"Foundation",Color("aaa38e"))
 for z in [.09,.266]:
  k.box(Vector3(.288,.033,z),Vector3(.41,.035,.041),"Shoes",IRON)
 var intake:=Vector3(.125,.123,.18)
 k.rod(Vector3(.05,-.078,.18),Vector3(.05,.122,.18),.03,"Piping",BRASS,.031,12)
 k.rod(Vector3(.05,.121,.18),intake,.032,"Piping",BRASS,.033,12)
 k.rod(intake-Vector3.RIGHT*.036,intake+Vector3.RIGHT*.026,.098,"Volute",TEAL,.123,16)
 k.rod(intake+Vector3.RIGHT*.02,intake+Vector3.RIGHT*.067,.123,"Volute",TEAL,.113,16)
 for j in 6:
  var ang:=TAU*float(j)/6.
  var pt:=intake+Vector3(-.035,cos(ang)*.081,sin(ang)*.081)
  k.rod(pt,pt-Vector3.RIGHT*.009,.009,"Fasteners",BRASS,.009,6)
 var motor:=Vector3(.306,.122,.18)
 k.rod(motor-Vector3.RIGHT*.11,motor+Vector3.RIGHT*.105,.080,"Volute",TEAL,.082,16)
 for j in 6:
  var yy:=cos(TAU*j/6.)*.082
  var zz:=sin(TAU*j/6.)*.082
  k.rod(motor+Vector3(-.081,yy,zz),motor+Vector3(.073,yy,zz),.012,"MotorFins",TEAL,.011,6)
 k.rod(motor+Vector3.RIGHT*.105,motor+Vector3.RIGHT*.135,.076,"Shoes",IRON,.063,16)
 for x in [.175,.348]:
  k.box(Vector3(x,.064,.18),Vector3(.045,.061,.185),"MotorFins",TEAL)
 k.rod(intake+Vector3.UP*.079,intake+Vector3.UP*.179,.029,"Piping",BRASS,.029,10)
 k.rod(intake+Vector3.UP*.17,Vector3(.24,.293,.18),.032,"Piping",BRASS,.032,10)
 k.rod(Vector3(.24,.293,.18),Vector3(.24,.293,.05),.032,"Piping",BRASS,.032,10)
 var neck:=Vector3(.24,.293,.05)
 var bowl:=neck+Vector3(.052,-.151,-.044)
 k.rod(neck,bowl,.039,"Ceramic",Color("d4c5a3"),.029,12)
 k.rod(neck,neck.lerp(bowl,.185),.049,"Couplings",IRON,.046,12)
 k.rod(bowl.lerp(neck,.06),bowl,.038,"Couplings",IRON,.033,12)
 k.rod(neck,Vector3(.125,.293,.05),.026,"Piping",BRASS,.026,10)
 k.rod(Vector3(.125,.293,.05),Vector3(.125,.028,.05),.026,"Piping",BRASS,.026,10)
 k.rod(Vector3(.125,.028,.05),Vector3.ZERO,.030,"Piping",BRASS,.03,10)
 # Tier changes change the physical motor housing, not just the paint.
 if tier>=2:
  k.rounded_box(motor+Vector3(.021,.09,0),Vector3(.104,.049,.082),.013,"Shoes",IRON)
  k.rod(motor+Vector3(.135,0,0),motor+Vector3(.167,0,0),.064,"Shoes",IRON,.047,12)
 if tier>=3:
  k.rod(neck+Vector3.UP*.024,neck+Vector3.UP*.083,.014,"Piping",BRASS)
  k.rod(neck+Vector3.UP*.083,neck+Vector3.UP*.083+Vector3.BACK*.018,.042,"Couplings",IRON,.039,16)
  k.rod(neck+Vector3.UP*.083+Vector3.BACK*.018,neck+Vector3.UP*.083+Vector3.BACK*.019,.032,"Ceramic",Color("d4c5a3"),.032,16)
 # Reuse the farm's own 0.596 × 0.590 m hollow oak barrel, original aspect.
 # Its cavity starts 0.09 m above its base; the liquid stays inside the staves.
 var c:=Vector3(.528,-.006,-.091)
 var barrel:=preload("res://assets/environment/ranch_barrel.glb").instantiate() as Node3D
 barrel.name="RainCollector";barrel.position=c;barrel.scale=Vector3.ONE*.51
 add_child(barrel)
 k.rod(c+Vector3.UP*.058,Vector3(.39,.059,.17),.022,"Piping",BRASS)
 k.rod(Vector3(.39,.059,.17),intake,.022,"Piping",BRASS)
 var mats:Dictionary={}
 var families:Dictionary={"Foundation":["stone",2],"Volute":["painted_pump",1],"MotorFins":["painted_pump",0],"Piping":["brass",1],"Fasteners":["brass",2],"Shoes":["iron",0],"Couplings":["iron",1]}
 for key:String in families:
  if k.groups.has(key):mats[key]=Art.family_material(str(families[key][0]),int(families[key][1]))
 var ceramic:=StandardMaterial3D.new();ceramic.albedo_color=Color("d4c5a3");ceramic.roughness=.48;mats["Ceramic"]=ceramic
 k.mount(self,mats)
 var liquid:=CylinderMesh.new();liquid.bottom_radius=.108;liquid.top_radius=.108;liquid.height=.005;liquid.radial_segments=16;liquid.rings=0
 _water=MeshInstance3D.new();_water.name="StoredRainSurface";_water.mesh=liquid;_water.position=c
 var mat:=StandardMaterial3D.new();mat.albedo_color=AQUA;mat.roughness=.24;_water.material_override=mat
 add_child(_water)
 _escape=Node3D.new();_escape.name="LeakingSeal";add_child(_escape)
 var drops:=Craft.new()
 for i in 3:drops.egg(Vector3(.282,.138-i*.023,.015+i*.007),Vector3(.013,.024,.013),"SealDrops",AQUA)
 drops.mount(_escape);_escape.hide()

func sync(volume:float)->void:
 var fill:=clampf(volume/160.,0.,1.)
 _water.visible=fill>.0001
 _water.position.y= .051+.221*fill
 _water.scale=Vector3.ONE*lerpf(.95,1.,fill)

func leak_receipt()->void:
 if _tween and _tween.is_valid():_tween.kill()
 _escape.show();_escape.position.y=.008
 _tween=create_tween()
 _tween.tween_property(_escape,"position:y",-.04,.14)
 _tween.tween_callback(_escape.hide)
