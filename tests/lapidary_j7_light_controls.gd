extends "res://tests/lapidary_j6_native_review.gd"
## No GPU or debug window needed. Real Main, Farm persistence and station input;
## visual quality is a separate native capture, not inferred from these checks.
func _initialize()->void:
 print("J7_CONTROLS_PID ",OS.get_process_id())
 create_timer(150.).timeout.connect(func():quit(90))
 call_deferred("run")

func done()->void:
 print("RESULT J7_CONTROLS ",checks-failures,"/",checks)
 if is_instance_valid(game):game.queue_free()
 await process_frame;await process_frame
 quit(int(failures>0))

func run()->void:
 farm=root.get_node("Farm")
 var slot:String=farm.save_dir
 var flags:=Array(OS.get_cmdline_user_args())
 if not farm.test_mode or not flags.has("--j7-light") or not flags.has("--save-dir="+slot) or not slot.is_absolute_path() or slot==OS.get_user_data_dir() or not DirAccess.get_files_at(slot).is_empty() or not DirAccess.get_directories_at(slot).is_empty():quit(2);return
 preload("res://tests/established_farm.gd").prepare(farm)
 farm.coins=240;farm.muted=true;farm.weather="sun";farm.weather_mode="sun";farm.minute=670.
 if not await launch_world():await done();return
 if not await service_access("intake"):await done();return
 var ins:=station_session
 var src:Dictionary=ins.preview_view()
 if not checked(src.can_buy and ins.lifted and not ins.advanced_mode,"E enters lifted default simple station"):await done();return
 var old_cash:int=farm.coins
 var original:=ledger()
 key(KEY_F);await settle(2);check(ins.side_light.visible,"raw F turns actual lamp on")
 key(KEY_E);await settle(2);check(not ins.lifted,"raw E puts the stone down")
 key(KEY_E);await settle(2);check(ins.lifted,"raw E picks it back up")
 var drift:=src.duplicate(true);drift.price+=1;ins._purchase(drift)
 check(farm.coins==old_cash and ledger()==original and ins.is_open(),"stale displayed price fails closed")
 if not await service_click("Confirm",.02):await done();return
 if not checked(not ins.is_open() and farm.coins==old_cash-src.price and ledger().specimen.id==src.id,"one physical click buys exact unmodified identity and price"):await done();return
 ins._purchase(src)
 check(farm.coins==old_cash-src.price,"second delivery after close cannot buy")
 if not await enter_saw():await done();return
 if not checked(not saw.advanced_mode,"saw enters default light mode"):await done();return
 if not await click_part("Along"):await done();return
 var along:Vector3=saw._plane_normal()
 if not await click_part("Across"):await done();return
 var cross_dir:Vector3=saw._plane_normal()
 check(absf(cross_dir.dot(along))<.02,"across and along select perpendicular production planes")
 var push:=control_xy("Feed")
 left_(push,true);var deadline:=Time.get_ticks_msec()+5500
 var contact:=false
 while Time.get_ticks_msec()<deadline and work().history.is_empty():
  await process_frame
  if saw.wet_fx.visible and progress()>=125:
   contact=true;break
 left_(push,false);await settle(4)
 check(contact and not saw.wet_fx.visible,"contact-bound coolant and grit disappear immediately on release")
 if not checked(progress()>0 and progress()<1000 and work().history.is_empty(),"real stroke stopped before separation"):await done();return
 var progress_before:=progress()
 var stopped:=ledger()
 key(KEY_1);await settle(3)
 check(progress()==progress_before and ledger()==stopped,"cannot alter in-progress plane")
 key(KEY_F2);await settle(3)
 check(saw.advanced_mode and progress()==progress_before,"switch to manual keeps clamp and checkpoint")
 key(KEY_ESCAPE);await settle(4)
 if not checked(farm.load_game(false,false) and same_json(stopped,ledger()),"load restores honest partial geometry receipt"):await done();return
 if not await enter_saw() or not await feed(false):await done();return
 await create_timer(.52).timeout
 var first:=work()
 var mate:=saw.rig.get_node_or_null("CompanionCut") as MeshInstance3D
 var h:Dictionary=first.history.back()
 var mate_id:String=h.positive if first.selected==h.negative else h.negative
 check(is_instance_valid(mate) and mate.get_meta("workpiece_id","")==mate_id and mate.mesh.get_surface_count()>=2,"second real split piece appears in world with actual sawn face")
 if is_instance_valid(mate):
  var a:PackedVector3Array=first.active.vertices;var b:PackedVector3Array=first.pieces[mate_id].vertices
  var left:=-INF;var right:=INF
  for v in a:left=maxf(left,(saw.piece.transform*v).x)
  for v in b:right=minf(right,(mate.transform*v).x)
  check(right-left>.016,"two displayed children separate continuously with a real gap")
 check(first.pieces.size()==2 and first.draft.is_empty(),"first resumed stroke yields two true children")
 if not await click_part("Recommend") or not await feed(false):await done();return
 var two:=work()
 check(two.pieces.size()==3 and two.history.size()==2,"second guided cut physically splits a retained child")
 key(KEY_ESCAPE);await settle(3)
 check(farm.load_game(false,false) and farm.lapidary.saw_view().pieces.size()==3,"three-geometry result survives genuine save reload")
 await done()
