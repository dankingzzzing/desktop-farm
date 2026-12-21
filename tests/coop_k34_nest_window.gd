extends SceneTree
## --test + absolute empty private slot required. --coop-photos renders in a
## private desktop; --coop-baseline allows the same camera script on K33.
var n:=0
var fails:=0
var pics:=false
var baseline:=false
var folder:String
var cam:Camera3D
var locked:Transform3D

func _initialize()->void:
 print("K34_COOP_PID ",OS.get_process_id())
 create_timer(115.).timeout.connect(func():quit(90))
 call_deferred("run")

func ok(test:bool,what:String)->void:
 n+=1
 if not test:
  fails+=1
  push_error(what)

func frames(count:int)->void:
 for i in count:await process_frame

func shot(tag:String)->void:
 if not pics:return
 await frames(4)
 await RenderingServer.frame_post_draw
 ok(locked.is_equal_approx(cam.global_transform),"locked camera "+tag)
 var img:=root.get_texture().get_image()
 ok(img!=null and not img.is_empty() and img.save_webp(folder.path_join(tag+".webp"),false,.97)==OK,"physical framebuffer "+tag)

func run()->void:
 var farm=root.get_node("Farm")
 var slot:String=farm.save_dir
 var flags:=Array(OS.get_cmdline_user_args())
 if not farm.test_mode or not slot.is_absolute_path() or slot==OS.get_user_data_dir() or not flags.has("--save-dir="+slot) or not DirAccess.get_files_at(slot).is_empty() or not DirAccess.get_directories_at(slot).is_empty():quit(2);return
 pics=flags.has("--coop-photos")
 baseline=flags.has("--coop-baseline")
 folder=OS.get_environment("FARM_QA_IMAGE_DIR")
 if pics and (DisplayServer.get_name()=="headless" or not folder.is_absolute_path() or not DirAccess.dir_exists_absolute(folder)):quit(3);return
 preload("res://tests/established_farm.gd").prepare(farm)
 farm.muted=true;farm.minute=670.;farm.weather="sun";farm.weather_mode="sun"
 farm.construction.data().levels.coop=2
 var hen:Dictionary={}
 for a in farm.animals:
  if a.type=="chicken":
   a.ready=0
   if hen.is_empty() and not farm.is_baby(a):hen=a
 if hen.is_empty():quit(4);return
 hen.ready=2
 root.size=Vector2i(1080,720)
 change_scene_to_file("res://scenes/main.tscn");await scene_changed
 var game=current_scene
 while not game._world_ready:await process_frame
 game.set_process(false)
 game.hud.hide()
 var sites=game.world.homestead
 var ws=sites.workstations
 var desk:Node3D=ws.models.egg_cabinet
 var ref:Vector3=desk.global_position
 cam=Camera3D.new();game.world.add_child(cam);cam.fov=40.
 cam.look_at_from_position(ref+Vector3(-.67,1.62,-1.8),ref+Vector3(0,.58,.02),Vector3.UP)
 cam.make_current();locked=cam.global_transform
 for tier:int in [1,2,3]:
  farm.construction.data().levels.coop=tier
  sites.refresh();ws.update_indicators()
  var reach:Dictionary=ws.interaction("egg_cabinet")
  ok(desk.visible==(tier>=2) and reach.is_empty()==(tier==1),"real cabinet unlock "+str(tier))
  if tier<2:continue
  ok(desk.global_position.is_equal_approx(ref) and reach.point.is_equal_approx(ref+Vector3.UP*.612) and reach.half.is_equal_approx(Vector3(.46,.522,.37)),"fixed collection reach")
  ok(desk.find_children("*","CollisionShape3D",true,false).is_empty(),"no new barriers")
  if not baseline:
   var single:=desk.get_node("SingleNestWindow") as MeshInstance3D
   var twin:=desk.get_node("TwinNestGallery") as MeshInstance3D
   var current:MeshInstance3D=single if tier==2 else twin
   ok(current.is_visible_in_tree() and single.visible!=twin.visible,"one active nest-window per tier")
   var r:=current.get_aabb()
   ok(r.position.x>=-.461 and r.end.x<=.461 and r.position.z>=-.306 and r.end.z<=.431 and r.position.y>=-.001 and r.end.y<=.90,"within original workface and handgrip bounds "+str(r))
   ok(current.mesh.get_surface_count()==1,"one combined station shell")
  await shot(("before-" if baseline else "after-")+str(tier))
 if not baseline:
  for count:int in [0,1,2,3,5]:
   hen.ready=count;ws.update_indicators()
   var seen:=0
   for m in ws.egg_tray.get_children():
    if m.is_visible_in_tree():seen+=1
   ok(seen==mini(count,3),"shown ready hen eggs capped at three: "+str(count))
  hen.ready=2
  var old:int=farm.inventory.get("egg",0)
  game.use_farm_work("egg_cabinet")
  ws.update_indicators()
  ok(int(farm.inventory.get("egg",0))==old+2 and not ws.egg_tray.visible,"collect two: actual inventory +2 and no eggs left")
  ok(farm.collect_nest("chicken")==0 and int(farm.inventory.get("egg",0))==old+2,"empty repeat cannot award eggs")
 print("K34_COOP ",n-fails,"/",n," PID=",OS.get_process_id()," BASE=",baseline," REF=",ref," CAMERA=",locked)
 quit(1 if fails else 0)
