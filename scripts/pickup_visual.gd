extends Node3D

const BOX := preload("res://assets/environment/farm_crate.glb")
const Craft := preload("res://scripts/mesh_craft.gd")
const Contact := preload("res://scripts/model_contact.gd")
const Living := preload("res://scripts/living_scene.gd")
const FREIGHT := "res://assets/homestead/freight_cc0.glb"
const IRON := Color("4d5b55")
const RAIL := Color("b5a884")
const TIMBER := Color("9b734e")

var body_paint: Array[StandardMaterial3D]=[]
var top_paint: Array[StandardMaterial3D]=[]
var _attachments: Node3D
var _boxes: Array[Node3D]=[]
var _part_stamp := Vector2i(-1,-1)
var _pickup: Node3D
var _other: Node3D
var _type:=2
var _visual_stamp: String=""

func _ready() -> void:
 _pickup=Node3D.new()
 _pickup.name="RoundedPickupChassis"
 add_child(_pickup)
 Living.build_pickup(_pickup)
 for part: MeshInstance3D in _pickup.find_children("*","MeshInstance3D",true,false):
  if not part.material_override is StandardMaterial3D:continue
  var surface:=String(part.name)
  if surface.begins_with("PickupPaint") or surface.begins_with("PickupCab"):
   body_paint.append(part.material_override)
  elif surface.begins_with("PickupCream"):
   top_paint.append(part.material_override)
 var cargo:=Node3D.new()
 cargo.name="Cargo"
 add_child(cargo)
 for i in 4:
  var crate:=BOX.instantiate() as Node3D
  cargo.add_child(crate)
  crate.position=Vector3(-.29 if i%2==0 else .29,.738,-.57 if i<2 else -1.01)
  crate.rotation.y=.035 if i%2==0 else -.045
  crate.scale=Vector3.ONE*.36
  crate.hide()
  _boxes.append(crate)

func configure(paint: Dictionary,engine: int,rack: int,tier: int=2) -> void:
 _type=tier
 _pickup.visible=tier==2
 if _attachments:_attachments.visible=tier==2
 if tier!=2:
  var appearance: String="%d/%s/%s"%[tier,paint["body"],paint["roof"]]
  if appearance!=_visual_stamp:
   _visual_stamp=appearance
   if _other:
    remove_child(_other)
    _other.queue_free()
   _other=Node3D.new()
   add_child(_other)
   _other.position.y=.075
   if tier==3:_freight(paint)
   else:_cycle(Color(paint["body"]),Color(paint["roof"]),tier==1)
  _other.show()
  return
 if _other:_other.hide()
 for material in body_paint:material.albedo_color=Color(paint["body"])
 for material in top_paint:material.albedo_color=Color(paint["roof"])
 var stamp:=Vector2i(engine,rack)
 if stamp==_part_stamp:return
 _part_stamp=stamp
 if _attachments:
  remove_child(_attachments)
  _attachments.queue_free()
 _attachments=Node3D.new()
 _attachments.name="PerformanceParts"
 add_child(_attachments)
 var craft:=Craft.new()
 if engine>0:
  craft.rounded_box(Vector3(0,.405,1.505),Vector3(1.34,.106,.14),.03,"TowBumper",IRON)
  for x in [-.50,.50]:
   craft.box(Vector3(x,.407,1.57),Vector3(.116,.07,.035),"CopperBraces",RAIL)
 if engine>1:
  craft.rod(Vector3(-.43,.45,1.50),Vector3(-.43,.60,1.53),.022,"LightBraces",IRON)
  craft.rod(Vector3(.43,.45,1.50),Vector3(.43,.60,1.53),.022,"LightBraces",IRON)
  for x in [-.43,.43]:
   var light:=Vector3(x,.61,1.535)
   craft.rod(light,light+Vector3(0,0,.06),.065,"RallyFogLightRim",IRON,.061,12)
   craft.rod(light+Vector3(0,0,.061),light+Vector3(0,0,.071),.051,"AmberLenses",Color("e6b678"),.047,12)
 if rack>0:
  for x in [-.64,.64]:
   for z in [-.37,-1.17]:
    craft.box(Vector3(x,1.034,z),Vector3(.056,.29,.069),"RackPosts",IRON)
    craft.box(Vector3(x,1.178,z),Vector3(.087,.055,.095),"RackCaps",RAIL)
   craft.rod(Vector3(x,1.132,-.37),Vector3(x,1.132,-1.17),.029,"RackRails",RAIL)
   if rack>1:
    craft.box(Vector3(x,1.219,-.756),Vector3(.069,.145,.84),"TimberSides",TIMBER)
    craft.box(Vector3(x,1.281,-.756),Vector3(.075,.034,.85),"RackTops",RAIL)
  if rack>1:craft.rod(Vector3(-.63,1.27,-.37),Vector3(.63,1.27,-.37),.026,"CabHeadboard",IRON)
 craft.mount(_attachments)

func show_load(units: int) -> void:
 var count:=clampi(ceili(units/(10. if _type==2 else 5.)),0,_boxes.size())
 for i in _boxes.size():
  var box:=_boxes[i]
  box.visible=_type!=3 and i<count and (_type!=0 or i==0)
  if _type==2:
   box.position=Vector3(-.29 if i%2==0 else .29,.738,-.57 if i<2 else -1.01)
   box.scale=Vector3.ONE*.36
  elif _type==1:
   box.position=Vector3(-.20 if i%2==0 else .20,.54,-.44 if i<2 else -.82)
   box.scale=Vector3.ONE*.29
  else:
   box.position=Vector3(0,.66,-.67)
   box.scale=Vector3.ONE*.28

func _cycle(paint: Color,lining: Color,trike: bool) -> void:
 var craft:=Craft.new()
 var front:=Vector3(0,.31,.70)
 var rear:=Vector3(0,.31,-.65)
 var joint:=Vector3(0,.42,-.10)
 var seat:=Vector3(0,.82,-.22)
 var neck:=Vector3(0,.77,.39)
 _wheel(craft,front,.32)
 if trike:
  for side in [-1.,1.]:_wheel(craft,rear+Vector3(side*.47,0.,0.),.32)
  craft.rod(rear+Vector3(-.49,0,0),rear+Vector3(.49,0,0),.044,"RearAxle",IRON)
 else:_wheel(craft,rear,.32)
 for pair in [[rear,joint],[joint,seat],[rear,seat],[seat,neck],[joint,neck]]:
  craft.rod(pair[0],pair[1],.036 if trike else .026,"PaintedFrame",paint,.028,9)
 for x in [-.065,.065]:
  craft.rod(front+Vector3(x,.032,0),neck+Vector3(x,0,0),.024,"Fork",paint,.023)
 craft.rod(neck,neck+Vector3(0,.21,-.025),.023,"HandleStem",IRON)
 craft.rod(neck+Vector3(-.24,.21,-.025),neck+Vector3(.24,.21,-.025),.023,"Handlebars",IRON)
 craft.rounded_box(seat+Vector3(0,.044,-.028),Vector3(.23,.08,.27),.043,"Seat",Color("604538"))
 craft.rod(Vector3(-.13,.43,-.10),Vector3(.13,.43,-.10),.044,"PedalCrank",RAIL)
 for side in [-1.,1.]:
  craft.box(joint+Vector3(side*.17,side*.077,side*.076),Vector3(.12,.07,.13),"Pedals",IRON)
 var half_width:=.42 if trike else .20
 var bed_y:=.505 if trike else .63
 craft.rounded_box(Vector3(0,bed_y,-.665),Vector3(half_width*2.,.08,.70 if trike else .46),.022,"CargoDeck",TIMBER)
 for side in [-1.,1.]:
  craft.box(Vector3(side*half_width,bed_y+.104,-.665),Vector3(.037,.17,.70 if trike else .46),"CargoRails",paint if trike else lining)
 if trike:
  craft.box(Vector3(0,bed_y+.10,-1.),Vector3(.86,.16,.042),"TrikeTailgate",lining)
  craft.rounded_box(Vector3(.0,.425,-.405),Vector3(.39,.28,.37),.042,"MotorHousing",IRON)
  for x in [-.32,.32]:craft.box(Vector3(x,.61,-1.028),Vector3(.11,.05,.03),"TailLamps",Color("bf644d"))
 else:
  craft.rod(Vector3(-.095,.54,-.70),Vector3(-.13,.02,-.73),.018,"Kickstand",IRON)
 craft.box(neck+Vector3(0,.11,.075),Vector3(.14,.095,.10),"HeadLamp",lining)
 craft.mount(_other)

func _wheel(craft: RefCounted,point: Vector3,radius: float) -> void:
 var tire:=TorusMesh.new()
 tire.inner_radius=radius-.062;tire.outer_radius=radius+.006
 tire.rings=8;tire.ring_segments=22
 var pose:=Transform3D(Basis(Vector3.FORWARD,PI*.5),point)
 craft.add(tire,pose,"Tires",Color("323939"))
 var rim:=TorusMesh.new()
 rim.inner_radius=radius-.082;rim.outer_radius=radius-.054
 rim.rings=6;rim.ring_segments=22
 craft.add(rim,pose,"WheelRims",Color("b0a892"))
 craft.rod(point-Vector3.RIGHT*.062,point+Vector3.RIGHT*.062,.037,"WheelHubs",IRON,.035,10)
 for i in 7:
  var angle:=float(i)*TAU/7.
  craft.rod(point+Vector3(.024,0,0),point+Vector3(0.,cos(angle),sin(angle))*(radius-.062),.008,"Spokes",RAIL)

func _freight(paint: Dictionary) -> void:
 var packed: PackedScene=load(FREIGHT)
 var body:=packed.instantiate() as Node3D
 _other.add_child(body)
 var box:=Contact.bounds(body)
 var fit:=3.83/maxf(.4,box.size.z)
 body.scale=Vector3.ONE*fit
 body.position=-Vector3(box.get_center().x,box.position.y,box.get_center().z)*fit
 for part: MeshInstance3D in body.find_children("*","MeshInstance3D",true,false):
  for surface in part.mesh.get_surface_count():
   var original:=part.mesh.surface_get_material(surface) as StandardMaterial3D
   if not original:continue
   var material:=original.duplicate() as StandardMaterial3D
   material.albedo_color=material.albedo_color.lerp(Color(paint["body"]),.28)
   material.roughness=.66
   part.set_surface_override_material(surface,material)
