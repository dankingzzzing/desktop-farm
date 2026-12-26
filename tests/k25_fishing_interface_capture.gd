extends "res://tests/k23_fishing_visit.gd"
## Real fixed-camera production acceptance frames. Run on a private desktop:
## -- --test --save-dir=<empty absolute dir> --k25-captures
## No synthesized overlay art, guessed state, or forced fish outcomes.

var got_horizontal := false
var got_vertical := false
var got_result := false
var keyboard_captures := false

func take(tag: String, expected: Vector2i) -> void:
 rod.update_framing()
 rod.ui.queue_redraw()
 await frames(4)
 RenderingServer.force_draw(true,0.)
 RenderingServer.force_draw(true,0.)
 var image: Image = root.get_texture().get_image()
 if not need(image != null and image.get_size() == expected, tag + " actual viewport"):return
 var owner: Control = root.gui_get_focus_owner()
 var bounds: Rect2 = rod.ui.fight_bounds() if rod.stage == rod.Stage.FIGHT else rod.ui.banner.get_rect()
 print("K25_VIEW ",tag, " method=",rod.method," stage=",rod.stage," elapsed=",rod.elapsed," camera=",camera.global_transform," fov=",camera.fov," pull=",rod.pull_direction," responsive_bounds=",bounds," size=",image.get_size()," focus=",owner.name if owner else "none"," muted=",farm.muted)
 check(image.save_png(farm.save_dir.path_join(tag + ".png")) == OK, "write " + tag)

func set_window(desired: Vector2i) -> void:
 root.size = desired
 await frames(7)
 game.hud._fit_layout()
 rod.update_framing()
 await frames(3)

func choose_rig(method_name: String) -> bool:
 var control := rod.ui.find_child(method_name,true,false) as Button
 if not need(control != null and control.is_visible_in_tree(),"visible method button "+method_name):return false
 control.pressed.emit()
 return need(rod.method == method_name, "production method " + method_name)

func shore_visit(shore: Dictionary, method_name: String, session_seed: int, pictures: bool) -> void:
 if rod.stage != rod.Stage.IDLE:rod.stop()
 await set_window(Vector2i(1920,1080))
 stand(shore.stand)
 if not field.first_person.active:game.hud.field_toggle.item_selected.emit(game.PlayView.FIRST)
 aim(shore.water)
 key(KEY_E)
 if not need(rod.stage == rod.Stage.PREP and rod.first_person, "actual entry "+method_name):return
 if not choose_rig(method_name):return
 if keyboard_captures and pictures and method_name=="float":
  await set_window(Vector2i(900,600))
  key(KEY_TAB)
  key(KEY_TAB,false)
  var first_focus: Control = root.gui_get_focus_owner()
  check(first_focus != null and rod.ui.tackle.is_ancestor_of(first_focus), "Tab reaches genuine tackle control")
  await take("tackle_keyboard", Vector2i(900,600))
  await set_window(Vector2i(1920,1080))
 rod.rng.seed = session_seed
 if not await cast_at(method_name):return
 line_frames(69,rod.Stage.WAIT)
 if not need(rod.stage == rod.Stage.WAIT and field.avatar.rod.is_visible_in_tree(), "real wait with held rod "+method_name):return
 if pictures:
  await take("wait_"+method_name,Vector2i(1920,1080))
  if method_name == "float":
   var same: Transform3D = camera.global_transform
   var before: float = rod.elapsed
   key(KEY_V)
   await fov_settle()
   check(camera.global_transform.is_equal_approx(same) and rod.elapsed == before, "observing preserves eye and simulation")
   check(camera.fov < 50., "actual observation lens")
   await take("wait_float_observe",Vector2i(1920,1080))
  elif method_name == "lure":
   key(KEY_Q)
   check(rod.nudge_feedback > 0., "Q moves the existing lure")
   line_frames(10,rod.Stage.WAIT)
   await take("wait_lure_jig",Vector2i(1920,1080))
 for i in 600:
  if rod.stage != rod.Stage.WAIT:break
  rod._step_line(DT)
 if not need(rod.stage == rod.Stage.BITE, "natural actual bite " + method_name):return
 line_frames(8, rod.Stage.BITE)
 if pictures:
  await take("bite_"+method_name, Vector2i(1920,1080))
  if method_name == "float":
   key(KEY_V)
   await fov_settle()
   check(camera.fov > 63., "ordinary bite comparator")
   await take("bite_float_wide",Vector2i(1920,1080))
 button(true)
 if not need(rod.stage == rod.Stage.FIGHT, "actual click strike " + method_name):return
 await set_window(Vector2i(900,600))
 await fov_settle()
 for i in 2150:
  if rod.stage != rod.Stage.FIGHT:break
  # Fish only runs after an interruption in otherwise steady pressure.
  # Deliberately release LMB using normal input to let it surge, then
  # return to the same tension-control inputs. No fish-state injection.
  var cycle := fposmod(rod.elapsed,6.)
  var let_run: bool = not (got_horizontal and got_vertical) and rod.pull_direction == Vector2.ZERO and cycle >= 1.05 and cycle < 2.80
  var wants: bool = not let_run and rod.tension < rod.target
  if wants != rod.holding:button(wants)
  if rod.ready_to_pump():key(KEY_SPACE)
  rod._step_line(DT)
  var horizontal: bool = absf(rod.pull_direction.x) > .5
  var vertical: bool = absf(rod.pull_direction.y) > .5
  if (horizontal and not got_horizontal) or (vertical and not got_vertical):
   # Advance only the live simulation a few frames so the hands and rod
   # have adopted this struggle posture; preserve the same fish and direction.
   var direction: Vector2 = rod.pull_direction
   line_frames(9,rod.Stage.FIGHT)
   check(rod.pull_direction == direction, "same live fish direction")
   got_horizontal = got_horizontal or horizontal
   got_vertical = got_vertical or vertical
   await take("fight_horizontal" if horizontal else "fight_vertical",Vector2i(900,600))
 if rod.holding:button(false)
 if rod.stage == rod.Stage.LAND:line_frames(90,rod.Stage.LAND)
 if rod.stage == rod.Stage.RESULT and not got_result:
  got_result = true
  check(not rod.catch_data.has("xp"),"uncommitted result before an explicit choice")
  await create_timer(.42).timeout
  await take("result_pending", Vector2i(900,600))
  var release := rod.ui.find_child("ReleaseFish",true,false) as Button
  if need(release != null and release.is_visible_in_tree(),"accessible release control"):
   if keyboard_captures:
    for i in 2:
     key(KEY_TAB)
     key(KEY_TAB,false)
    check(root.gui_get_focus_owner() == release, "Tab reaches the real release action")
    await take("result_release_focus", Vector2i(900,600))
   release.pressed.emit()
   check(rod.catch_data.has("xp"),"result choice owns the real settlement")
   await take("result_released", Vector2i(900,600))
 if rod.stage != rod.Stage.IDLE:rod.stop()

func run() -> void:
 farm=root.get_node("Farm")
 var args:=Array(OS.get_cmdline_user_args())
 if not farm.test_mode or not farm.save_dir.is_absolute_path() or not args.has("--save-dir="+farm.save_dir) or not DirAccess.get_files_at(farm.save_dir).is_empty() or not DirAccess.get_directories_at(farm.save_dir).is_empty() or not args.has("--k25-captures") or DisplayServer.get_name()=="headless":
  push_error("K25 requires a native renderer and explicit empty isolated --test --save-dir");quit(2);return
 keyboard_captures=args.has("--k25-keyboard-captures")
 print("K25_CAPTURE_PID ",OS.get_process_id())
 root.mode=Window.MODE_WINDOWED
 root.size=Vector2i(1920,1080)
 preload("res://tests/established_farm.gd").prepare(farm)
 farm.minute=625.;farm.weather="sun";farm.weather_mode="sun";farm.muted=true
 farm.market_seed=826413
 if not farm.save_game():quit(3);return
 game=load("res://scenes/main.tscn").instantiate();root.add_child(game);current_scene=game
 while not game._world_ready:await process_frame
 game.set_process(false);game.set_process_input(false)
 await frames(4)
 game.hud._fit_layout();game.hud._process(7.)
 field=game.field_control;harbor=game.world.lake_harbor;camera=game.world.camera;rod=game.fishing
 rod.simple_mode=false # This regression exercises the optional precision controls.
 game._update_camera()
 var shore: Dictionary=rod.spots[0]
 await shore_visit(shore,"float",43871,true)
 await shore_visit(shore,"bottom",98627,true)
 await shore_visit(shore,"lure",339113,true)
 for seed_value in [17,8917,872,3311]:
  if got_vertical and got_horizontal and got_result:break
  await shore_visit(shore,"bottom",seed_value,false)
 check(got_horizontal,"captured actual horizontal fish run")
 check(got_vertical,"captured actual vertical fish run")
 check(got_result,"captured actual result")
 game.queue_free();await frames(4)
 print("K25_INTERFACE_CAPTURES ",checks-failures,"/",checks)
 quit(int(failures>0))
