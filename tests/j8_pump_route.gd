extends "res://tests/farm_pipe_live_review.gd"
## Native J8.4: build using real viewport controls, modulate the pressure of two
## dry beds, collect online rain, repair a real seal, reload and resume irrigation.
const Supply=preload("res://scripts/field_hydraulics.gd")
var station_cam:Camera3D
var staged:Array[int]=[0,2]

func menu_action(id:int)->void:
 var m:MenuButton=editor.toolbar.supply_menu
 m.show_popup()
 await frames(2)
 var menu:=m.get_popup()
 var row:=menu.get_item_index(id)
 if not verify(menu.visible and row>=0 and not menu.is_item_disabled(row),"enabled real pump-menu action "+str(id)):
  menu.hide();return
 menu.set_focused_item(row)
 var e:=InputEventKey.new();e.keycode=menu.get_item_accelerator(row);e.physical_keycode=e.keycode;e.pressed=true
 verify(menu.activate_item_by_event(e),"actual open-menu accelerator for "+str(id))
 await frames(2)
 if menu.visible:menu.hide()

func station_view()->void:
 if not photos:return
 if not is_instance_valid(station_cam):
  station_cam=Camera3D.new();station_cam.cull_mask=live.cull_mask;station_cam.fov=53.;station_cam.near=.04;game.add_child(station_cam)
 var a:=Grid.rail(game.world,0,Grid.SOURCE)+Vector3(.21,.14,.12)
 station_cam.look_at_from_position(a+Vector3(.70,.71,1.17),a)
 game.hud.hide()
 station_cam.make_current()

func benchmark(label:String)->void:
 if not photos:return
 var rid:=root.get_viewport_rid()
 RenderingServer.viewport_set_measure_render_time(rid,true)
 await frames(12)
 var gpu:Array[float]=[];var cpu:Array[float]=[];var draws:Array[int]=[]
 for i in 36:
  await process_frame
  gpu.append(RenderingServer.viewport_get_measured_render_time_gpu(rid))
  cpu.append(RenderingServer.viewport_get_measured_render_time_cpu(rid))
  draws.append(int(Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME)))
 gpu.sort();cpu.sort();draws.sort()
 print("J84_STATION_PERF ",label," GPU median/p95 ",gpu[18],"/",gpu[34],"ms CPU median/p95 ",cpu[18],"/",cpu[34],"ms draws ",draws[18]," viewport ",root.size)

func field_plan()->Dictionary:
 return farm.irrigation.delivery(0,staged)

func run()->void:
 farm=root.get_node("Farm")
 var args:=Array(OS.get_cmdline_user_args())
 save_path=farm.save_dir
 if not farm.test_mode or not save_path.is_absolute_path() or not args.has("--save-dir="+save_path) or not DirAccess.get_files_at(save_path).is_empty():quit(2);return
 photos=args.has("--shots") and DisplayServer.get_name()!="headless"
 preload("res://tests/established_farm.gd").prepare(farm)
 farm.coins=460;farm.weather="sun";farm.weather_mode="sun";farm.minute=675.
 farm.automation_action.connect(func(kind:String,index:int):events.append([kind,index]))
 root.mode=Window.MODE_WINDOWED;root.size=Vector2i(1440,900) if photos else Vector2i(900,600)
 change_scene_to_file("res://scenes/main.tscn");await scene_changed
 game=current_scene
 while not game._world_ready:await process_frame
 game.set_process(false);walk=game.field_control;live=game.world.camera;editor=game.pipe_editor
 devices=game.world.garden.automation_world
 for i in 3:dry(i)
 if not verify(farm.save_game() and game.open_pipe_editor(0),"real farm save and field editor"):quit(4);return
 await frames(2)
 for p in [Vector2i(6,1),Vector2i(6,0),Vector2i(5,0),Vector2i(4,0),Vector2i(3,0),Vector2i(2,0),Vector2i(1,0)]:click(p)
 key(KEY_2);click(HEAD);click(FAR_HEAD)
 verify(network().wet==[0,2] and network().supply.is_empty(),"legacy manual network untouched; two connected topological endpoints")
 key(KEY_ESCAPE);station_view();await snap("j84-01-before");await benchmark("before");restore_lens()
 if not verify(game.open_pipe_editor(0),"return to pipe editing"):quit(4);return
 var coins:int=farm.coins
 await menu_action(0)
 if not verify(not network().supply.is_empty(),"optional pump purchased via actual menu keyboard action"):quit(5);return
 verify(farm.coins==coins-45 and network().supply.pump==1 and not network().open,"charged once; no automatic start or valve opening")
 key(KEY_ESCAPE);station_view();await snap("j84-02-after");await benchmark("after");restore_lens()
 verify(game.open_pipe_editor(0),"reopen same built field")
 await menu_action(4)
 verify(editor.action=="branch","choose directional branch valve tool")
 click(Vector2i(4,0))
 verify(network().wet==[2] and network().supply.gates.get("4:0")==0,"east gate cuts only western bed")
 click(Vector2i(4,0));click(Vector2i(4,0))
 verify(network().wet==[0,2],"westward rotation restores far bed")
 hover(Vector2i(4,0));await snap("j84-03-branch")
 key(KEY_ESCAPE)
 verify(farm.set_automation_option(0,"water",true),"opt in to automatic soil care")
 if not walk.active:game.toggle_field_mode()
 if not walk.first_person.active:key(KEY_C)
 var handle:Vector3=devices.irrigation_valve_position(0)
 verify(walk.first_person.active and aim_valve(handle),"physical valve reachable past pump base")
 if not network().open:key(KEY_E)
 if not verify(network().open,"first-person E opened supply"):quit(5);return
 await snap("j84-09-first-person")
 if args.has("--valve-photo-only"):
  print("J84_VALVE_VIEW ",checks-failures,"/",checks);game.queue_free();await frames();quit(int(failures>0));return
 var p:=field_plan()
 verify(p.pressures[0]<p.pressures[2] and p.doses[0]<p.doses[2],"actual longer pipe delivers less")
 var inv:Array[int]=[2,0]
 verify(farm.irrigation.delivery(0,inv).doses==p.doses,"physical split independent of requested ordering")
 verify(is_equal_approx(float(p.source)+float(p.rain),float(p.doses[0])+float(p.doses[2])+float(p.lost)),"meter balance: intake = wet soil + losses")
 var backup:=save_path.path_join("farm.backup.%d.pending"%OS.get_process_id())
 var before:=bytes()
 var state:Dictionary=network().supply
 verify(DirAccess.make_dir_absolute(backup)==OK,"obstruct private staging slot for negative test")
 var refused:bool=not farm._commit_automation_job("water",staged)
 verify(DirAccess.remove_absolute(backup)==OK and refused and events.is_empty() and network().supply==state and farm.plots[0].moisture==0. and before==bytes(),"failed write cannot spend pressure/storage, water soil or play effects")
 if not verify(farm._commit_automation_job("water",staged),"ordinary irrigation transaction"):quit(6);return
 await frames()
 verify(is_equal_approx(farm.plots[0].moisture,p.doses[0]) and is_equal_approx(farm.plots[2].moisture,p.doses[2]) and farm.plots[1].moisture==0.,"only supplied beds gain their exact, distinct doses")
 var wet:Dictionary=farm.plots[0].duplicate(true);var arid:Dictionary=wet.duplicate(true);arid.moisture=0.
 farm.cultivation.tick(wet,2.,"sun");farm.cultivation.tick(arid,2.,"sun")
 verify(wet.progress>arid.progress,"real crop tick grows faster with delivered moisture")
 var fx:Node3D=devices.irrigation_target_flow(0,2)
 verify(is_instance_valid(fx) and fx.is_playing() and fx._strength<1.,"committed water drives path/pressure FX")
 replay_now(fx);camera_plants();await snap("j84-04-spray");restore_lens()
 var before_tank:float=network().supply.tank
 farm.weather="rain";farm.weather_mode="rain";farm.advance(12.,false)
 var barrel:MeshInstance3D=devices.irrigation_pipe(0).get_node_or_null("Waterworks/StoredRainSurface")
 verify(is_instance_valid(barrel) and barrel.visible and barrel.position.y>.047,"rain volume raises the actual 3D barrel surface")
 verify(network().supply.tank>before_tank and events.size()==2,"rain fills collector, existing weather stops artificial watering")
 verify(farm.save_game() and farm.load_game(false,false) and is_equal_approx(network().supply.tank,18.),"exact rain tank retained through actual save/reload")
 farm.weather="sun";farm.weather_mode="sun";dry(0);dry(2)
 verify(game.open_pipe_editor(0),"reopen pump controls")
 await menu_action(1);await menu_action(3)
 verify(network().supply.pump==2 and network().supply.drip and farm.coins==coins-100,"paid pump upgrade and free drip mode change persist")
 await snap("j84-05-layout");key(KEY_ESCAPE)
 var improved:=field_plan()
 verify(improved.doses[0]>p.doses[0] and improved.rain>0.,"upgraded filtered pump, rain and drip increase actual far end dose")
 if not verify(farm._commit_automation_job("water",staged),"drip transaction"):quit(6);return
 await frames()
 fx=devices.irrigation_target_flow(0,2)
 verify(is_instance_valid(fx) and fx._dripping and fx.is_playing(),"drip replay uses real clay emitter, not full-height spray")
 replay_now(fx)
 verify(fx._jets.multimesh.visible_instance_count==0 and fx._drops.multimesh.visible_instance_count>0,"actual drip beads without sprinkler stream")
 camera_plants();await snap("j84-06-drip");restore_lens()
 for j in 14:
  dry(0);dry(2)
  verify(farm._commit_automation_job("water",staged),"seal duty cycle "+str(j))
 dry(0);dry(2)
 var faulty:=field_plan()
 print("J84_IRRIGATION near/far healthy ",p.doses[2],"/",p.doses[0]," upgraded drip + stored rain ",improved.doses[2],"/",improved.doses[0]," faulty ",faulty.doses[2],"/",faulty.doses[0])
 verify(network().supply.wear==16 and faulty.leak,"16 saved loads cause actual inlet leak")
 verify(farm._commit_automation_job("water",staged),"leaking pipe still delivers reduced flow")
 await frames()
 verify(game.open_pipe_editor(0),"return for repair")
 await snap("j84-08-leak")
 var wallet:int=farm.coins
 await menu_action(2)
 verify(network().supply.wear==0 and farm.coins==wallet-5,"one visit replaces seal and rinses filter")
 dry(0);dry(2);var repaired:=field_plan()
 verify(not repaired.leak and repaired.doses[0]>faulty.doses[0] and repaired.lost<faulty.lost,"repair reduces water lost and restores pressure")
 await snap("j84-07-service");key(KEY_ESCAPE)
 verify(farm.save_game() and farm.load_game(false,false) and network().supply.drip and network().supply.pump==2 and network().supply.wear==0 and network().supply.gates.get("4:0")==2,"pump/valve/repair/mode survive reload")
 verify(farm._commit_automation_job("water",staged),"can irrigate after load")
 if photos:
  var start:=Time.get_ticks_usec()
  var median:Array[float]=[]
  for j in 36:
   var prev:=Time.get_ticks_usec()
   await process_frame
   median.append((Time.get_ticks_usec()-prev)/1000.)
  median.sort()
  print("J84 GPU ",RenderingServer.get_video_adapter_name()," frame median ",median[18],"ms, p95 ",median[34],"ms; window ",root.size,"; draws ",Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME)," sample ",Time.get_ticks_usec()-start)
 live.make_current();game.queue_free();await frames()
 print("J84_WATER_RESULT ",checks-failures,"/",checks)
 quit(int(failures>0))
