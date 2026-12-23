extends "res://tests/j9_workshop_walk.gd"
## Pure gameplay witnesses in the main scene. No photographic witness cameras.
## Capture continuous game playback using Godot --write-movie. Frame bookmarks
## allow trimming the disposable farm setup without editing individual frames.
func mark(s:String)->void:
 print("J10_WORKSHOP_FRAME ",s," ",Engine.get_frames_drawn()," ",root.get_camera_3d().name)

func glide(point:Vector3,parts:int=14)->void:
 for k in parts:
  var cam:=root.get_camera_3d()
  var dir:=cam.global_position.direction_to(point)
  var yaw:=rad_to_deg(atan2(-dir.x,-dir.z))
  var pitch_:float=-rad_to_deg(asin(dir.y))
  var step:=float(parts-k)
  var ev:=InputEventMouseMotion.new();ev.position=root.get_visible_rect().size*.5
  ev.screen_relative=Vector2(-wrapf(yaw-game._camera_yaw,-180.,180.),pitch_-field.first_person.pitch)/(LOOK_SCALE*step)
  ev.relative=ev.screen_relative;root.push_input(ev,true)
  await process_frame
 field._update_prompt()

func film_walk(to:Vector2,look_at_:Vector3)->bool:
 var wp:Vector3=bench.to_global(Vector3(to.x,0,to.y))
 await glide(look_at_,12)
 for k in 240:
  var d:=Vector2(wp.x-field.position.x,wp.z-field.position.z)
  if d.length()<.055:break
  var rel:Vector2=d.normalized().rotated(deg_to_rad(game._camera_yaw))
  field.step(Vector2(rel.x,-rel.y)*minf(1.,d.length()*3.8),1./30.)
  await process_frame
 for k in 5:
  field.step(Vector2.ZERO,1./30.)
  await process_frame
 return checked(Vector2(wp.x-field.position.x,wp.z-field.position.z).length()<.18,"real walking solver reached "+str(to))

func stage(s:String,linger:int=12)->void:
 await settle(linger);mark(s)
 # Render-scope counters from the normal game, not a claim about frame-time:
 # Movie Maker has fixed timesteps. Coordinates allow the view to be reproduced.
 var cam:=root.get_camera_3d()
 print("J10_ROOM_SAMPLE ",s," eye=",cam.global_position," fov=",cam.fov,
  " draws=",Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME),
  " objects=",Performance.get_monitor(Performance.RENDER_TOTAL_OBJECTS_IN_FRAME))
 await record(s)

func open_from_play(point:Vector3,kind:String,session:Node3D)->bool:
 await glide(point,15)
 if not checked(field._interactable.get("kind","")==kind,"normal reticle selected "+kind):return false
 key(KEY_E);await settle(5)
 return checked(session.is_open() and root.get_camera_3d()==session.eye,"E opened real "+kind)

func feed(partial:bool)->bool:
 var at:=control_xy("Feed")
 if not checked(at.is_finite() and saw._target(at)=="Feed","front feed switch has a valid ray hit"):return false
 var before:int=work().history.size()
 left_(at,true)
 for k in 300:
  await process_frame
  if (partial and progress()>=180) or work().history.size()>before:break
 left_(at,false);await settle(5)
 if partial:return checked(work().history.size()==before and progress()>=180 and progress()<1000,"partial feed, real saved checkpoints")
 return checked(work().history.size()==before+1 and work().draft.is_empty(),"real cut completes from held feed")

func camera_witness(_mark:String,_p:Vector3,_t:Vector3,_f:float,_perf:bool=false)->void:
 pass

func run()->void:
 farm=root.get_node("Farm");var args:=Array(OS.get_cmdline_user_args());var dir:String=farm.save_dir
 if not farm.test_mode or not dir.is_absolute_path() or dir==OS.get_user_data_dir() or not args.has("--save-dir="+dir) or not DirAccess.get_files_at(dir).is_empty():quit(2);return
 var short_logic:=args.has("--workshop-layout-check")
 if DisplayServer.get_name()=="headless" and not short_logic:quit(3);return
 private_dir=OS.get_environment("FARM_QA_IMAGE_DIR")
 if not private_dir.is_absolute_path() or not DirAccess.dir_exists_absolute(private_dir):quit(4);return
 pictures=not short_logic;prefix="native-";audit_size=Vector2i(1280,800)
 root.mode=Window.MODE_WINDOWED;root.size=audit_size
 await settle(2)
 if not checked(root.size==audit_size,"matched J9 native framebuffer at 1280 x 800"):await finish();return
 preload("res://tests/established_farm.gd").prepare(farm);farm.coins=start_coins;farm.muted=true
 farm.weather="sun";farm.weather_mode="sun";farm.minute=670.
 if short_logic:
  for k in range(1,5):
   if not checked(farm.lapidary.workshop_upgrade(k),"fast test fixture pays real tier upgrade"):await finish();return
 if not await launch_world():await finish();return
 pre_ledger=outsider_ledger()
 if short_logic:
  if not checked(await use_room(),"isolated workshop flow verified without art evidence"):await finish();return
  await finish();return
 for k in range(1,5):
  if not await paid_next(k):await finish();return
 # Reuse J9's EXACT ordinary walking stance, normal handling and aim for pairs.
 if not checked(await player_views(),"all matched normal-player viewpoints reached"):await finish();return
 if not checked(await use_room(),"retail to certificate/reload player route completed"):await finish();return
 await finish()

func use_room()->bool:
 var wallet:int=farm.coins
 if not await aisle_walk(Vector2(-.50,1.29)):return false
 await glide(bench.to_global(Vector3(-1.35,1.13,.085)),16)
 mark("film-start")
 await stage("a-retail",22)
 var offer:Dictionary=farm.lapidary.stock_view("dew");var before:=save_bytes()
 if not await film_walk(Vector2(-1.32,1.32),bench.intake_entry_point()):return false
 if not await open_from_play(bench.intake_entry_point(),"lapidary_intake",bench.intake):return false
 station_session=bench.intake;services_name="intake";station_eye=game.world.camera
 if not checked(bench.intake.preview_view().id==offer.id and bench.intake.preview_view().seed==offer.seed and save_bytes()==before,"displayed and held stone uses real quote, inspection free"):return false
 if not checked(bench.intake.lifted,"entry E already lifts the quoted stone"):return false
 key(KEY_E);await settle(12)
 if not checked(not bench.intake.lifted,"E returns stone to its inspection rest"):return false
 key(KEY_E);await settle(12)
 if not checked(bench.intake.lifted,"E lifts the same quoted stone again"):return false
 key(KEY_F);await stage("a-held",22)
 if not await service_click("Confirm",.08):return false
 if not checked(ledger().specimen.id==offer.id and ledger().specimen.seed==offer.seed and farm.coins==wallet-int(offer.price),"same lot purchased once"):return false
 if station_session.is_open() and not await leave_service():return false
 var offered_mesh:=bench.retail_case.get_node("OfferedSpecimen") as MeshInstance3D
 if not checked(not offered_mesh.visible and offered_mesh.mesh==null,"purchased lot leaves the case; no stock duplicate"):return false
 var real:=bench.live_piece.get_node("RoughSpecimen") as MeshInstance3D
 if not checked(real.get_meta("specimen_id","")==offer.id and real.get_meta("specimen_seed",-1)==offer.seed,"idle saw displays purchased specimen identity not teaching sample"):return false
 var rock_bounds:=bench.global_transform.affine_inverse()*real.global_transform*real.get_aabb()
 var head_at:=bench.to_local(bench.free_saw.to_global(bench.free_saw.OAK_AT))
 if not checked(Vector2(rock_bounds.get_center().x-head_at.x,rock_bounds.get_center().z-head_at.z).length()<.002 and absf(rock_bounds.position.y-head_at.y-.055)<.001,"purchased mesh seated on actual modern turntable"):return false
 var sample_at:Vector3=bench.to_local(bench.mineral_study.stand.global_position)
 if not checked(sample_at.x-rock_bounds.end.x>.48,"separate six-sample teaching station on the right optical pad"):return false
 # The original teaching buttons must still accept their own real ray from
 # the standing front aisle. Looking at an educational stone never buys it.
 if not await film_walk(Vector2(1.25,1.31),bench.mineral_study.action_point("sample")):return false
 await glide(bench.mineral_study.action_point("sample"),12)
 var refpt:Vector3=bench.mineral_study.action_point("sample")
 var play_eye:=root.get_camera_3d()
 var teaching_hit:Dictionary=bench.mineral_study.trace(play_eye.global_position,play_eye.global_position.direction_to(refpt),field.position)
 if not checked(teaching_hit.get("id","")=="sample" and field._interactable.get("kind","")=="lapidary_optics","actual player reticle on independent optical teaching sample"):return false
 var old_reference:int=bench.mineral_study.current_kind;var paid_ledger:=ledger();var paid_coins:int=farm.coins
 key(KEY_E);await settle(5)
 if not checked(bench.mineral_study.current_kind!=old_reference and same_json(ledger(),paid_ledger) and farm.coins==paid_coins and real.get_meta("specimen_id","")==offer.id,"E cycles education only: purchased stone, wallet and receipt unchanged"):return false
 await stage("a-study-vs-workpiece",10)
 if not await film_walk(Vector2(.35,1.31),bench.saw_entry_point()):return false
 # Look back at the physical work area after translating. Holding the old
 # compass while walking sideways previously left the cut bench off-screen.
 await glide(bench.to_global(Vector3(.18,1.015,.03)),18)
 await stage("b-bench",20)
 if not await open_from_play(bench.saw_entry_point(),"lapidary_free_saw",bench.free_saw):return false
 saw=bench.free_saw;rig=saw.rig
 if not await click_part("Across"):return false
 await stage("b-position",14)
 if not await feed(true):return false
 var initial:int=progress();await stage("b-paused",12)
 if not checked(progress()==initial,"release really pauses machining"):return false
 if not await feed(false):return false
 await stage("b-cut",26)
 var front_view:Transform3D=saw.eye.global_transform
 key(KEY_Q);await settle(5)
 if not checked(not saw.eye.global_transform.is_equal_approx(front_view),"player Q rotates to the real lateral inspection lens"):return false
 await stage("b-cut-side",12)
 key(KEY_R);await settle(5)
 if not checked(saw.eye.global_transform.is_equal_approx(front_view),"R returns to the same operating eye and retained pair"):return false
 if not checked(work().pieces.size()==2 and work().history.size()==1,"real cut, retained children"):return false
 key(KEY_ESCAPE);await settle(6)
 if not await film_walk(Vector2(2.56,1.08),bench.to_global(Vector3(2.50,1.00,-.80))):return false
 if not await film_walk(Vector2(2.56,-1.74),bench.appraisal_entry_point()):return false
 if not await film_walk(Vector2(1.34,-1.74),bench.finish_entry_point()):return false
 await glide(bench.to_global(Vector3(1.64,.944,-3.035)),15)
 await stage("c-workroom",22)
 if not await open_from_play(bench.finish_entry_point(),"lapidary_finishing",bench.finishing):return false
 bench_finish=bench.finishing
 for mode:String in ["Coarse","Fine","Polish"]:
  var p:=finish_xy(mode);var v0:=finish_view()
  if not checked(p.is_finite() and bench_finish._target(p)==mode,"selects actual "+mode):return false
  left_(p,true)
  for k in 400:
   await process_frame
   if finish_view().history.size()>v0.history.size():break
  left_(p,false);await settle(3)
  if not checked(finish_view().history.size()==v0.history.size()+1,"finished actual "+mode):return false
 if not await finish_click("Inspect"):return false
 await stage("c-appraisal",28);mark("film-end")
 if not checked(not finish_view().certificate.is_empty() and farm.coins==wallet-int(offer.price),"actual certificate, no extra debit"):return false
 key(KEY_ESCAPE);await settle(4)
 var saved:=ledger()
 if not checked(farm.load_game(false,false) and same_json(ledger(),saved),"owned descendants and certificate survive reload"):return false
 for pos:Vector2 in [Vector2(-.41,.02),Vector2(.41,.02),Vector2(-1.50,-3.03),Vector2(1.50,-3.03)]:
  var surface:=_measured_top(pos)
  if not checked(absf(surface-.815)<=.005,"real board triangles at .815m: "+str(surface)):return false
 return true

