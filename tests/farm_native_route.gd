extends "res://tests/k33_integrated_visit.gd"
## Shared native route assertions, extracted from the retired workshop fixture.
const Yard=preload("res://scripts/farm_yard.gd")
const LOOK_SCALE=.105
var flags:Array
var truck:Node3D
var stages:=0
var prefix:=""

func finish()->void:
 print("RESULT FARM_NATIVE_ROUTE ",checks-failures,"/",checks," stages=",stages," size=",root.size)
 if is_instance_valid(game):game.queue_free()
 await process_frame;await process_frame
 quit(int(failures>0))

func path_walk(points:Array[Vector2])->bool:
 game._camera_yaw=0.;field.first_person.pitch=0.;game._update_camera()
 for target:Vector2 in points:
  for j in 520:
   var drift:=target-Vector2(field.position.x,field.position.z)
   if drift.length()<.045:break
   field.step(Vector2(drift.x,-drift.y).normalized(),.029)
  for j in 5:field.step(Vector2.ZERO,.025)
  if not checked(target.distance_to(Vector2(field.position.x,field.position.z))<.20,"walked physically to %s; feet=%s"%[target,field.position]):return false
 return true

func camera_photo(mark:String,eye_at:Vector3,target:Vector3,fov:float)->void:
 if not pictures:return
 var original:=root.get_camera_3d()
 var camera:=Camera3D.new()
 camera.cull_mask=original.cull_mask;camera.near=.06;camera.far=100.;camera.fov=fov
 game.add_child(camera);camera.look_at_from_position(eye_at,target)
 var shown:=hud.visible;hud.hide()
 camera.make_current();await settle(20)
 await record(mark)
 print("J8_CAMERA ",mark," eye=",eye_at," target=",target," fov=",fov," weather=",farm.weather," minute=",farm.minute)
 original.make_current();hud.visible=shown;camera.queue_free();await settle(3)

func aim_world(point:Vector3)->void:
 var lens:=root.get_camera_3d()
 var dir:Vector3=lens.global_position.direction_to(point)
 var yaw:=rad_to_deg(atan2(-dir.x,-dir.z))
 var pitch_:float=-rad_to_deg(asin(dir.y))
 var dys:=wrapf(yaw-float(game._camera_yaw),-180.,180.)
 var dps:=pitch_-float(field.first_person.pitch)
 var ev:=InputEventMouseMotion.new()
 ev.position=root.get_visible_rect().size*.5
 ev.screen_relative=Vector2(-dys,dps)/LOOK_SCALE
 ev.relative=ev.screen_relative
 root.push_input(ev,true)
 await settle(3)
 field._update_prompt()

func record(name_:String)->void:
 var camera:=root.get_camera_3d()
 print("K35_FRAME ",name_," size=",root.size," pose=",camera.global_transform," fov=",camera.fov)
 await shot(prefix+name_)
 stages+=1
