extends SceneTree
const Rules:=preload("res://scripts/lapidary_domain.gd")
const Log:=preload("res://scripts/lapidary_saw_receipt.gd")
var farm:Node
var d:RefCounted
var slot:String
var main:String
var total:=0
var failures:=0

func _initialize()->void:
 print("J3_LEDGER_PID ",OS.get_process_id())
 create_timer(90.).timeout.connect(func():quit(90))
 call_deferred("run")

func ck(ok:bool,label:String)->bool:
 total+=1
 if not ok:failures+=1;push_error("J3_LEDGER_FAIL "+label)
 return ok

func finish()->void:
 print("J3_LEDGER_RESULT ",total-failures,"/",total)
 quit(int(failures>0))

func extent_mid(piece:Dictionary,normal:Vector3)->float:
 var a:=INF
 var b:=-INF
 for v:Vector3 in piece.vertices:
  var q:=normal.dot(v)
  a=minf(a,q);b=maxf(b,q)
 return (a+b)*.5

func volume(pieces:Dictionary)->float:
 var sum:=0.
 for piece:Dictionary in pieces.values():sum+=float(piece.volume)
 return sum

func store_bytes(path:String,raw:PackedByteArray)->void:
 var file:=FileAccess.open(path,FileAccess.WRITE)
 file.store_buffer(raw)
 file.close()

func run()->void:
 farm=root.get_node("Farm")
 slot=farm.save_dir
 if not farm.test_mode or not slot.get_file().begins_with("j3-lapidary-ledger-") or not Array(OS.get_cmdline_user_args()).has("--save-dir="+slot) or not DirAccess.get_files_at(slot).is_empty() or not DirAccess.get_directories_at(slot).is_empty():
  quit(2)
  return
 main=slot.path_join("farm.json")
 d=farm.lapidary
 farm.set_process(false)
 farm.coins=140
 ck(not d.saw_view().enabled and not d.saw_prepare(Vector3.RIGHT,0.),"unowned material cannot open a new ledger")
 if not ck(d.buy("dew") and farm.coins==132,"single owned stock purchase"):finish();return
 var bought:Dictionary=d.snapshot()
 var start_bytes:=FileAccess.get_file_as_bytes(main)
 var original:Dictionary=d.saw_view()
 if not ck(original.enabled and original.selected=="root" and original.pieces.size()==1 and not bought.has("saw"),"initial view derives a workpiece without writing"):finish();return
 ck(not d.saw_prepare(Vector3.RIGHT,.289) and FileAccess.get_file_as_bytes(main)==start_bytes,"a plane missing the stone cannot write")
 if not ck(d.saw_prepare(Vector3.RIGHT,0.),"first measured plane commits"):finish();return
 var stale:int=d.saw_view().draft.token
 ck(d.saw_cancel(stale) and not d.saw_advance(stale,1000),"zero-depth fixture can cancel without using its token again")
 if not ck(d.saw_prepare(Vector3.RIGHT,0.),"same geometry with a fresh token"):finish();return
 var token:int=d.saw_view().draft.token
 ck(token>stale and not d.saw_advance(stale,1000),"stale plane token cannot advance the new receipt")
 ck(d.saw_advance(token,375),"pausing before separation records 375/1000 travel")
 var partial:Dictionary=d.snapshot()
 var partial_bytes:=FileAccess.get_file_as_bytes(main)
 ck(not d.saw_prepare(Vector3.UP,.04) and not d.saw_cancel(token) and not d.cut("along") and not d.appraise(),"existing kerf prevents plane replacement, cancellation and fixed-cut bypass")
 ck(not d.saw_advance(token,374) and FileAccess.get_file_as_bytes(main)==partial_bytes,"progress cannot go backwards")
 ck(farm.load_game(false,false) and d.snapshot()==partial and d.saw_view().draft.progress_q==375 and d.saw_view().pieces==original.pieces,"real JSON reload canonicalizes partial geometry and token")
 var lock_dir:=slot.path_join("farm.writing")
 DirAccess.make_dir_absolute(lock_dir)
 var lock_writer:=FileAccess.open(lock_dir.path_join("writer"),FileAccess.WRITE)
 lock_writer.store_string("j3 isolated obstruction");lock_writer.close()
 ck(not d.saw_advance(token,1000) and d.snapshot()==partial and FileAccess.get_file_as_bytes(main)==partial_bytes and farm.coins==132,"disk lock publishes no new progress, stock or charge")
 DirAccess.remove_absolute(lock_dir.path_join("writer"));DirAccess.remove_absolute(lock_dir)
 if not ck(d.saw_advance(token,1000),"after lock clears the same cut completes exactly once"):finish();return
 var one:Dictionary=d.saw_view()
 ck(one.pieces.size()==2 and one.history.size()==1 and volume(one.pieces)<volume(original.pieces),"one kerf yields two remaining pieces with lost material")
 ck(not d.saw_advance(token,1000),"duplicate completion cannot append/replay a second split")
 if not ck(d.saw_select(one.history[0].positive),"select actual offcut as a new parent"):finish();return
 var normals:=[Vector3.BACK,Vector3(.3,1.,.5).normalized()]
 for n:Vector3 in normals:
  var before:Dictionary=d.saw_view()
  if not ck(d.saw_prepare(n,extent_mid(before.active,n)),"valid reoriented plane on selected mesh"):finish();return
  var next_token:int=d.saw_view().draft.token
  if not ck(d.saw_advance(next_token,1000),"additional child cut commits"):finish();return
  var after:Dictionary=d.saw_view()
  ck(after.history.back().parent==before.selected and not after.pieces.has(before.selected) and after.pieces.size()==before.pieces.size()+1 and volume(after.pieces)<volume(before.pieces),"history consumes only the chosen parent and preserves other offcuts")
 var done:Dictionary=d.saw_view()
 var raw:Dictionary=d.snapshot()
 ck(done.history.size()==3 and done.pieces.size()==4 and farm.coins==132,"recursive cuts have no extra costs, payouts, or rerolls")
 ck(farm.load_game(false,false) and d.snapshot()==raw and d.saw_view().pieces==done.pieces,"real save/load restores every triangle and exact selected branch")
 var bad:Dictionary=farm.save_snapshot()
 bad.lapidary.saw.history[1].parent="root"
 ck(not farm._saved_data_valid(bad),"reject impossible chronology")
 bad=farm.save_snapshot()
 bad.lapidary.saw.history[1].normal_q=[1.,0.,0.]
 ck(not farm._saved_data_valid(bad),"reject malformed quantized normal")
 bad=farm.save_snapshot()
 bad.lapidary.saw.selected="ghost"
 ck(not farm._saved_data_valid(bad),"reject unknown active piece")
 var altered:=done
 altered.pieces[done.selected].indices.clear()
 ck(not d.saw_view().active.indices.is_empty(),"external previews cannot mutate replay cache or saved geometry")
 # Corrupt only the new feature inside otherwise valid test farm slots.
 # The ordinary rotating store must restore a valid backup without clearing
 # wallet, farm or the full source file. If both break, it must only read.
 var backup:=slot.path_join("farm.backup.json")
 var good_main:=FileAccess.get_file_as_bytes(main)
 var good_backup:=FileAccess.get_file_as_bytes(backup)
 var malformed:=JSON.stringify(bad).to_utf8_buffer()
 ck((JSON.parse_string(good_main.get_string_from_utf8()) as Dictionary).coins==132 and done.limit==6 and done.remaining==3,"user-facing cap matches real remaining saw capacity")
 store_bytes(main,malformed)
 ck(farm.load_game(false,true) and farm._save_slot.status==farm.SaveSlot.Status.RECOVERED and farm.coins==132 and d.saw_view().history.size()==2,"one corrupt record falls back to prior valid full farm and earlier saw revision")
 ck(FileAccess.get_file_as_bytes(main)==malformed and FileAccess.get_file_as_bytes(backup)==good_backup,"fallback read does not overwrite historic inputs")
 store_bytes(backup,malformed)
 ck(not farm.load_game(false,true) and farm.save_blocked() and not farm.save_game() and FileAccess.get_file_as_bytes(main)==malformed and FileAccess.get_file_as_bytes(backup)==malformed,"both corrupt inputs keep the full farm protected, no empty farm write")
 store_bytes(main,good_main)
 store_bytes(backup,good_backup)
 ck(farm.load_game(false,false) and d.snapshot()==raw,"restoring the real test fixture fully returns the final saw state")
 farm.new_farm(false);farm.coins=140
 ck(d.buy("apricot") and d.saw_prepare(Vector3.BACK,0.),"fresh independent test stone can prepare a new draft")
 ck(d.saw_cancel(d.saw_view().draft.token) and d.cut("along") and d.appraise(),"zero travel cancel returns to the previously supported path")
 finish()
