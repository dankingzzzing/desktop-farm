extends "res://tests/k23_fishing_visit.gd"

func shot(tag:String)->void:
 rod.update_framing();rod.ui.queue_redraw()
 await frames(5)
 await RenderingServer.frame_post_draw
 var im:Image=root.get_texture().get_image()
 print("J23_VIEW ",tag," size=",im.get_size()," stage=",rod.stage," elapsed=",rod.elapsed," origin=",camera.global_position," basis=",camera.global_basis," fov=",camera.fov," bobber=",rod.bobber.global_position)
 check(im!=null and im.save_png(farm.save_dir.path_join(tag+".png"))==OK,tag+" viewport export")

func run()->void:
 farm=root.get_node("Farm")
 var args:=Array(OS.get_cmdline_user_args())
 if not farm.test_mode or not args.has("--j23-shots") or not farm.save_dir.is_absolute_path() or not args.has("--save-dir="+farm.save_dir) or not DirAccess.get_files_at(farm.save_dir).is_empty():
  push_error("J23 needs empty isolated test slot");quit(2);return
 native=DisplayServer.get_name()!="headless"
 root.mode=Window.MODE_WINDOWED;root.size=Vector2i(1440,900)
 preload("res://tests/established_farm.gd").prepare(farm)
 farm.minute=625.;farm.market_seed=826413;farm.weather="sun";farm.weather_mode="sun";farm.muted=true
 if not farm.save_game():quit(3);return
 game=load("res://scenes/main.tscn").instantiate();root.add_child(game);current_scene=game
 while not game._world_ready:await process_frame
 game.set_process(false);game.set_process_input(false);await frames(6)
 game.hud._fit_layout();game.hud._process(7.)
 field=game.field_control;harbor=game.world.lake_harbor;camera=game.world.camera;rod=game.fishing;game._update_camera()
 var shore:Dictionary=rod.spots[0]
 stand(shore.stand);game.hud.field_toggle.item_selected.emit(game.PlayView.FIRST);aim(shore.water);key(KEY_E)
 if not need(rod.stage==rod.Stage.PREP and rod.first_person,"actual bank entry"):quit(4);return
 await fov_settle();rod.rng.seed=43871
 await shot("01_prep")
 var easy:=rod.has_method("easy_cast")
 if easy:
  button(true);button(false)
 else:
  key(KEY_E);rod.cast_power=rod.target_power();key(KEY_E,false)
 if not need(rod.stage==rod.Stage.CAST,"accepted actual cast"):quit(5);return
 line_frames(24,rod.Stage.CAST);await shot("02_cast")
 line_frames(100,rod.Stage.CAST)
 line_frames(12,rod.Stage.WAIT);await shot("03_touch")
 line_frames(47,rod.Stage.WAIT);await shot("04_wait")
 line_frames(480,rod.Stage.WAIT)
 if not need(rod.stage==rod.Stage.BITE,"natural real bite"):quit(6);return
 line_frames(8,rod.Stage.BITE);await shot("05_bite")
 button(true);line_frames(27,rod.Stage.FIGHT);await shot("06_reel")
 var flip:=false
 for i in 2050:
  if rod.stage!=rod.Stage.FIGHT:break
  if not easy:
   var wants:bool=rod.tension<rod.target
   if rod.holding!=wants:button(wants)
   if rod.ready_to_pump():key(KEY_SPACE)
  rod._step_line(DT)
  if not flip and rod.stage==rod.Stage.FIGHT and rod.pull_direction!=Vector2.ZERO:
   flip=true;await shot("07_run")
 if not need(rod.stage==rod.Stage.LAND,"actual loop landed"):quit(7);return
 line_frames(32,rod.Stage.LAND);await shot("08_lift")
 line_frames(100,rod.Stage.LAND)
 await create_timer(.50).timeout;await shot("09_catch")
 var keep:=rod.ui.find_child("KeepFish",true,false) as Button
 if need(keep!=null and keep.is_visible_in_tree(),"real keep button"):keep.pressed.emit()
 var record:Dictionary=rod.Creel.record_for(rod.fish)
 check(rod.catch_data.has("xp") and int(record.get("count",0))>0,"real record and settlement")
 key(KEY_ESCAPE);check(rod.stage==rod.Stage.IDLE and game.selected_view==game.PlayView.FIRST,"view retained and fishing ended")
 game.queue_free();await frames(4)
 print("J23_SEQUENCE ",checks-failures,"/",checks)
 quit(int(failures>0))
