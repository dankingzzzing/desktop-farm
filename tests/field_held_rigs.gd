extends SceneTree

const Pose=preload("res://scripts/field_animal_pose.gd")
class Resident extends Node3D:
 var visual:Node3D
 var animation:AnimationPlayer
 var data:Dictionary
var checks:=0
var failures:=0
func check(ok:bool,label:String)->void:
 checks+=1
 if not ok:
  failures+=1
  push_error(label)
func _initialize()->void:call_deferred("_run")

func _run()->void:
 for kind in ["chick","chicken","duck","rabbit"]:
  var actor:=Resident.new()
  var scene:=load("res://assets/animals/%s.glb"%kind) as PackedScene
  check(scene!=null,"%s asset exists"%kind)
  if not scene:
   actor.free()
   continue
  actor.visual=scene.instantiate()
  actor.data={"type":kind}
  actor.add_child(actor.visual)
  root.add_child(actor)
  var rig:=actor.visual.find_child("*Skeleton*",true,false) as Skeleton3D
  actor.animation=actor.visual.find_child("AnimationPlayer",true,false)
  actor.animation.callback_mode_process=AnimationMixer.ANIMATION_CALLBACK_MODE_PROCESS_MANUAL
  rig.modifier_callback_mode_process=Skeleton3D.MODIFIER_CALLBACK_MODE_PROCESS_MANUAL
  actor.animation.play("Idle")
  actor.animation.advance(.06)
  var neutral:Array[Quaternion]=[]
  for i in rig.get_bone_count():neutral.append(rig.get_bone_pose_rotation(i))
  var pose:=Pose.new()
  pose._wriggle_paws(actor,.45)
  var paw:=pose._paws
  check(is_instance_valid(paw) and paw.channels.size()==6,"%s real motion channels"%kind)
  if not is_instance_valid(paw):
   actor.free()
   continue
  var osc:={"max":0.,"changed":0,"untouched":true}
  var chosen:Array=paw.channels.map(func(e):return e.bone)
  paw.modification_processed.connect(func():
   osc.max=0.
   osc.changed=0
   for i in rig.get_bone_count():
    var angle:=neutral[i].angle_to(rig.get_bone_pose_rotation(i))
    if i not in chosen and angle>.003:osc.untouched=false
    osc.max=maxf(osc.max,angle)
    if angle>.003:osc.changed+=1)
  rig.advance(1./60.)
  await process_frame
  await process_frame
  check(osc.changed>=2 and osc.max>.03 and osc.max<.363,"%s visible but bounded paw bend: %.4f on %d"%[kind,osc.max,osc.changed])
  check(osc.untouched,"%s head, root, spine stay untouched"%kind)
  print("HELD_ART ",kind," moved=",osc.changed," peak degrees=",rad_to_deg(osc.max))
  pose._wriggle_paws(actor,.95)
  rig.advance(1./60.)
  await process_frame
  await process_frame
  check(osc.max<.003,"%s quiet gap restores original animation"%kind)
  # The second fidget is intentionally earlier on a baby bird; verify
  # the actual authored bend at the midpoint of each species' window.
  var second:float={"chick":1.19,"chicken":1.56,"duck":1.625,"rabbit":1.51}[kind]
  check(is_equal_approx(Pose.fidget(second,kind).y,.60),"%s second fidget is in its own window"%kind)
  pose._wriggle_paws(actor,second)
  rig.advance(1./60.)
  await process_frame
  await process_frame
  check(osc.max>.025 and osc.max<.363,"%s second pose"%kind)
  pose.clear()
  check(not paw.active,"%s release disables synchronously"%kind)
  await process_frame
  await process_frame
  check(not is_instance_valid(paw),"%s no lingering rig nodes"%kind)
  actor.free()
 print("HELD_RIG_ART checks=%d failures=%d"%[checks,failures])
 quit(1 if failures else 0)
