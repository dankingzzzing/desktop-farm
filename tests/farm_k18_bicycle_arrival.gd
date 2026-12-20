extends SceneTree
## The original garage is the entry point. Timeline math advances the actual
## visit callbacks at fixed steps; UI effects never modify disposable balances.
var farm:Node
var game:Node3D
var casino:CanvasLayer
var shots:=false
var checks:=0
var failures:=0

func _initialize()->void:
 print("K18_CYCLE_PID ",OS.get_process_id())
 create_timer(135.).timeout.connect(func():quit(90))
 call_deferred("run")

func check(ok:bool,label:String)->void:
 checks+=1
 if ok:print("K18_CYCLE_OK ",label)
 else:
  failures+=1
  push_error(label)

func picture(name:String)->void:
 if not shots:return
 for i in 4:await process_frame
 await RenderingServer.frame_post_draw
 var image:=root.get_texture().get_image()
 check(image!=null and not image.is_empty() and image.get_width()>=900 and image.save_jpg(farm.save_dir.path_join(name+".jpg"),.94)==OK,"actual frame: "+name)

func _wallet()->Array:
 return [farm.coins,farm.casino_chips,farm.pickup.selected(),farm.delivery.duplicate(true),farm.progress_data.pickup.duplicate(true)]

func start(how:String)->bool:
 game.hud.garage.open()
 await process_frame
 var button:=game.hud.find_child(how,true,false) as Button
 check(button!=null and button.is_visible_in_tree() and not button.disabled,"reachable real garage button "+how)
 if button==null:return false
 if how=="CycleToCasino" and shots and casino==null and checks<8:
  check(game.hud.root.get_global_rect().encloses(button.get_global_rect()),"native garage width contains cycle button")
  for i in 14:await process_frame
  await RenderingServer.frame_post_draw
  var preview:Image=game.hud.garage.viewport.get_texture().get_image()
  var brightness:=0.
  if preview!=null and not preview.is_empty():
   for loc:Vector2 in [Vector2(.18,.22),Vector2(.65,.31),Vector2(.75,.66)]:
    brightness+=preview.get_pixelv(Vector2i(Vector2(preview.get_size())*loc)).get_luminance()
  check(brightness>.22,"first open shows the real garage preview, not a black target")
  await picture("k18-cycle-01-garage")
 button.pressed.emit()
 await process_frame
 casino=game.casino_visit
 if not is_instance_valid(casino):return false
 casino.set_process(false)
 return true

func _key(code:Key)->bool:
 var ev:=InputEventKey.new()
 ev.pressed=true
 ev.physical_keycode=code
 return casino.handle_input(ev)

func _step(seconds:float)->void:
 for i in roundi(seconds*60.):casino._process(1./60.)

func run()->void:
 farm=root.get_node("Farm")
 var args:=Array(OS.get_cmdline_user_args())
 var save:String=farm.save_dir
 if not farm.test_mode or not save.is_absolute_path() or save==OS.get_user_data_dir() or not args.has("--save-dir="+save) or not DirAccess.get_files_at(save).is_empty() or not DirAccess.get_directories_at(save).is_empty():
  quit(2);return
 shots=args.has("--cycle-shots")
 if shots and DisplayServer.get_name()=="headless":quit(3);return
 if shots:root.mode=Window.MODE_WINDOWED;root.size=Vector2i(1360,900)
 change_scene_to_file("res://scenes/main.tscn")
 await scene_changed
 game=current_scene
 var frames:=0
 while not game._world_ready and frames<3800:
  frames+=1
  await process_frame
 if not game._world_ready:quit(4);return
 game.set_process(false)
 var guard:RefCounted=game.field_control.shore
 var old_mode:int=guard.mode
 guard.mode=guard.WADE
 game._visit_casino(true)
 check(not is_instance_valid(game.casino_visit) and game.world.visible,"no bike departure while currently wading")
 guard.mode=old_mode
 # In-flight delivery and already-persisted fake chips are deliberately used
 # as sentinels. Cancelling a trip must not start a cashout or a new order.
 farm.delivery=farm.pickup.manifest(70,{"carrot":2})
 farm.casino_chips=17
 var prefix:=_wallet()
 check(await start("CycleToCasino"),"new ride starts from stock garage")
 if not is_instance_valid(casino):quit(1);return
 check(casino.use_cycle and casino.stage=="drive" and casino.vehicle.name=="ArrivalBicycle","right travel mode and real model")
 check(casino.room.world_3d!=root.world_3d and not game.world.visible and not game.hud.visible,"no overlapping farm world or UI")
 _step(.24)
 var cancel:=casino.screen.find_child("CancelBikeArrival",true,false) as Button
 check(cancel!=null and cancel.is_visible_in_tree(),"visible dedicated cancel while riding")
 if cancel==null:quit(1);return
 cancel.pressed.emit()
 await process_frame
 check(not is_instance_valid(game.casino_visit) and game.world.visible and game.hud.visible,"cancel restores farm directly")
 check(_wallet()==prefix,"cancel retains each wallet, fleet setting and in-flight delivery")
 farm.casino_chips=0
 farm.delivery.clear()
 prefix=_wallet()
 check(await start("CycleToCasino"),"repeat the separate bicycle trip")
 if not is_instance_valid(casino):quit(1);return
 var scene:Node3D=casino._cycle
 var bike:Node3D=scene.bike
 var rider:Node3D=scene.rider
 var front:=bike.find_child("FrontWheelAxle",true,false) as Node3D
 var rear:=bike.find_child("RearWheelAxle",true,false) as Node3D
 var crank:=bike.find_child("CrankAxle",true,false) as Node3D
 var pedal:=bike.find_child("Pedal0",true,false) as Node3D
 var fork:=bike.find_child("SteeringStem",true,false) as Node3D
 var kickstand:=bike.find_child("FoldingStand",true,false) as Node3D
 check(kickstand!=null and kickstand.rotation.x>1.3,"stand is folded away during pedalling")
 if kickstand==null:quit(1);return
 check(front!=null and rear!=null and crank!=null and pedal!=null and fork!=null and front!=rear,"both real axles, crank, pedal and steering pivot")
 if front==null or rear==null or crank==null or pedal==null or fork==null:quit(1);return
 var start_at:=bike.position
 var present_avatar:=rider.find_child("FarmerRig",true,false) as Skeleton3D
 check(present_avatar!=null and rider.is_visible_in_tree(),"production farmer avatar sits on the model")
 if present_avatar==null:quit(1);return
 _step(.90)
 await picture("k18-cycle-02-departure")
 var roll0:=front.rotation.x
 var crank0:=crank.rotation.x
 var foot0:=present_avatar.get_bone_global_pose(int(rider.leg_bones[0])+2).origin
 _step(.75)
 await picture("k18-cycle-03-pedals")
 var foot1:=present_avatar.get_bone_global_pose(int(rider.leg_bones[0])+2).origin
 check(bike.position.z<start_at.z-.8 and absf(angle_difference(front.rotation.x,roll0))>.45 and is_equal_approx(front.rotation.x,rear.rotation.x),"both tires advance with actual movement")
 check(absf(angle_difference(crank.rotation.x,crank0))>.25 and foot0.distance_to(foot1)>.055,"crank rotation drives the animated rider foot")
 check(is_zero_approx(pedal.rotation.x+crank.rotation.x),"pedal maintains level foot platform")
 check(absf(sin(front.rotation.x)-sin(scene._distance/.326))<.008,"wheel angle matches travelled distance / real radius")
 var shoe_mid:=present_avatar.to_global(foot1)
 check(shoe_mid.distance_to(bike.cycle_pedal(0))>.035 and shoe_mid.distance_to(bike.cycle_pedal(0))<.115,"rider foot remains near moving pedal")
 _step(3.55)
 check(casino.stage=="exit_car" and bike.position.distance_to(scene.BERTH)<.003 and bike.position.x>2.8,"parks beside, not within, the entry path")
 _step(.38)
 check(rider.is_visible_in_tree() and rider.position.x>.1,"visible dismount shifts rider off saddle")
 await picture("k18-cycle-04-dismount")
 _step(.6)
 check(casino.stage=="walk" and not rider.visible and bike.has_node("ParkedCycleCollision"),"seated copy removed and parked bicycle is solid")
 check(is_zero_approx(kickstand.rotation.x),"stand touches down only after parking")
 check(casino.body.position.distance_to(scene.WALK)<.10 and casino.view.current,"handoff to original first-person visitor")
 await picture("k18-cycle-05-on-foot")
 casino.body.position=casino.ENTRY
 for i in 4:await physics_frame
 check(casino._target()=="entrance","existing physical front entrance still reachable")
 casino._interact(casino._target())
 check(casino.floor_index==1,"original E action opens actual first-floor hall")
 casino._action("leave",null)
 await process_frame
 check(not is_instance_valid(game.casino_visit) and _wallet()==prefix,"visit and return do not alter discrete farm state")
 check(await start("CycleToCasino"),"exercise skip via normal key path")
 if not is_instance_valid(casino):quit(1);return
 check(_key(KEY_SPACE) and casino.stage=="walk" and casino.vehicle.has_node("ParkedCycleCollision"),"Space skip parks once and gives back first-person movement")
 casino._action("leave",null)
 await process_frame
 check(await start("DriveToCasino"),"existing car button still routes")
 if not is_instance_valid(casino):quit(1);return
 check(not casino.use_cycle and casino.vehicle.name=="ArrivalCar" and casino.stage=="drive","legacy pickup and shuttle are still original")
 _step(.25)
 check(casino.vehicle.position.z<28. and _key(KEY_ENTER) and casino.stage=="walk" and is_equal_approx(casino.vehicle.position.z,13.),"old drive, skip and park unchanged")
 casino._action("leave",null)
 await process_frame
 check(_wallet()==prefix and not is_instance_valid(game.casino_visit) and game.world.visible,"legacy return retains farm state")
 print("K18_CYCLE_RESULT ",checks-failures,"/",checks)
 quit(int(failures>0))
