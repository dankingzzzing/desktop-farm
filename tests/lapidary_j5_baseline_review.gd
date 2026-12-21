extends "res://tests/lapidary_j4_native_review.gd"
## Shared J4 vs J5 camera witness. The camera only observes the installed
## physical structure; it never moves the player or alters a tier.
const EXTERIOR_EYE:=Vector3(3.8,2.60,6.0)
const EXTERIOR_AIM:=Vector3(0,1.65,.20)
const INTERIOR_EYE:=Vector3(.54,1.62,1.11)
const INTERIOR_AIM:=Vector3(0.,1.12,-.74)

func _initialize()->void:
 print("J5_BASE_PID ",OS.get_process_id())
 create_timer(142.).timeout.connect(func():quit(90))
 call_deferred("run")

func portrait(stage_name:String,inside:bool)->void:
 if not pictures:return
 var old:=root.get_camera_3d()
 var cam:=Camera3D.new()
 cam.name="QA_Workshop_Installed_View"
 cam.cull_mask=old.cull_mask;cam.near=old.near;cam.far=old.far;cam.fov=55. if inside else 43.
 bench.add_child(cam)
 cam.look_at_from_position(bench.to_global(INTERIOR_EYE if inside else EXTERIOR_EYE),bench.to_global(INTERIOR_AIM if inside else EXTERIOR_AIM))
 var had:bool=hud.visible
 hud.hide()
 cam.make_current()
 await settle(28)
 await record(stage_name)
 print("RESULT J5_CAMERA label=",stage_name," pose=",cam.global_transform," fov=",cam.fov," minute=",farm.minute," weather=",farm.weather)
 old.make_current()
 hud.visible=had
 cam.queue_free();await settle(3)

func run()->void:
 farm=root.get_node("Farm")
 var flags:=Array(OS.get_cmdline_user_args())
 var slot:String=farm.save_dir
 if not farm.test_mode or not slot.is_absolute_path() or slot==OS.get_user_data_dir() or not flags.has("--save-dir="+slot) or not DirAccess.get_files_at(slot).is_empty() or not DirAccess.get_directories_at(slot).is_empty():quit(2);return
 if DisplayServer.get_name()=="headless":quit(3);return
 prefix="j4-observed-";pictures=flags.has("--j5-photos");private_dir=OS.get_environment("FARM_QA_IMAGE_DIR")
 if pictures and (not private_dir.is_absolute_path() or not DirAccess.dir_exists_absolute(private_dir)):quit(3);return
 preload("res://tests/established_farm.gd").prepare(farm)
 farm.coins=1000;farm.muted=true;farm.weather="sun";farm.weather_mode="sun";farm.minute=670.
 root.mode=Window.MODE_WINDOWED;root.size=Vector2i(1280,800)
 if not await enter_new_scene():await finish();return
 key(KEY_ESCAPE);await settle(5)
 await portrait("00-facade",false)
 await portrait("00-interior-look",true)
 print("RESULT J5_BASE ",checks-failures,"/",checks," stages=",stages)
 if is_instance_valid(game):game.queue_free()
 await process_frame;await process_frame
 quit(int(failures>0))