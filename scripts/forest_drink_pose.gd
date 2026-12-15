extends SkeletonModifier3D

# Add a gentle drinking bow after the original Eat clip. Bone lengths, skin and
# locomotion clips are preserved; all targeting is in skeleton space.
var water_point:=Vector3.ZERO
var neck:=-1
var head:=-1
var tip:=-1
var nose_local:=Vector3.ZERO
var muzzle_world:=Vector3.ZERO

func _ready() -> void:
 var skeleton:=get_skeleton()
 neck=skeleton.find_bone("Neck");head=skeleton.find_bone("Head");tip=skeleton.find_bone("HeadEnd")
 influence=0.0

func _turn(skeleton: Skeleton3D,index: int,current: Vector3,direction: Vector3,limit: float) -> void:
 if current.length_squared()<.00001 or direction.length_squared()<.00001:return
 var turn_quat:=Quaternion(current.normalized(),direction.normalized())
 var angle:=turn_quat.get_angle()
 if angle>limit:turn_quat=Quaternion.IDENTITY.slerp(turn_quat,limit/angle)
 var pose:=skeleton.get_bone_global_pose(index)
 pose.basis=Basis(turn_quat)*pose.basis
 skeleton.set_bone_global_pose(index,pose)

func _process_modification_with_delta(_delta: float) -> void:
 if neck<0 or head<0:return
 var skeleton:=get_skeleton();var target:=skeleton.global_transform.affine_inverse()*water_point
 var n:=skeleton.get_bone_global_pose(neck);var h:=skeleton.get_bone_global_pose(head)
 # Aim the authored muzzle toward the shore. Limit the neck bow and let the
 # head finish it; the former 140 degree neck turn could fold the whole rig.
 _turn(skeleton,neck,(h*nose_local)-n.origin,target-n.origin,1.90)
 h=skeleton.get_bone_global_pose(head)
 var forward: Vector3=(h*nose_local)-h.origin
 if forward.length_squared()<.001:forward=skeleton.get_bone_global_pose(tip).origin-h.origin if tip>=0 else h.basis.y
 _turn(skeleton,head,forward,target-h.origin,1.05)
 muzzle_world=skeleton.global_transform*(skeleton.get_bone_global_pose(head)*nose_local)
