extends SceneTree

# Events come through the saved pen counter. No real-time sleeps or player save.
var farm:Node
var game:Node3D
var residents:Node
var checks:=0
var failures:=0
var shoot:=false
var shifts:=0
func _initialize()->void:
 create_timer(95.).timeout.connect(func():quit(90))
 call_deferred("_run")

func check(ok:bool,s:String)->void:
 checks+=1
 if not ok:failures+=1;push_error(s)
 print("LITTER_CHECK ",ok," ",s)

func key(code:Key)->void:
 var e:=InputEventKey.new();e.keycode=code;e.pressed=true
 game._input(e)

func reset_pose_stream()->void:
 farm.compost.setup(farm,{})
 for actor:Node3D in residents.get_children():
  var rig:Skeleton3D=actor.visual.find_child("*Skeleton*",true,false)
  var effect:=rig.get_node_or_null("BriefLitterShift")
  if effect:effect.stop()
 await process_frame
 await process_frame

func actor_of(kind:String)->Node3D:
 for a:Node3D in residents.get_children():
  if a.data.type==kind:return a
 return null

func count_fx()->int:
 var n:=0
 for a:Node3D in residents.get_children():
  if a.visual.find_child("BriefLitterShift",true,false):n+=1
 return n

func isolate(actor:Node3D)->void:
 for a:Node3D in residents.get_children():
  a.data.hunger=88. if a==actor else 31.
  a.data.thirst=83.
  a.state="idle";a.state_time=8.
  a.field_handled=false;a.field_attending=false;a._pet_time=0.
  a._play("Idle");a.animation.advance(.07)

func show_actor(actor:Node3D)->void:
 var f:Node3D=game.field_control
 if not f.active:key(KEY_F7)
 if not f.first_person.active:key(KEY_C)
 var pos:=Vector2(actor.position.x,actor.position.z)
 # Stage the resident broadside in its actual pen so its small limbs do not hide behind its body.
 var side:=Vector3(-1.15,0.,1.95).normalized()
 var front:=side.rotated(Vector3.UP,deg_to_rad(-66.))
 actor.visual.rotation.y=atan2(front.x,front.z)
 var from:=pos+Vector2(side.x,side.z)*maxf(1.22,actor.height*1.73)
 f.position=Vector3(from.x,f.floor_height(from),from.y);f._follow_y=f.position.y
 game._update_camera()
 var camera:Camera3D=game.world.camera
 var ray:=camera.global_position.direction_to(actor.global_position+Vector3.UP*actor.height*.45)
 game._camera_yaw=rad_to_deg(atan2(-ray.x,-ray.z))
 f.first_person.pitch=-rad_to_deg(asin(ray.y))
 game._update_camera()

func shot(tag:String)->void:
 if not shoot:return
 for i in 2:await process_frame
 await RenderingServer.frame_post_draw
 var img:=root.get_texture().get_image()
 check(img.get_width()>=1000 and img.save_jpg(farm.save_dir.path_join("litter_"+tag+".jpg"),.91)==OK,tag+" actual first-person frame")

func _run()->void:
 farm=root.get_node("Farm")
 if not farm.test_mode or not Array(OS.get_cmdline_user_args()).has("--save-dir="+farm.save_dir) or not DirAccess.get_files_at(farm.save_dir).is_empty() or not DirAccess.get_directories_at(farm.save_dir).is_empty():
  push_error("Use --test and new empty --save-dir");quit(2);return
 shoot=OS.get_cmdline_user_args().has("--k22-animal-shots") and DisplayServer.get_name()!="headless"
 farm.new_farm(false)
 preload("res://tests/established_farm.gd").prepare(farm)
 for kind in ["cow","pig","rabbit","milk_goat","chick","duck"]:
  farm.animals.append(farm.make_animal(kind))
 farm.weather_mode="sun";farm.weather="sun";farm.minute=660.
 game=load("res://scenes/main.tscn").instantiate();root.add_child(game);current_scene=game
 while not game._world_ready:await process_frame
 game.set_process(false);farm.set_process(false)
 residents=game.residents
 var hub:Node=game.world.get_node("PenLitterMotion")
 check(hub!=null and farm.compost.manure_deposited.get_connections().filter(func(c):return c.callable.get_object()==hub).size()==1,"single scene observer")
 for a:Node3D in residents.get_children():a.set_process(false)
 if shoot:
  root.mode=Window.MODE_WINDOWED;root.size=Vector2i(1600,900)
  await process_frame
 for kind in ["cow","chicken","sheep","pig","rabbit","milk_goat"]:
  var a:=actor_of(kind)
  await reset_pose_stream();isolate(a)
  var rig:Skeleton3D=a.visual.find_child("*Skeleton*",true,false)
  a.animation.callback_mode_process=AnimationMixer.ANIMATION_CALLBACK_MODE_PROCESS_MANUAL
  rig.modifier_callback_mode_process=Skeleton3D.MODIFIER_CALLBACK_MODE_PROCESS_MANUAL
  # Isolate our additive pass. The goat slope-grounding layer independently positions feet.
  for modifier in rig.get_children():
   if modifier is SkeletonModifier3D:modifier.active=false
  a.animation.play("Idle");a.animation.advance(.08)
  if shoot:
   show_actor(a);await shot(kind+"_before")
  var body:=a.global_transform
  var target:Vector3=a.target
  var navigation_rng:int=a._rng.state
  var row:Dictionary=a.data.duplicate(true)
  var pen:String=game.world.animal_zone(a.habitat_key)
  farm.compost.tick(29.5)
  check(count_fx()==0 and farm.compost.settings().pens[pen].ready==0,kind+" no imaginary receipt")
  farm.compost.tick(.55)
  var fx:=rig.get_node_or_null("BriefLitterShift")
  check(is_instance_valid(fx) and count_fx()==1 and farm.compost.settings().pens[pen].ready==1,kind+" exactly one matching persisted material and pose")
  if not fx:continue
  fx.set_process(false)
  fx.age=fx.duration*.46
  var neutral:Array[Quaternion]=[]
  for i in rig.get_bone_count():neutral.append(rig.get_bone_pose_rotation(i))
  var vals={"moved":0,"peak":0.,"outside":false}
  var channels:Array=fx.channels.map(func(v):return v.index)
  var collect:=func():
   for i in rig.get_bone_count():
    var d:=neutral[i].angle_to(rig.get_bone_pose_rotation(i))
    if d<.004:continue
    vals.moved+=1;vals.peak=maxf(vals.peak,d)
    if i not in channels:vals.outside=true
  fx.modification_processed.connect(collect,CONNECT_ONE_SHOT)
  rig.advance(1./60.);await process_frame;await process_frame
  check(vals.moved>=2 and vals.peak>.04 and vals.peak<.325 and not vals.outside,kind+" measured original bones "+str(vals))
  if shoot:
   # Keep the same live modifier applied for each rendered frame of the held mid-pose.
   rig.modifier_callback_mode_process=Skeleton3D.MODIFIER_CALLBACK_MODE_PROCESS_IDLE
   await shot(kind+"_shift")
   rig.modifier_callback_mode_process=Skeleton3D.MODIFIER_CALLBACK_MODE_PROCESS_MANUAL
  check(not channels.has(rig.find_bone("Root")) and a.global_transform==body and a.target==target and a.data==row and a._rng.state==navigation_rng,kind+" no physics, path, care stats, paid yield or RNG changes")
  fx._process(2.);check(not fx.active and fx.is_queued_for_deletion(),kind+" short one-shot returns full rig to owner")
 await reset_pose_stream()
 var cow:=actor_of("cow")
 isolate(cow)
 cow.field_handled=true;farm.compost.tick(30.01)
 check(count_fx()==0 and farm.compost.settings().pens.cattle.ready==1,"held animal produces no visual; its real pen receipt survives")
 cow.field_handled=false;farm.compost.tick(30.01)
 check(count_fx()==1,"once free, next receipt is shown")
 var p:Node=cow.visual.find_child("BriefLitterShift",true,false)
 if p:
  cow.begin_field_action();p._process(.1)
  check(not p.active,"picking up interrupts immediately");cow.end_field_action(cow.position)
 await reset_pose_stream();isolate(cow)
 farm.paused=true;farm.compost.tick(30.1);farm.paused=false
 check(count_fx()==0 and farm.compost.settings().pens.cattle.ready==0,"pause cannot replay a receipt")
 await reset_pose_stream();isolate(cow)
 var peers:=residents.get_children().filter(func(a):return a.data.type=="cow" and a!=cow)
 check(not peers.is_empty(),"round-robin fixture has two real adult cattle")
 if not peers.is_empty():
  var peer:Node3D=peers[0]
  peer.data.hunger=87.;peer.data.thirst=86.;hub.last_id.erase("cattle")
  farm.compost.tick(30.01)
  var first:Node3D=cow if cow.visual.find_child("BriefLitterShift",true,false)!=null else peer
  var first_fx:Node=first.visual.find_child("BriefLitterShift",true,false)
  check(count_fx()==1 and first_fx!=null,"one of two eligible neighbours stands for one unit")
  if first_fx:
   first_fx.set_process(false);var mark:float=first_fx.age
   farm.paused=true;first_fx._process(.30);farm.paused=false
   check(is_equal_approx(mark,first_fx.age) and first_fx.active,"pause holds the current pose rather than replaying it")
   first_fx.stop();await process_frame;await process_frame
   farm.compost.tick(30.01)
   var other:Node3D=peer if first==cow else cow
   check(count_fx()==1 and other.visual.find_child("BriefLitterShift",true,false)!=null and farm.compost.settings().pens.cattle.ready==2,"next committed unit rotates to the other present animal")
 await reset_pose_stream()
 # Reload an already-ready state without ticking. No animation is synthesized.
 farm.compost.setup(farm,{"pens":{"cattle":{"ready":1,"progress":0.}}})
 check(count_fx()==0 and farm.compost.settings().pens.cattle.ready==1,"existing ready stock loads silently")
 print("K22_LITTER_RESULT ",checks-failures,"/",checks," pid=",OS.get_process_id())
 quit(1 if failures else 0)
