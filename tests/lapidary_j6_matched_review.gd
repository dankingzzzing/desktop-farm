extends "res://tests/lapidary_j5_native_review.gd"
## Fixed installed camera witness. Exact pose, minute and lens on both revisions.
## Observation camera only; purchased tiers built by actual physical plans path.
func _initialize()->void:
 print("J6_MATCHED_PID ",OS.get_process_id())
 create_timer(178.).timeout.connect(func():quit(90))
 call_deferred("run")
func pair(name_:String, eye_:Vector3, aim_:Vector3)->void:
 var old:=root.get_camera_3d()
 var cam:=Camera3D.new()
 cam.cull_mask=old.cull_mask;cam.near=old.near;cam.far=old.far;cam.fov=52.
 bench.add_child(cam)
 cam.look_at_from_position(bench.to_global(eye_),bench.to_global(aim_))
 var had:bool=hud.visible
 hud.hide();cam.make_current()
 await settle(34)
 var samples:Array[float]=[]
 var frame_start:=Time.get_ticks_usec()
 var rows:Array[Vector2]=[]
 for i in 120:
  await process_frame
  var now:=Time.get_ticks_usec()
  samples.append(float(now-frame_start)/1e3);frame_start=now
  rows.append(Vector2(RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME),RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_PRIMITIVES_IN_FRAME)))
 samples.sort()
 var avg:=Vector2.ZERO
 for v:Vector2 in rows:avg+=v/120.0
 await record(name_)
 print("RESULT J6_MATCHED label=",name_," world=",cam.global_transform," fov=",cam.fov," minute=",farm.minute," weather=",farm.weather," frames=",samples.size()," p50_wall_ms=",samples[59]," p95_wall_ms=",samples[113]," avg_draws_triangles=",avg)
 old.make_current();hud.visible=had
 cam.queue_free();await settle(3)
func finish()->void:
 print("RESULT J6_MATCHED_TESTS ",checks-failures,"/",checks," size=",root.size," backend=",RenderingServer.get_current_rendering_method())
 if is_instance_valid(game):game.queue_free()
 await process_frame;await process_frame
 quit(int(failures>0))
func run()->void:
 farm=root.get_node("Farm")
 var flags:=Array(OS.get_cmdline_user_args())
 var slot:String=farm.save_dir
 if not farm.test_mode or not slot.is_absolute_path() or slot==OS.get_user_data_dir() or not flags.has("--save-dir="+slot) or not DirAccess.get_files_at(slot).is_empty() or not DirAccess.get_directories_at(slot).is_empty():quit(2);return
 if DisplayServer.get_name()=="headless":quit(3);return
 audit_size=Vector2i(1280,800);prefix="j6-matched-";pictures=true;private_dir=OS.get_environment("FARM_QA_IMAGE_DIR")
 if not private_dir.is_absolute_path() or not DirAccess.dir_exists_absolute(private_dir):quit(3);return
 preload("res://tests/established_farm.gd").prepare(farm)
 farm.coins=start_coins;farm.muted=true;farm.weather="sun";farm.weather_mode="sun";farm.minute=670.
 root.mode=Window.MODE_WINDOWED;root.size=audit_size
 if not await launch_world():await finish();return
 pre_ledger=outsider_ledger()
 for k in range(1,5):
  if not await paid_next(k):await finish();return
 if not checked(tier()==5 and farm.coins==385,"exact actual four purchases"):await finish();return
 await pair("left-market",Vector3(-1.50,1.54,1.60),Vector3(-1.18,1.16,.03))
 await pair("right-exchange",Vector3(1.28,1.59,1.66),Vector3(.97,1.17,.04))
 await finish()
