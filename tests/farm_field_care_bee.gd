extends "res://tests/farm_automation_upgrade_ui.gd"
## Use actual shipping menu and strict isolated fixture. GPU adds three photos.
const Layout := preload("res://scripts/ranch_layout.gd")
const Actor := preload("res://scripts/farm_field_care_bee.gd")
var _proof_cam:Camera3D
var _pictures:bool
var _actions:Array=[]
var _dir:String

func _initialize() -> void:
 print("FARM_CARE_BEE_PID ",OS.get_process_id())
 create_timer(120.).timeout.connect(func():quit(90))
 call_deferred("run")

func _fill(index:int,weed:bool,pest:bool) -> void:
 farm.plots[index].merge({"crop":"carrot","progress":.34,"watered":true,"moisture":55.,
  "weeds":weed,"pests":pest,"weed_mask":5 if weed else 0,"pest_mask":3 if pest else 0,
  "weed_done":false,"pest_done":false,"care_clock":0.,"fertilized":false},true)

func _advance() -> void:
 farm.automation.tick(8.01)
 await process_frame
 await process_frame

func _photo(name:String,center:Vector3,look:Vector3) -> void:
 if not _pictures:return
 if not is_instance_valid(_proof_cam):
  _proof_cam=Camera3D.new()
  _proof_cam.fov=49.
  game.add_child(_proof_cam)
  _proof_cam.make_current()
 _proof_cam.global_position=center
 _proof_cam.look_at(look)
 await process_frame
 await RenderingServer.frame_post_draw
 var image:=root.get_texture().get_image()
 var path:=OS.get_environment("FARM_QA_IMAGE_DIR").path_join("care-bee-"+name+".jpg")
 check(image != null and not image.is_empty() and image.get_width()>=900 and image.save_jpg(path,.94)==OK,"native screenshot "+name)

func run() -> void:
 farm=root.get_node("Farm")
 _dir=farm.save_dir
 if not farm.test_mode or not _dir.is_absolute_path() or _dir==OS.get_user_data_dir() or not Array(OS.get_cmdline_user_args()).has("--save-dir="+_dir) or not DirAccess.get_files_at(_dir).is_empty() or not DirAccess.get_directories_at(_dir).is_empty():
  quit(2);return
 _pictures=DisplayServer.get_name()!="headless" and Array(OS.get_cmdline_user_args()).has("--care-bee-photos") and DirAccess.dir_exists_absolute(OS.get_environment("FARM_QA_IMAGE_DIR"))
 root.size=Vector2i(1280,800)
 change_scene_to_file("res://scenes/main.tscn")
 await scene_changed
 game=current_scene
 while not game._world_ready:await process_frame
 hud=game.hud
 farm.set_process(false)
 game.set_process(false)
 farm.coins=650
 farm.weather="sun"
 farm.weather_mode="sun"
 await settle()
 var world:Node3D=game.world.garden.get_node("FarmAutomationWorld")
 check(world.care_bee(0)==null and not farm.set_automation_option(0,"care",true),"I remains protected")
 click(hud.dashboard.find_child("Plant",true,false) as Button)
 await settle()
 var fields:Node=hud.field_ui
 var panel:Control=fields.field_panel
 var disclose:=panel.find_child("AutomationDisclosure",true,false) as Button
 if disclose==null:
  check(false,"real automation disclosure");quit(1);return
 await reveal(fields.field_scroll,disclose)
 click(disclose)
 var upgrade:=panel.find_child("AutomationWorkbenchUpgrade",true,false) as Button
 await reveal(fields.field_scroll,upgrade)
 click(upgrade)
 await settle()
 check(farm.automation.level(0)==2 and farm.coins==530 and world.care_bee(0)==null,"real II upgrade charges exactly 120 without enabling care")
 var option:=panel.find_child("AutomationCare",true,false) as Button
 await reveal(fields.field_scroll,option)
 click(option)
 await settle()
 check(farm.automation.status(0).care and world.worker(0,"care")!=null,"real care switch preserves report stand")
 var bee:Node3D=world.care_bee(0)
 check(is_instance_valid(bee),"real separate care bee next to rack")
 if not is_instance_valid(bee):quit(1);return
 var rig:=bee.get_node("CareFlightRig") as Node3D
 var parked:=rig.global_position
 var marker:=bee.get_node("CareBeeRestMarker") as Node3D
 check(not bee.is_processing() and not marker.visible and world.care_bee(1)==null,"quiet parked bee, no cross-zone indicator")
 check(bee.find_children("*","CollisionObject3D",true,false).is_empty() and rig.get_node_or_null("QuaterniusWorkerBee")!=null and rig.get_node_or_null("FoldoutWeedRake")!=null and rig.get_node_or_null("FoldoutPestNet")!=null,"actual model, two different physical tools and no blockers")
 for section:int in Layout.FIELD_SECTIONS.size():
  for index:int in Layout.field_plots(section):
   check(world.berth(section,"care").distance_to(Layout.plot_center(index))<Actor.MAX_REACH-.50,"six fields, local range "+str(index))
 key(KEY_ESCAPE)
 await settle()
 await _photo("01-dock",parked+Vector3(1.19,.68,1.14),parked-Vector3(.16,.16,0.))
 farm.automation_action.connect(func(kind:String,index:int):_actions.append([kind,index]))
 var initial_coins:int=farm.coins
 var initial_seeds:int=farm.seeds
 var inventory:Dictionary=farm.inventory.duplicate(true)
 check(farm.automation.set_manual_hold(0,true) and marker.visible,"local handoff shows the resting marker")
 _fill(0,true,false)
 await _advance()
 check(not bee.is_processing() and farm.plot_care_mask(0,"weed")==5 and _actions.is_empty(),"handoff still prevents processing hazards")
 check(farm.automation.set_manual_hold(0,false) and not marker.visible,"returns control without switching settings")
 _fill(1,false,false)
 for modes:Array in [[true,false],[false,true],[true,true]]:
  _fill(0,modes[0],modes[1])
  var before:int=_actions.size()
  await _advance()
  var receipt:Dictionary=farm.automation_receipt(0,"care")
  var expected:Array=[]
  if modes[0]:expected.append("weed")
  if modes[1]:expected.append("pest")
  var soil:Vector3=game.world.to_global(game.world.plot_position(0)+Vector3.UP*float(game.world.garden.surface_height(0.,0.)))
  check(_actions.size()==before+1 and _actions[-1]==["care",0] and receipt.plots==[0] and receipt.resolved==expected,"only assigned eligible real bed "+str(expected))
  check(bee.target_point().is_equal_approx(soil) and bee.is_processing(),"receipt animates actual world soil point")
  check(farm.plot_care_mask(0,"weed")==0 and farm.plot_care_mask(0,"pest")==0 and not farm.plots[0].get("fertilized",false),"masks write, no fertilizer")
  var disk:Dictionary=JSON.parse_string(FileAccess.get_file_as_string(_dir.path_join("farm.json")))
  check(not disk.plots[0].weeds and not disk.plots[0].pests and farm.coins==initial_coins and farm.seeds==initial_seeds and farm.inventory==inventory,"durable before presentation, no added spend or harvest")
  check(not bee.play_receipt(receipt,0,soil),"duplicate sequence cannot restart flight")
  var malformed:=receipt.duplicate(true)
  malformed.sequence+=100
  check(not bee.play_receipt(malformed,0,soil+Vector3(12,0,0)) and not bee.play_receipt(malformed,1,soil),"even new sequence cannot fly outside bounds or to alternate bed")
  bee._process(float(bee._fly_time)-float(bee._elapsed)+.17)
  check(bee.active_tool()==expected[0] and rig.global_position.distance_to(soil)<1.05,"real worker sweeps near bed with appropriate tool")
  if expected.size()==2:
   bee._process(.47)
   check(bee.active_tool()=="pest","dual hazard uses both distinct tools without duplicate order")
  else:
   await _photo("02-weed" if modes[0] else "03-pest",soil+Vector3(1.32,1.10,-1.32),soil+Vector3(0.,.55,-.33))
  bee._process(3.)
  check(not bee.is_processing() and bee.active_tool().is_empty() and rig.global_position.is_equal_approx(parked),"return to same cradle and zero idle polling")
 _fill(0,true,true)
 check(farm.save_game(),"save isolated rollback fixture")
 var prior:Dictionary=farm.automation_receipt(0,"care")
 var pending:=_dir.path_join("farm.backup.%d.pending"%OS.get_process_id())
 var obstructed:=DirAccess.make_dir_absolute(pending)==OK
 check(obstructed,"own write failure fixture")
 if obstructed:
  await _advance()
  check(farm.plot_care_mask(0,"weed")==5 and farm.plot_care_mask(0,"pest")==3 and not bee.is_processing() and farm.automation_receipt(0,"care")==prior,"failed write never animates and restores hazards")
  check(DirAccess.remove_absolute(pending)==OK,"remove only the isolated fault fixture")
  await _advance()
  check(bee.is_processing() and farm.automation_receipt(0,"care").sequence==int(prior.sequence)+1,"successful retry shows actual newly committed receipt")
 check(farm.load_game(false,false),"same private save can reload")
 await settle()
 world.sync()
 check(not bee.is_processing() and farm.automation_receipt(0,"care").is_empty(),"old flight not replayed on load")
 _fill(0,false,true)
 await _advance()
 check(bee.is_processing() and farm.automation_receipt(0,"care").sequence==1,"first genuine new session work accepted")
 check(farm.set_automation_option(0,"care",false),"disable after genuine in-flight job")
 await settle()
 check(world.care_bee(0)==null and world.worker(0,"care")==null,"disabling removes only own physical workers")
 print("FARM_CARE_BEE_RESULT ",checks-failures,"/",checks," PID ",OS.get_process_id())
 game.queue_free()
 await process_frame
 await process_frame
 quit(int(failures>0))
