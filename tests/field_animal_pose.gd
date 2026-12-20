extends SceneTree

# A costume-only fixture. Game entry, ID/eligibility, movement, drop collision
# and save preservation are independently exercised in the farm scene tests.
const Pose=preload("res://scripts/field_animal_pose.gd")
const Wardrobe=preload("res://scripts/field_wardrobe.gd")
class Costume extends Node3D:
 var hands:Array[Node3D]=[]
class Resident extends Node3D:
 var height:=.63
 var radius:=.28

var checks:=0
var failures:=0
func check(ok:bool,label:String)->void:
 checks+=1
 if not ok:
  failures+=1
  push_error(label)
func _initialize()->void:call_deferred("_run")

func _run()->void:
 var space:=Node3D.new()
 root.add_child(space)
 var cam:=Camera3D.new()
 space.add_child(cam)
 cam.fov=63.
 cam.near=.045
 var avatar:=Costume.new()
 space.add_child(avatar)
 var w:=Wardrobe.new()
 var foot:=Node3D.new()
 avatar.add_child(foot)
 w.boot(foot)
 w.sock(foot)
 for index in 2:
  var hand:=Node3D.new()
  avatar.add_child(hand)
  w.mitten(hand,float(index*2-1))
  avatar.hands.append(hand)
 var animal:=Resident.new()
 space.add_child(animal)
 var pose:=Pose.new()
 pose.update(cam,avatar,null,-1.,-1.)
 check(not is_instance_valid(pose._root),"idle allocates nothing")
 var start_position:=cam.global_transform
 var wig_max:=Vector3.ZERO
 var pauses:=true
 for n in 181:
  var t:=float(n)/60.
  var wig:=Pose.wriggle(t)
  wig_max=wig_max.max(wig.abs())
  if t<=.18 or (t>=.72 and t<=1.34) or t>=1.78:pauses=pauses and wig.is_zero_approx()
 check(pauses,"finite, quiet gaps")
 check(wig_max.x>.01 and wig_max.y>.01 and wig_max.z>.04,"wriggle actually visible")
 check(wig_max.x<=.027 and wig_max.y<=.01401 and wig_max.z<=.104,"bounded movement")
 for hz in [30,60,120]:
  var start:=Vector3.ZERO
  var contact:=Vector3.ZERO
  var count:=0
  var camera_stable:=true
  var sources:=true
  var instep:=true
  for n in range(1,hz+1):
   var t:float=float(n)/float(hz)
   pose.update(cam,avatar,null,t,-1.)
   var b:=pose._boot
   if t<.15 and start==Vector3.ZERO:start=b.position
   if t>=.273 and contact==Vector3.ZERO:contact=b.position
   var shoe:=b.get_node("AcornBoot") as MeshInstance3D
   if t>=.24 and t<=.36:instep=instep and b.basis.y.z>.85 and b.basis.z.y>.50 and b.basis.z.x<-.45
   if b.visible and pose._root.visible:
    count+=1
    camera_stable=camera_stable and cam.global_transform==start_position
    sources=sources and shoe.mesh==foot.get_node("AcornBoot").mesh
   sources=sources and (not pose._palms[0].visible) and (not pose._palms[1].visible)
  check(count>hz*.65 and count<hz*.90,"only briefly visible %d"%hz)
  check(instep,"toe leads and instep faces player rather than upside-down sole %d"%hz)
  check(sources and camera_stable,"real boot and camera not displaced %d"%hz)
  check(contact.z<start.z-.10 and contact.y>start.y+.12,"foot travels out / up then retracts %d"%hz)
 for p in [-72.,0.,72.]:
  cam.rotation.x=deg_to_rad(p)
  for size in [.30,.68]:
   animal.height=size
   animal.radius=size*.43
   var w0:=Pose.wriggle(.38)
   animal.global_position=cam.to_global(Vector3(w0.x,-.29-size*.42+w0.y,-.65))
   pose.update(cam,avatar,animal,-1.,.38)
   check(not pose._boot.visible and pose._palms[0].visible and pose._palms[1].visible,"carry is exclusive")
   check(pose._palms[0].get_node("FieldGlove").mesh==avatar.hands[1].get_node("FieldGlove").mesh,"reuses mitten material and mesh")
   var a:=pose._palms[0].position
   var b:=pose._palms[1].position
   check(a.x<0. and b.x>0. and b.x-a.x>=animal.radius,"there is physical room for small and grown animals")
   var unit:=-a.z*tan(deg_to_rad(cam.fov*.5))
   check(-a.z>cam.near*2. and a.y> -unit and a.y<-.20*unit and b.y> -unit,"palms in lower frustum %s/%s"%[p,size])
   var fixed_cam:=cam.global_transform
   var fixed_actor:=animal.global_transform
   pose.update(cam,avatar,animal,-1.,2.)
   check(cam.global_transform==fixed_cam and animal.global_transform==fixed_actor,"costume cannot steer an actor")
 pose.clear()
 check(not pose._root.visible,"no lingering costume")
 var old:=pose._root
 pose.dispose()
 await process_frame
 await process_frame
 check(not is_instance_valid(old) and pose._palms.is_empty(),"camera children retired")
 space.free()
 print("ANIMAL_EYE_POSE checks=%d failures=%d"%[checks,failures])
 quit(1 if failures else 0)
