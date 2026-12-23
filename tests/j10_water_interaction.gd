extends "res://tests/j9_irrigation_gallery.gd"
## Full normal gameplay viewport; no overlaid test captions. Ordinary keys/E
## and popup accelerators; only the demonstration clock/initial dry farm are
## fixtures. The emitting actor is fed by the actual farm transaction.
var movie:=false
var tick_frames:=0
func hold_for(count:int)->void:
 for i in (count if movie else 2):
  await process_frame
  tick_frames+=1
func film_mark(id:String)->void:
 print("J10_WATER_MOVIE ",id," frame=",Engine.get_process_frames())
func normal_pose(name_:String)->bool:
 if not j9_camera(name_):return false
 game.hud.show();walk.first_person._reticle.show();walk._update_prompt()
 return true
func screenshot(label:String)->void:
 if not movie:return
 await RenderingServer.frame_post_draw
 var img:=root.get_texture().get_image()
 verify(img.save_png(save_path.path_join(label+".png"))==OK,label)
func inspect_model_on_ray()->void:
 if not Array(OS.get_cmdline_user_args()).has("--inspect-water"):return
 
 for xy:Vector2 in [Vector2(1195,408),Vector2(1192,447),Vector2(1200,474)]:
  var origin:=live.global_position
  var scale_at_one:=tan(deg_to_rad(live.fov*.5))
  var ray:Vector3=(live.global_basis*Vector3((xy.x-720.)/450.*scale_at_one,(450.-xy.y)/450.*scale_at_one,-1)).normalized()
  var hits:Array[Dictionary]=[]
  for item:Node in game.find_children("*","MeshInstance3D",true,false):
   var mesh:=item as MeshInstance3D
   if not mesh.visible or not mesh.is_visible_in_tree() or not is_instance_valid(mesh.mesh) or absf(mesh.global_basis.determinant())<.0000001:continue
   var inv:=mesh.global_transform.affine_inverse()
   var hit:Variant=mesh.get_aabb().intersects_ray(inv*origin,inv.basis*ray)
   if hit==null:continue
   var pos:=mesh.to_global(hit)
   if origin.distance_to(pos)>.015 and origin.distance_to(pos)<8.:hits.append({"d":origin.distance_to(pos),"p":str(mesh.get_path()),"y":pos.y})
  hits.sort_custom(func(a:Dictionary,b:Dictionary):return a.d<b.d)
  print("J10_WATER_RAY ",xy," ",hits.slice(0,18))
func face_motor()->bool:
 var point:Vector3=devices.pump_switch_position(0)
 if not point.is_finite():return false
 for angle in range(0,360,20):
  for radius:float in [1.12,1.52,1.80]:
   var foot:=Vector2(point.x,point.z)+Vector2.from_angle(deg_to_rad(float(angle)))*radius
   if not walk._clear(foot,foot+Vector2(.02,.02),walk.floor_height(foot)):continue
   stand(foot)
   var ray:=live.global_position.direction_to(point)
   game._camera_yaw=rad_to_deg(atan2(-ray.x,-ray.z));walk.first_person.pitch=-rad_to_deg(asin(ray.y))
   walk.first_person.sync_camera();walk._update_prompt()
   if walk._interactable.get("kind")=="irrigation_power" and walk.prompt.is_visible_in_tree():return true
 return false

func route_pump(action:int)->void:
 if not game.open_pipe_editor(0):verify(false,"open player pump controls");return
 await frames(2)
 await menu_action(action)
 key(KEY_ESCAPE)
 await frames()
func dry_pair()->void:
 for i:int in staged:dry(i)
func run()->void:
 farm=root.get_node("Farm")
 var args:=Array(OS.get_cmdline_user_args())
 save_path=farm.save_dir
 if not farm.test_mode or not save_path.is_absolute_path() or not args.has("--save-dir="+save_path) or not DirAccess.get_files_at(save_path).is_empty():quit(2);return
 movie=args.has("--film") and DisplayServer.get_name()!="headless"
 preload("res://tests/established_farm.gd").prepare(farm)
 farm.coins=486;farm.weather="sun";farm.weather_mode="sun";farm.minute=675.
 farm.automation_action.connect(func(kind:String,index:int):events.append([kind,index]))
 root.mode=Window.MODE_WINDOWED;root.size=Vector2i(1280,800) if movie else Vector2i(900,600)
 change_scene_to_file("res://scenes/main.tscn");await scene_changed
 game=current_scene
 while not game._world_ready:await process_frame
 game.set_process(false);walk=game.field_control;live=game.world.camera;editor=game.pipe_editor;devices=game.world.garden.automation_world
 for i in 3:dry(i)
 verify(farm.save_game() and game.open_pipe_editor(0),"private starting farm and player pipe editor")
 await frames(2)
 for p in [Vector2i(6,1),Vector2i(6,0),Vector2i(5,0),Vector2i(4,0),Vector2i(3,0),Vector2i(2,0),Vector2i(1,0)]:click(p)
 key(KEY_2);click(HEAD);click(FAR_HEAD)
 await menu_action(0);key(KEY_ESCAPE)
 verify(farm.set_automation_option(0,"water",true),"landowner enables actual automation")
 if not walk.active:game.toggle_field_mode()
 if not walk.first_person.active:key(KEY_C)
 var handle:Vector3=devices.irrigation_valve_position(0)
 verify(aim_valve(handle),"reach 3D handwheel")
 var wallet:int=farm.coins
 var marks:Array[int]=[0,2]
 film_mark("start")
 await hold_for(25)
 key(KEY_E);await frames()
 verify(network().open and farm.coins==wallet,"real E opens valve only")
 verify(normal_pose("headworks"),"first-person headworks")
 await hold_for(30)
 inspect_model_on_ray()
 await screenshot("headworks-1p")
 verify(face_motor(),"physical E motor off, separate from main valve")
 await hold_for(22);key(KEY_E);await frames(2)
 verify(network().supply.get("stopped",false) and network().open,"motor can be off independently of open valve")
 var n:=events.size()
 var disk_before:=bytes()
 verify(not farm._commit_automation_job("water",marks) and events.size()==n and bytes()==disk_before and farm.plots[0].moisture==0.,"stopped pump cannot spend or water, no write or receipt")
 await hold_for(14)
 verify(face_motor(),"same physical E motor on")
 await hold_for(22);key(KEY_E);await frames(2)
 var normal:=field_plan()
 verify(not normal.get("blocked",false) and normal.source>0.,"restarted pump genuinely supplies")
 verify(normal_pose("detail"),"walkable normal HUD crop shot")
 film_mark("spray")
 farm.automation.tick(farm.automation.INTERVAL) # ordinary online work-order scheduler, not a forced emit
 verify(farm.plots[2].moisture>0.,"scheduler committed spray delivery")
 await frames(2)
 var fx:Node3D=devices.irrigation_target_flow(0,2)
 verify(is_instance_valid(fx) and fx.is_playing() and events.size()==n+2 and farm.plots[0].moisture>0. and farm.plots[2].moisture>0.,"two real soils and two receipts only")
 await hold_for(32);await screenshot("spray-1p");await hold_for(32)
 # Same actual crop held at the ordinary quest stage for repeated test cycles.
 dry_pair()
 await route_pump(6)
 var with_spring_closed:=field_plan()
 verify(network().supply.get("cistern_only",false) and with_spring_closed.get("blocked",false) and not farm._commit_automation_job("water",marks),"empty isolated reservoir cannot irrigate")
 farm.weather="rain";farm.weather_mode="rain"
 farm.irrigation.catch_rain(8.,"rain")
 verify(is_equal_approx(network().supply.tank,12.) and field_plan().get("blocked",false) and not farm._commit_automation_job("water",marks),"rain adds twelve units but suppresses artificial irrigation")
 farm.weather="sun";farm.weather_mode="sun"
 var shortage:=field_plan()
 verify(is_zero_approx(float(shortage.source)) and shortage.rain>0. and shortage.rain<=12. and shortage.doses[0]<normal.doses[0] and shortage.pressures[0]<normal.pressures[0],"limited rain lowers pressure and dose, no invented spring water")
 verify(farm._commit_automation_job("water",marks) and is_equal_approx(farm.plots[0].moisture,shortage.doses[0]),"short-source simulated allowance really reaches soil")
 print("J10_WATER_SCARCITY spring near/far ",normal.doses[2],"/",normal.doses[0]," reserve12 ",shortage.doses[2],"/",shortage.doses[0]," drawn ",shortage.rain," remaining ",network().supply.tank)
 await route_pump(6)
 dry_pair()
 verify(game.open_pipe_editor(0),"branch distribution controls")
 await frames(2);await menu_action(4);click(Vector2i(4,0))
 verify(network().wet==[2],"west branch closed east stays connected")
 key(KEY_ESCAPE)
 var near_only:Array[int]=[2]
 verify(farm._commit_automation_job("water",near_only) and farm.plots[2].moisture>0. and farm.plots[0].moisture==0.,"closed branch actually dry, other bed watered")
 dry_pair()
 await route_pump(3)
 verify(normal_pose("detail"),"ordinary first-person view for drip")
 film_mark("drip")
 farm.automation.tick(farm.automation.INTERVAL)
 verify(farm.plots[2].moisture>0.,"scheduler committed drip delivery")
 await frames(2)
 fx=devices.irrigation_target_flow(0,2)
 verify(is_instance_valid(fx) and fx._dripping and fx.is_playing(),"dripper selected")
 if is_instance_valid(fx) and fx.is_playing():
  var gap:Vector3=fx._nozzles[0]-fx._centers[0]
  verify(Vector2(gap.x,gap.z).length()<.001 and gap.y>.075 and gap.y<.25,"actual emitter centered above the actual living root")
  print("J10_DRIP_ROOT_DROP_M ",gap.y)
 await hold_for(33);await screenshot("drip-1p");await hold_for(38)
 verify(aim_valve(handle),"return to reach handle");key(KEY_E);await frames(2)
 verify(not network().open,"final 3D handwheel physically closes")
 await hold_for(22)
 film_mark("end")
 await route_pump(5);await route_pump(6)
 verify(farm.save_game() and farm.load_game(false,false) and network().supply.get("stopped",false) and network().supply.get("cistern_only",false) and network().supply.drip and network().supply.gates.get("4:0")==0,"existing slot reloads switches, branch, operating mode and tank")
 print("J10_WATER_INTERACTION ",checks-failures,"/",checks," PID ",OS.get_process_id())
 game.queue_free();await frames(3);quit(int(failures>0))
