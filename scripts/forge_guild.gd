extends RefCounted
## Guild commissions and certification. Ledger mutations are committed by the armory.
const SAVE_KEY := "forge_guild"
const COIN_LIMIT := 9007199254740991
const MAX_ESTIMATE := 1000
const TYPES := {"sword":"剑"}
const CREDENTIALS := ["未持证","初阶铁匠","熟练铁匠","工坊匠师"]
const REQUIREMENTS := [42,126,255]
const EXAMS := [
 {"type":"exam","exam":0,"scope":"iron","family":"iron","hits":6,"max_hits":-1,"kind":"sword","experience":12,"seconds":180},
 {"type":"exam","exam":1,"scope":"branch","family":"","hits":12,"max_hits":-1,"kind":"sword","experience":20,"seconds":360},
 {"type":"exam","exam":2,"scope":"any","family":"","hits":18,"max_hits":-1,"kind":"sword","experience":30,"seconds":600},
]
const CLIENTS := {"orchard":"果园木匠","valley":"溪谷巡护员","caravan":"运粮车队","mill":"磨坊修缮队"}
# For migrating old receipts only; none of these retired weapon classes is offered.
const LEGACY_CLIENT := {"sword":"orchard","spear":"valley","shield":"caravan","hammer":"mill"}
const FAMILIES := {"iron":"基础剑","carrot_rapier":"胡萝卜","ember_pepper_blade":"辣椒","pumpkin_blade":"南瓜","milk_tea_blade":"奶茶","egg_blade":"鸡蛋","wool_blade":"羊毛","milk_blade":"牛奶","world_tree_blade":"世界树","streamfish_blade":"溪鱼"}
const BLURBS := {"ordinary":"收一把锻好的剑，用于日常练习。","series":"这次订货，想要这一个系列。","form":"想收藏这个模样，进化过头的也不收。","rare":"为工坊展厅征集一件难得的作品。"}
const CLIENT_BRIEFS := {
 "orchard":["果园新搭了练剑架，还缺一把剑。","想挑一件和果园相衬的作品。","给木屋留了展位，就想挂这款。","果园丰收展还缺一件压轴藏品。"],
 "valley":["巡护队换班了，想添一把练习剑。","河岸巡护队想订这系列的剑。","队里想把这款铸剑留作纪念。","想为溪谷展柜征集一件珍品。"],
 "caravan":["下一趟运粮时，想捎一把剑回乡。","远方的客人点名订这个系列。","客人照着图鉴订了这一款。","车队打算带一件珍品去集市。"],
 "mill":["磨坊开工，想添一把剑做贺礼。","师傅点名想收这个系列。","磨坊陈列架上独缺这个模样。","给磨坊周年庆选一件镇场作品。"],
}
const TYPE_LABELS := {"ordinary":"普通委托","series":"指定系列","form":"指定形态","rare":"稀有委托","exam":"铁匠考证"}

static func client_name(c:Dictionary)->String:
 return str(CLIENTS.get(c.get("client_id",""),"溪谷工匠"))

static func type_label(c:Dictionary)->String:
 return str(TYPE_LABELS.get(c.get("type",""),"委托"))

static func _integer(v:Variant,fallback:int=0)->int:
 if v is int:return v
 if v is float and is_finite(v) and v==floorf(v):return int(clampf(v,-COIN_LIMIT,COIN_LIMIT))
 return fallback

func data(farm:Node)->Dictionary:
 return farm.progress_data[SAVE_KEY]

func rank(farm:Node)->int:
 return int(data(farm).rank)

static func _now_ms()->int:
 return int(Time.get_unix_time_from_system()*1000.)

func _restore_contract(farm:Node,saved:Variant,tier:int)->Dictionary:
 if not saved is Dictionary or saved.is_empty():return {}
 var due:=_integer(saved.get("due",-1),-1)
 var exam:=_integer(saved.get("exam",-1),-1)
 if due<int(farm.day) or exam < -1 or exam>=EXAMS.size():return {}
 var out:Dictionary
 if exam>=0:
  if exam!=tier:return {}
  var opened:=_integer(saved.get("opened_ms",0))
  var deadline:=_integer(saved.get("deadline_ms",0))
  if opened<=0 or deadline<=_now_ms() or deadline<=opened or deadline-opened>int(EXAMS[exam].seconds)*1000:return {}
  out=EXAMS[exam].duplicate()
  if not saved.has("type") or bool(saved.get("legacy_exam",false)):
   out.merge({"scope":"any","family":"","hits":clampi(_integer(saved.get("hits",6),6),0,30),"legacy_exam":true,
    "legacy_bonus":clampi(_integer(saved.get("legacy_bonus",saved.get("reward",0))),0,400),"experience":7,
    "seconds":ceili(float(deadline-opened)*.001)},true)
  out.merge({"opened_ms":opened,"deadline_ms":deadline,"due":due,"serial_floor":_integer(saved.get("serial_floor",0))},true)
  if saved.get("old_bases") is Dictionary:out.old_bases=saved.old_bases.duplicate()
 else:
  if saved.get("kind","") not in LEGACY_CLIENT:return {}
  var typ:=str(saved.get("type","ordinary"))
  if typ not in BLURBS:return {}
  var family:=str(saved.get("family",""))
  if family!="" and not farm.smithy.is_formal_series(family):return {}
  var client:=str(saved.get("client_id",LEGACY_CLIENT[saved.kind]))
  if not CLIENTS.has(client):return {}
  var lv:=clampi(_integer(saved.get("hits",3),3),0,30)
  if (family=="iron" and lv>int(farm.smithy.IRON_MAX)) or (typ in ["series","form"] and family==""):return {}
  out=_card(farm,typ,family,lv,client,_integer(saved.get("posted_day",due-2),due-2))
  out.due=due
  if not saved.has("type") or saved.has("legacy_bonus"):
   out["legacy_bonus"]=clampi(_integer(saved.get("legacy_bonus",saved.get("reward",0))),0,400)
   out.experience=clampi(_integer(saved.get("experience",0)),0,8)
  if saved.has("offer_id"):out.offer_id=str(saved.offer_id)
 out["contract_id"]=str(saved.get("contract_id","legacy:%s:%d:%d"%[out.get("client_id","exam"),due,exam]))
 return out

func setup(farm:Node)->void:
 var source:Variant=farm.progress_data.get(SAVE_KEY,{})
 if not source is Dictionary:source={}
 var tier:=clampi(_integer(source.get("rank",0)),0,EXAMS.size())
 var awards:Dictionary={}
 var saved_completed:Variant=source.get("completed",{})
 if saved_completed is Dictionary:
  for k in LEGACY_CLIENT:
   var customer:String=LEGACY_CLIENT[k]
   var stamped:=maxi(_integer(saved_completed.get(k,-1),-1),_integer(saved_completed.get(customer,-1),-1))
   if stamped>=0:awards[customer]=stamped
 var sold:Dictionary={}
 if source.get("sales") is Dictionary:
  for k in source.sales:sold[k]=clampi(_integer(source.sales[k]),0,500)
 # Unresolved lots/history are preserved by the smithy's one-way migration.
 farm.progress_data[SAVE_KEY]={
  "experience":clampi(_integer(source.get("experience",0)),0,999999),"rank":tier,
  "contract":_restore_contract(farm,source.get("contract",{}),tier),"completed":awards,
  "contract_seq":clampi(_integer(source.get("contract_seq",0)),0,COIN_LIMIT),
  "sales_day":_integer(source.get("sales_day",0)),"sales":sold,
  "board_day":_integer(source.get("board_day",farm.day)),"board_rank":clampi(_integer(source.get("board_rank",tier),tier),0,EXAMS.size())}

func active(farm:Node)->Dictionary:
 var c:Dictionary=data(farm).contract
 if c.is_empty() or int(c.due)<int(farm.day):return {}
 if int(c.exam)>=0 and _integer(c.get("deadline_ms",0))<=_now_ms():return {}
 return c

func exam_left(farm:Node)->float:
 var c:Dictionary=data(farm).contract
 return maxf(0.,(_integer(c.get("deadline_ms",0))-_now_ms())*.001)

func experience_for(weapon:Dictionary)->int:
 return 2+floori(mini(32,int(weapon["hits"]))*1.2)

func demand(farm:Node,kind:String)->float:
 var s:=data(farm)
 var n:=int(s.sales.get(kind,0)) if int(s.sales_day)==int(farm.day) else 0
 return [1.,.84,.69,.56,.46,.39][mini(5,n)]

func buyer_quote(farm:Node,piece:Dictionary)->int:
 return maxi(1,roundi(mini(MAX_ESTIMATE,int(piece.value))*demand(farm,str(piece.get("kind","sword")))))

func _branches(farm:Node)->Array:
 var ids:Array=[]
 for id in farm.smithy.FORMAL_SERIES:
  if farm.smithy.is_branch(id):ids.append(id)
 return ids

func _card(farm:Node,typ:String,id:String,lv:int,client:String,day:int)->Dictionary:
 var p:={"id":id,"hits":lv}
 var end:=-1
 if typ=="form" and not id.is_empty():
  lv=farm.smithy.visual_milestone(p)
  p.hits=lv
  var next:int=farm.smithy.next_visual_change(p)
  end=next-1 if next>lv else (int(farm.smithy.IRON_MAX) if id=="iron" else int(farm.smithy.SWORD_EVOLUTION_MAX))
 var rate:int={"ordinary":120,"series":135,"form":150,"rare":180}[typ]
 if typ=="rare":rate=200 if lv>=24 else (190 if lv>=18 else 180)
 var xp:int=2+ceili(lv*.7)+int({"ordinary":0,"series":3,"form":7,"rare":12}[typ])
 return {"type":typ,"kind":"sword","scope":"any","family":id,"hits":lv,"max_hits":end,"percent":rate,
  "experience":xp,"exam":-1,"client_id":client,"blurb":CLIENT_BRIEFS[client][["ordinary","series","form","rare"].find(typ)],"posted_day":day,"due":day+2,
  "offer_id":"%d/%s/%s/%s/%d"%[day,client,typ,id,lv]}

func offers(farm:Node)->Array:
 var s:=data(farm)
 var day:=int(farm.day)
 if int(s.board_day)!=day:
  s.board_day=day
  s.board_rank=rank(farm)
 var tier:=int(s.board_rank)
 var turn:=day+posmod(int(farm.market_seed),1009)
 var branches:=_branches(farm)
 var independent:Array=farm.smithy.INDEPENDENT
 var clients:=CLIENTS.keys()
 var specs:Array
 var a:String=branches[posmod(turn,branches.size())]
 var b:String=branches[posmod(turn+1+posmod(day,branches.size()-1),branches.size())]
 var ind:String=independent[posmod(turn,independent.size())]
 match tier:
  0:specs=[["ordinary","",3],["series","iron",4+posmod(turn,2)],["ordinary","",5+posmod(turn,2)]]
  1:specs=[["ordinary","",5+posmod(turn,3)],["series",a,9+posmod(turn,4)],["form",b,9+3*posmod(day,3)]]
  2:specs=[["ordinary","",9+posmod(turn,4)],["form",a,12+3*posmod(turn,3)],["rare",ind,9+3*posmod(day,3)]]
  _:
   var third:Array=["ordinary","",15+posmod(turn,4)] if posmod(day,2)==0 else ["series",b,18+posmod(turn,4)]
   specs=[third,["form",a,18+3*posmod(turn,5)],["rare",ind,18+3*posmod(day,4)]]
 var board:Array=[]
 for i in 3:
  var spec:Array=specs[i]
  var c:=_card(farm,str(spec[0]),str(spec[1]),int(spec[2]),str(clients[posmod(turn+i,clients.size())]),day)
  c["completed_today"]=int(s.completed.get(c.client_id,-1))==day
  board.append(c)
 return board

func target_piece(farm:Node,c:Dictionary)->Dictionary:
 var id:=str(c.get("family",""))
 var lv:=int(c.get("hits",0))
 if id.is_empty():
  var cheapest:=COIN_LIMIT
  for option in farm.smithy.FORMAL_SERIES:
   if str(c.get("scope",""))=="branch" and not farm.smithy.is_branch(option):continue
   var minimum:=int(farm.smithy.IRON_MAX) if farm.smithy.is_branch(option) else 0
   var maximum:=int(farm.smithy.IRON_MAX) if option=="iron" else int(farm.smithy.SWORD_EVOLUTION_MAX)
   if maximum<lv:continue
   var cost:int=farm.smithy.price({"id":option,"hits":maxi(lv,minimum)})
   if cost<cheapest:
    cheapest=cost
    id=option
 if id=="":id="iron"
 return {"id":id,"hits":maxi(lv,int(farm.smithy.IRON_MAX) if farm.smithy.is_branch(id) else 0),"giant":""}

func rule_text(farm:Node,c:Dictionary)->String:
 var family:=str(c.get("family",""))
 var minimum:=int(c.get("hits",0))
 var whom:="任意系列" if family=="" else str(FAMILIES.get(family,family))
 if str(c.get("scope",""))=="branch":whom="任意材料转铸系列"
 if str(c.get("type",""))=="form":
  var title:String=farm.smithy.title(target_piece(farm,c)).get_slice(" +",0)
  var maximum:=int(c.max_hits)
  return "%s · %s（+%d～+%d）"%[whom,title,minimum,maximum] if maximum>minimum else "%s · %s（+%d）"%[whom,title,minimum]
 return "%s · 至少 +%d"%[whom,minimum]


func accept(farm:Node,id:String)->bool:
 if not active(farm).is_empty():return false
 for c in offers(farm):
  if (c.offer_id==id or c.client_id==id) and not c.completed_today:
   c.erase("completed_today")
   return _set_contract(farm,c)
 return false

func enroll(farm:Node)->bool:
 var tier:=rank(farm)
 if tier>=EXAMS.size() or int(data(farm).experience)<int(REQUIREMENTS[tier]) or not active(farm).is_empty() or not farm.smithy.draft(farm).is_empty():return false
 var c:Dictionary=EXAMS[tier].duplicate()
 var now:=_now_ms()
 var old_bases:Dictionary={}
 for base in farm.smithy.eligible_bases(farm):old_bases[base.uid]=true
 var storehouse:Dictionary=farm.smithy.state(farm).get("armory",{})
 c.merge({"opened_ms":now,"deadline_ms":now+int(c.seconds)*1000,"due":int(farm.day)+1,"serial_floor":int(storehouse.get("serial",1)),"old_bases":old_bases})
 return _set_contract(farm,c)

func cancel(farm:Node)->bool:
 return false if active(farm).is_empty() else _set_contract(farm,{})

func _set_contract(farm:Node,c:Dictionary)->bool:
 var s:=data(farm)
 var existing:Dictionary=s.contract
 var seq:=int(s.contract_seq)
 if not c.is_empty():
  if seq>=COIN_LIMIT:return false
  c.contract_id="order:%d"%(seq+1)
  s.contract_seq=seq+1
 s.contract=c
 if not farm.save_game():
  s.contract=existing
  s.contract_seq=seq
  return false
 farm.changed.emit()
 return true

static func contract_checks(c:Dictionary,p:Dictionary)->Array[Dictionary]:
 var r:Array[Dictionary]=[]
 if c.is_empty():return r
 var id:=str(p.get("id",p.get("family","")))
 var level:=int(p.get("hits",0))
 var minimum:=int(c.hits)
 var maximum:=int(c.get("max_hits",-1))
 var family:=str(c.get("family",""))
 var is_branch:=FAMILIES.has(id) and id not in ["iron","world_tree_blade","streamfish_blade"]
 var made:bool=p.get("finished",p.get("phase","")=="finished")
 var target_ok:bool=FAMILIES.has(id) and p.get("kind","sword")=="sword" and (family=="" or family==id)
 if str(c.get("scope","any"))=="branch":target_ok=target_ok and is_branch
 r.append({"id":"family","have":id,"need":family,"ok":target_ok})
 r.append({"id":"level","have":level,"need":minimum,"max":maximum,"ok":level>=minimum and (maximum<0 or level<=maximum)})
 r.append({"id":"finished","have":made,"need":true,"ok":made})
 if int(c.get("exam",-1))>=0:
  var begun:=_integer(p.get("begun",0))
  var fresh:=begun>0 and begun>=_integer(c.get("opened_ms",0))
  var uid:=str(p.get("uid",""))
  # Existing stock cannot pass even if minted in the same millisecond. A +9 base
  # that becomes a new branch after enrolling retains its UID but resets begun.
  if uid.begins_with("forge-") and int(uid.substr(6))<_integer(c.get("serial_floor",0)):
   fresh=fresh and is_branch and c.get("old_bases",{}).has(uid)
  r.append({"id":"fresh","have":fresh,"need":true,"ok":fresh})
 return r

func eligible(farm:Node,p:Dictionary)->bool:
 var checks:=contract_checks(active(farm),p)
 if checks.is_empty():return false
 for check in checks:
  if not check.ok:return false
 return true

func reward_preview(farm:Node,c:Dictionary,p:Dictionary={})->Dictionary:
 if c.is_empty():return {"coins":0,"experience":0}
 var sample:Dictionary=target_piece(farm,c) if p.is_empty() else p
 var appraised:int=farm.smithy.price({"id":sample.get("id",sample.get("family","iron")),"hits":sample.get("hits",0)})
 var amount:int=roundi(appraised*int(c.get("percent",100))*.01)
 if c.has("legacy_bonus"):amount=buyer_quote(farm,{"kind":"sword","value":appraised})+int(c.legacy_bonus)
 return {"coins":amount,"experience":clampi(int(c.get("experience",0)),0,maxi(0,999999-int(data(farm).experience)))}

# Called only within the owning inventory transaction; no external side effects.
func receive(farm:Node,p:Dictionary,destination:String)->Dictionary:
 if not bool(p.get("finished",p.get("phase","")=="finished")):return {}
 var s:=data(farm)
 var result:Dictionary
 if destination=="sell":
  result={"coins":buyer_quote(farm,p),"experience":0}
 elif destination=="contract" and eligible(farm,p):
  var c:=active(farm)
  result=reward_preview(farm,c,p)
  if int(c.exam)>=0:
   if int(c.exam)!=rank(farm):return {}
   s.rank=int(c.exam)+1
  else:
   var client:=str(c.client_id)
   s.completed[client]=maxi(int(s.completed.get(client,-1)),int(c.get("posted_day",farm.day)))
  s.experience=mini(999999,int(s.experience)+int(result.experience))
  s.contract={}
 else:return {}
 # Preserve the existing shared daily buyer-demand counter. Commissions do not
 # use the sale quote in their reward, but still count as one weapon leaving.
 if int(s.sales_day)!=int(farm.day):
  s.sales_day=int(farm.day)
  s.sales={}
 var k:=str(p.get("kind","sword"))
 s.sales[k]=mini(500,int(s.sales.get(k,0))+1)
 return result

