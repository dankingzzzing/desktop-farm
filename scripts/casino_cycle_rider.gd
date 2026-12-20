extends "res://scripts/field_avatar.gd"
## Use the familiar farm character, with isolated seated foot targets. The
## original walk/mount states and their leg lengths stay untouched.
var _limbs: Array[Dictionary]=[]

func build()->void:
 super.build()
 for attach in skeleton.get_children():
  if not attach is BoneAttachment3D:continue
  var role:=skeleton.get_bone_name(attach.bone_idx)
  if not role.begins_with("Hip") and not role.begins_with("Knee"):continue
  for part in attach.get_children():
   if part is Node3D:_limbs.append({"part":part,"at":part.position,"scale":part.scale})

func _cycle_leg(index:int,hip:Vector3,ankle:Vector3,extend:float)->void:
 var a:=THIGH*extend
 var b:=SHIN*extend
 var offset:=ankle-hip
 var direction:=offset.normalized()
 var limit:=clampf(offset.length(),absf(a-b)+.004,a+b-.001)
 var guide:=(Vector3.BACK-direction*direction.z).normalized()
 var span:=(a*a-b*b+limit*limit)/(2.*limit)
 var knee:=hip+direction*span+guide*sqrt(maxf(0.,a*a-span*span))
 var end:=hip+direction*limit
 var bone:=leg_bones[index]
 skeleton.set_bone_global_pose(bone,Transform3D(Basis(Quaternion(Vector3.DOWN,(knee-hip).normalized())),hip))
 skeleton.set_bone_global_pose(bone+1,Transform3D(Basis(Quaternion(Vector3.DOWN,(end-knee).normalized())),knee))
 skeleton.set_bone_global_pose(bone+2,Transform3D(Basis.IDENTITY,end))

func pose_trip(bike:Node3D,dismount:float)->void:
 var t:=clampf(dismount,0.,1.)
 position=Vector3(lerpf(0.,.70,t),lerpf(.636,0.,t),lerpf(-.228,-.29,t))
 trunk.rotation.x=lerpf(.41,0.,t)
 var extend:=lerpf(2.75,1.,t)
 for limb:Dictionary in _limbs:
  var part:Node3D=limb.part
  var origin:Vector3=limb.at
  var size:Vector3=limb.scale
  part.position=Vector3(origin.x,origin.y*extend,origin.z)
  part.scale=Vector3(size.x,size.y*extend,size.z)
 for i in 2:
  var side:=float(2*i-1)
  var free:=arms[i].global_position+global_basis*Vector3(side*.035,-.30,.05)
  _grip(i,bike.cycle_grip(i).lerp(free,smoothstep(.02,.54,t)))
  var standing:=Vector3(side*.115,.062,.015)
  var on_pedal:=to_local(bike.cycle_pedal(i)+global_basis*Vector3(0,.071,-.023))
  var release:=smoothstep(0. if i==1 else .15,.74 if i==1 else 1.,t)
  _cycle_leg(i,Vector3(side*.115,HIP_HEIGHT,0.),on_pedal.lerp(standing,release),extend)
