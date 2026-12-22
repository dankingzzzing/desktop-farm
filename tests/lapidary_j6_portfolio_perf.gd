extends SceneTree
## Real geometry load fixture: 36 independently seeded stones, each with 6 cuts
## and 3 finished stages. Wall times are informational, not absolute assertions.
const Cut=preload("res://scripts/lapidary_free_cut.gd")
const Saw=preload("res://scripts/lapidary_saw_receipt.gd")
const Finish=preload("res://scripts/lapidary_finish_receipt.gd")
const Portfolio=preload("res://scripts/lapidary_portfolio.gd")
var failures:=0
var checks:=0

func _initialize()->void:
 print("J6_PORTFOLIO_PERF_PID ",OS.get_process_id())
 create_timer(200.).timeout.connect(func():quit(90))
 call_deferred("run")

func ck(ok:bool,detail:String)->bool:
 checks+=1
 if not ok:failures+=1;push_error("J6_PORTFOLIO_PERF_FAIL "+detail)
 return ok

func row(index:int)->Dictionary:
 var id:="j1-%d"%index
 var lot:String=["dew","apricot","violet"][(index-1)%3]
 var seed:=Portfolio.seed_for(index,lot)
 var root_piece:=Cut.root(seed,lot)
 var piece:=root_piece
 var parent:=Saw.ROOT_ID
 var events:Array[Dictionary]=[]
 for n:Vector3 in [Vector3.RIGHT,Vector3.LEFT,Vector3.BACK,Vector3.FORWARD,Vector3.UP,Vector3.DOWN]:
  var lo:=INF
  var hi:=-INF
  for vertex:Vector3 in piece.vertices:
   lo=minf(lo,n.dot(vertex));hi=maxf(hi,n.dot(vertex))
  var cut:Dictionary={}
  var receipt:Dictionary={}
  for ratio:float in [.72,.78,.84,.67]:
   receipt=Saw.plane(n,lerpf(lo,hi,ratio))
   cut=Cut.split(piece,Saw.normal_of(receipt),Saw.offset_of(receipt))
   if not cut.is_empty():break
  if cut.is_empty():return {}
  var token:=Saw.token_base(id)+events.size()+1
  receipt.merge({"token":token,"parent":parent,"negative":Saw.negative_id(token),"positive":Saw.positive_id(token)})
  piece=cut.negative
  parent=receipt.negative
  events.append(receipt)
 var saw:={"version":1,"stroke_seq":events.size(),"selected":parent,"history":events,"draft":{}}
 var finishing:Dictionary={}
 var result:Dictionary={}
 for face:Dictionary in Finish.Geom.faces(piece):
  var current:=piece
  var locked:=face
  var stages:Array[Dictionary]=[]
  for i in Finish.STAGES.size():
   var depth:int=Finish.DEPTH_UM[i]
   stages.append({"token":Finish.token_base(id,parent)+i+1,"stage":i,"face_key":locked.key,"depth_um":depth})
   if depth>0:
    var next:=Finish.Geom.trim(current,locked.normal,float(locked.offset_m),float(depth)/1.e6)
    if next.is_empty():break
    current=next.piece
    locked=next.face
  if stages.size()!=3:continue
  finishing={"version":1,"piece_id":parent,"seq":3,"certified":true,"history":stages,"draft":{}}
  result=current
  break
 if finishing.is_empty():return {}
 var keep:=index<=Portfolio.COLLECTION_LIMIT
 return {"id":id,"disposition":"collect" if keep else "sell",
  "credit":0 if keep else Portfolio.price(lot,float(result.volume),float(root_piece.volume),3),
  "cost":int(Portfolio.V1_COST[lot]),"lot":lot,"specimen":{"id":id,"seed":seed,"version":1},
  "saw":saw,"finish":finishing}

func run()->void:
 var farm:Node=root.get_node("Farm")
 if not farm.test_mode or not str(farm.save_dir).get_file().begins_with("j6-lapidary-perf-") or not DirAccess.get_files_at(farm.save_dir).is_empty():
  quit(2);return
 farm.set_process(false)
 var full:=Portfolio.empty()
 for i in range(1,Portfolio.JOURNAL_LIMIT+1):
  var entry:=row(i)
  if not ck(not entry.is_empty() and entry.saw.history.size()==Saw.MAX_CUTS,"worst-case six-cut row %d"%i):quit(1);return
  full.records.append(entry)
 var slot:Dictionary=farm.save_snapshot()
 slot.lapidary["portfolio"]=full
 # Tests actual JSON shape just like the FarmStorage authoritative validation.
 var decoded:Dictionary=JSON.parse_string(JSON.stringify(slot))
 var start:=Time.get_ticks_usec()
 ck(farm._saved_data_valid(decoded),"cold validation of worst world slot")
 var cold:=Time.get_ticks_usec()-start
 var n:=40
 start=Time.get_ticks_usec()
 var all_ok:=true
 for i in n:all_ok=all_ok and farm._saved_data_valid(decoded.duplicate(true))
 var warm:=Time.get_ticks_usec()-start
 ck(all_ok,"same full payload validates repeatedly")
 start=Time.get_ticks_usec()
 var listed:Dictionary={}
 for i in n:listed=Portfolio.catalog(decoded.lapidary.portfolio)
 var browse:=Time.get_ticks_usec()-start
 ck(listed.receipts.size()==36 and listed.collectibles.size()==24,"no archive data lost to memo")
 listed.receipts[0].certificate.clear()
 ck(not Portfolio.catalog(decoded.lapidary.portfolio).receipts[0].certificate.is_empty(),"catalog caller cannot mutate memo")
 var changed:Dictionary=decoded.duplicate(true)
 changed.lapidary.portfolio.records[0].saw.history[3].parent="not-a-piece"
 ck(not farm._saved_data_valid(changed),"same identity with changed plane chronology is rejected after warming")
 changed=decoded.duplicate(true)
 changed.lapidary.portfolio.records[35].credit+=1
 ck(not farm._saved_data_valid(changed),"same last identity with altered payout rejected after warming")
 changed=decoded.duplicate(true)
 changed.lapidary.portfolio.records[0].id=StringName(changed.lapidary.portfolio.records[0].id)
 ck(not farm._saved_data_valid(changed),"runtime type substitution is rejected after warming")
 ck(farm._saved_data_valid(decoded),"failed mutation never poisons original validated data")
 print("J6_PORTFOLIO_PERF cold_us=",cold," warm_mean_us=",float(warm)/n," catalog_mean_us=",float(browse)/n)
 print("J6_PORTFOLIO_PERF_RESULT ",checks-failures,"/",checks)
 quit(int(failures>0))
