extends SceneTree

# Pose-only fixture: no simulated reward or gameplay action is issued here.
const Avatar=preload("res://scripts/field_avatar.gd")
var checks:=0
var failures:=0

class Ground extends Node3D:
 var lake_harbor: Node3D
 func floor_height(_point: Vector2) -> float:return 0.

func _initialize() -> void:
 call_deferred("_run")

func check(ok: bool,label: String) -> void:
 checks+=1
 if not ok:
  failures+=1
  push_error(label)

func sample(field: Ground,a: Avatar,cam: Camera3D,hz: int,kind: String) -> Vector3:
 var prefix:="%s @ %d Hz: "%[kind,hz]
 var dt:=1./hz
 var actor_pose:=field.transform
 var camera_pose:=cam.transform
 var duration: float=a.gestures.LENGTH[kind]
 var original: Vector3=a.arms[1].rotation
 var collecting:=kind in ["harvest","gather"]
 var expected:=2 if collecting or kind=="water" else 1
 var pose:="work" if not collecting else kind
 var peak:=0.
 var visible:=0
 var inside:=true
 var stable:=true
 var contact:=Vector3.ZERO
 a.farm_gesture(kind,Vector3(0.,.18,1.))
 for i in ceili(duration*hz)+2:
  var t:=(i+1)*dt/duration
  a.animate(dt,Vector3.ZERO,false,pose if t<1. else "",minf(1.,t),field)
  peak=maxf(peak,original.distance_to(a.arms[1].rotation))
  stable=stable and field.transform==actor_pose and cam.transform==camera_pose
  if absf(t-.5)<dt/duration:contact=a.hands[1].global_position
  if not a.gestures._sleeves.visible:continue
  var n:=0
  for wrist in a.gestures._gloves:
   if not wrist.is_visible_in_tree():continue
   n+=1
   var centre:=cam.to_local(wrist.global_position)
   # Neither the mitten nor the sleeve should intersect the camera's near plane.
   inside=inside and centre.y<0. and centre.length()>cam.near and Vector2(centre.x,centre.y).length()>.019
   var sleeve:=wrist.get_child(1) as MeshInstance3D
   var tip:=cam.to_local(sleeve.to_global(Vector3.UP*(sleeve.mesh.height*.5)))
   inside=inside and tip.y<tip.z*tan(deg_to_rad(cam.fov*.5))
   for part in wrist.get_children():
    var hull: AABB=part.get_aabb()
    for corner in 8:
     var local:=cam.to_local(part.to_global(hull.get_endpoint(corner)))
     inside=inside and local.is_finite() and local.z< -cam.near
  visible=maxi(visible,n)
 check(peak>.19 and contact.is_finite(),prefix+"full-body arm follows a distinct reach")
 check(visible==expected and inside,prefix+"hand count, framing and near-plane clearance")
 check(stable and a.gestures.kind.is_empty() and not a.gestures._sleeves.visible,prefix+"no camera motion or lingering viewmodel")
 return contact

func stride(field: Ground,a: Avatar,camera: Camera3D,hz: int) -> void:
 var dt:=1./hz
 var label:="Stride @ %d Hz: "%hz
 var pose:=camera.transform
 var rig:=a.gestures._sleeves
 var slope:=tan(deg_to_rad(camera.fov*.5))
 var walk_peak:=0.
 for speed in [2.48,4.22]:
  var in_frame:=true
  var left:=0.
  var right:=0.
  for i in hz:
   a.animate(dt,Vector3.BACK*float(speed)*dt,false,"",0.,field)
   if i<hz/3.:continue
   var lead:=0.
   for j in 2:
    var wrist:=a.gestures._gloves[j]
    var centre:=wrist.position/(-wrist.position.z*slope)
    lead+=centre.y*(1. if j==0 else -1.)
    in_frame=in_frame and wrist.is_visible_in_tree() and centre.y<-.60 and centre.y> -1.08 and absf(centre.x)<1.12
    for part in wrist.get_children():
     var hull: AABB=part.get_aabb()
     for corner in 8:
      var local: Vector3=wrist.transform*part.transform*hull.get_endpoint(corner)
      in_frame=in_frame and local.is_finite() and local.z< -camera.near and local.y<0.
   left=maxf(left,lead)
   right=maxf(right,-lead)
  check(in_frame and camera.transform==pose,label+"hands at lower edge, no camera motion or near clipping")
  check(minf(left,right)>.11,label+"both wrists alternately lead")
  if speed<3.:walk_peak=maxf(left,right)
  else:check(minf(left,right)>walk_peak*1.6,label+"sprint is more pronounced than walking")
 for i in ceili(.16*hz):a.animate(dt,Vector3.ZERO,false,"",0.,field)
 check(not rig.visible,label+"braking or a blocked path settles both wrists")
 for i in ceili(.20*hz):a.animate(dt,Vector3.BACK*4.22*dt,false,"",0.,field)
 a.farm_gesture("gate",Vector3.BACK)
 a.animate(.23,Vector3.BACK*.20,false,"work",.5,field)
 check(rig.visible and not rig.get_child(0).visible and rig.get_child(1).visible,label+"interaction owns the same pair")
 a.animate(dt,Vector3.BACK*dt,false,"jump",.1,field)
 check(not rig.visible,label+"no stride in air")

func _run() -> void:
 print("GAME_PID ",OS.get_process_id())
 var farm:=root.get_node("Farm")
 if not farm.test_mode or not Array(OS.get_cmdline_user_args()).has("--save-dir="+farm.save_dir) or not DirAccess.get_files_at(farm.save_dir).is_empty():
  quit(2)
  return
 var field:=Ground.new()
 root.add_child(field)
 var camera:=Camera3D.new()
 field.add_child(camera)
 camera.fov=63.
 camera.near=.045
 camera.position=Vector3(1.,.73,1.)
 camera.rotation=Vector3(-.2,.5,0.)
 var a:=Avatar.new()
 field.add_child(a)
 a.build()
 a.animate(.016,Vector3.ZERO,false,"",0.,field)
 a.farm_gesture("gate",Vector3.BACK)
 a.animate(.22,Vector3.ZERO,false,"work",.51,field)
 check(a.arms[1].rotation.x<-.8 and not is_instance_valid(a.gestures._sleeves),"ordinary field view has no camera rig")
 a.set_walk_camera(camera)
 a.hide()
 var rig:=a.gestures._sleeves
 for hz in [30,60,120]:
  stride(field,a,camera,hz)
  var contacts: Array[Vector3]=[]
  for kind in a.gestures.LENGTH:
   var at:=sample(field,a,camera,hz,kind)
   for old in contacts:check(at.distance_to(old)>.007,"distinct right-hand positions: "+kind)
   contacts.append(at)
 a.farm_gesture("pet",Vector3.BACK)
 a.animate(.35,Vector3.ZERO,false,"work",.6,field)
 var frozen: Transform3D=rig.get_child(1).transform
 a.animate(0.,Vector3.ZERO,false,"work",.6,field)
 check(rig.is_visible_in_tree() and rig.get_child(1).transform==frozen,"a zero delta freezes the hand")
 a.animate(.01,Vector3.ZERO,false,"jump",.15,field)
 check(not rig.visible and a.gestures.kind.is_empty(),"jump interrupts the hands")
 a.farm_gesture("harvest",Vector3.BACK)
 a.animate(.25,Vector3.ZERO,false,"harvest",.4,field)
 a.set_walk_camera(null)
 check(not rig.visible and a.gestures.kind.is_empty(),"leaving first person drops the viewmodel")
 a.set_walk_camera(camera)
 check(a.gestures._sleeves==rig and rig.get_child_count()==2,"reentry reuses one pair of gloves")
 a.farm_gesture("water",Vector3.BACK)
 a.animate(.15,Vector3.ZERO,true,"",0.,field)
 check(not rig.visible and a.gestures.kind.is_empty(),"carrying wins")
 a.free()
 await process_frame
 check(not is_instance_valid(rig),"avatar teardown clears its camera child")
 field.free()
 print("FIELD GESTURES checks=",checks," failures=",failures)
 quit(0 if failures==0 else 1)
