extends RefCounted

# A short presentation layer shared by the eye-level and full-body rigs.
# A gather reaches contact at the controller's .57 mark. Nothing in this
# visual clock can harvest, pay a reward, alter the camera or steer a resident.
const LENGTH:={"gate":.53,"seed":.57,"water":.76,"pet":.94,"harvest":.62,"gather":.62}
const Watering=preload("res://scripts/field_watering.gd")
const WorkProps=preload("res://scripts/field_work_props.gd")
const LABOUR:={"compost":.70,"weed":.68,"pest":.65}
var work:WorkProps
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
var _stride_blend:=0.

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
 if is_instance_valid(work):
  work.reset()
  work.queue_free()
  work=null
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
 if is_instance_valid(work):work.reset()
 _stride_blend=0.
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
 if is_instance_valid(work) and work.mode==kind and not kind.is_empty():
  work.pose(avatar,_camera,_gloves,progress,reach,lift)

func seed_colour(color:Color)->void:
 if kind=="seed" and is_instance_valid(work):work.seed_colour(color)

func confirm_harvest(crop:String,variant:String,giant:bool)->void:
 if kind=="harvest" and is_instance_valid(_camera) and is_instance_valid(work):
  work.confirm_harvest(crop,variant,giant)

func play(verb: String,avatar: Node3D,point: Vector3,actor: Node3D) -> void:
 if (not LENGTH.has(verb) and not LABOUR.has(verb)) or not point.is_finite():return
 clear()
 kind=verb
 var origin:=avatar.global_position
 if is_instance_valid(_camera) and kind in ["seed","harvest","compost","weed","pest"]:
  if not is_instance_valid(work):work=WorkProps.new()
  work.prepare(_camera,kind,point,origin)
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
 progress+=maxf(0.,delta)/float(LENGTH.get(kind,LABOUR.get(kind,.62)))
 if progress>=1.:
  clear()
  return
 var t:=progress
 var picking:=kind in ["harvest","gather","weed","pest"]
 var contact:=.57 if picking else (.31 if kind=="pet" else .39)
 reach=smoothstep(.02,contact,t)*(1.-smoothstep(.63 if picking else .74,1.,t))
 lift=smoothstep(.57,.74,t)*(1.-smoothstep(.74,.98,t)) if picking else 0.
 match kind:
  "gate":sweep=smoothstep(.31,.69,t)*reach
  "seed":sweep=(smoothstep(.16,.63,t)*2.-1.)*reach
  "water":sweep=sin((t-.19)*PI*1.4)*reach
  "pet":sweep=sin((t-.27)*TAU*2.8)*reach
  "compost":sweep=(smoothstep(.24,.57,t)-.35)*reach
  "weed":sweep=sin((t-.32)*PI*2.1)*reach
  "pest":sweep=(smoothstep(.18,.55,t)*1.5-.58)*reach
 if is_instance_valid(_camera) and is_instance_valid(_sleeves):
  _paint_sleeves()

func bow() -> float:
 match kind:
  "seed":return .17*reach
  "water":return .12*reach
  "pet":return (.07+.20*low)*reach+.026*sweep
  "gate":return .07*reach-.05*sweep
  "compost":return .14*reach
  "weed":return .20*reach-.13*lift
  "pest":return .12*reach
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
  "compost":
   pitch=-1.02-.23*sweep;cross=-side*.27+.31*sweep;bend=-.56;twist=.67*sweep
  "weed":
   pitch=-.78-.37*lift;cross=-side*.23+.13*sweep;bend=-.35-.85*lift;twist=-.22*sweep
  "pest":
   pitch=-1.33+.21*sweep;cross=-side*.18+.67*sweep;bend=-.42-.31*lift;twist=.41*sweep
  "harvest","gather":
   pitch=(-.84 if kind=="harvest" else -1.22+.46*low)-.17*lift
   cross=-side*(.40+.12*lift)
   bend=-.36-.78*lift
   twist=-side*.22*lift
 if i==0 and kind in ["gate","seed","pet","compost","weed","pest"]:
  # Counterbalance instead of mirroring both arms.
  pitch=.18
  cross=-.20
  bend=-.40
  twist=0.
 arm.rotation=arm.rotation.lerp(Vector3(pitch,cross,.13*side),reach)
 elbow.rotation.x=lerpf(elbow.rotation.x,bend,reach)
 hand.rotation.z=twist*reach

# Use the same heel strikes as the body. No run timer: pressing W into a wall
# cannot cycle the mittens. A farm action takes both wrists until it ends.
func stride(delta: float,moving: bool,free: bool,angle: float,weight: float,gait: float) -> void:
 if not is_instance_valid(_camera) or not is_instance_valid(_sleeves) or not kind.is_empty():return
 if not free:
  _stride_blend=0.
  _sleeves.hide()
  return
 _stride_blend=move_toward(_stride_blend,1. if moving else 0.,delta*8.)
 _sleeves.visible=_stride_blend>0.
 if not _sleeves.visible:return
 var blend:=smoothstep(0.,1.,_stride_blend)
 var slope:=tan(deg_to_rad(_camera.fov*.5))
 var swing:=sin(angle)*weight
 # Trace a narrow ellipse rather than sliding up and down a line.
 var arc:=cos(angle)*weight
 for i in 2:
  var hand:=_gloves[i]
  hand.show()
  var side:=float(i*2-1)
  var lead:=side*swing
  var depth:=maxf(.175,_camera.near*2.7)+.014*lead
  var unit:=depth*slope
  # The forward hand rises and turns in; the trailing one drops to the cuff.
  var x:=side*(.98-.09*gait-lead*lerpf(.07,.14,gait)-side*arc*.032)
  var y:=lerpf(-1.29,-.97+.15*gait+lead*lerpf(.067,.125,gait)-side*arc*.021,blend)
  var wrist:=Vector3(side*(.45+.14*lead),-.88,.32+.09*lead).normalized()
  var tangent:=wrist.cross(Vector3.BACK).normalized()
  var frame:=Basis(tangent,wrist,tangent.cross(wrist))
  hand.transform=Transform3D(frame.scaled(Vector3.ONE*unit*(2.55-.16*lead)),Vector3(x*unit,y*unit,-depth))

# Body phase and displacement own the stroke. No screen bob or new camera.
func swim_stroke(phase:float,effort:float)->void:
 if not is_instance_valid(_camera) or not is_instance_valid(_sleeves):return
 _stride_blend=1.
 _sleeves.show()
 for i in 2:
  var side:=float(i*2-1)
  var beat:=phase+PI*float(i)
  var reach:=sin(beat)*effort
  var gather:=cos(beat)*effort
  var depth:=maxf(.22,_camera.near*3.)+.036*reach
  var unit:=depth*tan(deg_to_rad(_camera.fov*.5))
  var wrist:=Vector3(side*(.65-.28*gather),-.78,.46).normalized()
  var tangent:=wrist.cross(Vector3.BACK).normalized()
  var hand:=_gloves[i]
  hand.show()
  hand.transform=Transform3D(Basis(tangent,wrist,tangent.cross(wrist)).scaled(Vector3.ONE*unit*2.4),
   Vector3(side*(.76+.16*gather)*unit,(-1.07+.16*reach)*unit,-depth))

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
   "compost":
    x+=.36*reach-.15*sweep;y-=.12*reach;roll=.38*sweep
   "weed":
    x+=.15*sweep+.13*lift;y+=.29*lift-.14*reach;roll=-.39*sweep
   "pest":
    # Sweep across the plant without putting the net hoop over the aiming dot.
    x+=.57*reach-.43*sweep;y+=.10*lift+(.055*sin(progress*PI*1.4)-.17)*reach;roll=.53*sweep
   "harvest","gather":
    x+=side*(.12*lift-.06*reach)
    y+=.15*lift+(.08*reach if kind=="gather" else -.08*reach)
    roll=-side*.28*lift
  var wrist:=Vector3(side*.49,-.84,.37).normalized().rotated(Vector3.BACK,roll)
  if kind=="water":wrist=Vector3(side*.26,-.95,.32).normalized()
  var tangent:=wrist.cross(Vector3.BACK).normalized()
  var frame:=Basis(tangent,wrist,tangent.cross(wrist))
  hand.transform=Transform3D(frame.scaled(Vector3.ONE*half_height*2.35),Vector3(x*half_height,y*half_height,-depth))
