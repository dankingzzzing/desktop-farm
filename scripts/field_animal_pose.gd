extends RefCounted

# Camera-only costume layer for a validated animal encounter. The resident is
# always the real world actor; no proxy, payout, input or camera motion here.
var _root:Node3D
var _avatar:Node3D
var _palms:Array[Node3D]=[]
var _boot:Node3D

# Two small, finite wriggles and then rest. x/y are metres; z is roll in
# radians. There is no per-frame randomness, loop or gameplay timer.
# Small birds tuck briskly; ducks paddle softly; rabbits curl longer. Each
# window is finite and frame-rate independent and settles into the same live ID.
static func fidget(age:float,kind:String="chicken")->Vector2:
 var start:=.18
 var first:=.54
 var second_start:=1.34
 var second:=.44
 match kind:
  "chick":start=.16;first=.40;second_start=1.02;second=.34
  "duck":start=.29;first=.62;second_start=1.40;second=.45
  "rabbit":start=.22;first=.71;second_start=1.23;second=.56
 var phase:float=(age-start)/first
 var second_phase:=phase>1.
 if second_phase:phase=(age-second_start)/second
 if phase<=0. or phase>=1.:return Vector2.ZERO
 return Vector2(phase,.60 if second_phase else 1.)

static func wriggle(age:float,kind:String="chicken")->Vector3:
 var window:=fidget(age,kind)
 if window.y==0.:return Vector3.ZERO
 var envelope:=pow(sin(PI*window.x),2.)
 var side:=sin(TAU*window.x)
 var shape:=Vector3(.027,.014,.104)
 match kind:
  "chick":shape=Vector3(.019,.010,.078)
  "duck":shape=Vector3(.019,.012,.072)
  "rabbit":shape=Vector3(.024,.023,.093)
 return Vector3(shape.x*side,shape.y*envelope,shape.z*side)*envelope*window.y

# Sample a few authored gait channels on the *real* rig. The project's existing poultry
# have no wing bones and the rabbit has no ear bones; don't invent them.
class TuckedPaws extends SkeletonModifier3D:
 var channels:Array[Dictionary]=[]
 var age:=-1.
 var animal_kind:=""
 var window:=Vector2.ZERO
 var changed_bones:=0
 func bind(rig:Skeleton3D,player:AnimationPlayer,kind:String)->bool:
  var rabbit:=kind=="rabbit"
  animal_kind=kind
  var clip_name:="Jump" if rabbit else "Run"
  if not player.has_animation(clip_name):return false
  var clip:=player.get_animation(clip_name)
  var selected:Array=["Hip_L1","Knee_L1","Foot_L1","Hip_R1","Knee_R1","Foot_R1"] if rabbit else ["HipL","HipR","LegL","LegtR","FootL","FootR"]
  for tr in clip.get_track_count():
   if clip.track_get_type(tr)!=Animation.TYPE_ROTATION_3D:continue
   var p:=clip.track_get_path(tr)
   if p.get_subname_count()!=1:continue
   var label:=String(p.get_subname(0))
   var index:=rig.find_bone(label)
   if index<0 or label not in selected:continue
   channels.append({"bone":index,"a":clip.rotation_track_interpolate(tr,clip.length*(.34 if rabbit else .23)),
     "b":clip.rotation_track_interpolate(tr,clip.length*(.48 if rabbit else .72))})
  return not channels.is_empty()

 func _process_modification_with_delta(_dt:float)->void:
  changed_bones=0
  # Presentation samples the window once outside the skeleton callback.
  if window.y==0.:return
  var phase:=window.x
  var second:=window.y<1.
  var s:=sin(PI*phase)
  var amount:=s*s*(.64 if not second else .43)
  var rig:=get_skeleton()
  for item in channels:
   var base:=rig.get_bone_pose_rotation(item.bone)
   var destination:Quaternion=item.b if second else item.a
   var angle:=base.angle_to(destination)
   if angle<.002:continue
   # Per-bone cap keeps this a brief fidget, not midair locomotion.
   rig.set_bone_pose_rotation(item.bone,base.slerp(destination,minf(amount,.36/angle)))
   changed_bones+=1

var _resident:Node3D
var _paws:TuckedPaws

func _clear_paws()->void:
 if is_instance_valid(_paws):
  _paws.active=false
  _paws.queue_free()
 _paws=null
 _resident=null

func _wriggle_paws(held:Node3D,held_age:float)->void:
 if held_age<0. or held_age>=1.90:
  _clear_paws()
  return
 if _resident!=held:
  _clear_paws()
  _resident=held
  # A stripped prototype or missing clip never prevents holding/release.
  var player:=held.get("animation") as AnimationPlayer
  var visual:=held.get("visual") as Node3D
  if not is_instance_valid(player) or not is_instance_valid(visual):return
  var rig:=visual.find_child("*Skeleton*",true,false) as Skeleton3D
  if not is_instance_valid(rig):return
  var candidate:=TuckedPaws.new()
  if candidate.bind(rig,player,str(held.data.get("type",""))):
   candidate.name="BriefHeldPaws"
   rig.add_child(candidate)
   _paws=candidate
  else:candidate.free()
 if is_instance_valid(_paws):
  _paws.age=held_age
  _paws.window=fidget(held_age,_paws.animal_kind)

func _part(from:MeshInstance3D,parent:Node3D,label:String)->MeshInstance3D:
 var part:=MeshInstance3D.new()
 part.name=label
 part.mesh=from.mesh
 part.material_override=from.material_override
 part.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
 parent.add_child(part)
 return part

func _mount(camera:Camera3D,avatar:Node3D)->bool:
 if is_instance_valid(_root) and _root.get_parent()==camera and _avatar==avatar:return true
 dispose()
 var boot_mesh:=avatar.find_child("AcornBoot",true,false) as MeshInstance3D
 var sock_mesh:=avatar.find_child("KnitCuff",true,false) as MeshInstance3D
 if boot_mesh==null or sock_mesh==null or avatar.hands.size()!=2:return false
 _root=Node3D.new()
 _root.name="AnimalEyeCostume"
 camera.add_child(_root)
 _avatar=avatar
 var knit:=StandardMaterial3D.new()
 knit.albedo_color=Color("edb749")
 knit.roughness=.86
 var sleeve:=CapsuleMesh.new()
 sleeve.radius=.060
 sleeve.height=.32
 sleeve.radial_segments=12
 sleeve.rings=4
 for i in 2:
  var palm:=Node3D.new()
  palm.name="SupportLeft" if i==0 else "SupportRight"
  _root.add_child(palm)
  var glove:=avatar.hands[1-i].get_node("FieldGlove") as MeshInstance3D
  _part(glove,palm,"FieldGlove")
  var cuff:=MeshInstance3D.new()
  cuff.name="Sleeve"
  cuff.mesh=sleeve
  cuff.material_override=knit
  cuff.position=Vector3(0.,.16,0.)
  cuff.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
  palm.add_child(cuff)
  palm.hide()
  _palms.append(palm)
 _boot=Node3D.new()
 _boot.name="SidestepBoot"
 _root.add_child(_boot)
 _part(boot_mesh,_boot,"AcornBoot")
 var calf:=_part(sock_mesh,_boot,"KnitCuff")
 calf.position=Vector3(0.,.11,-.015)
 var shin:=MeshInstance3D.new()
 shin.name="Trouser"
 shin.mesh=sleeve
 shin.material_override=knit
 shin.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
 shin.position=Vector3(0.,.24,-.020)
 _boot.add_child(shin)
 _boot.hide()
 return true

func update(camera:Camera3D,avatar:Node3D,held:Node3D,kick_phase:float,held_age:float)->void:
 if not is_instance_valid(camera) or not is_instance_valid(avatar) or (not is_instance_valid(held) and (kick_phase<0. or kick_phase>=1.)):
  clear()
  return
 if not _mount(camera,avatar):return
 _root.show()
 var carry:=is_instance_valid(held)
 _boot.visible=not carry
 for palm in _palms:palm.visible=carry
 if carry:
  _wriggle_paws(held,held_age)
  var base:=camera.to_local(held.global_position)
  var chest:=camera.to_local(held.global_position+Vector3.UP*float(held.height)*.30)
  # The two mittens follow the actual animal's near quarter, not a fixed
  # screen corner; at a steep look angle don't let them cross the near plane.
  var depth:=maxf(camera.near*4.,maxf(.22,-chest.z)-minf(float(held.radius)*.30,.070))
  var unit:=depth*tan(deg_to_rad(camera.fov*.5))
  var width:=clampf(float(held.radius)*.65+.020,.07,.22)
  var y:=clampf(lerpf(base.y,chest.y,.95),-unit*.89,-unit*.32)
  var record:Variant=held.get("data")
  var kind:String=str(record.get("type","chicken")) if record is Dictionary else "chicken"
  var wig:=wriggle(held_age,kind)
  var tuck:=.018 if kind=="rabbit" else (.007 if kind=="duck" else .0)
  var uncover:=1.-smoothstep(0.,.22,maxf(0.,held_age))
  for i in 2:
   var s:=float(i*2-1)
   var wrist:=Vector3(s*.53,-.83,.32).normalized().rotated(Vector3.BACK,wig.z*.55)
   var axis:=wrist.cross(Vector3.BACK).normalized()
   var frame:=Basis(axis,wrist,axis.cross(wrist))
   _palms[i].transform=Transform3D(frame,Vector3(chest.x+s*(width+.036*uncover),y-.09*uncover+s*wig.z*.035-tuck,-depth))
 else:
  _clear_paws()
  # Lift the boot out of the lower-right corner, make the toe read at the
  # recorded contact (.15/.55), then let the heel fall. Never move the eyes.
  var t:=clampf(kick_phase,0.,1.)
  var stroke:=smoothstep(.03,.273,t)*(1.-smoothstep(.32,.83,t))
  var heel:=sin(PI*clampf(t/.273,0.,1.)) if t<.273 else 0.
  var depth:=maxf(camera.near*4.,.40)+.16*stroke
  var unit:=depth*tan(deg_to_rad(camera.fov*.5))
  var up:=Vector3(.21,.15,.966).normalized()
  var toe:=Vector3(-.64,.46,-.61).normalized()
  var forward:=(toe-up*toe.dot(up)).normalized()
  var basis:=Basis(up.cross(forward),up,forward)
  _boot.transform=Transform3D(basis.rotated(Vector3.BACK,-.10*stroke+.14*heel),
   Vector3(lerpf(.65,.28,stroke)*unit,(-1.71+1.10*stroke-.11*heel)*unit,-depth))
  _boot.visible=t>.025 and t<.85

func clear()->void:
 _clear_paws()
 if is_instance_valid(_root):_root.hide()

func dispose()->void:
 _clear_paws()
 if is_instance_valid(_root):
  _root.hide()
  _root.queue_free()
 _root=null
 _avatar=null
 _palms.clear()
 _boot=null
