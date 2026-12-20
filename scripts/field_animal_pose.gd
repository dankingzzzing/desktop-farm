extends RefCounted

# Camera-only costume layer for a validated animal encounter. The resident is
# always the real world actor; no proxy, payout, input or camera motion here.
var _root:Node3D
var _avatar:Node3D
var _palms:Array[Node3D]=[]
var _boot:Node3D

# Two small, finite wriggles and then rest. x/y are metres; z is roll in
# radians. There is no per-frame randomness, loop or gameplay timer.
static func wriggle(age:float)->Vector3:
 if age<0. or age>=1.85:return Vector3.ZERO
 var t:float=(age-.18)/.54
 var weight:=1.
 if t>1.:
  t=(age-1.34)/.44
  weight=.60
 if t<=0. or t>=1.:return Vector3.ZERO
 var envelope:=sin(PI*t)
 envelope*=envelope
 var side:=sin(TAU*t)
 return Vector3(.027*side,.014*envelope,.104*side)*envelope*weight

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
  var base:=camera.to_local(held.global_position)
  var chest:=camera.to_local(held.global_position+Vector3.UP*float(held.height)*.30)
  # The two mittens follow the actual animal's near quarter, not a fixed
  # screen corner; at a steep look angle don't let them cross the near plane.
  var depth:=maxf(camera.near*4.,maxf(.22,-chest.z)-minf(float(held.radius)*.30,.070))
  var unit:=depth*tan(deg_to_rad(camera.fov*.5))
  var width:=clampf(float(held.radius)*.65+.020,.07,.22)
  var y:=clampf(lerpf(base.y,chest.y,.95),-unit*.89,-unit*.32)
  var wig:=wriggle(held_age)
  var uncover:=1.-smoothstep(0.,.22,maxf(0.,held_age))
  for i in 2:
   var s:=float(i*2-1)
   var wrist:=Vector3(s*.53,-.83,.32).normalized().rotated(Vector3.BACK,wig.z*.55)
   var axis:=wrist.cross(Vector3.BACK).normalized()
   var frame:=Basis(axis,wrist,axis.cross(wrist))
   _palms[i].transform=Transform3D(frame,Vector3(chest.x+s*(width+.036*uncover),y-.09*uncover+s*wig.z*.035,-depth))
 else:
  # Lift the boot out of the lower-right corner, make the toe read at the
  # recorded contact (.15/.55), then let the heel fall. Never move the eyes.
  var t:=clampf(kick_phase,0.,1.)
  var stroke:=smoothstep(.03,.273,t)*(1.-smoothstep(.32,.83,t))
  var heel:=sin(PI*clampf(t/.273,0.,1.)) if t<.273 else 0.
  var depth:=maxf(camera.near*4.,.40)+.16*stroke
  var unit:=depth*tan(deg_to_rad(camera.fov*.5))
  var up:=Vector3(.38,-.86,.33).normalized()
  var forward:=(Vector3.FORWARD-up*Vector3.FORWARD.dot(up)).normalized()
  var basis:=Basis(up.cross(forward),up,forward)
  _boot.transform=Transform3D(basis.rotated(Vector3.BACK,-.10*stroke+.14*heel),
   Vector3(lerpf(.65,.28,stroke)*unit,(-1.71+1.10*stroke-.11*heel)*unit,-depth))
  _boot.visible=t>.025 and t<.85

func clear()->void:
 if is_instance_valid(_root):_root.hide()

func dispose()->void:
 if is_instance_valid(_root):
  _root.hide()
  _root.queue_free()
 _root=null
 _avatar=null
 _palms.clear()
 _boot=null
