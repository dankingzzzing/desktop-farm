extends SceneTree
const Finish:=preload("res://scripts/lapidary_finish_receipt.gd")
var farm:Node
var d:RefCounted
var slot:String
var main:String
var total:=0
var failures:=0

func _initialize()->void:
 print("J4_FINISH_LEDGER_PID ",OS.get_process_id())
 create_timer(95.).timeout.connect(func():quit(90))
 call_deferred("run")

func ck(ok:bool,label:String)->bool:
 total+=1
 if not ok:failures+=1;push_error("J4_FINISH_LEDGER_FAIL "+label)
 return ok

func finish()->void:
 print("J4_FINISH_LEDGER_RESULT ",total-failures,"/",total)
 quit(int(failures>0))

func cut(n:Vector3,o:float)->bool:
 return d.saw_prepare(n,o) and d.saw_advance(d.saw_view().draft.token,1000)

func same_other_pieces(a:Dictionary,b:Dictionary,selected:String)->bool:
 if a.size()!=b.size():return false
 for id in a:
  if id!=selected and b.get(id,{})!=a[id]:return false
 return true

func store_bytes(path:String,raw:PackedByteArray)->void:
 var file:=FileAccess.open(path,FileAccess.WRITE)
 file.store_buffer(raw)
 file.close()

func run()->void:
 farm=root.get_node("Farm")
 slot=farm.save_dir
 if not farm.test_mode or not slot.get_file().begins_with("j4-lapidary-finish-") or not Array(OS.get_cmdline_user_args()).has("--save-dir="+slot) or not DirAccess.get_files_at(slot).is_empty() or not DirAccess.get_directories_at(slot).is_empty():
  quit(2)
  return
 main=slot.path_join("farm.json")
 d=farm.lapidary
 farm.set_process(false)
 farm.coins=140
 ck(not d.finish_view().enabled and not d.finish_prepare() and not d.finish_certify(),"no ownership cannot open finishing")
 if not ck(d.buy("dew") and farm.coins==132 and not d.finish_view().enabled,"purchase once; rough stone is not a sawn piece"):finish();return
 if not ck(cut(Vector3.RIGHT,0.) and cut(Vector3.BACK,.009),"two production cuts yield a real piece with two sawn faces"):finish();return
 var initial:Dictionary=d.finish_view()
 if not ck(initial.enabled and initial.stage=="coarse" and initial.faces.size()>=2 and initial.pieces.size()==3 and initial.certificate.is_empty(),"three workpieces, two genuine targets, no fake certificate"):finish();return
 var k:int=0 if initial.faces[0].area_m2>=initial.faces[1].area_m2 else 1
 var old_saw:Dictionary=d.snapshot().saw
 var stock:Dictionary=initial.active
 var sibling:String=""
 for id:String in initial.pieces:
  if id!=initial.selected:sibling=id;break
 var prior_save:=FileAccess.get_file_as_bytes(main)
 ck(not d.finish_prepare(98) and FileAccess.get_file_as_bytes(main)==prior_save,"unknown face cannot write")
 if not ck(d.finish_prepare(k),"durably prepare first genuine cut-face"):finish();return
 var stale:int=d.finish_view().draft.token
 var original_selected:String=initial.selected
 ck(d.finish_cancel(stale) and not d.finish_view().locked and farm.load_game(false,false) and not d.finish_view().locked,"cancel at zero truly unlocks, and remains unlocked after durable reload")
 if not ck(d.saw_select(sibling),"can select another leaf after cancellation"):finish();return
 var leaf:Dictionary=d.saw_view().active
 var lo:=INF
 var hi:=-INF
 for v:Vector3 in leaf.vertices:
  lo=minf(lo,v.y);hi=maxf(hi,v.y)
 if not ck(cut(Vector3.UP,(lo+hi)*.5) and d.saw_view().pieces.size()==4 and d.saw_select(original_selected),"can recut an unprocessed sibling and restore original selection"):finish();return
 initial=d.finish_view()
 old_saw=d.snapshot().saw
 if not ck(not initial.locked and d.finish_prepare(k) and not d.finish_advance(stale,1000),"inactive tombstone follows selection and refuses the older token for the same leaf"):finish();return
 var token:int=d.finish_view().draft.token
 ck(not d.saw_select(sibling) and not d.saw_prepare(Vector3.UP,0.) and not d.cut("along"),"finish lock prevents overwriting J3 geometry or switching sibling")
 ck(d.finish_advance(token,417),"coarse 417/1000 is durably checkpointed")
 var partial:Dictionary=d.snapshot()
 var partial_bytes:=FileAccess.get_file_as_bytes(main)
 ck(not d.finish_cancel(token) and not d.finish_prepare(k) and d.finish_view().active==stock,"interruption keeps actual first face locked and preserves raw mesh")
 ck(farm.load_game(false,false) and d.snapshot()==partial and d.finish_view().draft.progress_q==417 and d.finish_view().active==stock,"actual JSON reload preserves attached face and exact partial travel")
 var lock_dir:=slot.path_join("farm.writing")
 DirAccess.make_dir_absolute(lock_dir)
 var lock_writer:=FileAccess.open(lock_dir.path_join("writer"),FileAccess.WRITE)
 lock_writer.store_string("isolated J4 save obstruction");lock_writer.close()
 ck(not d.finish_advance(token,1000) and d.snapshot()==partial and FileAccess.get_file_as_bytes(main)==partial_bytes and d.finish_view().active==stock,"failed durable write cannot create dust or change geometry")
 DirAccess.remove_absolute(lock_dir.path_join("writer"));DirAccess.remove_absolute(lock_dir)
 if not ck(d.finish_advance(token,1000) and not d.finish_advance(token,1000),"retry settles coarse exactly once"):finish();return
 var coarse:Dictionary=d.finish_view()
 ck(coarse.stage=="fine" and coarse.facet.stage==1 and coarse.active.volume<stock.volume and coarse.dust_m3>0.,"coarse removed real mesh and dust")
 ck(absf(float(initial.faces[k].offset_m)-float(coarse.facet.offset_m)-.002)<.00003 and coarse.facet.normal.dot(initial.faces[k].normal)>.9999,"coarse follows exactly the selected sawn plane inward by 2mm")
 ck(same_other_pieces(initial.pieces,coarse.pieces,initial.selected) and d.snapshot().saw==old_saw,"other pieces and J3 logs remain unchanged")
 var wrong:=0 if coarse.face!=0 else 1
 ck(not d.finish_prepare(wrong),"cannot switch faces between coarse and fine")
 var post_coarse_raw:Dictionary=d.snapshot()
 ck(farm.load_game(false,false) and d.snapshot()==post_coarse_raw and d.finish_view().active==coarse.active,"coarse geometry itself survives load")
 if not ck(d.finish_prepare(coarse.face),"same descendant face can start fine phase"):finish();return
 var fine_token:int=d.finish_view().draft.token
 if not ck(d.finish_advance(fine_token,1000),"fine completes"):finish();return
 var fine:Dictionary=d.finish_view()
 ck(fine.stage=="polish" and fine.facet.stage==2 and fine.active.volume<coarse.active.volume and fine.dust_m3>coarse.dust_m3,"fine removes additional stone and dust")
 ck(absf(float(coarse.facet.offset_m)-float(fine.facet.offset_m)-.0005)<.00003 and same_other_pieces(fine.pieces,initial.pieces,initial.selected),"0.5mm fine pass preserves siblings")
 ck(not d.finish_certify(),"cannot certify before polishing")
 var pre_polish:Dictionary=d.snapshot()
 ck(farm.load_game(false,false) and d.snapshot()==pre_polish and d.finish_view().active==fine.active,"fine output can be resumed in new session")
 if not ck(d.finish_prepare(fine.face) and d.finish_advance(d.finish_view().draft.token,1000),"complete polish"):finish();return
 var polished:Dictionary=d.finish_view()
 ck(polished.stage=="inspect" and polished.facet.stage==3 and polished.active==fine.active and polished.dust_m3==fine.dust_m3,"polish only changes visual completion: exact same triangle arrays, volume and dust")
 if not ck(d.finish_certify() and not d.finish_certify(),"certification commits exactly once"):finish();return
 var final:Dictionary=d.finish_view()
 var sealed:Dictionary=d.snapshot()
 ck(final.stage=="complete" and final.certificate.piece_id==initial.selected and final.certificate.volume_mm3==roundi(float(final.active.volume)*1.e9),"certificate uses actual derived volume and ID")
 ck(final.certificate.mass_mg==roundi(float(final.active.volume)*float(final.certificate.density_kg_m3)*1.e6) and final.certificate.dust_mm3>0 and not final.certificate.has("price") and farm.coins==132,"fictional density-derived mass, no manufactured monetary estimate or payout")
 ck(farm.load_game(false,false) and d.snapshot()==sealed and d.finish_view().certificate==final.certificate and d.finish_view().pieces==final.pieces,"final certificate and full geometry survive exact reload")
 var tampered:Dictionary=farm.save_snapshot()
 tampered.lapidary.finish.history[1].face_key=initial.faces[1-k].key
 ck(not farm._saved_data_valid(tampered),"malformed face chronology cannot write over valid farm")
 var valid_bytes:=FileAccess.get_file_as_bytes(main)
 var mismatch:=JSON.stringify(tampered).to_utf8_buffer()
 store_bytes(main,mismatch)
 ck(farm.load_game(false,true) and farm._save_slot.status==farm.SaveSlot.Status.RECOVERED and farm.coins==132 and d.finish_view().active==polished.active and not d.snapshot().finish.certified,"isolated corrupt primary recovers full earlier farm, not a different stone")
 ck(FileAccess.get_file_as_bytes(main)==mismatch,"checking bad input does not overwrite the original")
 store_bytes(main,valid_bytes)
 ck(farm.load_game(false,false) and d.snapshot()==sealed,"restore test fixture preserves final certificate")
 finish()
