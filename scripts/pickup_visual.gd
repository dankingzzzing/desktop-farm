extends Node3D

signal parking_profile_changed

const BOX := preload("res://assets/environment/farm_crate.glb")
const Craft := preload("res://scripts/mesh_craft.gd")
const Contact := preload("res://scripts/model_contact.gd")
const Living := preload("res://scripts/living_scene.gd")
const FREIGHT := "res://assets/homestead/freight_cc0.glb"
const FREIGHT_LIVERY := preload("res://shaders/freight_livery.gdshader")
const IRON := Color("4d5b55")
const RAIL := Color("b5a884")
const TIMBER := Color("9b734e")
const SADDLE := Color("794932")
const BRASS := Color("c79b57")
const LENS := Color("ffe3a2")
# The imported crate has its origin on the bottom. Both the garage and the
# farm lower the parent by .075; cargo is a sibling of the visible chassis.
const GROUND := .075
const PICKUP_LIFT := GROUND-.0355
const BIKE_DECK := .705
const TRIKE_DECK := .505
const DECK_HALF := .04

var body_paint: Array[StandardMaterial3D]=[]
var top_paint: Array[StandardMaterial3D]=[]
var _attachments: Node3D
var _boxes: Array[Node3D]=[]
var _part_stamp := Vector2i(-1,-1)
var _pickup: Node3D
var _other: Node3D
var _type:=2
var contact:=preload("res://scripts/pickup_contact.gd").new(self)
var _visual_stamp: String=""
var cinematic_cycle:=false
var _cycle_wheels: Array[Node3D]=[]
var _cycle_pedals: Array[Node3D]=[]
var _cycle_grips: Array[Node3D]=[]
var _cycle_crank: Node3D
var _cycle_steering: Node3D
var _cycle_stand: Node3D

func _ready() -> void:
 _pickup=Node3D.new()
 _pickup.name="RoundedPickupChassis"
 add_child(_pickup)
 _pickup.position.y=PICKUP_LIFT
 Living.build_pickup(_pickup)
 _pickup_trim()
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
  crate.rotation.y=.035 if i%2==0 else -.045
  crate.hide()
  _boxes.append(crate)

func configure(paint: Dictionary,engine: int,rack: int,tier: int=2) -> void:
 var profile_changed:=tier!=_type
 _type=tier
 contact.configure(tier,engine,rack)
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
   _other.position.y=GROUND
   if tier==3:_freight(paint)
   else:_cycle(Color(paint["body"]),Color(paint["roof"]),tier==1)
  _other.show()
  if profile_changed:parking_profile_changed.emit()
  return
 if _other:_other.hide()
 for material in body_paint:material.albedo_color=Color(paint["body"])
 for material in top_paint:material.albedo_color=Color(paint["roof"])
 var stamp:=Vector2i(engine,rack)
 if stamp==_part_stamp:
  if profile_changed:parking_profile_changed.emit()
  return
 _part_stamp=stamp
 if _attachments:
  remove_child(_attachments)
  _attachments.queue_free()
 _attachments=Node3D.new()
 _attachments.name="PerformanceParts"
 _attachments.position.y=PICKUP_LIFT
 add_child(_attachments)
 var craft:=Craft.new()
 # The original chrome bumper ends at z=1.65; accessories belong in front.
 if engine>0:
  craft.rounded_box(Vector3(0,.365,1.666),Vector3(1.30,.085,.104),.026,"TowBumper",IRON)
  for x in [-.49,.49]:
   craft.box(Vector3(x,.435,1.685),Vector3(.082,.19,.080),"CopperBraces",BRASS)
   craft.box(Vector3(x,.436,1.73),Vector3(.05,.094,.013),"TowBumper",IRON)
 if engine>1:
  for x in [-.32,.32]:
   var light:=Vector3(x,.56,1.645)
   craft.rod(Vector3(x,.39,1.68),light,.025,"TowBumper",IRON)
   craft.rod(light,light+Vector3(0,0,.068),.086,"TowBumper",IRON,.088,16)
   craft.rod(light+Vector3(0,0,.064),light+Vector3(0,0,.083),.081,"CopperBraces",BRASS,.079,16)
   craft.rod(light+Vector3(0,0,.08),light+Vector3(0,0,.093),.067,"AmberLenses",LENS,.058,16)
 if rack>0:
  for x in [-.675,.675]:
   for z in [-.29,-1.37]:
    craft.box(Vector3(x,1.055,z),Vector3(.067,.266,.075),"RackPosts",IRON)
    craft.box(Vector3(x,1.18,z),Vector3(.084,.047,.092),"RackCaps",RAIL)
   craft.rod(Vector3(x,1.133,-.29),Vector3(x,1.133,-1.37),.028,"RackCaps",RAIL)
   if rack>1:
    for y in [1.025,1.22]:
     craft.box(Vector3(x,y,-.83),Vector3(.05,.13,1.16),"TimberSides",TIMBER)
     for z in [-.29,-1.37]:
      craft.box(Vector3(x*1.042,y,z),Vector3(.035,.14,.063),"RackPosts",IRON)
      craft.rod(Vector3(x,y,z),Vector3(x*1.079,y,z),.016,"RackCaps",RAIL)
    craft.box(Vector3(x,1.292,-.83),Vector3(.076,.031,1.17),"RackCaps",RAIL)
  if rack>1:craft.rod(Vector3(-.675,1.27,-.29),Vector3(.675,1.27,-.29),.025,"RackPosts",IRON)
 craft.mount(_attachments)
 if profile_changed:parking_profile_changed.emit()

func displayed_tier()->int:return _type

## Footprint centres from the exact wheel positions used by the four visible
## vehicle chassis variants. The licensed freight GLB is measured from the
## real fitted wheel meshes; never infer its track from the larger cab.
func parking_wheel_rects()->Array[Rect2]:
 var result:Array[Rect2]=[]
 if _type<=1:
  result.append(_wheel_guide(Vector2(0.,.70),.085))
  if _type==0:result.append(_wheel_guide(Vector2(0.,-.65),.085))
  else:
   for side:float in [-1.,1.]:result.append(_wheel_guide(Vector2(side*.51,-.65),.085))
 elif _type==2:
  for side:float in [-1.,1.]:
   for z:float in [.99,-1.03]:result.append(_wheel_guide(Vector2(side*.735,z),.145))
 elif is_instance_valid(_other):
  var relative:=global_transform.affine_inverse()
  for wheel:MeshInstance3D in _other.find_children("*","MeshInstance3D",true,false):
   if not String(wheel.name).to_lower().contains("wheel") or not wheel.mesh:continue
   var bounds:AABB=(relative*wheel.global_transform)*wheel.get_aabb()
   var centre:=bounds.get_center()
   result.append(_wheel_guide(Vector2(centre.x,centre.z),bounds.size.x*.5+.04))
 return result

func _wheel_guide(p:Vector2,half_width:float)->Rect2:
 var half:=Vector2(half_width,.175)
 return Rect2(p-half,half*2.)

func _pickup_trim() -> void:
 var c:=Craft.new()
 for side in [-1.,1.]:
  # Cream parts join the existing roof paint group in _ready().
  c.box(Vector3(side*.744,.876,.49),Vector3(.014,.045,1.01),"PickupCreamTrim",Color("eee0b9"))
  c.box(Vector3(side*.745,.87,-.86),Vector3(.014,.042,1.26),"PickupCreamTrim",Color("eee0b9"))
  c.box(Vector3(side*.771,.332,.0),Vector3(.156,.055,.98),"RunningBoards",IRON)
  c.box(Vector3(side*.848,.345,.0),Vector3(.019,.025,.92),"PickupCreamTrim",Color("eee0b9"))
  _sprout(c,Vector3(side*.748,.685,.41),side,.121)
 for i in 7:
  c.box(Vector3((i-3)*.064,.85,1.093),Vector3(.036,.076,.016),"RunningBoards",IRON)
 c.mount(_pickup)

# A raised two-leaf enamel seal ties the vehicles to the same small farm.
func _sprout(c: RefCounted,p: Vector3,side: float,r: float) -> void:
 var out:=Vector3.RIGHT*side*r
 c.rod(p-out*.13,p+out*.08,r,"HarvestRim",BRASS,r,16)
 c.rod(p+out*.075,p+out*.11,r*.87,"HarvestEnamel",Color("fff0c9"),r*.87,16)
 var ink:=Color("396757")
 var center:=p+out*.128
 c.rod(center-Vector3.UP*r*.52,center+Vector3.UP*r*.12,.071*r,"HarvestSprout",ink)
 for direction in [-1.,1.]:
  var high: bool=direction*side>0.
  var leaf:=Vector3(.095,.44,.84 if high else .72)*r
  c.egg(center+Vector3(0,.265 if high else .065,direction*.315)*r,leaf,"HarvestSprout",ink,Basis(Vector3.RIGHT,-direction*.58),8)

func show_load(units: int) -> void:
 var count:=clampi(ceili(units/(10. if _type==2 else 5.)),0,_boxes.size())
 for i in _boxes.size():
  var box:=_boxes[i]
  box.visible=_type!=3 and i<count and (_type!=0 or i==0)
  if not box.visible:continue
  if _type==2:
   box.position=Vector3(-.29 if i%2==0 else .29,PICKUP_LIFT+.634,-.56 if i<2 else -1.13)
   box.scale=Vector3.ONE*.74
  elif _type==1:
   box.position=Vector3(-.18 if i%2==0 else .18,GROUND+TRIKE_DECK+DECK_HALF,-.51 if i<2 else -.82)
   box.scale=Vector3.ONE*.49
  else:
   box.position=Vector3(0,GROUND+BIKE_DECK+DECK_HALF,-.71)
   box.scale=Vector3.ONE*.51

func _cycle(paint: Color,lining: Color,trike: bool) -> void:
 var c:=Craft.new()
 var front:=Vector3(0,.326,.70)
 var rear:=Vector3(0,.326,-.65)
 var joint:=Vector3(0,.36,-.10)
 var seat:=Vector3(0,.82,-.205)
 var neck:=Vector3(0,.77,.39)
 var rigged:=cinematic_cycle and not trike
 var front_parts:=Craft.new() if rigged else c
 var front_parent:=_other
 if rigged:
  _cycle_wheels.clear()
  _cycle_pedals.clear()
  _cycle_grips.clear()
  _cycle_steering=_cycle_pivot(_other,neck,"SteeringStem")
  front_parent=_cycle_pivot(_cycle_steering,-neck,"SteeredFork")
  _spin_cycle_wheel(front_parent,front,"FrontWheelAxle")
 else:_wheel(c,front,.32)
 _fender(front_parts,front,paint)
 if trike:
  for side in [-1.,1.]:
   var hub:=rear+Vector3(side*.51,0,0)
   _wheel(c,hub,.32)
   _fender(c,hub,paint)
  c.rod(rear+Vector3(-.52,0,0),rear+Vector3(.52,0,0),.044,"Ironwork",IRON)
  c.rod(joint,rear,.041,"PaintedFrame",paint,.037)
  c.rod(seat,Vector3(0,.47,-.32),.025,"PaintedFrame",paint)
  c.rounded_box(Vector3(0,.36,-.446),Vector3(.38,.204,.385),.036,"Ironwork",IRON)
 else:
  if rigged:_spin_cycle_wheel(_other,rear,"RearWheelAxle")
  else:_wheel(c,rear,.32)
  # Rear stays straddle the tyre instead of cutting through it.
  for x in [-.057,.057]:
   var hub:=rear+Vector3(x,0,0)
   c.rod(hub,joint,.021,"PaintedFrame",paint,.025)
   c.rod(hub,seat,.019,"PaintedFrame",paint,.023)
  var heel:=rear+Vector3(-.057,0,0)
  var tip:=Vector3(-.16,.017,-.71)
  if rigged:
   _cycle_stand=_cycle_pivot(_other,heel,"FoldingStand")
   var stand:=Craft.new()
   stand.rod(Vector3.ZERO,tip-heel,.015,"StandRod",IRON)
   stand.egg(tip-heel,Vector3(.038,.031,.054),"StandFoot",IRON,Basis.IDENTITY,8)
   stand.mount(_cycle_stand)
   _cycle_stand.rotation.x=1.42
  else:c.rod(heel,tip,.015,"Ironwork",IRON)
 for pair in [[joint,seat],[seat,neck],[joint,neck]]:
  c.rod(pair[0],pair[1],.036 if trike else .028,"PaintedFrame",paint,.028,10)
 var bars:=neck+Vector3(0,.217,-.03)
 front_parts.rod(neck,bars,.024,"Ironwork",IRON)
 if rigged:_cycle_crank=_cycle_pivot(_other,joint,"CrankAxle")
 for side in [-1.,1.]:
  var x: float=side*.066
  var crown:=neck+Vector3(x,-.042,.024)
  front_parts.rod(front+Vector3(x,0,0),crown,.024,"PaintedFrame",paint,.022)
  front_parts.rod(crown,neck,.023,"PaintedFrame",paint)
  var grip:=bars+Vector3(side*.196,.024,-.024)
  front_parts.rod(bars,grip,.021,"Ironwork",IRON)
  front_parts.rod(grip,grip+Vector3(side*.13,0,-.065),.031,"Leather",SADDLE,.034,10)
  var pedal:=joint+Vector3(side*.113,side*.091,side*.091)
  if rigged:
   _cycle_grips.append(_cycle_pivot(front_parent,grip+Vector3(side*.065,.012,-.032),"Grip"+str(_cycle_grips.size())))
   var arm:=Craft.new()
   var local_arm:=pedal-joint
   arm.rod(Vector3(side*.113,0,0),local_arm,.017,"CrankArm",IRON)
   arm.mount(_cycle_crank)
   var pad:=_cycle_pivot(_cycle_crank,local_arm+Vector3(side*.053,0,0),"Pedal"+str(_cycle_pedals.size()))
   var tread:=Craft.new()
   tread.rounded_box(Vector3.ZERO,Vector3(.108,.040,.086),.008,"PedalGrip",IRON)
   tread.mount(pad)
   _cycle_pedals.append(pad)
  else:
   c.rod(joint+Vector3(side*.113,0,0),pedal,.016,"Ironwork",IRON)
   c.box(pedal+Vector3(side*.053,0,0),Vector3(.108,.04,.086),"Ironwork",IRON)
 c.rod(joint-Vector3.RIGHT*.12,joint+Vector3.RIGHT*.12,.033,"Ironwork",IRON)
 c.rod(joint+Vector3.RIGHT*.064,joint+Vector3.RIGHT*.093,.092,"WheelRims",RAIL,.092,16)
 if not trike:
  for sign_y in [-1.,1.]:
   c.rod(rear+Vector3(.078,sign_y*.032,0),joint+Vector3(.078,sign_y*.086,0),.011,"Ironwork",IRON)
  c.rod(rear+Vector3.RIGHT*.058,rear+Vector3.RIGHT*.091,.04,"WheelRims",RAIL)
 c.egg(seat+Vector3(0,.048,-.032),Vector3(.248,.113,.269),"Leather",SADDLE)
 c.egg(seat+Vector3(0,.053,.057),Vector3(.155,.091,.22),"Leather",SADDLE)
 front_parts.egg(bars+Vector3(.145,.048,-.018),Vector3(.08,.072,.08),"Bell",BRASS)
 var lamp:=neck+Vector3(0,.10,.043)
 front_parts.rod(lamp-Vector3.BACK*.046,lamp+Vector3.BACK*.079,.043,"Ironwork",IRON,.087,16)
 front_parts.rod(lamp+Vector3.BACK*.078,lamp+Vector3.BACK*.105,.086,"Bell",BRASS,.077,16)
 front_parts.egg(lamp+Vector3.BACK*.107,Vector3(.132,.132,.058),"HeadLamp",LENS)
 _cargo_rack(c,rear,trike,paint,lining)
 var painted:=c.mount(_other)
 if rigged:painted.append_array(front_parts.mount(front_parent))
 for part in painted:
  if part.name=="EnamelFenders":
   part.material_override.cull_mode=BaseMaterial3D.CULL_DISABLED

func cycle_shell()->Node3D:
 return _other

func _cycle_pivot(parent:Node3D,at:Vector3,tag:String)->Node3D:
 var pivot:=Node3D.new()
 pivot.name=tag
 parent.add_child(pivot)
 pivot.position=at
 return pivot

func _spin_cycle_wheel(parent:Node3D,at:Vector3,tag:String)->void:
 var pivot:=_cycle_pivot(parent,at,tag)
 var wheel:=Craft.new()
 _wheel(wheel,Vector3.ZERO,.32)
 wheel.mount(pivot)
 _cycle_wheels.append(pivot)

func cycle_grip(index:int)->Vector3:
 return _cycle_grips[index].global_position

func cycle_pedal(index:int)->Vector3:
 return _cycle_pedals[index].global_position

func pose_cinematic_cycle(metres:float,steer:float,lean:float,parked:=0.)->void:
 if not is_instance_valid(_cycle_crank):return
 var turn:=metres/.326
 for wheel:Node3D in _cycle_wheels:wheel.rotation.x=fposmod(turn,TAU)
 _cycle_crank.rotation.x=fposmod(turn*.52,TAU)
 for pad:Node3D in _cycle_pedals:pad.rotation.x=-_cycle_crank.rotation.x
 _cycle_steering.rotation.y=steer
 _cycle_stand.rotation.x=lerpf(1.42,0.,clampf(parked,0.,1.))
 _other.rotation.z=lean

func _cargo_rack(c: RefCounted,rear: Vector3,trike: bool,paint: Color,lining: Color) -> void:
 var half_width:=.42 if trike else .207
 var y:=TRIKE_DECK if trike else BIKE_DECK
 var z:=-.665 if trike else -.71
 var length:=.70 if trike else .487
 var end:=z-length*.5
 c.rounded_box(Vector3(0,y,z),Vector3(half_width*2.,DECK_HALF*2.,length),.022,"CargoDeck",TIMBER)
 for side in [-1.,1.]:
  var x: float=side*half_width
  var pivot:=rear+Vector3(side*(.33 if trike else .062),0,0)
  for d in [-1.,1.]:
   var post_z: float=z+d*(length*.5-.036)
   c.rod(pivot,Vector3(x*.87,y-.023,post_z),.018,"Ironwork",IRON)
   c.box(Vector3(x,y+.108,post_z),Vector3(.043,.195,.047),"PaintedFrame",paint)
  c.box(Vector3(x,y+.101,z),Vector3(.034,.129,length),"CargoRails",lining)
  c.box(Vector3(x,y+.19,z),Vector3(.046,.037,length+.014),"PaintedFrame",paint)
  _sprout(c,Vector3(x+side*.021,y+.103,z-.241 if trike else z),side,.060)
 c.box(Vector3(0,y+.094,end),Vector3(half_width*2.,.123,.027),"CargoRails",lining)
 c.box(Vector3(0,y+.177,end),Vector3(half_width*2.,.041,.04),"PaintedFrame",paint)
 for side in [-1.,1.]:
  c.box(Vector3(side*half_width*.71,y+.083,end-.019),Vector3(.094 if trike else .06,.051,.024),"TailLamps",Color("bd513a"))

# A rolled crown with short return lips, all guards share one surface.
func _fender(c: RefCounted,hub: Vector3,paint: Color) -> void:
 var st:=SurfaceTool.new()
 st.begin(Mesh.PRIMITIVE_TRIANGLES)
 var rim: Array[Vector2]=[Vector2(-.055,.34),Vector2(-.05,.356),Vector2(-.033,.365),Vector2(.033,.365),Vector2(.05,.356),Vector2(.055,.34)]
 var directions: Array[Vector2]=[Vector2(-1.,.1),Vector2(-.79,.61),Vector2(-.19,.98),Vector2(.19,.98),Vector2(.79,.61),Vector2(1.,.1)]
 for i in 13:
  for j in rim.size()-1:
   for k in [0,1,2,0,2,3]:
    var index:=j+int(k==1 or k==2)
    var angle: float=lerpf(-1.19,1.05,(i+int(k>=2))/13.)
    var radial:=Vector3(0,cos(angle),sin(angle))
    st.set_normal((Vector3.RIGHT*directions[index].x+radial*directions[index].y).normalized())
    st.add_vertex(hub+Vector3.RIGHT*rim[index].x+radial*rim[index].y)
 st.index()
 c.add(st.commit(),Transform3D.IDENTITY,"EnamelFenders",paint)

func _wheel(c: RefCounted,point: Vector3,radius: float) -> void:
 # Torus rings sweep around the wheel; ring_segments describe the tube.
 var pose:=Transform3D(Basis(Vector3.FORWARD,PI*.5),point)
 var tire:=TorusMesh.new()
 tire.inner_radius=radius-.062;tire.outer_radius=radius+.006
 tire.rings=28;tire.ring_segments=8
 c.add(tire,pose,"Tires",Color("323939"))
 var rim:=TorusMesh.new()
 rim.inner_radius=radius-.082;rim.outer_radius=radius-.054
 rim.rings=28;rim.ring_segments=6
 c.add(rim,pose,"WheelRims",RAIL)
 c.rod(point-Vector3.RIGHT*.07,point+Vector3.RIGHT*.07,.036,"Ironwork",IRON,.036,10)
 for i in 10:
  var angle:=float(i)*TAU/10.
  c.rod(point+Vector3(.027 if i%2==0 else -.027,0,0),point+Vector3(0.,cos(angle),sin(angle))*(radius-.074),.0065,"WheelRims",RAIL,-1.,5)

func _freight(paint: Dictionary) -> void:
 var packed: PackedScene=load(FREIGHT)
 var body:=packed.instantiate() as Node3D
 _other.add_child(body)
 var box:=Contact.bounds(body)
 var fit:=3.83/maxf(.4,box.size.z)
 body.scale=Vector3.ONE*fit
 body.position=-Vector3(box.get_center().x,box.position.y,box.get_center().z)*fit
 # Never tint the wheels, roll-up door or the shared GLB resource.
 var shell:=body.find_child("body",true,false) as MeshInstance3D
 if shell:
  var original:=shell.mesh.surface_get_material(0) as StandardMaterial3D
  if original and original.albedo_texture:
   var enamel:=ShaderMaterial.new()
   enamel.shader=FREIGHT_LIVERY
   enamel.set_shader_parameter("palette",original.albedo_texture)
   enamel.set_shader_parameter("enamel",Color(paint["body"]))
   shell.set_surface_override_material(0,enamel)
 var c:=Craft.new()
 var trim:=Color(paint["roof"])
 for side in [-1.,1.]:
  var x: float=side*.771
  c.box(Vector3(x,1.732,-.65),Vector3(.018,.057,2.39),"FleetTrim",trim)
  c.box(Vector3(x,.923,-.65),Vector3(.018,.035,2.39),"FleetTrim",trim)
  for z in [-1.776,.476]:
   c.box(Vector3(x,1.308,z),Vector3(.021,.74,.032),"FleetTrim",trim)
   c.box(Vector3(x,.876,z),Vector3(.025,.052,.124),"Clearance",BRASS)
  _sprout(c,Vector3(x,1.307,-.65),side,.30)
  c.box(Vector3(side*.61,1.18,-1.857),Vector3(.047,1.12,.035),"DoorTrack",IRON)
  c.box(Vector3(side*.53,.687,-1.856),Vector3(.132,.054,.032),"Clearance",BRASS)
 c.box(Vector3(0,1.448,1.123),Vector3(1.103,.046,.16),"FleetTrim",trim)
 c.box(Vector3(0,.77,1.805),Vector3(.61,.127,.022),"DoorTrack",IRON)
 for y in [.742,.798]:
  c.box(Vector3(0,y,1.824),Vector3(.52,.018,.017),"FleetTrim",trim)
 c.mount(_other)
