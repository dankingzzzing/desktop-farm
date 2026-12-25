extends "res://tests/farm_ui_layers.gd"

# Controlled captures use the production player, real ground, movement controller
# and normal HUD. Only the lens for the portrait/side shots is a review lens.
var field:Node3D
var avatar:Node3D
var shots:=false
var movie:=false
var frames_written:=0
var old_version:=false
const DT:=1./30.

func _initialize()->void:
 print("J14_CHARACTER_PID ",OS.get_process_id())
 create_timer(145.).timeout.connect(func():quit(90))
 call_deferred("run")

func frame(name:String)->void:
 if not shots:return
 await RenderingServer.frame_post_draw
 var img:=root.get_texture().get_image()
 if img==null or img.is_empty():
  check(false,"native framebuffer: "+name)
  return
 if name.begins_with("motion_"):
  if img.save_jpg(farm.save_dir.path_join(name+".jpg"),.90)==OK:frames_written+=1
  else:check(false,"failed frame "+name)
 else:
  check(img.save_png(farm.save_dir.path_join(name+".png"))==OK,"native image "+name)

func portrait(side:=false)->void:
 var cam:Camera3D=game.world.camera
 cam.projection=Camera3D.PROJECTION_PERSPECTIVE
 cam.fov=39.
 var target:Vector3=field.global_position+Vector3.UP*.55
 var offset:=Vector3(.76,.41,1.78) if not side else Vector3(1.50,.36,1.18)
 cam.look_at_from_position(target+offset,target)

func run()->void:
 farm=root.get_node("Farm")
 var args:=Array(OS.get_cmdline_user_args())
 if not farm.test_mode or not args.has("--save-dir="+str(farm.save_dir)) or not str(farm.save_dir).is_absolute_path() or not DirAccess.get_files_at(farm.save_dir).is_empty():
  quit(2);return
 shots=args.has("--character-shots");movie=args.has("--motion");old_version=args.has("--baseline")
 if shots and DisplayServer.get_name()=="headless":quit(3);return
 root.mode=Window.MODE_WINDOWED;root.size=Vector2i(1280,800)
 preload("res://tests/established_farm.gd").prepare(farm)
 farm.muted=true;farm.weather="sun";farm.weather_mode="sun";farm.minute=625.
 check(farm.save_game(),"fresh isolated save")
 change_scene_to_file("res://scenes/main.tscn");await scene_changed
 game=current_scene
 while not game._world_ready:await process_frame
 game.set_process(false);hud=game.hud;field=game.field_control
 if not field.active:game.toggle_field_mode()
 if field.first_person.active:field.first_person.leave()
 hud.close_modals()
 hud.toast_timer=0.;hud.toast.hide()
 var start:=Vector2(7.57,18.15)
 field.position=Vector3(start.x,field.floor_height(start),start.y)
 field.heading=0.;field.rotation.y=0.;field.velocity=Vector2.ZERO
 avatar=field.avatar;avatar.reset_feet()
 for i in 40:field.step(Vector2.ZERO,DT)
 game._camera_yaw=0.;game._camera_pitch=32.;game._camera_size=5.0
 game._pan=Vector3.ZERO;game._camera_target=field.position+Vector3.UP*.54;game._update_camera()
 await settle(3);await frame("01-gameplay")
 portrait();await settle(2);await frame("02-portrait")
 var g0:Vector3=avatar.hands[0].global_position
 var last_pos:Vector3=field.position
 var dist:=0.
 var start_hash:=JSON.stringify({"coins":farm.coins,"seeds":farm.seeds})
 var max_speed:=0.
 for i in 90:
  var axis:=Vector2.ZERO
  if i>=8 and i<60:axis=Vector2(0,-1)
  if i>=38 and i<51:axis=Vector2(-.29,-1).normalized()
  field.step(axis,DT,i>=26 and i<50)
  max_speed=maxf(max_speed,field.velocity.length())
  dist+=field.position.distance_to(last_pos);last_pos=field.position
  portrait(true)
  if i in [24,43,55,74] and shots:await frame("pose_%03d"%i)

 check(max_speed>3.5 and dist>3.5,"actual controller moved through walk, run, turn and brake: %.3f m"%dist)
 check(field.velocity.length()<.001 and avatar.hands[0].global_position.distance_to(g0)>2.0,"settled on ground after locomotion")
 check(start_hash==JSON.stringify({"coins":farm.coins,"seeds":farm.seeds}),"visual motion spends no coins or seed")
 check(avatar.skeleton.get_bone_count()==7,"existing leg FK/IK ownership unchanged")
 if not old_version:
  var assemblies:=avatar.find_children("TailoredWorkSleeve","MeshInstance3D",true,false)
  check(assemblies.size()==2,"two continuous deforming sleeves")
  for sleeve:MeshInstance3D in assemblies:
   var arrays:=sleeve.mesh.surface_get_arrays(0)
   var bones:PackedInt32Array=arrays[Mesh.ARRAY_BONES]
   var weights:PackedFloat32Array=arrays[Mesh.ARRAY_WEIGHTS]
   var mixed:=0
   for k in range(0,weights.size(),4):
    if weights[k]>.05 and weights[k+1]>.05 and bones[k]!=bones[k+1]:mixed+=1
   check(mixed>=24 and sleeve.mesh.get_surface_count()==1 and sleeve.skin.get_bind_count()==2,"weighted elbow rings and one surface")
  check(avatar.get("gaze")!=null and avatar.head.rotation.is_finite(),"living expression without moving face off shell")
  var still:Quaternion=avatar.elbows[1].quaternion
  for j in 24:avatar.animate(DT,Vector3.ZERO,false,"harvest",j*.032,game.world)
  var rig:Skeleton3D=avatar._sleeve_rigs[1]
  check(avatar.gaze.y<-.078,"focus looks toward the real harvest target")
  print("J14_RIG grip dot=",absf(rig.get_bone_pose_rotation(1).dot(avatar.elbows[1].quaternion))," elbow delta(rad)=",still.angle_to(avatar.elbows[1].quaternion))
  check(absf(rig.get_bone_pose_rotation(1).dot(avatar.elbows[1].quaternion))>.99998 and still.angle_to(avatar.elbows[1].quaternion)>.12,"weighted forearm follows the actual pose, not an independent cycle")
  var water:=preload("res://scripts/water_sleeves.gd").new()
  water.pose(avatar,avatar.hands,field.global_transform)
  check(water.gloves.size()==2 and water.sleeves.size()==2,"real angler/rowing proxy remains connected to both grips")
  for s:MeshInstance3D in water.sleeves:
   var data:=s.mesh.surface_get_arrays(0)
   check(data[Mesh.ARRAY_BONES]==null and absf(s.mesh.get_aabb().size.y-1.)<.005 and s.is_visible_in_tree() and s.global_transform.is_finite(),"camera sleeve is a normalized unskinned copy, not dangling skin weights")
  water.hide()
  var saved_coins:int=farm.coins
  var saved_seeds:int=farm.seeds
  check(farm.load_game(false,false) and farm.coins==saved_coins and farm.seeds==saved_seeds,"isolated save reload preserves economy")
 if movie and shots:
  # A second take at ordinary elapsed HUD time keeps the temporary arrival
  # notice from obscuring the wrists. The normal game bar remains visible.
  hud._process(6.2)
  field.position=Vector3(start.x,field.floor_height(start),start.y)
  field.heading=0.;field.rotation.y=0.;field.velocity=Vector2.ZERO
  avatar.reset_feet()
  for i in 38:field.step(Vector2.ZERO,DT)
  for i in 90:
   var input:=Vector2.ZERO
   if i>=8 and i<60:input=Vector2(0,-1)
   if i>=38 and i<51:input=Vector2(-.29,-1).normalized()
   field.step(input,DT,i>=26 and i<50)
   portrait(true)
   var cam:Camera3D=game.world.camera
   cam.fov=47.
   if i==8:await frame("03-clean-full-body")
   await frame("motion_%03d"%i)
  check(frames_written==90,"90 native motion frames saved")
 print("J14_CHARACTER_RESULT ",checks-failures,"/",checks," end=",field.position," peak=",max_speed," distance=",dist)
 game.queue_free();await process_frame;await process_frame;quit(int(failures>0))
