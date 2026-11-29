extends SkeletonModifier3D

# A late two-link paw pose accompanies the original head/torso Eat animation.
# Targets are in metres in the actual world, independent of FBX centimetres.
var adventure: RefCounted
var actor: Node3D
var chains: Array[Vector3i]=[]
var paw_targets:=PackedVector3Array()
var _head=-1

func _ready() -> void:
 var skeleton:=get_skeleton()
 _head=skeleton.find_bone("Head")
 for side in ["L1","R1"]:chains.append(Vector3i(skeleton.find_bone("Hip_"+side),skeleton.find_bone("Knee_"+side),skeleton.find_bone("Foot_"+side)))

func _process_modification_with_delta(_delta: float) -> void:
 if not adventure or not actor or Farm.paused or adventure.phase!="working":return
 var skeleton:=get_skeleton();var time: float=adventure.work_elapsed
 if actor.data["type"]=="cat" and _head>=0:
  var pose=skeleton.get_bone_global_pose(_head)
  var axis=(skeleton.global_basis.inverse()*actor.visual.global_basis.x).normalized()
  pose.basis=Basis(Quaternion(axis,.16*smoothstep(1.6,3.5,time)))*pose.basis;skeleton.set_bone_global_pose(_head,pose)
 var forward:=Vector3(sin(actor._facing),0,cos(actor._facing))
 paw_targets.clear()
 for i in chains.size():
  if actor.data["type"]=="cat" and i==0:continue
  var chain: Vector3i=chains[i]
  if chain.x<0 or chain.y<0 or chain.z<0:continue
  var foot: Vector3=skeleton.global_transform*skeleton.get_bone_global_pose(chain.z).origin
  var target:=foot
  if actor.data["type"]=="cat":
   target=adventure.fishing.paw_target()
  else:
   var beat:=time*5.2+i*PI
   target+=forward*(cos(beat)*.07)+Vector3.UP*(maxf(0.,sin(beat))*.055)
  paw_targets.append(target);_place(skeleton,chain,target)

func _place(skeleton: Skeleton3D,chain: Vector3i,target_world: Vector3) -> void:
 var hip:=skeleton.get_bone_global_pose(chain.x);var knee:=skeleton.get_bone_global_pose(chain.y);var ankle:=skeleton.get_bone_global_pose(chain.z)
 var foot_basis:=ankle.basis;var target:=skeleton.global_transform.affine_inverse()*target_world
 var upper:=hip.origin.distance_to(knee.origin);var lower:=knee.origin.distance_to(ankle.origin)
 if minf(upper,lower)<.001:return
 var direction: Vector3=(target-hip.origin).normalized()
 var distance:=clampf(target.distance_to(hip.origin),absf(upper-lower)+.001,upper+lower-.001)
 var pole:=knee.origin-hip.origin-direction*(knee.origin-hip.origin).dot(direction)
 if pole.length_squared()<.000001:pole=Vector3.RIGHT-direction*direction.x
 pole=pole.normalized()
 var cosine:=clampf((upper*upper+distance*distance-lower*lower)/(2.*upper*distance),-1.,1.)
 var desired_knee:=hip.origin+direction*(cosine*upper)+pole*(sqrt(maxf(0.,1.-cosine*cosine))*upper)
 hip.basis=Basis(Quaternion((knee.origin-hip.origin).normalized(),(desired_knee-hip.origin).normalized()))*hip.basis
 skeleton.set_bone_global_pose(chain.x,hip)
 knee=skeleton.get_bone_global_pose(chain.y);ankle=skeleton.get_bone_global_pose(chain.z)
 var desired_ankle:=hip.origin+direction*distance
 knee.basis=Basis(Quaternion((ankle.origin-knee.origin).normalized(),(desired_ankle-knee.origin).normalized()))*knee.basis
 skeleton.set_bone_global_pose(chain.y,knee)
 ankle=skeleton.get_bone_global_pose(chain.z);ankle.basis=foot_basis;skeleton.set_bone_global_pose(chain.z,ankle)
