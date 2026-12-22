extends "res://tests/lapidary_street_native.gd"
## Camera-only survey of the production main scene. Actual main camera is restored
## before the player enters first person; the orthographic views are survey shots.
func _initialize()->void:
 print("J8_GLOBAL_CAMERA_PID ",OS.get_process_id())
 create_timer(120.).timeout.connect(func():quit(90))
 call_deferred("run")

func still(label:String)->void:
 await RenderingServer.frame_post_draw
 var img:=root.get_texture().get_image()
 var err:=img.save_webp(private_dir.path_join(label+".webp"),false,.94)
 check(err==OK and not img.is_empty(), "real frame saved: "+label)

func perf(label:String)->void:
 if not Array(OS.get_cmdline_user_args()).has("--j8-timing"):return
 var rid:=root.get_viewport_rid()
 RenderingServer.viewport_set_measure_render_time(rid,true)
 await settle(48)
 var wall:Array[float]=[];var cpu:Array[float]=[];var gpu:Array[float]=[];var calls:Array[int]=[]
 var last:=Time.get_ticks_usec()
 for i in 120:
  await process_frame
  var now:=Time.get_ticks_usec()
  wall.append((now-last)/1000.);last=now
  cpu.append(RenderingServer.viewport_get_measured_render_time_cpu(rid))
  gpu.append(RenderingServer.viewport_get_measured_render_time_gpu(rid))
  calls.append(RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME))
 wall.sort();cpu.sort();gpu.sort();calls.sort()
 print("J8_PERF ",label," wall50/95=",wall[59],"/",wall[113]," cpu50/95=",cpu[59],"/",cpu[113]," gpu50/95=",gpu[59],"/",gpu[113]," draw50=",calls[59]," cap=",Engine.max_fps)
 RenderingServer.viewport_set_measure_render_time(rid,false)

func overhead(camera:Camera3D,centre:Vector2,width:float,label:String)->void:
 camera.projection=Camera3D.PROJECTION_ORTHOGONAL
 camera.keep_aspect=Camera3D.KEEP_HEIGHT
 camera.size=width*float(root.size.y)/float(root.size.x)
 camera.transform=Transform3D(Basis(Vector3.RIGHT,-PI/2.),Vector3(centre.x,80.,centre.y))
 camera.make_current()
 await settle(24)
 await still(label)
 await perf(label)
 print("J8_REAL_MAP ",label," center_xz=",centre," span_x=",width," span_z=",camera.size," up=-Z pixels=",root.size," eye=",camera.global_position)

func run()->void:
 farm=root.get_node("Farm")
 var slot:String=farm.save_dir
 private_dir=OS.get_environment("FARM_QA_IMAGE_DIR")
 if not farm.test_mode or not Array(OS.get_cmdline_user_args()).has("--save-dir="+slot) or slot==OS.get_user_data_dir() or not DirAccess.get_files_at(slot).is_empty() or not DirAccess.dir_exists_absolute(private_dir) or DisplayServer.get_name()=="headless":quit(2);return
 root.mode=Window.MODE_WINDOWED;root.size=Vector2i(1280,800)
 preload("res://tests/established_farm.gd").prepare(farm)
 farm.coins=1000;farm.muted=true;farm.weather="sun";farm.weather_mode="sun";farm.minute=760.
 for i in [1,2,3,4]:
  if not checked(farm.lapidary.workshop_upgrade(i),"actual upgrade"):quit(4);return
 change_scene_to_file("res://scenes/main.tscn");await scene_changed
 game=current_scene
 while not game._world_ready:await process_frame
 game.set_process(false);field=game.field_control;hud=game.hud;bench=game.world.lapidary_workshop;truck=game.world.pickup_model
 await settle(24)
 var orig:=root.get_camera_3d()
 var survey:=Camera3D.new();survey.cull_mask=orig.cull_mask;survey.far=240.;survey.near=.05;game.add_child(survey)
 var show:bool=hud.visible;hud.hide()
 await overhead(survey,Vector2(-6.,-11.3),160.,"01-full-map")
 await overhead(survey,Vector2(3.,2.),91.,"02-farm-core")
 orig.make_current();survey.queue_free();hud.visible=show;await settle(5)
 if not field.active:key(KEY_F7);await settle(5)
 if not field.first_person.active:key(KEY_C);await settle(15)
 check(field.active and field.first_person.active and root.get_camera_3d()==game.world.camera,"player entered real first person F7/C")
 await still("03-player")
 await perf("03-player")
 print("J8_SCENE fps_camera=",orig.global_position," feet=",field.position," fov=",orig.fov," eye_above_feet=",orig.global_position.y-field.position.y)
 for key_:String in ["forge_workshop","lapidary_workshop","pickup_model"]:
  var n:Node3D=game.world.get(key_)
  check(is_instance_valid(n),"live instance "+key_)
  print("J8_INSTANCE ",key_," xyz=",n.global_position," yaw_deg=",n.global_rotation_degrees.y)
 print("RESULT J8_GLOBAL_CAMERA ",checks-failures,"/",checks," nav_regions=",root.find_children("*","NavigationRegion3D",true,false).size()," bodies=",root.find_children("*","StaticBody3D",true,false).size()," scene=",game.scene_file_path)
 game.queue_free();await process_frame;await process_frame;quit(int(failures>0))
