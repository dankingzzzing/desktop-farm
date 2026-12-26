extends SkeletonModifier3D

var actor: Node3D
var swim_blend=0.
var phase=0.
var folded: Dictionary={}
func _ready():
 var skeleton=get_skeleton();var sleep: Animation=actor.animation.get_animation("RanchSleep")
 if not sleep:return
 for track in sleep.get_track_count():
  if sleep.track_get_type(track)!=Animation.TYPE_ROTATION_3D:continue
  var path=sleep.track_get_path(track);var bone=String(path.get_subname(0)) if path.get_subname_count()>0 else ""
  if bone not in ["HipL","LegL","FootL","HipR","LegtR","FootR"]:continue
  folded[skeleton.find_bone(bone)]=sleep.rotation_track_interpolate(track,sleep.length*.5)
func _process_modification_with_delta(delta: float):
 if not actor or folded.is_empty():return
 var resting=actor.state in ["sleep","rain_rest"]
 var farmer:Node3D=actor.world.get_parent().get("field_control")
 var carried:bool=actor.field_handled and is_instance_valid(farmer) and farmer.held==actor
 var target=0. if resting or carried else float(actor.world.duck_waterways.swimming(Vector2(actor.position.x,actor.position.z),actor.radius*.7))
 if not Farm.paused:swim_blend=move_toward(swim_blend,target,delta*3.2);phase+=delta*3.4
 var skeleton=get_skeleton();var moving=actor._clip=="Walk" and not resting
 for bone in folded:
  var label=String(skeleton.get_bone_name(bone));var side=1. if label.ends_with("L") else -1.
  var paddle=sin(phase+side*PI*.5)*(.15 if moving else .025)
  var pose: Quaternion=folded[bone]*Quaternion(Vector3.RIGHT,paddle)
  skeleton.set_bone_pose_rotation(bone,skeleton.get_bone_pose_rotation(bone).slerp(pose,swim_blend*.94))
 if moving:
  var root=skeleton.find_bone("Root");var stride=actor.animation.current_animation_position*TAU/maxf(.1,actor.animation.current_animation_length)
  var roll=sin(stride)*.065*(1.-swim_blend)
  skeleton.set_bone_pose_rotation(root,skeleton.get_bone_pose_rotation(root)*Quaternion(Vector3.FORWARD,roll))
