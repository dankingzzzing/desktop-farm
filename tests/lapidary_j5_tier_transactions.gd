extends SceneTree
const Tiers:=preload("res://scripts/lapidary_workshop_tier.gd")
var farm:Node
var d:RefCounted
var slot:String
var main:String
var total:=0
var failures:=0

func _initialize()->void:
 print("J5_TIER_LEDGER_PID ",OS.get_process_id())
 create_timer(105.).timeout.connect(func():quit(90))
 call_deferred("run")

func ck(ok:bool,label:String)->bool:
 total+=1
 if not ok:failures+=1;push_error("J5_TIER_LEDGER_FAIL "+label)
 return ok

func finish()->void:
 print("J5_TIER_LEDGER_RESULT ",total-failures,"/",total)
 quit(int(failures>0))

func strip_tier(s:Dictionary)->Dictionary:
 var out:=s.duplicate(true)
 out.erase("workshop")
 return out

func store_bytes(path:String,raw:PackedByteArray)->void:
 var file:=FileAccess.open(path,FileAccess.WRITE)
 file.store_buffer(raw)
 file.close()

func run()->void:
 farm=root.get_node("Farm")
 slot=farm.save_dir
 if not farm.test_mode or not slot.get_file().begins_with("j5-lapidary-tier-") or not Array(OS.get_cmdline_user_args()).has("--save-dir="+slot) or not DirAccess.get_files_at(slot).is_empty() or not DirAccess.get_directories_at(slot).is_empty():
  quit(2);return
 main=slot.path_join("farm.json")
 d=farm.lapidary
 farm.set_process(false)
 if not ck(d.workshop_tier()==1 and d.snapshot().workshop=={"version":1,"tier":1} and farm.coins==100,"truly empty slot bootstraps I without payment"):finish();return
 ck(farm.save_game() and farm.load_game(false,false) and d.workshop_tier()==1,"actual new Tier I file roundtrip")
 farm.coins=800
 if not ck(d.buy("dew") and d.saw_prepare(Vector3.RIGHT,0.) and d.saw_advance(d.saw_view().draft.token,1000),"all saw functions available at I"):finish();return
 if not ck(d.finish_prepare(0) and d.finish_advance(d.finish_view().draft.token,320),"all needed finishing tools available at I"):finish();return
 var partial:Dictionary=strip_tier(d.snapshot())
 var exact_shape:Dictionary=d.finish_view().active
 var saved_token:int=d.finish_view().draft.token
 var start_cash:int=farm.coins
 var start_bytes:=FileAccess.get_file_as_bytes(main)
 farm.paused=true
 ck(not d.workshop_upgrades().can_upgrade and not d.workshop_upgrade(1) and FileAccess.get_file_as_bytes(main)==start_bytes,"paused farm does not pay or write")
 farm.paused=false
 farm.coins=44
 ck(d.workshop_upgrades().price==45 and not d.workshop_upgrades().can_upgrade and not d.workshop_upgrade(1) and farm.coins==44 and FileAccess.get_file_as_bytes(main)==start_bytes,"insufficient funds prevent debit and write")
 farm.coins=start_cash
 var lock_dir:=slot.path_join("farm.writing")
 DirAccess.make_dir_absolute(lock_dir)
 var lock_writer:=FileAccess.open(lock_dir.path_join("writer"),FileAccess.WRITE)
 lock_writer.store_string("isolated J5 write obstruction");lock_writer.close()
 ck(not d.workshop_upgrade(1) and d.workshop_tier()==1 and farm.coins==start_cash and FileAccess.get_file_as_bytes(main)==start_bytes,"failed atomic upgrade leaves tier, coins and disk unchanged")
 DirAccess.remove_absolute(lock_dir.path_join("writer"));DirAccess.remove_absolute(lock_dir)
 var prices:=[45,90,180,300]
 for index in prices.size():
  var now:=index+1
  var view:Dictionary=d.workshop_upgrades()
  var before_coins:int=farm.coins
  var before_tools:Dictionary=d.workshop_tool_profile()
  if not ck(view.can_upgrade and view.tier==now and view.next_tier==now+1 and view.price==prices[index] and view.profile==before_tools and d.workshop_upgrade(now),"physical quote transitions exactly one tier"):finish();return
  var after:Dictionary=d.workshop_tool_profile()
  ck(after.cut_checkpoint_s<before_tools.cut_checkpoint_s and after.finish_checkpoint_s<before_tools.finish_checkpoint_s and after.cut_tool!=before_tools.cut_tool and after.finish_tool!=before_tools.finish_tool,"upgraded tools measurably faster and named distinct")
  ck(d.workshop_tier()==now+1 and farm.coins==before_coins-int(prices[index]) and strip_tier(d.snapshot())==partial and d.finish_view().active==exact_shape,"single coin debit with identical workpieces and checkpoint")
  var after_bytes:=FileAccess.get_file_as_bytes(main)
  ck(not d.workshop_upgrade(now) and FileAccess.get_file_as_bytes(main)==after_bytes,"stale expected tier cannot repurchase or double debit")
  var exact:Dictionary=d.snapshot()
  ck(farm.load_game(false,false) and d.snapshot()==exact and d.workshop_tool_profile()==after,"actual upgrade and partial progress reload without drift")
 var max_view:Dictionary=d.workshop_upgrades()
 ck(max_view.tier==5 and max_view.next_tier==5 and max_view.price==0 and not max_view.can_upgrade and not d.workshop_upgrade(5),"no upgrade or hidden money beyond V")
 ck(d.finish_view().draft.token==saved_token and d.finish_view().draft.progress_q==320 and d.finish_advance(saved_token,1000) and d.finish_view().dust_m3>0. and farm.coins==start_cash-615,"finish resumes unchanged after upgrading with no extra fee")
 var legacy:Dictionary=farm.save_snapshot()
 legacy.lapidary.erase("workshop")
 var protected_balance:int=farm.coins
 ck(farm._saved_data_valid(legacy) and not legacy.lapidary.has("workshop"),"validator accepts absence on legacy data")
 var bytes:=JSON.stringify(legacy).to_utf8_buffer()
 store_bytes(main,bytes)
 ck(farm.load_game(false,false) and d.workshop_tier()==3 and farm.coins==protected_balance and not d.snapshot().has("workshop") and FileAccess.get_file_as_bytes(main)==bytes,"existing phase without tier keeps III without reconstructing or charging")
 var old_tools:Dictionary=d.workshop_tool_profile()
 ck(is_equal_approx(old_tools.cut_checkpoint_s,.22) and is_equal_approx(old_tools.finish_checkpoint_s,.24),"legacy III retains exact J3/J4 hold timing")
 var invalid:Dictionary=farm.save_snapshot()
 invalid.lapidary["workshop"]={"version":1,"tier":3.25}
 ck(not farm._saved_data_valid(invalid),"fractional tier rejected")
 invalid.lapidary.workshop.tier=6
 ck(not farm._saved_data_valid(invalid),"unknown tier rejected")
 invalid.lapidary.workshop.tier=3
 invalid.lapidary.workshop.version=99
 ck(not farm._saved_data_valid(invalid),"future unknown tier schema rejected, not guessed")
 var backup:=slot.path_join("farm.backup.json")
 var good_backup:=FileAccess.get_file_as_bytes(backup)
 var malformed:=JSON.stringify(invalid).to_utf8_buffer()
 store_bytes(main,malformed);store_bytes(backup,malformed)
 ck(not farm.load_game(false,true) and farm.save_blocked(),"both malformed slots become protected")
 farm.new_farm(false,farm._save_slot.status==farm.SaveSlot.Status.EMPTY)
 ck(d.workshop_tier()==3 and farm.save_blocked() and not farm.save_game() and FileAccess.get_file_as_bytes(main)==malformed and FileAccess.get_file_as_bytes(backup)==malformed,"startup protection never mistakes damaged preexisting slot for new Tier I")
 store_bytes(main,bytes);store_bytes(backup,good_backup)
 ck(farm.load_game(false,false) and d.workshop_tier()==3 and farm.coins==protected_balance,"fully recover isolated legacy fixture")
 finish()
