extends "res://tests/lapidary_j4_native_review.gd"
## Focused repeatable J7 pass. Purchase and cut are fixtures through the real ledger;
## only the finish operations, mode switches and reload are under test here.
func _initialize()->void:
 print("J7_FINISH_PID ",OS.get_process_id())
 create_timer(110.).timeout.connect(func():quit(90))
 call_deferred("run")

func finish()->void:
 print("J7_FINISH_RESULT ",checks-failures,"/",checks)
 if is_instance_valid(game):game.queue_free()
 await process_frame;await process_frame
 quit(int(failures>0))

func hold_cap(cap:String,partial:bool=false)->bool:
 var n:int=bench_finish.view.history.size()
 var xy:=finish_xy(cap)
 if not checked(bench_finish._target(xy)==cap,"actual physical cap is the top ray hit: "+cap):return false
 left_(xy,true)
 var start:=Time.get_ticks_msec()
 while Time.get_ticks_msec()-start<7000:
  await process_frame
  if partial and progress_j4()>=250:break
  if bench_finish.view.history.size()>n:break
 left_(xy,false);await settle(3)
 print("J7_FINISH_HOLD ",cap," partial=",partial," wallms=",Time.get_ticks_msec()-start)
 if partial:return checked(progress_j4()>=250 and progress_j4()<1000 and bench_finish.view.history.size()==n,"release preserves a partial receipt")
 return checked(bench_finish.view.history.size()==n+1,"one hold commits just one "+cap+" pass")

func run()->void:
 farm=root.get_node("Farm")
 var slot:String=farm.save_dir
 var tail:=slot.get_file()
 var safe_prefix:=tail.begins_with("j7-finish-") or (tail=="save" and slot.get_base_dir().get_file().begins_with("j7-finish-"))
 if not farm.test_mode or not safe_prefix or not slot.is_absolute_path() or not ("--save-dir="+slot) in OS.get_cmdline_user_args() or not "--j7-light" in OS.get_cmdline_user_args() or not DirAccess.get_files_at(slot).is_empty():quit(2);return
 var args:=Array(OS.get_cmdline_user_args())
 pictures=args.has("--j7-finish-photos");private_dir=OS.get_environment("FARM_QA_IMAGE_DIR")
 if pictures and (DisplayServer.get_name()=="headless" or not private_dir.is_absolute_path() or not DirAccess.dir_exists_absolute(private_dir)):quit(2);return
 preload("res://tests/established_farm.gd").prepare(farm)
 farm.coins=120;farm.muted=true;farm.weather="sun";farm.minute=670.
 var lib:RefCounted=farm.lapidary
 var old:=Array(OS.get_cmdline_user_args()).has("--legacy-fixture")
 var offer:Dictionary=lib.stock_view("dew")
 var bought:bool=lib.buy("dew") if old else lib.buy_preview("dew",offer.id,offer.seed)
 if not checked(bought and lib.saw_prepare(Vector3(.89,.23,-.17).normalized(),.002),"fixture purchases and configures a real oblique cut"):await finish();return
 if not checked(lib.saw_advance(lib.saw_view().draft.token,1000),"fixture cut commits through production transaction"):await finish();return
 var initial:Dictionary=lib.finish_view()
 if not checked(initial.enabled,"fixture has a true cut face"):await finish();return
 root.size=Vector2i(1280,800)
 if not await fresh_world_at_entry():await finish();return
 check(bench_finish.simple_mode and finish_rig.get_meta("controls").size()==7,"only guided physical controls are present")
 key(KEY_F2);await settle(3)
 check(not bench_finish.simple_mode and finish_rig.get_meta("controls").size()==9,"F2 restores all nine advanced controls")
 key(KEY_F2);await settle(3)
 var original:Dictionary=lib.snapshot()
 if not await finish_click("Polish"):await finish();return
 check(original==lib.snapshot(),"out-of-sequence polish never changes a receipt")
 if not await hold_cap("Coarse",true):await finish();return
 await shot("01-coarse-release")
 var snapshot:Dictionary=lib.snapshot()
 key(KEY_ESCAPE);await settle(4)
 if not checked(farm.load_game(false,false) and snapshot==lib.snapshot(),"release, exit and load preserve exact coarse token and progress"):await finish();return
 if not await fresh_world_at_entry():await finish();return
 if not await hold_cap("Coarse") or not await hold_cap("Fine"):await finish();return
 var fine:Dictionary=lib.finish_view()
 check(fine.active.volume<initial.active.volume and fine.active.surfaces.has(1),"coarse and fine remove true volume")
 if not await hold_cap("Polish",true):await finish();return
 await shot("02-partial-polish")
 var model:=lap_piece().mesh as ArrayMesh
 var i:=model.surface_find_by_name("FinishedFacet")
 var mat:ShaderMaterial=model.surface_get_material(i) if i>=0 else null
 check(is_instance_valid(mat) and is_equal_approx(float(mat.get_shader_parameter("finish_progress")),progress_j4()*.001),"partial gloss exactly matches the recorded progress")
 if not await hold_cap("Polish"):await finish();return
 var polished:Dictionary=lib.finish_view()
 check(polished.stage=="inspect" and polished.certificate.is_empty() and geometry(fine.active,polished.active),"polish doesn't invent geometry or a signature")
 check(bench_finish.viewing and bench_finish.lamp,"actual polished piece automatically reaches its inspection lamp")
 await shot("03-polished-presentation")
 if not await finish_click("Inspect"):await finish();return
 var actual:Dictionary=lib.finish_view()
 var taken:Dictionary=bench_finish.observation
 await settle(24);await shot("04-appraisal-in-game")
 if "--j1-perf" in args:await timing("J7-finish-appraised")
 check(not actual.certificate.is_empty() and actual.certificate.mass_mg>0 and actual.certificate.dust_mm3>0 and int(farm.coins)==112,"no profit on certification; mass and waste follow geometry")
 check(taken.swatches.size()==3 and (taken.clarity_index==-1. if old else (taken.clarity_index>=0. and taken.clarity_index<=1.)),"old material uncertainty or versioned native facet clarity; three true color swatches")
 check(taken.get("samples")==24 and taken.face_key==actual.certificate.face_key,"24 samples belong to certified piece face")
 print("J7_FINISH_READ ",taken," mass_mg=",actual.certificate.mass_mg," dust_mm3=",actual.certificate.dust_mm3)
 key(KEY_ESCAPE);await settle(3)
 if not checked(farm.load_game(false,false),"real durable reload"):await finish();return
 if not await fresh_world_at_entry():await finish();return
 check(actual.certificate==lib.finish_view().certificate and taken==bench_finish.observation,"fresh world re-derives the same facet swatch, clarity and signed metrics")
 await finish()
