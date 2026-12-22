extends SceneTree
const Portfolio:=preload("res://scripts/lapidary_portfolio.gd")
var farm:Node
var d:RefCounted
var slot:String
var main:String
var total:=0
var failures:=0

func _initialize()->void:
 print("J6_EXCHANGE_LEDGER_PID ",OS.get_process_id())
 create_timer(110.).timeout.connect(func():quit(90))
 call_deferred("run")

func ck(ok:bool,label:String)->bool:
 total+=1
 if not ok:failures+=1;push_error("J6_EXCHANGE_LEDGER_FAIL "+label)
 return ok

func finish()->void:
 print("J6_EXCHANGE_LEDGER_RESULT ",total-failures,"/",total)
 quit(int(failures>0))

func cut(n:Vector3,o:float)->bool:
 return d.saw_prepare(n,o) and d.saw_advance(d.saw_view().draft.token,1000)

func seal()->bool:
 if not cut(Vector3.RIGHT,.04):return false
 var i:=0
 for k in 3:
  var now:Dictionary=d.finish_view()
  if k>0:i=int(now.face)
  if not d.finish_prepare(i) or not d.finish_advance(d.finish_view().draft.token,1000):return false
 return d.finish_certify()

func run()->void:
 farm=root.get_node("Farm")
 slot=farm.save_dir
 if not farm.test_mode or not slot.get_file().begins_with("j6-lapidary-exchange-") or not Array(OS.get_cmdline_user_args()).has("--save-dir="+slot) or not DirAccess.get_files_at(slot).is_empty() or not DirAccess.get_directories_at(slot).is_empty():
  quit(2);return
 main=slot.path_join("farm.json")
 d=farm.lapidary
 farm.set_process(false)
 farm.coins=400
 ck(not d.exchange_view().ready and d.collection_view().collectibles.is_empty(),"empty slot does not manufacture trade/collection")
 if not ck(d.buy("dew") and d.cut("along") and d.appraise() and d.buy("dew") and d.cut("across") and d.appraise(),"two production legacy-style certificates survive J6"):finish();return
 var old_album:Dictionary=d.snapshot().album
 var old_last:Dictionary=d.snapshot().last
 ck(not d.buy("dew") and d.preview_specimen("dew").id=="j1-2","older fixed receipt view retains last known model and blocks filled album")
 var a:Dictionary=d.stock_view("dew")
 var init_cash:int=farm.coins
 var start_bytes:=FileAccess.get_file_as_bytes(main)
 ck(a.can_buy and a.price==8 and a.id=="j1-3" and d.stock_view("dew")==a and FileAccess.get_file_as_bytes(main)==start_bytes,"new exact J6 preview stable and reopens the sold-out older lot without writes")
 ck(not d.buy_preview("dew",a.id,a.seed+1) and not d.buy_preview("dew","j1-2",a.seed) and farm.coins==init_cash and FileAccess.get_file_as_bytes(main)==start_bytes,"wrong seed and stale display issue no charge")
 if not ck(d.buy_preview("dew",a.id,a.seed) and farm.coins==init_cash-a.price and d.snapshot().specimen.id==a.id and d.snapshot().specimen.seed==a.seed,"actual bought stone is identical to inspected seed and charged once"):finish();return
 ck(not d.exchange_view().ready and not d.settle_collect(a.id),"unable to collect unprocessed rock")
 if not ck(seal(),"physical cutter and real finishing ledgers yield certifiable piece"):finish();return
 var first:Dictionary=d.exchange_view()
 var first_shape:Dictionary=d.finish_view()
 if not ck(first.ready and first.can_collect and first.can_sell and first.sibling_count==1 and first.id==a.id and first.piece_id==first_shape.selected and first.credit>first.cost,"deterministic profitable quote for reasonably retained real geometry"):finish();return
 ck(d.exchange_view()==first and first.credit<=first.cost*2 and first.certificate.volume_mm3==roundi(float(first_shape.active.volume)*1.e9),"exact bounded quote from true remaining volume; no reroll")
 var before:=FileAccess.get_file_as_bytes(main)
 var initial:Dictionary=d.snapshot()
 var lock_dir:=slot.path_join("farm.writing")
 DirAccess.make_dir_absolute(lock_dir)
 var writer:=FileAccess.open(lock_dir.path_join("writer"),FileAccess.WRITE)
 writer.store_string("isolated J6 commit lock");writer.close()
 ck(not d.settle_collect(a.id) and not d.settle_sell(a.id,first.credit) and d.snapshot()==initial and FileAccess.get_file_as_bytes(main)==before,"disk failure leaves sealed selected piece, siblings, wallet and archive unchanged")
 DirAccess.remove_absolute(lock_dir.path_join("writer"));DirAccess.remove_absolute(lock_dir)
 var cash_before_collect:int=farm.coins
 if not ck(d.settle_collect(a.id) and farm.coins==cash_before_collect and d.snapshot().phase=="empty" and not d.snapshot().has("saw"),"collect commits once with no credit and frees the workbench"):finish();return
 ck(not d.settle_collect(a.id) and not d.settle_sell(a.id,first.credit),"repeat and opposite settlement cannot claim a collected piece")
 var collected:Dictionary=d.collection_item(a.id)
 ck(collected.disposition=="collect" and collected.active==first_shape.active and collected.pieces==first_shape.pieces and collected.facet==first_shape.facet,"retained exact processed mesh plus genuine offcut for read-only history")
 var b:Dictionary=d.stock_view("dew")
 ck(b.id=="j1-4" and b.seed!=a.seed and not d.buy_preview("dew",a.id,a.seed),"global monotonic identity survives collect and prevents old intake")
 if not ck(d.buy_preview("dew",b.id,b.seed) and seal(),"second independent stone completes on same released bench"):finish();return
 var second:Dictionary=d.exchange_view()
 var second_shape:Dictionary=d.finish_view()
 var sale_bytes:=FileAccess.get_file_as_bytes(main)
 var sale_cash:int=farm.coins
 ck(not d.settle_sell(a.id,second.credit) and not d.settle_sell(b.id,second.credit+1) and FileAccess.get_file_as_bytes(main)==sale_bytes and farm.coins==sale_cash,"wrong ID or quote amount cannot sell")
 farm.coins=Portfolio.MAX_WALLET
 ck(not d.exchange_view().can_sell and not d.settle_sell(b.id,second.credit) and farm.coins==Portfolio.MAX_WALLET,"wallet limit never hides overrun")
 farm.coins=sale_cash
 if not ck(d.settle_sell(b.id,second.credit) and d.snapshot().phase=="empty" and farm.coins==sale_cash+second.credit,"atomic payout/removal exactly once"):finish();return
 ck(not d.settle_sell(b.id,second.credit) and not d.settle_collect(b.id),"sold can neither payout again nor appear as collection")
 var out:Dictionary=d.collection_view()
 ck(out.collectibles.size()==1 and out.collectibles[0].id==a.id and out.receipts.size()==2 and out.receipts.back().id==b.id and out.receipts.back().credit==second.credit,"receipt order with explicit sale absent from collectible inventory")
 var sold:Dictionary=d.collection_item(b.id)
 ck(sold.disposition=="sell" and sold.pieces==second_shape.pieces and sold.receipt.sibling_count==1 and sold.receipt.cost==b.price,"sold sibling trace and original cost remain exact")
 ck(d.snapshot().album==old_album and d.snapshot().last==old_last and d.workshop_tier()==1,"do not move historical certificates or tier to newer portfolio")
 var final:Dictionary=d.snapshot()
 ck(farm.load_game(false,false) and d.snapshot()==final and d.collection_item(a.id)==collected and d.collection_item(b.id)==sold,"actual saved portfolio reloads signed receipt and exact geometry")
 var tampered:Dictionary=farm.save_snapshot()
 tampered.lapidary.portfolio.records[0].specimen.seed+=1
 ck(not farm._saved_data_valid(tampered),"changing archived seed even at zero credit rejected")
 tampered=farm.save_snapshot()
 tampered.lapidary.portfolio.records[1].credit+=1
 ck(not farm._saved_data_valid(tampered),"changing actual quote credit rejected")
 tampered=farm.save_snapshot()
 tampered.lapidary.portfolio.records[1].disposition="collect"
 ck(not farm._saved_data_valid(tampered),"sold receipt cannot be treated as a paid collectible")
 var detached:Dictionary=d.collection_item(a.id)
 detached.pieces.clear()
 ck(d.collection_item(a.id).pieces.size()==2 and d.stock_view("apricot").id=="j1-5","read-only scene copies cannot alter custody, identity never reissued")
 finish()
