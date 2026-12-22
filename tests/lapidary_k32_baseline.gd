extends SceneTree
# Run *against the previous checkout*, with this test supplied by absolute
# path. Same world time, eye position, camera, lighting and framing as K33.
func _initialize()->void:call_deferred("go")
func go()->void:
 var farm=root.get_node("Farm")
 if not farm.test_mode or farm.save_dir==OS.get_user_data_dir() or not DirAccess.get_files_at(farm.save_dir).is_empty():quit(2);return
 if DisplayServer.get_name()=="headless":quit(3);return
 var est=load("res://tests/established_farm.gd")
 est.prepare(farm)
 farm.weather="sun";farm.weather_mode="sun";farm.minute=730.;farm.coins=500
 root.size=Vector2i(1280,800)
 change_scene_to_file("res://scenes/main.tscn");await scene_changed
 var game=current_scene
 while not game._world_ready:await process_frame
 game.set_process(false)
 if not game.field_control.active:game.toggle_field_mode()
 if game.world.get_node_or_null("LapidaryWorkshop")!=null:quit(5);return
 game.hud.hide()
 var p:Vector3=game.world.ground_position(Vector2(-4,19))
 var lens:=Camera3D.new();lens.fov=46.;lens.cull_mask=game.world.camera.cull_mask
 game.add_child(lens)
 lens.look_at_from_position(p+Vector3(3.72,2.65,-5.18),p+Vector3(0,1.15,0))
 lens.make_current()
 for i in 5:await process_frame
 await RenderingServer.frame_post_draw
 var img:=root.get_texture().get_image()
 if img.is_empty() or img.save_webp(OS.get_environment("FARM_QA_IMAGE_DIR").path_join("01-baseline-south-meadow.webp"),true)!=OK:quit(4);return
 print("K32_BASELINE_RESULT 1/1 actual previous farm, PID=",OS.get_process_id())
 quit()
