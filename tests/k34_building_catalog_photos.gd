extends "res://tests/farm_field_art_review.gd"
## Fixed in-world lenses for missing catalog plates. Fixture setup isn't a natural playthrough.
## Native capture is opt-in, requires an isolated save + an explicit separate evidence directory.
var out_dir: String
var count_images:=0

func _initialize()->void:
 print("K34_CATALOG_PID ",OS.get_process_id())
 create_timer(170.).timeout.connect(func():quit(90))
 call_deferred("run")

func plate(key:String,anchor:Vector3,offset:Vector3,focus:Vector3,size:float)->void:
 lens.projection=Camera3D.PROJECTION_ORTHOGONAL
 lens.size=size
 lens.look_at_from_position(anchor+offset,anchor+focus,Vector3.UP)
 lens.make_current()
 check(not lens.is_position_behind(anchor+focus),"front-facing "+key)
 if not photos:return
 var img:Image=await shoot_frame()
 if not verify(valid_frame(img),"non-blank frame "+key):return
 img.convert(Image.FORMAT_RGB8)
 check(img.save_webp(out_dir.path_join(key+".webp"),true,.91)==OK,"save actual view "+key)
 count_images+=1
 print("K34_CATALOG_PLATE ",key," ",img.get_size()," lens=",lens.global_position," size=",size)

func run()->void:
 farm=root.get_node("Farm")
 var flags:=Array(OS.get_cmdline_user_args())
 var slot:String=farm.save_dir
 if not farm.test_mode or not slot.is_absolute_path() or slot==OS.get_user_data_dir() or not flags.has("--save-dir="+slot) or not DirAccess.get_files_at(slot).is_empty() or not DirAccess.get_directories_at(slot).is_empty():quit(2);return
 photos=flags.has("--k34-catalog-photos")
 out_dir=OS.get_environment("FARM_QA_IMAGE_DIR")
 if photos and (DisplayServer.get_name()=="headless" or not out_dir.is_absolute_path() or not DirAccess.dir_exists_absolute(out_dir)):quit(3);return
 preload("res://tests/established_farm.gd").prepare(farm)
 farm.minute=640.;farm.weather="sun";farm.weather_mode="sun"
 for id:String in Layout.OUTPOSTS:farm.progress_data[farm.outposts.SAVE_KEY][id]=true
 for id:String in ["barns","mill","house","fields","coop","warehouse"]:farm.construction.data().levels[id]=3
 if not farm.save_game():quit(4);return
 root.mode=Window.MODE_WINDOWED;root.size=Vector2i(1200,800)
 change_scene_to_file("res://scenes/main.tscn")
 await scene_changed
 game=current_scene
 while not game._world_ready:await process_frame
 game.set_process(false);game.hud.hide()
 main_view=root.get_camera_3d()
 lens=Camera3D.new();lens.cull_mask=main_view.cull_mask;lens.near=.05;game.add_child(lens)
 check((lens.cull_mask&128)==0 and game.world.background_land.is_visible_in_tree(),"normal farm view")
 var mill:Node3D=game.world.get_node("Windmill")
 var home:Vector3=game.world.to_global(game.world.ground_position(Layout.MILL))
 for tier in range(1,4):
  farm.construction.data().levels.mill=tier
  game.world.homestead.refresh()
  verify(game.world.homestead.visual_level("mill")==tier and mill.is_visible_in_tree(),"real mill level "+str(tier))
  var silo:Node=game.world.homestead.find_child("MillGrainSilo",true,false)
  check((silo!=null and silo.is_visible_in_tree())==(tier==3),"actual level III silo "+str(tier))
  await plate("A04-mill-"+str(tier),home,Vector3(-5.6,7.2,10.1),Vector3(-.65,3.65,.0),10.2)
 for id:String in Layout.OUTPOSTS:
  var label:String={"warehouse_pasture":"B02","south_pasture":"B03","east_pasture":"B04"}[id]
  var developed:Node3D=game.world.outpost_view.developed_root(id)
  var shell:Node3D=developed.get_node("Shelter_"+id)
  check(developed.is_visible_in_tree() and shell.is_visible_in_tree(),"developed "+id)
  await plate(label+"-"+id,shell.global_position,Vector3(-3.45,3.75,5.90),Vector3(0,1.18,1.36),4.45)
 for type:String in ["cat","dog","duck"]:
  var label:String={"cat":"B05","dog":"B06","duck":"B07"}[type]
  var shell:Node3D=game.world.pet_home_nodes[type]
  check(shell.is_visible_in_tree(),"home present "+type)
  var big:=type=="duck"
  await plate(label+"-"+type,shell.global_position,Vector3(1.68,2.01,4.22) if not big else Vector3(2.67,2.78,5.43),Vector3(0,.69,.69) if not big else Vector3(0,.81,1.36),2.38 if not big else 4.35)
 if photos:check(count_images==9,"nine individual original frames")
 print("K34_CATALOG_RESULT ",checks-failures,"/",checks," photos=",count_images)
 game.queue_free();await process_frame;await process_frame;quit(int(failures>0))
