extends RefCounted

const SAVE_KEY := "forge_guild"
const COIN_LIMIT := 9007199254740991
const MAX_ESTIMATE := 230
const CAPACITY := 8
const TYPES := {"sword":"剑","spear":"长枪","shield":"盾牌","hammer":"锤"}
const CREDENTIALS := ["未持证","初阶铁匠","熟练铁匠","工坊匠师"]
const REQUIREMENTS := [42,126,255]
const EXAMS := [
 {"kind":"shield","hits":6,"grade":2,"reward":42,"seconds":78,"quenches":0},
 {"kind":"spear","hits":9,"grade":3,"reward":72,"seconds":69,"quenches":1},
 {"kind":"hammer","hits":12,"grade":4,"reward":112,"seconds":62,"quenches":1},
]
const CLIENTS := {
 "sword":"果园木匠",
 "spear":"溪谷巡护员",
 "shield":"运粮车队",
 "hammer":"磨坊修缮队",
}

func setup(farm: Node) -> void:
 var source: Variant=farm.progress_data.get(SAVE_KEY,{})
 if not source is Dictionary:source={}
 var awards: Dictionary={}
 var completed: Variant=source.get("completed",{})
 if completed is Dictionary:
  for kind in TYPES:
   if completed.has(kind):awards[kind]=_integer(completed[kind],-1)
 var open: Dictionary={}
 var saved: Variant=source.get("contract",{})
 if saved is Dictionary and saved.get("kind","") in TYPES:
  var due:=_integer(saved.get("due",0))
  var exam:=_integer(saved.get("exam",-1),-1)
  if due>=farm.day and exam<EXAMS.size():
   open={"kind":saved.kind,"hits":clampi(_integer(saved.get("hits",3)),3,20),"grade":clampi(_integer(saved.get("grade",0)),0,4),
    "reward":clampi(_integer(saved.get("reward",0)),0,400),"due":due,"exam":exam,"experience":clampi(_integer(saved.get("experience",0)),0,100)}
   if exam>=0:
    var opened:=_integer(saved.get("opened_ms",0))
    var deadline:=_integer(saved.get("deadline_ms",0))
    if deadline<=_now_ms() or opened<=0 or deadline-opened>int(EXAMS[exam]["seconds"])*1000:open={}
    else:open.merge(EXAMS[exam],true);open.merge({"opened_ms":opened,"deadline_ms":deadline},true)
 var lots: Array=[]
 var history: Array=[]
 var series:=maxi(1,_integer(source.get("serial",1)))
 var listed: Variant=source.get("lots",[])
 if listed is Array:
  for entry in listed:
   if lots.size()>=CAPACITY:break
   if not entry is Dictionary or entry.get("kind","") not in TYPES:continue
   if entry.get("status","") not in ["listed","unsold"]:continue
   var id:=maxi(1,_integer(entry.get("number",1)))
   var price:=clampi(_integer(entry.get("value",0)),1,MAX_ESTIMATE)
   lots.append({"number":id,"name":str(entry.get("name","工坊成品")).left(80),"kind":entry.kind,"family":str(entry.get("family","")).left(40),
    "value":price,"grade":clampi(_integer(entry.get("grade",0)),0,4),"day":maxi(1,_integer(entry.get("day",farm.day))),
    "reserve":clampi(_integer(entry.get("reserve",price)),1,ceili(price*1.2)),"status":entry.status})
   series=maxi(series,id+1)
 var logs: Variant=source.get("history",[])
 if logs is Array:
  for entry in logs.slice(-6):
   if entry is Dictionary:history.append({"name":str(entry.get("name","")).left(80),"net":clampi(_integer(entry.get("net",0)),0,COIN_LIMIT),"day":maxi(1,_integer(entry.get("day",1))),
    "kind":str(entry.get("kind","")).left(12),"family":str(entry.get("family","")).left(40)})
 var sold: Dictionary={}
 var saved_sales: Variant=source.get("sales")
 if saved_sales is Dictionary:
  for kind in TYPES:sold[kind]=clampi(_integer(saved_sales.get(kind,0)),0,500)
 farm.progress_data[SAVE_KEY]={"experience":clampi(_integer(source.get("experience",0)),0,999999),
  "rank":clampi(_integer(source.get("rank",0)),0,EXAMS.size()),"contract":open,
  "completed":awards,"lots":lots,"history":history,"serial":series,
  "sales_day":_integer(source.get("sales_day",0)),"sales":sold}

func _integer(value: Variant,fallback: int=0) -> int:
 if value is int:return value
 if value is float and is_finite(value):return int(clampf(value,-COIN_LIMIT,COIN_LIMIT))
 return fallback

func data(farm: Node) -> Dictionary:
 return farm.progress_data[SAVE_KEY]

func active(farm: Node) -> Dictionary:
 var contract: Dictionary=data(farm)["contract"]
 if contract.is_empty() or int(contract["due"])<farm.day:return {}
 if int(contract["exam"])>=0 and _integer(contract.get("deadline_ms",0))<=_now_ms():return {}
 return contract

func _now_ms() -> int:
 return int(Time.get_unix_time_from_system()*1000.)

func exam_left(farm: Node) -> float:
 var contract: Dictionary=data(farm)["contract"]
 return maxf(0.,(_integer(contract.get("deadline_ms",0))-_now_ms())*.001)

func experience_for(weapon: Dictionary) -> int:
 return 2+int(weapon["grade"])*4+floori(mini(32,int(weapon["hits"]))* .65)

func demand(farm: Node,kind: String) -> float:
 var state:=data(farm)
 var sold:=int(state["sales"].get(kind,0)) if int(state["sales_day"])==farm.day else 0
 return [1.,.84,.69,.56,.46,.39][mini(5,sold)]

func buyer_quote(farm: Node,weapon: Dictionary) -> int:
 return maxi(1,roundi(mini(MAX_ESTIMATE,int(weapon["value"]))*demand(farm,weapon["kind"])))

# Both the guild receipt and its preview round game coins at the same step.
static func reserve_bid(quote: int,percent: int) -> int:
 return ceili(quote*percent*.01)

static func payout(bid: int) -> int:
 return mini(COIN_LIMIT,roundi(float(bid)*.94))

func listing_fee(value: int) -> int:
 return maxi(5,ceili(value*.075))

func rank(farm: Node) -> int:
 return int(data(farm)["rank"])

func offers(farm: Node) -> Array:
 var result: Array=[]
 var tier:=rank(farm)
 var keys:=TYPES.keys()
 for i in 3:
  var kind: String=keys[posmod(int(farm.day)+i,keys.size())]
  if data(farm)["completed"].get(kind,-1)==farm.day:continue
  result.append({"kind":kind,"hits":3+tier*2+int(i==2),"grade":mini(2,tier),
   "reward":17+tier*19+i*4,"experience":19+tier*8+i*3,"due":int(farm.day)+2,"exam":-1})
 return result

func accept(farm: Node,kind: String) -> bool:
 if not active(farm).is_empty():return false
 for offer in offers(farm):
  if offer.kind==kind:return _set_contract(farm,offer)
 return false

func enroll(farm: Node) -> bool:
 var tier:=rank(farm)
 if tier>=EXAMS.size() or int(data(farm)["experience"])<REQUIREMENTS[tier] or not active(farm).is_empty() or not farm.smithy.draft(farm).is_empty():return false
 var exam: Dictionary=EXAMS[tier].duplicate()
 var start:=_now_ms()
 exam.merge({"due":int(farm.day)+1,"exam":tier,"experience":0,
  "opened_ms":start,"deadline_ms":start+int(exam["seconds"])*1000})
 return _set_contract(farm,exam)

func cancel(farm: Node) -> bool:
 if active(farm).is_empty():return false
 return _set_contract(farm,{})

func _set_contract(farm: Node,contract: Dictionary) -> bool:
 var state:=data(farm)
 var old: Dictionary=state["contract"]
 state["contract"]=contract
 if not farm.save_game():
  state["contract"]=old
  return false
 farm.changed.emit()
 return true

# One source for the workshop preview and actual hand-in. Never changes a job.
static func contract_checks(contract: Dictionary,weapon: Dictionary) -> Array[Dictionary]:
 if contract.is_empty():return []
 var kind: String=weapon.get("kind","")
 var level:=int(weapon.get("hits",0))
 var grade:=int(weapon.get("grade",0))
 var checks: Array[Dictionary]=[
  {"id":"kind","have":kind,"need":contract.kind,"ok":kind==contract.kind},
  {"id":"level","have":level,"need":int(contract.hits),"ok":level>=int(contract.hits)},
  {"id":"grade","have":grade,"need":int(contract.grade),"ok":grade>=int(contract.grade)},
 ]
 if int(contract.exam)>=0:
  var fresh:=int(weapon.get("begun",0))>=int(contract.opened_ms)
  var count:=int(weapon.get("quenches",0))
  var needed:=int(contract.quenches)
  checks.append({"id":"fresh","have":fresh,"need":true,"ok":fresh})
  if needed>0 or count<needed:
   checks.append({"id":"exam_step","have":count,"need":needed,"ok":count>=needed})
 return checks

func eligible(farm: Node,weapon: Dictionary) -> bool:
 var checks:=contract_checks(active(farm),weapon)
 if checks.is_empty():return false
 for check in checks:
  if not check.ok:return false
 return true

# The smithy commits this change with the accepted workpiece and its coin award.
func receive(farm: Node,weapon: Dictionary,destination: String,reserve: int) -> Dictionary:
 var state:=data(farm)
 var quote:=buyer_quote(farm,weapon)
 var earned:=quote
 var xp:=experience_for(weapon)
 match destination:
  "sell":pass
  "auction":
   var fee:=listing_fee(quote)
   if state.lots.size()>=CAPACITY or reserve not in [90,105,120] or farm.coins<fee:return {}
   var number: int=state.serial
   state.serial=number+1
   state.lots.append({"number":number,"name":weapon.name,"kind":weapon.kind,"family":weapon.get("family",""),"value":quote,"grade":weapon.grade,
    "day":int(farm.day)+1,"reserve":reserve_bid(quote,reserve),"status":"listed"})
   earned=-fee
  "contract":
   if not eligible(farm,weapon):return {}
   var contract:=active(farm)
   xp+=7 if int(contract["exam"])>=0 else mini(8,int(contract["experience"]))
   earned+=int(contract["reward"])
   if int(contract["exam"])>=0:
    state["rank"]=mini(EXAMS.size(),int(contract["exam"])+1)
   else:state["completed"][contract.kind]=farm.day
   state["contract"]={}
  _:return {}
 if int(state["sales_day"])!=farm.day:
  state["sales_day"]=farm.day
  state["sales"]={}
 state["sales"][weapon.kind]=mini(500,1+int(state["sales"].get(weapon.kind,0)))
 state["experience"]=mini(999999,int(state["experience"])+xp)
 return {"coins":earned,"experience":xp}

func close_auctions(farm: Node) -> bool:
 var state:=data(farm)
 var due: Array=[]
 for lot in state.lots:
  if lot.status=="listed" and int(lot.day)<=farm.day:due.append(lot)
 if due.is_empty():return false
 var old:=state.duplicate(true)
 var total:=0
 for lot in due:
  var rng:=RandomNumberGenerator.new()
  rng.seed=hash("%s/%s/%s/%s"%[farm.market_seed,lot.number,lot.day,lot.kind])
  var bid:=0
  for i in 3:
   var ratio:=rng.randf_range(.82,1.20)+int(lot.grade)*.014
   bid=maxi(bid,roundi(float(lot.value)*ratio))
  if bid<int(lot.reserve):
   lot.status="unsold"
   continue
  var net:=payout(bid)
  total=mini(COIN_LIMIT,total+net)
  state.lots.erase(lot)
  _record(state,lot,net,int(lot.day))
 farm.coins+=total
 if not farm.save_game():
  farm.coins-=total
  farm.progress_data[SAVE_KEY]=old
  return false
 farm.changed.emit()
 if total>0:farm.message.emit("工坊拍卖结算到账 · +%d 金币"%total)
 else:farm.message.emit("工坊拍卖已结束 · 流拍成品可按估价出售")
 return true

func sell_unsold(farm: Node,number: int) -> bool:
 var state:=data(farm)
 for i in state.lots.size():
  var lot: Dictionary=state.lots[i]
  if lot.number!=number or lot.status!="unsold":continue
  var old_history: Array=state.history.duplicate()
  var price: int=lot.value
  state.lots.remove_at(i)
  _record(state,lot,price,int(farm.day))
  farm.coins+=price
  if not farm.save_game():
   state.lots.insert(i,lot)
   state.history=old_history
   farm.coins-=price
   return false
  farm.changed.emit()
  return true
 return false

func _record(state: Dictionary,lot: Dictionary,value: int,day: int) -> void:
 state.history.append({"name":lot.name,"net":value,"day":day,"kind":lot.kind,"family":lot.get("family","")})
 if state.history.size()>6:state.history.pop_front()
