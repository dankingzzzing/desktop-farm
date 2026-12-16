extends RefCounted

# A short presentation layer shared by the eye-level and full-body rigs.
# A gather reaches contact at the controller's .57 mark. Nothing in this
# visual clock can harvest, pay a reward, alter the camera or steer a resident.
const LENGTH:={"gate":.53,"seed":.57,"water":.76,"pet":.94,"harvest":.62,"gather":.62}
const Watering=preload("res://scripts/field_watering.gd")
var watering: Watering
var kind:=""
var progress:=0.
var reach:=0.
var sweep:=0.
var lift:=0.
var low:=0.
var _camera: Camera3D
var _sleeves: Node3D
var _gloves: Array[Node3D]=[]

func set_camera(camera: Camera3D,hands: Array[Node3D]) -> void:
 clear()
 _camera=camera
 if not is_instance_valid(camera):return
 if is_instance_valid(_sleeves):
  if _sleeves.get_parent()==camera:return
  dispose()
 _sleeves=Node3D.new()
 _sleeves.name="SproutSleeves"
 _sleeves.hide()
 camera.add_child(_sleeves)
 _gloves.clear()
 # Reuse the wardrobe's actual stitched mittens, not a second character skin.
 # Camera-local forward is -Z; the avatar faces +Z, hence the swapped sides.
 var sleeve_mesh:=CapsuleMesh.new()
 sleeve_mesh.radius=.061
 sleeve_mesh.height=.45
 sleeve_mesh.radial_segments=18
 sleeve_mesh.rings=10
 var sleeve_cloth:=StandardMaterial3D.new()
 sleeve_cloth.albedo_color=Color("edb749")
 sleeve_cloth.roughness=.86
 for i in 2:
  var wrist:=Node3D.new()
  _sleeves.add_child(wrist)
  _gloves.append(wrist)
  var source:=hands[1-i].get_node("FieldGlove") as MeshInstance3D
  var hand:=MeshInstance3D.new()
  hand.mesh=source.mesh
  hand.material_override=source.material_override
  hand.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
  wrist.add_child(hand)
  var sleeve:=MeshInstance3D.new()
  sleeve.mesh=sleeve_mesh
  sleeve.material_override=sleeve_cloth
  sleeve.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
  wrist.add_child(sleeve)
  sleeve.position=Vector3(.037 if i==0 else -.037,.257,0.)

func dispose() -> void:
 if is_instance_valid(watering):
  watering.hide()
  watering.queue_free()
  watering=null
 if is_instance_valid(_sleeves):
  _sleeves.hide()
  _sleeves.queue_free()
 _gloves.clear()
 _sleeves=null

func clear() -> void:
 if is_instance_valid(watering):watering.hide()
 kind=""
 progress=0.
 reach=0.
 sweep=0.
 lift=0.
 low=0.
 if is_instance_valid(_sleeves):_sleeves.hide()

func paint_water(avatar: Node3D) -> void:
 if kind=="water":watering.pose(avatar,_camera,_gloves,progress,reach)

func play(verb: String,avatar: Node3D,point: Vector3,actor: Node3D) -> void:
 if not LENGTH.has(verb) or not point.is_finite():return
 clear()
 kind=verb
 var origin:=avatar.global_position
 if kind=="water":
  if not is_instance_valid(watering):watering=Watering.new()
  watering.prepare(_camera if is_instance_valid(_camera) else avatar,origin,point)
 var height:=point.y-origin.y
 if is_instance_valid(actor):
  height=actor.global_position.y-origin.y+actor.height*(.74 if kind=="pet" else .46)
  if kind=="pet" and is_instance_valid(actor.attention):actor.attention.nuzzle(origin)
 low=1.-smoothstep(.14,.68,height)

func step(delta: float,available: bool) -> void:
 if kind.is_empty():return
 if not available:
  clear()
  return
 progress+=maxf(0.,delta)/float(LENGTH[kind])
 if progress>=1.:
  clear()
  return
 var t:=progress
 var picking:=kind=="harvest" or kind=="gather"
 var contact:=.57 if picking else (.31 if kind=="pet" else .39)
 reach=smoothstep(.02,contact,t)*(1.-smoothstep(.63 if picking else .74,1.,t))
 lift=smoothstep(.57,.74,t)*(1.-smoothstep(.74,.98,t)) if picking else 0.
 match kind:
  "gate":sweep=smoothstep(.31,.69,t)*reach
  "seed":sweep=(smoothstep(.16,.63,t)*2.-1.)*reach
  "water":sweep=sin((t-.19)*PI*1.4)*reach
  "pet":sweep=sin((t-.27)*TAU*2.8)*reach
 if is_instance_valid(_camera) and is_instance_valid(_sleeves):
  _paint_sleeves()

func bow() -> float:
 match kind:
  "seed":return .17*reach
  "water":return .12*reach
  "pet":return (.07+.20*low)*reach+.026*sweep
  "gate":return .07*reach-.05*sweep
 return 0.

func pose_arm(i: int,arm: Node3D,elbow: Node3D,hand: Node3D) -> void:
 var side:=float(i*2-1)
 var pitch:=-.95
 var bend:=-.36
 var cross:=-side*.18
 var twist:=0.
 match kind:
  "pet":
   pitch=-1.79+.86*low+.09*sweep
   cross=-.30+.17*sweep
   bend=-.27-.075*sweep
   twist=.24*sweep
  "gate":
   pitch=-1.21+.16*sweep
   cross=-.43+.71*sweep
   twist=-.48+.65*sweep
  "seed":
   pitch=-.83-.20*sweep
   cross=-.18+.52*sweep
   twist=.49*sweep
  "water":
   pitch=-.88+.18*side
   cross=-side*.54+.17*sweep
   twist=.57*sweep
   bend=-.59
  "harvest","gather":
   pitch=(-.84 if kind=="harvest" else -1.22+.46*low)-.17*lift
   cross=-side*(.40+.12*lift)
   bend=-.36-.78*lift
   twist=-side*.22*lift
 if i==0 and kind in ["gate","seed","pet"]:
  # Counterbalance instead of mirroring both arms.
  pitch=.18
  cross=-.20
  bend=-.40
  twist=0.
 arm.rotation=arm.rotation.lerp(Vector3(pitch,cross,.13*side),reach)
 elbow.rotation.x=lerpf(elbow.rotation.x,bend,reach)
 hand.rotation.z=twist*reach

func _paint_sleeves() -> void:
 # Project a compact arc relative to the vertical frustum. Only the glove is
 # camera-local: no bob, recoil, extra light, tween or transform on the camera.
 _sleeves.visible=reach>.001
 var two:=kind in ["water","harvest","gather"]
 var depth:=maxf(.155,_camera.near*2.3)
 var half_height:=depth*tan(deg_to_rad(_camera.fov*.5))
 for i in 2:
  var hand:=_gloves[i]
  hand.visible=two or i==1
  if not hand.visible:continue
  var side:=float(i*2-1)
  var x:=side*lerpf(.82,.36,reach)
  var y:=lerpf(-1.39,-.43,reach)
  var roll:=0.
  match kind:
   "gate":
    x+=.35*sweep-.06*reach
    y+=.11*reach
    roll=-.31*reach+.65*sweep
   "seed":
    x+=.26*sweep+.14*reach
    y+=.10*sweep
    roll=.33*sweep
   "water":
    x+=.17*sweep
    y+=side*.11*sweep
    roll=.31*sweep
   "pet":
    x+=.16*sweep
    y+=.17*reach-.055*sweep
    roll=.17*sweep
   "harvest","gather":
    x+=side*(.12*lift-.06*reach)
    y+=.15*lift+(.08*reach if kind=="gather" else -.08*reach)
    roll=-side*.28*lift
  var wrist:=Vector3(side*.49,-.84,.37).normalized().rotated(Vector3.BACK,roll)
  if kind=="water":wrist=Vector3(side*.26,-.95,.32).normalized()
  var tangent:=wrist.cross(Vector3.BACK).normalized()
  var frame:=Basis(tangent,wrist,tangent.cross(wrist))
  hand.transform=Transform3D(frame.scaled(Vector3.ONE*half_height*2.35),Vector3(x*half_height,y*half_height,-depth))
