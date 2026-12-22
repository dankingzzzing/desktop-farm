extends "res://tests/lapidary_j5_native_review.gd"
## Run independently before and after production integration. Source check guards against
## accidentally recording two "before" runs. Data only in a new, isolated --save-dir.
func _initialize()->void:
 print("J7_ATELIER_NATIVE_PID ",OS.get_process_id())
 create_timer(135.).timeout.connect(func():quit(90))
 call_deferred("run")

func close_view(stage_name:String)->void:
 var old:=root.get_camera_3d()
 var cam:=Camera3D.new();cam.fov=48.;cam.cull_mask=old.cull_mask;cam.near=old.near;cam.far=old.far
 bench.add_child(cam)
 cam.look_at_from_position(bench.to_global(Vector3(.943,1.64,.914)),bench.to_global(Vector3(-.368,1.37,-.49)))
 var shown:bool=hud.visible;hud.hide();cam.make_current();await settle(20)
 await record(stage_name)
 old.make_current();hud.visible=shown;cam.queue_free();await settle(3)

func sample_frame(label:String)->void:
 var intervals:Array[float]=[]
 await settle(18);var prev:=Time.get_ticks_usec()
 for i in 46:
  await process_frame
  var now:=Time.get_ticks_usec();intervals.append(float(now-prev)/1000.);prev=now
 intervals.sort()
 print("J7_ATELIER_FRAME ",label," 46_wall_ms_p50=",intervals[22]," p95=",intervals[43]," fps-capped=",Engine.max_fps)

func run()->void:
 farm=root.get_node("Farm")
 var flags:=Array(OS.get_cmdline_user_args())
 var slot:String=farm.save_dir
 if not farm.test_mode or not slot.is_absolute_path() or slot==OS.get_user_data_dir() or not flags.has("--save-dir="+slot) or not DirAccess.get_files_at(slot).is_empty() or not DirAccess.get_directories_at(slot).is_empty():quit(2);return
 pictures=true;private_dir=OS.get_environment("FARM_QA_IMAGE_DIR")
 if not private_dir.is_absolute_path() or not DirAccess.dir_exists_absolute(private_dir) or DisplayServer.get_name()=="headless":quit(3);return
 var after:=flags.has("--after")
 prefix="j7-atelier-%s-" % ("after" if after else "before")
 preload("res://tests/established_farm.gd").prepare(farm)
 farm.coins=1000;farm.muted=true;farm.weather="sun";farm.weather_mode="sun";farm.minute=670.
 root.mode=Window.MODE_WINDOWED;root.size=Vector2i(1280,800)
 if not await launch_world():await finish();return
 if not checked((bench.find_child("J7Atelier",true,false)!=null)==after,"actual installed production variant matches request"):await finish();return
 for k in range(1,6):
  if k>1 and not checked(farm.lapidary.workshop_upgrade(k-1),"durable actual paid workshop upgrade"):await finish();return
  await settle(7)
  if not checked(tier()==k and bench.built_tier==k and bench.placed,"real tier in scene and ledger"):await finish();return
  if k not in [1,5]:continue
  if not checked(afoot(Vector2(0.,1.46),.13),"normal walking reaches counter"):await finish();return
  await aim_world(bench.interaction_point());await settle(18)
  print("J7_ATELIER_PLAYER tier=",k," eye=",root.get_camera_3d().global_transform," minute=",farm.minute," weather=",farm.weather)
  await record("%02d-player"%k)
  await portrait("%02d-interior"%k,true)
  if k==5:
   await close_view("05-case")
   await sample_frame(prefix)
   var store:=ledger()
   if not checked(farm.load_game(false,false) and same_json(ledger(),store) and tier()==5 and farm.coins==385,"old wallet, paid tier and work ledger after actual save/load"):await finish();return
   if not await launch_world():await finish();return
   check(bench.built_tier==5 and (bench.find_child("J7Atelier",true,false)!=null)==after,"normal scene rebuilt to saved tier and correct decoration")
 print("J7_ATELIER_NATIVE_RESULT ",checks-failures,"/",checks," records=",stages)
 await finish()
