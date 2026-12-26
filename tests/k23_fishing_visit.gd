extends "res://tests/first_person_water.gd"
## Real farm, production C/E/mouse/R/V and result buttons; no OS-wide input.
## Focusless CI fixes the E charge sample and advances the same active-line simulation;
## fish, wait, fight, inventory and receipts are never injected or forced.
const DT:=1./60.
var capture:=false
var baseline:=false
var seen_horizontal:=false
var horizon_base:=0.
var native:=false

func _initialize()->void:
 create_timer(120.).timeout.connect(func():quit(90))
 call_deferred("run")

func need(ok:bool,tag:String)->bool:
 check(ok,tag)
 return ok

func button(down:bool)->void:
 var ev:=InputEventMouseButton.new()
 ev.button_index=MOUSE_BUTTON_LEFT;ev.pressed=down;ev.position=rod.ui.get_global_transform_with_canvas()*(rod.ui.size*Vector2(.46,.52))
 game._input(ev)

func frames(n:int)->void:
 for i in n:await process_frame

func snap(tag:String)->void:
 if not capture:return
 rod.update_framing();rod.ui.queue_redraw()
 await frames(3)
 await RenderingServer.frame_post_draw
 var image:Image=root.get_texture().get_image()
 check(image!=null and image.get_width()==1920 and image.get_height()==1080,tag+" real 1920px view")
 if image!=null:check(image.save_png(farm.save_dir.path_join(tag+".png"))==OK,"save "+tag)

func line_frames(count:int,expected:int)->void:
 for i in count:
  if rod.stage!=expected:break
  rod._step_line(DT)
 rod.update_framing()

func fov_settle()->void:
 # Camera easing uses draw time, not the fishing timer. Hold the SAME float
 # pose for the two reference pictures without resetting the camera.
 # At low render FPS Godot caps simulated easing dt; wait on the actual
 # production camera, not on elapsed wall time or a forced FOV assignment.
 var goal:float=46. if rod.framing.can_observe(rod) and rod.framing.observing_float else 66.
 var start:=Time.get_ticks_msec()
 for i in 180:
  await process_frame
  rod.update_framing()
  if absf(camera.fov-goal)<.1 or Time.get_ticks_msec()-start>2500:break
 print("K23_FOV desired=",goal," actual=",camera.fov," elapsed_ms=",Time.get_ticks_msec()-start)

func cast_at(rig:String)->bool:
 key(KEY_E)
 if not need(rod.casting,rig+" E charge"):return false
 var target:float=rod.target_power()
 if native and root.has_focus():
  for i in 160:
   if rod.cast_power>=target:break
   rod.step(DT)
 else:rod.cast_power=target
 key(KEY_E,false)
 if not need(rod.stage==rod.Stage.CAST and rod.cast_accuracy>.90,rig+" E release on water"):return false
 line_frames(40,rod.Stage.CAST)
 if rig=="creek":await snap("01_creek_cast")
 line_frames(80,rod.Stage.CAST)
 return need(rod.stage==rod.Stage.WAIT,rig+" natural touch-down")

func sweep(offset:float)->void:
 var screen:Transform2D=rod.ui.get_global_transform_with_canvas()
 var origin:Vector2=screen*Vector2(rod.ui.size.x*.52,rod.ui.size.y*.51)
 var to:Vector2=screen*Vector2(rod.ui.size.x*.52+offset,rod.ui.size.y*.51)
 var ev:=InputEventMouseMotion.new()
 ev.position=to;ev.relative=to-origin
 game._input(ev)

func meet_pull(rig:String)->void:
 for i in 63:
  var wants:bool=rod.tension<rod.target
  if wants!=rod.holding:button(wants)
  rod._step_line(DT)
 if rod.holding:button(false)
 for i in 160:
  if rod.stage!=rod.Stage.FIGHT or rod.pull_direction!=Vector2.ZERO:break
  rod._step_line(DT)
 if rod.stage!=rod.Stage.FIGHT:return
 print("K23_SURGE ",rig," ",rod.pull_direction)
 if rod.pull_direction.x==0.:return
 seen_horizontal=true
 if baseline:return
 var right:float=rod.pull_direction.x
 sweep(75.*right);rod._step_line(DT)
 check(not rod.countering and not rod.holding,rig+" following the fish is not countersteering")
 sweep(-75.*right)
 rod._step_line(DT)
 check(rod.countering and rod._brace_from_mouse and not rod.holding,rig+" genuine mouse sweep applies lateral brace without reeling")
 # Restore pressure by ordinary LMB while the player keeps the lateral brace.
 button(true)
 line_frames(14,rod.Stage.FIGHT)
 check(rod._brace_from_mouse and rod.countering and rod.holding,rig+" reel and directional mouse inputs coexist")
 await snap("09_"+rig+"_counter")
 for i in 77:
  if rod.pull_direction==Vector2.ZERO or rod.stage!=rod.Stage.FIGHT:break
  var wants:bool=rod.tension<rod.target
  if wants!=rod.holding:button(wants)
  rod._step_line(DT)
 check(rod.pull_direction==Vector2.ZERO and rod.elapsed<rod._pull_until,rig+" actual counter shortens the burst before natural timeout")

func safety_snapshot()->Array:
 return [rod.Creel.records().duplicate(true),farm.inventory.duplicate(true),rod.Gear.data().get("xp",0)]

func visit(rig:String)->void:
 if not need(rod.stage==rod.Stage.PREP and rod.first_person and camera.current,rig+" true wharf/bank E and first-person camera"):return
 if not baseline:check(not field.prompt.visible,rig+" hide the obsolete field E prompt when tackle opens")
 var before:=safety_snapshot()
 var intended:Vector3=rod.spot.water
 if not await cast_at(rig):return
 print("K23_LANDING ",rig," aimed=",intended," actual=",rod.spot.water," accuracy=",rod.cast_accuracy)
 line_frames(19,rod.Stage.WAIT)
 if not baseline:
  var wake:Node3D=rod.get("cast_wake")
  check(wake!=null and wake.is_visible_in_tree() and wake.global_position.distance_to(rod.cast_origin)<.55,rig+" spreading contact at landing")
 if rig=="creek":await snap("02_creek_contact")
 line_frames(55,rod.Stage.WAIT)
 if not baseline:check(not rod.cast_wake.visible,rig+" contact wake expires instead of cycling")
 if rig=="creek":
  await snap("03_creek_wait")
  if not baseline:
   var actual_landing:Dictionary=rod.spot.duplicate(true)
   var actual_wait:float=rod.elapsed
   var saved:Transform3D=camera.global_transform
   var wide:float=camera.fov
   key(KEY_V);await fov_settle()
   check(camera.fov<wide-12. and camera.global_transform.is_equal_approx(saved),"V focuses float with no camera translation or tilt")
   check(rod.spot==actual_landing and rod.elapsed==actual_wait and rod.stage==rod.Stage.WAIT,"V leaves spot and wait alone")
   await snap("04_creek_observe")
 # Move to the *existing* pre-bite bob phase via normal simulation, then
 # actually press their left button. A twitch is not a hook.
 while rod.stage==rod.Stage.WAIT and rod.elapsed<rod.wait_time-.18:rod._step_line(DT)
 button(true);button(false)
 check(rod.stage==rod.Stage.WAIT and not rod.holding and safety_snapshot()==before,rig+" pre-bite click neither hooks nor settles")
 line_frames(120,rod.Stage.WAIT)
 if not need(rod.stage==rod.Stage.BITE,rig+" true bite"):return
 line_frames(9,rod.Stage.BITE)
 if rig=="creek":await snap("05_creek_bite")
 button(true)
 if not need(rod.stage==rod.Stage.FIGHT and rod.holding,rig+" true bite + LMB hooks"):return
 if not baseline:
  await fov_settle()
  check(absf(camera.fov-66.)<.5,rig+" exit float focus on strike")
 line_frames(14,rod.Stage.FIGHT)
 check(rod.tension>.48,rig+" left button transmits tension")
 if rig=="lake":
  await snap("06_lake_crank")
  if not baseline:
   var crank:Node3D=field.avatar.reel_crank
   var arm:Node3D=field.avatar.hands[0]
   var angle:float=crank.rotation.x
   var hand:Vector3=arm.global_position
   line_frames(14,rod.Stage.FIGHT)
   check(crank.is_visible_in_tree() and absf(angle_difference(angle,crank.rotation.x))>.12 and arm.global_position.distance_to(hand)>.018,"installed Willow reel and supporting hand move under real tension")
   await snap("06b_lake_crank_turn")
 button(false)
 var tight:float=rod.tension
 line_frames(6,rod.Stage.FIGHT)
 check(not rod.holding and rod.tension<tight,rig+" release reduces tension")
 if rig=="lake":await snap("07_lake_release")
 var elapsed_before:float=rod.elapsed
 var tension_before:float=rod.tension
 farm.paused=true;button(true);key(KEY_R);rod.step(.28)
 check(rod.elapsed==elapsed_before and rod.tension==tension_before and not rod.holding,rig+" pause prevents reeling, payout, and simulation")
 farm.paused=false
 key(KEY_R)
 var paid:float=rod.tension
 key(KEY_R)
 check(paid<tension_before and rod.tension==paid,rig+" R gives line only once during cooldown")
 await meet_pull(rig)
 # Follow the visible tension target with normal input, never edit catch stats.
 for i in 2150:
  if rod.stage!=rod.Stage.FIGHT:break
  var wants:bool=rod.tension<rod.target
  if wants!=rod.holding:button(wants)
  if rod.ready_to_pump():key(KEY_SPACE)
  rod._step_line(DT)
 if not need(rod.stage==rod.Stage.LAND,rig+" real tension/energy loop lands fish"):return
 line_frames(90,rod.Stage.LAND)
 if not need(rod.stage==rod.Stage.RESULT and not rod.catch_data.has("xp"),rig+" result still awaits explicit choice"):return
 var key_fish:String=rod.fish
 var count_before:int=rod.Creel.record_for(key_fish).get("count",0)
 var choose:=rod.ui.find_child("ReleaseFish" if rig=="creek" else "KeepFish",true,false) as Button
 if not need(choose!=null and choose.is_visible_in_tree(),rig+" actual decision button"):return
 if rig=="lake":
  await create_timer(.42).timeout
  await snap("08_lake_result")
 choose.pressed.emit()
 var paid_once:=safety_snapshot()
 check(int(rod.Creel.record_for(key_fish).get("count",0))==count_before+1 and rod.catch_data.has("xp"),rig+" catch recorded only after decision")
 choose.pressed.emit();key(KEY_ESCAPE)
 check(rod.stage==rod.Stage.IDLE and safety_snapshot()==paid_once,rig+" duplicate click + Esc cannot settle twice")
 check(field.first_person.active and game.selected_view==game.PlayView.FIRST and is_equal_approx(camera.near,horizon_base) and rod.framing._hidden_parts.is_empty() and not rod.bobber.visible,rig+" camera, avatar layers and tackle restored")

func cancel_mid_wait(shore:Dictionary)->void:
 stand(shore.stand)
 if not field.first_person.active:game.hud.field_toggle.item_selected.emit(game.PlayView.FIRST)
 aim(shore.water);key(KEY_E)
 if not need(rod.stage==rod.Stage.PREP and rod.first_person,"re-enter creek by the actual shore prompt"):return
 var before:=safety_snapshot()
 if not await cast_at("cancel"):return
 if not baseline:
  key(KEY_V);await fov_settle()
  check(rod.framing.observing_float and camera.fov<53.,"cancel fixture is looking at float")
 key(KEY_ESCAPE)
 check(rod.stage==rod.Stage.IDLE and rod.framing._hidden_parts.is_empty() and not rod.bobber.visible and safety_snapshot()==before,"cancel a live line without awarding a catch")
 if not baseline:
  check(not rod.framing.observing_float and not rod.cast_wake.visible and camera.fov!=46.,"focus and impact do not outlive aborted fishing")

func run()->void:
 farm=root.get_node("Farm")
 var args:=Array(OS.get_cmdline_user_args())
 if not farm.test_mode or not farm.save_dir.is_absolute_path() or not args.has("--save-dir="+farm.save_dir) or not DirAccess.get_files_at(farm.save_dir).is_empty() or not DirAccess.get_directories_at(farm.save_dir).is_empty():
  push_error("K23 requires an empty isolated --test --save-dir");quit(2);return
 native=DisplayServer.get_name()!="headless"
 capture=args.has("--k23-shots") and native
 baseline=args.has("--k23-baseline")
 if capture:root.mode=Window.MODE_WINDOWED;root.size=Vector2i(1920,1080)
 print("K23_QA_PID ",OS.get_process_id()," render=",native," baseline=",baseline)
 preload("res://tests/established_farm.gd").prepare(farm)
 farm.minute=625.;farm.weather="sun";farm.weather_mode="sun";farm.muted=true
 if not farm.save_game():quit(3);return
 game=load("res://scenes/main.tscn").instantiate();root.add_child(game);current_scene=game
 while not game._world_ready:await process_frame
 game.set_process(false);game.set_process_input(false)
 await frames(4)
 game.hud._fit_layout();game.hud._process(7.)
 field=game.field_control;harbor=game.world.lake_harbor;camera=game.world.camera;rod=game.fishing
 rod.simple_mode=false # This regression exercises the optional precision controls.
 rod.rng.seed=43871
 game._update_camera()
 var shore:Dictionary=rod.spots[0]
 stand(shore.stand);game.hud.field_toggle.item_selected.emit(game.PlayView.FIRST);aim(shore.water)
 horizon_base=camera.near # compare with the actual selected entry lens, not the previous third-person view
 key(KEY_E)
 await visit("creek")
 if rod.stage!=rod.Stage.IDLE:rod.stop()
 # Reuse the first throw on the next visit so both locations keep the same seeded reference fish.
 var lake_seed_state:int=rod.rng.state
 await cancel_mid_wait(shore)
 rod.rng.state=lake_seed_state
 # Staging the hiker on the pier bypasses a long walk; boarding, rowing to
 # fishable water, stopping, and the boat-fishing E interaction are genuine.
 stand(harbor.board_point())
 if not field.first_person.active:game.hud.field_toggle.item_selected.emit(game.PlayView.FIRST)
 aim(harbor.boat.global_position+Vector3.UP*.23)
 key(KEY_E)
 if need(harbor.field==field,"board by looking at the boat"):
  for i in 93:field.step(Vector2(0,1),DT)
  for i in 68:field.step(Vector2.ZERO,DT)
  rod.Gear.data()["rods"]["willow"]=true
  rod.Gear.equip_rod("willow")
  if need(field._interactable.get("kind")=="boat_fish","rest at actual lake cast point"):
   key(KEY_E);await visit("lake")
  if rod.stage!=rod.Stage.IDLE:rod.stop()
  if not field.first_person.active:game.hud.field_toggle.item_selected.emit(game.PlayView.FIRST)
  key(KEY_F)
  for i in 800:
   if harbor.field!=field:break
   field.step(Vector2.ZERO,DT)
  check(harbor.field==null and field.first_person.active,"F returns boat and standing first-person camera")
 check(seen_horizontal,"at least one seeded natural horizontal fish run")
 var final_records:Dictionary=rod.Creel.records().duplicate(true)
 check(farm.load_game(false,false),"read isolated primary save with no fallback")
 var after_load:Dictionary=rod.Creel.records()
 check(after_load.size()==final_records.size(),"same set of species after reload")
 for species in final_records:
  var a:Dictionary=final_records[species]
  var b:Dictionary=after_load.get(species,{})
  check(int(a.count)==int(b.get("count",-1)) and int(a.released)==int(b.get("released",-1)) and int(a.stars)==int(b.get("stars",0)) and is_equal_approx(float(a.best),float(b.get("best",-1.))) and is_equal_approx(float(a.mass),float(b.get("mass",-1.))),"durable numerically equivalent species receipt "+str(species))
 game.queue_free();await frames(4)
 print("K23_FISHING_VISIT ",checks-failures,"/",checks)
 quit(int(failures>0))
