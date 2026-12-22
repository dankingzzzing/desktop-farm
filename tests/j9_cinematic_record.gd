extends SceneTree
## Actual game entry, no pose or time overrides; --fixed-fps is supplied
## by Godot Movie Maker. Records timeline frame indices for lossless trim.
func _initialize()->void:call_deferred("_record")
func _record()->void:
 var isolated:=false
 for a:String in OS.get_cmdline_user_args():
  if a.begins_with("--save-dir=") and a.trim_prefix("--save-dir=")!=OS.get_user_data_dir():isolated=true
 if not isolated or not "--test" in OS.get_cmdline_user_args() or not "--intro-test" in OS.get_cmdline_user_args():quit(8);return
 var game=load("res://scenes/main.tscn").instantiate()
 root.add_child(game)
 var guard:=Time.get_ticks_msec()+120000
 while not game._world_ready and Time.get_ticks_msec()<guard:await process_frame
 if not is_instance_valid(game.intro):quit(2);return
 # Opt-in QA excerpt: the same production scene and animated rig on a
 # uniquely isolated save. This branch is never used for the full master.
 if "--graze-test" in OS.get_cmdline_user_args():
  game.intro._elapsed=10.75
  while game.intro._elapsed<12.99 and Time.get_ticks_msec()<guard:
   await process_frame
  print("CIN_GRAZE_CLIP end=",game.intro._elapsed," hooves=",game.intro.film.graze_hooves," head=",game.intro.film.bone_at(game.intro.film.head_index))
  game.queue_free();await process_frame;await process_frame;quit(0);return
 print("CIN_MOVIE_ORIGIN frame=",Engine.get_process_frames()," elapsed=",game.intro._elapsed," position=",game.intro.film.cam.global_position," renderer=",RenderingServer.get_current_rendering_method()," PID=",OS.get_process_id())
 var previous:=-1
 while not game.intro.menu_ready and Time.get_ticks_msec()<guard:
  var shot:int=game.intro.film.shot
  if previous!=shot:
   previous=shot;print("CIN_LIVE_SHOT ",shot," frame=",Engine.get_process_frames()," t=",game.intro._elapsed)
  await process_frame
 if not game.intro.menu_ready:quit(3);return
 print("CIN_MOVIE_END frame=",Engine.get_process_frames()," elapsed=",game.intro._elapsed," actual_water=",game.intro.film.demo_plot.moisture, " menu=",game.intro.start_button.visible)
 for i in 3:await process_frame
 game.queue_free();await process_frame;await process_frame;quit(0)
