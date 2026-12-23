extends "res://tests/lapidary_j6_native_review.gd"
## Complete first-person test on a new disposable farm, not a catalog render.
## --j7-before replays legacy controls unchanged on a frozen J6 checkout.
## Inspection cameras are used only for the documented same-pose close-ups.
var before_j7:=false
var offered:Dictionary
var object_cloud:Array
var held_wallet:int
var expected_children:=2
func _initialize()->void:
 print("J7_NATIVE_PID ",OS.get_process_id())
 create_timer(230.).timeout.connect(func():quit(90))
 call_deferred("run")

func finish()->void:
 print("RESULT J7_E2E ",checks-failures,"/",checks," size=",root.size," stages=",stages," before=",before_j7," renderer=",RenderingServer.get_current_rendering_method())
 if is_instance_valid(game):game.queue_free()
 await process_frame;await process_frame
 quit(int(failures>0))

func camera_witness(marker:String,p:Vector3,t:Vector3,f:float,performance_:bool=false)->void:
 var live:=root.get_camera_3d()
 var cam:=Camera3D.new();cam.cull_mask=live.cull_mask;cam.near=.012;cam.far=live.far;cam.fov=f
 bench.add_child(cam);cam.look_at_from_position(bench.to_global(p),bench.to_global(t));cam.make_current();await settle(18)
 await record(marker)
 print("J7_CAMERA ",marker," position=",p," target=",t," fov=",f," weather=",farm.weather," minute=",farm.minute)
 if performance_ and Array(OS.get_cmdline_user_args()).has("--j1-perf"):await timing(marker)
 live.make_current();cam.queue_free();await settle(3)

func camera_on_material()->void:
 var base:=Vector3(-1.386,.8525,.073)+Vector3(0,.124,-.075)
 var target:Vector3=base+Vector3(0,.102,0)+bench.intake.position
 await camera_witness("02-rind",target+Vector3(.28,.21,.40),target,38.,true)

func purchase()->bool:
 if not await service_access("intake"):return false
 var slot:Dictionary=ledger();var disk:=save_bytes()
 offered=station_session.preview_view()
 if not checked(offered.lot=="dew" and offered.seed>0 and offered.price==8 and offered.can_buy,"same first real eight-coin dew lot"):return false
 held_wallet=farm.coins
 var sample:=station_session.get("sample") as MeshInstance3D
 object_cloud=cloud(sample)
 check(not object_cloud.is_empty() and sample.get_meta("specimen_seed",0)==offered.seed,"shown stock is a real seeded vertex mesh")
 await record("01-intake")
 if not before_j7:
  key(KEY_E);await settle(22)
  check(station_session.get("lifted")==false,"E physically puts jade back on stand for paired photos")
 await camera_on_material()
 if Array(OS.get_cmdline_user_args()).has("--j7-perf-only"):return false
 if not before_j7:
  key(KEY_E);await settle(22)
  check(station_session.get("lifted")==true,"E lifts same stone back into hands")
 if before_j7:
  if not await service_click("RotateRight") or not await service_click("Lamp") or not await service_click("Quote"):return false
  if not await service_click("Confirm",.62):return false
 else:
  var p:Vector2=root.get_camera_3d().unproject_position(sample.to_global(sample.get_aabb().get_center()))
  var pivot:=station_session.get("pivot") as Node3D
  var old_pose:=pivot.transform
  left_(p,true)
  var motion:=InputEventMouseMotion.new()
  motion.position=p+Vector2(35,-12);motion.relative=Vector2(35,-12);motion.screen_relative=motion.relative;motion.button_mask=MOUSE_BUTTON_MASK_LEFT
  root.push_input(motion,true);await settle(2);left_(motion.position,false);await settle(14)
  check(old_pose!=pivot.transform,"real pointer drag rotates the stone")
  var lens:=root.get_camera_3d();var old_fov:=lens.fov
  var wheel:=InputEventMouseButton.new();wheel.position=p;wheel.button_index=MOUSE_BUTTON_WHEEL_UP;wheel.pressed=true
  root.push_input(wheel,true);await settle(6)
  check(not is_equal_approx(old_fov,lens.fov),"actual wheel input changes close-up lens")
  var lamp:=station_session.get("side_light") as Light3D;var prev:=lamp.visible
  key(KEY_F);await settle(6);check(lamp.visible!=prev,"actual F input operates inspection light")
  check(slot==ledger() and disk==save_bytes() and farm.coins==held_wallet,"all observation remains free")
  await record("03-loupe")
  if not await service_click("Confirm",.07):return false
 source_id=ledger().get("specimen",{})
 if not checked(not source_id.is_empty() and source_id.seed==offered.seed and source_id.id==offered.id and source_id.version==(1 if before_j7 else offered.version) and (before_j7 or source_id.version in [2,3,4,5]) and farm.coins==held_wallet-8 and same_json(ledger(),disk_state().lapidary),"buy on native station binds same seed and v1/v2 with one actual debit"):return false
 if station_session.is_open() and not await leave_service():return false
 var any_equal:=false
 for m:MeshInstance3D in bench.live_piece.find_children("*","MeshInstance3D",true,false):
  if cloud(m)==object_cloud:any_equal=true
 return checked(any_equal,"world bench preserves viewed exterior vertex cloud after purchase")

func saw_it()->bool:
 if not await enter_saw():return false
 if before_j7:
  if not await configure(0.) or not await click_part("Clamp"):return false
 else:
  if not await click_part("Along") or not await click_part("Across") or not await click_part("Recommend"):return false
 var init:=work();var point:=control_xy("Feed")
 if not checked(point.is_finite() and saw._target(point)=="Feed","visible feed is physically aimed"):return false
 left_(point,true)
 var t:=Time.get_ticks_msec()
 while Time.get_ticks_msec()-t<4200 and progress()<125:await process_frame
 if progress()>0 and progress()<900:await record("04-mid-feed")
 left_(point,false);await settle(4)
 if not checked(progress()>=125 and progress()<1000 and work().history.is_empty(),"hold advances and release pauses without generating fake cut"):return false
 var stopped:=ledger();var q:=progress()
 await settle(12)
 check(q==progress() and same_json(stopped,disk_state().lapidary),"real cutting checkpoint stable on disk after release")
 await record("04-paused")
 key(KEY_ESCAPE);await settle(5)
 if not checked(farm.load_game(false,false) and same_json(ledger(),stopped),"native slot reload preserves partial cut"):return false
 if not await enter_saw() or not await feed(false):return false
 var w:=work();var h:Dictionary=w.history.back()
 if not checked(w.pieces.size()==2 and w.history.size()==1 and not w.pieces.has(init.selected) and h.parent==init.selected and int(source_id.seed)==int(ledger().specimen.seed),"real cut replaces one seeded rough with exactly two children"):return false
 var left:Dictionary=w.pieces[h.negative];var right:Dictionary=w.pieces[h.positive];var n:=SawReceipt.normal_of(h);var off:=SawReceipt.offset_of(h)
 check(plane_caps(left,n,off-CutKernel.KERF_M*.5)>0 and plane_caps(right,n,off+CutKernel.KERF_M*.5)>0 and left.volume+right.volume<init.active.volume,"positive kerf and real capped meshes on both sides")
 if not before_j7:
  await settle(34)
  var mate:=saw.rig.get_node_or_null("CompanionCut") as MeshInstance3D
  var own:=saw.get("piece") as MeshInstance3D
  check(is_instance_valid(mate) and is_instance_valid(own) and mate.mesh!=null and mate.get_meta("workpiece_id","")!=own.get_meta("workpiece_id","") and w.pieces.has(mate.get_meta("workpiece_id","")) and w.pieces.has(own.get_meta("workpiece_id","")) and mate.position.distance_to(own.position)>.035,"two independently identified retained 3D child meshes separate on physical table")
 await record("05-after-cut")
 var cut_target:Vector3=Vector3(.22,1.015,.02)+bench.free_saw.position
 await camera_witness("05-close-face",cut_target+Vector3(.12,.22,.47),cut_target,37.)
 if not before_j7 and Array(OS.get_cmdline_user_args()).has("--j7-multi"):
  if not await click_part("PieceNext") or not await click_part("Across"):return false
  var parent_view:=work()
  if not await feed(false):return false
  var multi:=work()
  if not checked(multi.history.size()==2 and multi.pieces.size()==3 and not multi.pieces.has(parent_view.selected),"second physical cross cut on another descendant; three independent pieces"):return false
  var last:Dictionary=multi.history.back();var normal2:=SawReceipt.normal_of(last);var d:=SawReceipt.offset_of(last)
  check(absf(n.dot(normal2))<.99 and plane_caps(multi.pieces[last.negative],normal2,d-CutKernel.KERF_M*.5)>0 and plane_caps(multi.pieces[last.positive],normal2,d+CutKernel.KERF_M*.5)>0,"second plane has a physically different orientation and real caps")
  expected_children=3
  await record("05b-second-cut")
 key(KEY_ESCAPE);await settle(5)
 return true

func finish_it()->bool:
 if not await open_finish():return false
 cert_wallet=farm.coins
 for stage_name:String in ["coarse","fine","polish"]:
  var v0:=finish_view()
  if not checked(v0.stage==stage_name,"actual expected stage "+stage_name):return false
  if before_j7:
   if not await finish_click("Prepare") or not await finish_feed(false,stage_name):return false
  else:
   var action:=stage_name.capitalize()
   var p:=finish_xy(action)
   if not checked(p.is_finite() and bench_finish._target(p)==action,"real selectable stage "+action):return false
   left_(p,true);var t:=Time.get_ticks_msec()
   while finish_view().history.size()==v0.history.size() and Time.get_ticks_msec()-t<5400:await process_frame
   left_(p,false);await settle(6)
  var v1:=finish_view()
  if not checked(v1.history.size()==v0.history.size()+1 and farm.coins==cert_wallet,"one completed "+stage_name+" pass; wallet unchanged"):return false
  check(geometry(v0.active,v1.active) if stage_name=="polish" else v1.active.volume<v0.active.volume,"surface-only polish or physical mass removal for "+stage_name)
  await record("06-"+stage_name)
  if stage_name=="polish":
   var stone:=bench_finish.get("piece") as MeshInstance3D
   var c:Vector3=bench.to_local(stone.to_global(stone.get_aabb().get_center()))
   await camera_witness("06-close-polished",c+Vector3(.15,.20,.46),c,37.)
 if not await finish_click("Inspect"):return false
 var completed:=finish_view()
 if not checked(completed.stage=="complete" and not completed.certificate.is_empty() and farm.coins==cert_wallet,"certified real descendant; no payout for appraisal"):return false
 print("J7_CERTIFICATE ",completed.certificate)
 await record("07-certificate")
 var aim:Vector3=bench.to_local(bench_finish.rig.to_global(bench_finish.Rig.inspect_local(bench_finish.rig)))
 var eye_at:=aim+Vector3(-.115,.23,.44)
 if not checked(bench_finish.get("lamp")==true,"both versions auto-light real engraved certificate"):return false
 await camera_witness("07-close-lit",eye_at,aim,37.)
 if not await finish_click("Lamp"):return false
 if not checked(bench_finish.get("lamp")==false,"identical raking lamp OFF for paired texture witness"):return false
 await camera_witness("07-close-daylight",eye_at,aim,37.)
 key(KEY_ESCAPE);await settle(6)
 return true

func archive_it()->bool:
 var finalized:=finish_view()
 if not await service_access("settlement"):return false
 if not await service_click("Collect") or not await service_click("Confirm",.92):return false
 var a:=farm.lapidary.collection_item(source_id.id) as Dictionary
 if not checked(not a.is_empty() and same_piece_geometry(a.active,finalized.active) and a.specimen.seed==offered.seed and farm.coins==held_wallet-8,"display collection persisted with exactly the same piece and purchase debit"):return false
 if not await leave_service():return false
 var before_load:=ledger()
 if not checked(farm.load_game(false,false) and same_json(before_load,ledger()) and same_json(before_load,disk_state().lapidary),"real save reload keeps receipts and all siblings"):return false
 if not await launch_world():return false
 if not await service_access("archive"):return false
 var loaded:Dictionary=farm.lapidary.collection_item(source_id.id)
 var shown:=station_session.get("workpiece") as MeshInstance3D
 check(loaded.pieces.size()==expected_children and loaded.specimen==a.specimen and same_piece_geometry(loaded.active,finalized.active) and farm.lapidary.collection_view().collectibles.size()==1 and not cloud(shown).is_empty(),"fresh world renders the one certified collectible; both fragments retained")
 await record("08-reload")
 return await leave_service()

func run()->void:
 farm=root.get_node("Farm");var flags:=Array(OS.get_cmdline_user_args());var slot:String=farm.save_dir
 if not farm.test_mode or not slot.is_absolute_path() or slot==OS.get_user_data_dir() or not flags.has("--save-dir="+slot) or not DirAccess.get_files_at(slot).is_empty() or not DirAccess.get_directories_at(slot).is_empty():quit(2);return
 if DisplayServer.get_name()=="headless":quit(3);return
 before_j7=flags.has("--j7-before");audit_size=Vector2i(900,600) if flags.has("--compact") else Vector2i(1280,800)
 prefix="before-" if before_j7 else "after-";pictures=true;private_dir=OS.get_environment("FARM_QA_IMAGE_DIR")
 if not private_dir.is_absolute_path() or not DirAccess.dir_exists_absolute(private_dir):quit(3);return
 preload("res://tests/established_farm.gd").prepare(farm)
 farm.coins=start_coins;farm.muted=true;farm.weather="sun";farm.weather_mode="sun";farm.minute=670.
 root.mode=Window.MODE_WINDOWED;root.size=audit_size
 if not await launch_world():await finish();return
 pre_ledger=outsider_ledger()
 for k in range(1,5):
  if not await paid_next(k):await finish();return
 await camera_witness("00-workshop",Vector3(2.8,2.55,3.8),Vector3(0,.9,-.1),52.,true)
 if not await purchase() or not await saw_it() or not await finish_it() or not await archive_it():await finish();return
 await finish()
