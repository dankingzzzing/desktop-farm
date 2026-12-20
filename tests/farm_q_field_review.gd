extends "res://tests/farm_field_art_review.gd"
## Fixed player-scale reference cameras over the actual scene, in a clean slot.
## --q-farm-photos requires a native renderer on an inactive test desktop.
var _automation:Node3D

func _initialize()->void:
 print("FARM_Q_PROOF_PID ",OS.get_process_id())
 create_timer(210.).timeout.connect(func():quit(90))
 call_deferred("run")

func g(x:float,z:float,h:=0.)->Vector3:
 return game.world.to_global(game.world.ground_position(Vector2(x,z)))+Vector3.UP*h

func lens_view(name:String,x:float,z:float,y:float,ax:float,az:float,ay:float,fov:float)->void:
 eye(g(ax,az,ay),g(x,z,y),fov)
 print("Q_SHOT ",name," eye=",lens.global_position," fov=",lens.fov," layers=",lens.cull_mask)
 await snap(name)

func fixture()->bool:
 preload("res://tests/established_farm.gd").prepare(farm)
 farm.coins=650;farm.seeds=48;farm.weather="sun";farm.weather_mode="sun";farm.minute=649.
 for i in range(12):
  var crop:String=["","carrot","cabbage","tomato","corn","strawberry","corn","corn","wheat","strawberry","strawberry","cabbage"][i]
  crop_at(i,crop,[0.,.33,.33,.48,.62,.55,.62,.77,.91,.81,.82,1.][i])
  var p:Dictionary=farm.plots[i]
  p.moisture=[0.,0.,97.,54.,56.,100.,32.,39.,60.,72.,40.,10.][i]
  p.watered=p.moisture>8.
  p.erase("result")
 for k:String in ["water","harvest","sow"]:
  if not farm.set_automation_option(0,k,true):return false
 if not farm.upgrade_automation(0) or not farm.set_automation_option(0,"care",true):return false
 for cell:String in ["6:1","6:0","5:0","4:0","3:0"]:
  if not farm.edit_irrigation_network(0,"pipe",cell):return false
 for cell:String in ["5:0","3:0"]:
  if not farm.edit_irrigation_network(0,"nozzle",cell):return false
 return farm.save_game()

func gate_trace()->void:
 var entry:Dictionary={}
 for item:Dictionary in game.world.gates.entries:
  if item.zone=="farm":entry=item;break
 if not verify(not entry.is_empty(),"original interactive west farm gate exists"):return
 var centre:Vector3=g(Layout.FARM_RECT.position.x,Layout.FARM_GATE_Z,.33)
 var origin:=centre-Vector3(1.0,-.03,0.)
 check(game.world.gates.pick(origin,Vector3.RIGHT,origin) and farm.gates.get("farm",false),"normal west gate ray opens gate and updates its saved setting")
 game.world.gates._process(.72)
 await settle(3)
 check(entry.open>.999 and not game.world.gates.pick(origin,Vector3.RIGHT,origin),"fully open gate no longer consumes the central walkway ray")
 await lens_view("04b-open-gate",6.87,-.42,1.14,9.35,-.69,.27,52.)
 farm.toggle_gate("farm")
 game.world.gates._process(.72)

func lateral_pen(tag_name:String,zone:String)->void:
 var spec:Dictionary=Layout.ZONES[zone]
 var area:Rect2=spec.rect
 var x:=area.end.x if area.position.x<0. else area.position.x
 var z:=float(spec.gate_z)
 var d:=1. if area.position.x<0. else -1.
 await lens_view(tag_name,x+d*1.7,z+.31,1.24,x,z,.30,52.)

func run()->void:
 farm=root.get_node("Farm")
 var flags:=Array(OS.get_cmdline_user_args())
 var slot:String=farm.save_dir
 if not farm.test_mode or not slot.is_absolute_path() or slot==OS.get_user_data_dir() or not flags.has("--save-dir="+slot) or not DirAccess.get_files_at(slot).is_empty() or not DirAccess.get_directories_at(slot).is_empty():quit(2);return
 photos=flags.has("--q-farm-photos")
 if photos and DisplayServer.get_name()=="headless":quit(3);return
 if not fixture():push_error("failed creating isolated field fixture");quit(4);return
 var gates_only:bool=flags.has("--q-extra-gates")
 if gates_only:
  # Show a genuinely developed outpost in the otherwise isolated proof save.
  farm.progress_data[farm.outposts.SAVE_KEY]={"warehouse_pasture":true}
  if not farm.save_game():quit(4);return
 root.mode=Window.MODE_WINDOWED;root.size=LENS
 change_scene_to_file("res://scenes/main.tscn")
 await scene_changed
 game=current_scene
 while not game._world_ready:await process_frame
 game.set_process(false);hud=game.hud;hud.hide()
 garden=game.world.garden;_automation=garden.get_node("FarmAutomationWorld")
 main_view=root.get_camera_3d()
 lens=Camera3D.new();lens.cull_mask=main_view.cull_mask;lens.near=.06;game.add_child(lens);lens.make_current()
 tag="farm-q-field-"
 await settle(6)
 if gates_only:
  check(game.world.outpost_view.developed_root("warehouse_pasture").is_visible_in_tree(),"developed outpost fence is genuinely present")
  await lens_view("08d-rabbits",7.70,-14.58,1.39,9.00,-14.03,.29,56.)
  await lateral_pen("08e-cattle","cattle")
  await lens_view("08f-outpost",16.76,-8.57,1.32,18.47,-8.15,.30,53.)
  await finish()
  return
 check((lens.cull_mask&128)==0 and garden.beds.size()>=12,"production camera layers and real twelve plot rows")
 for i in range(3):
  check(garden.get_node_or_null("SoilBed%d"%i)!=null or (i<garden._soil_beds.size() and garden._soil_beds[i].is_visible_in_tree()),"shipping soil at comparison plot "+str(i+1))
 check(not farm.plots[0].watered and not farm.plots[1].watered and farm.plots[2].watered and farm.plots[0].crop=="","display includes an empty plot, dry planted plot, wet planted plot")
 await lens_view("01-overview",5.8,12.2,12.3,12.28,1.93,.0,49.)
 await lens_view("02-path",8.9,.05,1.32,14.67,-.75,.03,52.)
 await lens_view("02b-main-road",-1.55,3.80,1.35,-.48,.90,.09,46.)
 await lens_view("03-soil",12.39,.32,1.29,12.32,-2.03,.17,61.)
 await lens_view("03b-soil-aerial",12.43,-.56,5.92,12.43,-2.02,0.05,62.)
 await lens_view("04-fence-gate",6.87,-.42,1.14,9.35,-.69,.27,52.)
 await gate_trace()
 var pipe:Node3D=_automation.irrigation_pipe(0)
 check(is_instance_valid(pipe) and farm.irrigation_network_state(0).wet==[1,2],"matching installed pipe network, two connected nozzles")
 await lens_view("05-irrigation",17.24,-.25,1.64,15.76,-1.35,.28,57.)
 check(is_instance_valid(_automation.worker(0,"harvest")) and is_instance_valid(_automation.worker(0,"sow")) and is_instance_valid(_automation.worker(0,"care")),"physical field equipment available")
 await lens_view("06-equipment",14.45,-.63,1.28,15.95,.53,.37,49.)
 await lens_view("07-courtyard",2.88,-6.38,2.78,2.92,-6.65,.05,54.)
 await lateral_pen("08-sheep","sheep")
 await lateral_pen("08b-pigs","pigs")
 await lateral_pen("08c-poultry","poultry")
 # Stay on the opposite side of the visible forest deer; show the mesh gate,
 # not an obscuring wildlife closeup. Identical placement on both commits.
 await lens_view("08d-rabbits",7.70,-14.58,1.39,9.00,-14.03,.29,56.)
 await finish()

func finish()->void:
 main_view.make_current()
 print("FARM_Q_PROOF_RESULT ",checks-failures,"/",checks)
 game.queue_free();await process_frame;await process_frame;quit(int(failures>0))
