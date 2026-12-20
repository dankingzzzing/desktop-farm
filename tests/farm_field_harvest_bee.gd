extends "res://tests/farm_automation_upgrade_ui.gd"
const Layout:=preload("res://scripts/ranch_layout.gd")
const Flight:=preload("res://scripts/farm_field_harvest_bee.gd")
var _photos:=false
var _camera:Camera3D
var _dir:String

func _initialize() -> void:
 print("FARM_HARVEST_BEE_PID ",OS.get_process_id())
 create_timer(115.).timeout.connect(func():quit(90))
 call_deferred("run")

func _plant(i:int,crop:String,p:float) -> void:
 farm.plots[i].merge({"crop":crop,"progress":p,"moisture":80.,"watered":true,"waters":2,
  "weeds":false,"pests":false,"weed_mask":0,"pest_mask":0,"last_crop":crop,"style":0},true)
 farm.plots[i].erase("result")

func _advance() -> void:
 farm.automation.tick(8.01)
 await process_frame
 await process_frame

func _photo(name:String,point:Vector3,toward:Vector3) -> void:
 if not _photos:return
 if _camera==null:
  _camera=Camera3D.new()
  _camera.fov=46.
  game.add_child(_camera)
  _camera.make_current()
 _camera.global_position=point
 _camera.look_at(toward)
 await process_frame
 await RenderingServer.frame_post_draw
 var img:=root.get_texture().get_image()
 check(img!=null and img.get_width()>=900 and img.save_jpg(OS.get_environment("FARM_QA_IMAGE_DIR").path_join("harvest-bee-"+name+".jpg"),.94)==OK,"native "+name)

func run() -> void:
 farm=root.get_node("Farm")
 _dir=farm.save_dir
 if not farm.test_mode or not _dir.is_absolute_path() or _dir==OS.get_user_data_dir() or not Array(OS.get_cmdline_user_args()).has("--save-dir="+_dir) or not DirAccess.get_files_at(_dir).is_empty() or not DirAccess.get_directories_at(_dir).is_empty():
  quit(2);return
 _photos=DisplayServer.get_name()!="headless" and Array(OS.get_cmdline_user_args()).has("--harvest-bee-photos") and DirAccess.dir_exists_absolute(OS.get_environment("FARM_QA_IMAGE_DIR"))
 root.size=Vector2i(1280,800)
 change_scene_to_file("res://scenes/main.tscn")
 await scene_changed
 game=current_scene
 while not game._world_ready:await process_frame
 hud=game.hud
 farm.set_process(false)
 game.set_process(false)
 farm.coins=940
 farm.plots[0].crop=""
 farm.plots[1].crop=""
 farm.plots[2].crop=""
 await settle()
 var world:Node3D=game.world.garden.get_node("FarmAutomationWorld")
 check(world.harvest_bee(0)==null,"new and off no courier")
 click(hud.dashboard.find_child("Plant",true,false) as Button)
 await settle()
 var fields:Node=hud.field_ui
 var panel:Control=fields.field_panel
 var disclosure:=panel.find_child("AutomationDisclosure",true,false) as Button
 await reveal(fields.field_scroll,disclosure)
 click(disclosure)
 var harvest:=panel.find_child("AutomationHarvest",true,false) as Button
 await reveal(fields.field_scroll,harvest)
 click(harvest)
 await settle()
 var bee:Node3D=world.harvest_bee(0)
 var tractor:Node3D=world.worker(0,"harvest")
 check(farm.automation.status(0).harvest and is_instance_valid(bee) and is_instance_valid(tractor),"real field button deploys one combined crew")
 if not is_instance_valid(bee) or not is_instance_valid(tractor):quit(1);return
 var rig:=bee.get_node("HarvestBeeRig") as Node3D
 var bundle:=rig.get_node("RattanGatheringBasket/WrappedProduceBundle") as Node3D
 check(bee.get_parent()==tractor.get_node("MachineryBody") and rig.get_node_or_null("QuaterniusWorkerBee")!=null and not bundle.visible and not bee.is_processing(),"bee rests on moving chassis, physical basket, no pre-spawned load")
 check(bee.find_children("*","CollisionObject3D",true,false).is_empty(),"no collision blockers")
 for section:int in Layout.FIELD_SECTIONS.size():
  for i:int in Layout.field_plots(section):
   check(world.berth(section,"harvest").distance_to(Layout.plot_center(i))<Flight.MAX_REACH-.65,"all standard beds within flight geometry "+str(i))
 key(KEY_ESCAPE)
 await settle()
 var dock:=rig.global_position
 await _photo("01-crew",dock+Vector3(1.24,.69,-1.0),dock-Vector3(0,.25,0.))
 _plant(0,"carrot",1.)
 _plant(1,"carrot",1.)
 _plant(2,"tomato",.36)
 var start_amount:=int(farm.inventory.get("carrot",0))
 await _advance()
 var one:Dictionary=farm.automation_receipt(0,"harvest")
 check(one.plots==[0] and farm.plots[1].crop=="carrot" and not bundle.visible,"I handles one ripe bed without ghost cargo")
 var soil:Vector3=game.world.to_global(game.world.plot_position(0)+Vector3.UP*float(game.world.garden.surface_height(0.,0.)))
 check(bee.target_points()==PackedVector3Array([soil]) and tractor.target_points()==PackedVector3Array([soil]),"both use identical real soil point")
 check(int(farm.inventory.carrot)==start_amount+int(one.amount),"inventory changes once before animation")
 var amount_with_receipt:=int(farm.inventory.carrot)
 bee._process(float(bee._duration)-float(bee._elapsed)+.01)
 check(bee.phase()=="gather" and not bundle.visible,"hover needs matching receipt before cargo")
 bee._process(.39)
 check(bee.phase()=="return" and bundle.visible,"one real payload represented as a neutral wrapped parcel")
 var moving:=rig.global_position
 await _photo("02-return",moving+Vector3(1.33,.93,-1.3),moving-Vector3(0,.08,0.))
 bee._process(5.)
 check(bee.phase()=="parked" and not bundle.visible and not bee.is_processing() and int(farm.inventory.carrot)==amount_with_receipt,"returned without another reward or idle clock")
 var before_ii:int=farm.coins
 check(farm.upgrade_automation(0) and farm.coins==before_ii-120,"same machine retains its real original upgrade")
 _plant(0,"carrot",1.)
 _plant(2,"tomato",1.)
 var before_batch:Dictionary=farm.inventory.duplicate(true)
 await _advance()
 var two:Dictionary=farm.automation_receipt(0,"harvest")
 var indices:Array[int]=[]
 for i:int in two.plots:indices.append(i)
 indices.sort()
 var points:Array[Vector3]=[]
 for i:int in indices:points.append(game.world.to_global(game.world.plot_position(i)+Vector3.UP*float(game.world.garden.surface_height(0.,0.))))
 check(indices==[0,1] and farm.plots[2].crop=="tomato" and int(farm.inventory.carrot)==int(before_batch.carrot)+int(two.amount),"II one same-crop two-bed batch; other mature crop remains")
 var bees:PackedVector3Array=bee.target_points()
 var wheels:PackedVector3Array=tractor.target_points()
 var aligned:=bees.size()==2 and wheels.size()==2
 if aligned:
  for point:Vector3 in points:
   aligned=aligned and Array(bees).any(func(p:Vector3):return p.is_equal_approx(point)) and Array(wheels).any(func(p:Vector3):return p.is_equal_approx(point))
 check(aligned,"both workers must have exactly the two committed target points: "+str([bees,wheels,points]))
 check(not bee.play_receipt(two,indices,points,2),"known sequence cannot replay")
 var forged:=two.duplicate(true)
 forged.sequence+=100
 forged.plots=[0,3]
 var alternate:Array[int]=[0,3]
 check(not bee.play_receipt(forged,alternate,points,2),"different physical row is invalid even with new sequence")
 forged.plots=[0,6]
 alternate=[0,6]
 check(not bee.play_receipt(forged,alternate,points,2),"different physical field invalid")
 var state:Dictionary=farm.inventory.duplicate(true)
 bee._process(12.)
 check(not bee.is_processing() and not bundle.visible and farm.inventory==state,"long frame consumes visualization without payout or stranded visible cargo")
 var pending:=_dir.path_join("farm.backup.%d.pending"%OS.get_process_id())
 var fault:=DirAccess.make_dir_absolute(pending)==OK
 check(fault,"can stage isolated save failure")
 if fault:
  await _advance()
  check(farm.plots[2].crop=="tomato" and not bee.is_processing() and farm.automation_receipt(0,"harvest")==two and farm.inventory==state,"failed harvest restores field and makes no load or additional flight")
  check(DirAccess.remove_absolute(pending)==OK,"remove only own fault")
  await _advance()
  check(bee.is_processing() and farm.plots[2].crop=="" and farm.automation_receipt(0,"harvest").sequence==int(two.sequence)+1,"retry dispatches one new legitimate order")
 check(farm.load_game(false,false),"reopen committed isolated game")
 await settle()
 world.sync()
 check(not bee.is_processing() and not tractor.is_processing() and not bundle.visible and farm.automation_receipt(0,"harvest").is_empty(),"no visual re-run from persisted purchases")
 _plant(0,"carrot",1.)
 check(farm.automation.set_manual_hold(0,true) and bee.standby_blocked(),"manual hold defers same crew")
 await _advance()
 check(not bee.is_processing() and farm.plots[0].crop=="carrot","manual control keeps crop and no fly")
 check(farm.automation.set_manual_hold(0,false),"return control follows existing clock")
 await _advance()
 check(bee.is_processing() and farm.automation_receipt(0,"harvest").sequence==1,"real first order of session works without prior sequence")
 check(farm.set_automation_option(0,"harvest",false),"turn crew off")
 await settle()
 check(world.harvest_bee(0)==null and world.worker(0,"harvest")==null,"crew despawns as one component")
 print("FARM_HARVEST_BEE_RESULT ",checks-failures,"/",checks," PID ",OS.get_process_id())
 game.queue_free()
 await process_frame
 await process_frame
 quit(int(failures>0))
