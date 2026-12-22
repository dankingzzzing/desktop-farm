extends RefCounted
## Fixed fictional materials, independent of market prices.
## The slot receipt commits before publishing a new specimen, grade or balance.
signal updated

const LOT_ORDER := ["dew", "apricot", "violet"]
const FACES := ["along", "across"]
const SPECIMEN_VERSION := 1
const Saw = preload("res://scripts/lapidary_saw_receipt.gd")
const Finish = preload("res://scripts/lapidary_finish_receipt.gd")
const Tier = preload("res://scripts/lapidary_workshop_tier.gd")
const Portfolio = preload("res://scripts/lapidary_portfolio.gd")
const LOTS := {
 "dew":{"name":"溪露石","cost":8,"seam":"灰白卵石上有一道浅青色的水脉。","along":["苔纹玉","长纹标本","苔绿长纹","一等 · 纹理鲜明"],"across":["碧水眼","环纹标本","青色水眼","二等 · 纹理柔和"]},
 "apricot":{"name":"杏砂石","cost":14,"seam":"橙褐石皮之间，细金线一层叠一层。","along":["杏霞晶","层纹标本","杏色层纹","二等 · 纹理柔和"],"across":["蜜心晶","星点标本","蜜色星点","一等 · 纹理鲜明"]},
 "violet":{"name":"暮紫岩","cost":20,"seam":"暗紫细缝分成两股，在石尖重新交会。","along":["暮云晶","羽纹标本","紫色羽纹","一等 · 纹理鲜明"],"across":["夜蝶晶","双心标本","双瓣蝶心","二等 · 纹理柔和"]}
}
const EMPTY := {"phase":"empty","lot":"","face":"","album":{},"last":{}}

var _farm:Node
var _data:Dictionary=EMPTY.duplicate(true)
var _busy:=false
var reason:=""
func setup(owner:Node, saved:Variant=null, fresh_slot:bool=false) -> void:
 _farm=owner
 _data=saved.duplicate(true) if valid(saved) else EMPTY.duplicate(true)
 if fresh_slot and saved==null:_data["workshop"]=Tier.tier_record(1)
 if _data.has("workshop"):_data.workshop.tier=int(_data.workshop.tier);_data.workshop.version=int(_data.workshop.version)
 # JSON numbers parse as floats; keep the public runtime snapshot stable.
 if _data.has("specimen"):_normalize_numbers(_data.specimen)
 if _data.has("saw"):Saw.normalize(_data.saw)
 if _data.has("finish"):Finish.normalize(_data.finish)
 if _data.has("portfolio"):Portfolio.normalize(_data.portfolio)
 for faces:Dictionary in _data.get("specimens",{}).values():
  for record:Dictionary in faces.values():_normalize_numbers(record)
 _busy=false
 reason=""
func snapshot() -> Dictionary:
 return _data.duplicate(true)
static func valid(raw:Variant) -> bool:
 if not raw is Dictionary or not raw.has_all(["phase","lot","face","album","last"]):return false
 if not raw.phase is String or not raw.lot is String or not raw.face is String or not raw.album is Dictionary or not raw.last is Dictionary:return false
 if raw.has("workshop") and not Tier.valid(raw.workshop):return false
 var phase:String=raw.phase
 if phase=="empty":
  if raw.lot!="" or raw.face!="":return false
 elif phase=="rough":
  if not LOTS.has(raw.lot) or raw.face!="":return false
 elif phase=="cut":
  if not LOTS.has(raw.lot) or raw.face not in FACES:return false
 else:return false
 for lot in raw.album:
  var faces:Variant=raw.album[lot]
  if not LOTS.has(lot) or not faces is Dictionary or faces.is_empty():return false
  for face in faces:
   if face not in FACES or not faces[face] is bool or not faces[face]:return false
 if not raw.last.is_empty():
  if not raw.last.has_all(["lot","face"]) or not raw.last.lot is String or not raw.last.face is String:return false
  if not raw.album.get(raw.last.lot,{}).has(raw.last.face):return false
 elif not raw.album.is_empty():return false
 if raw.has("intake") and (raw.intake!="j6" or phase=="empty" or not raw.has("specimen")):return false
 if phase=="rough" and not raw.has("intake") and raw.album.get(raw.lot,{}).size()==FACES.size():return false
 if phase=="cut" and raw.album.get(raw.lot,{}).has(raw.face):return false
 var used:Dictionary={}
 var archive:Variant=raw.get("specimens",{})
 if not archive is Dictionary:return false
 var portfolio:Variant=raw.get("portfolio",Portfolio.empty())
 if not Portfolio.valid(portfolio):return false
 var archived_count:int=_album_count(raw.album)+portfolio.records.size()
 for row:Dictionary in portfolio.records:
  if Portfolio.serial(row.id)>archived_count or used.has(row.id):return false
  used[row.id]=true
 for lot in archive:
  if not raw.album.has(lot) or not archive[lot] is Dictionary or archive[lot].is_empty():return false
  for face in archive[lot]:
   var record:Variant=archive[lot][face]
   if not raw.album[lot].has(face) or not _valid_specimen(record) or int(record.version)!=1:return false
   if used.has(record.id) or int(record.id.substr(3))>archived_count:return false
   used[record.id]=true
 if raw.has("specimen"):
  var workpiece:Variant=raw.specimen
  if phase=="empty" or not _valid_specimen(workpiece):return false
  if int(workpiece.version)>=2 and (raw.lot!="dew" or phase!="rough" or not raw.has("intake")):return false
  if used.has(workpiece.id) or workpiece.id!="j1-%d"%(archived_count+1):return false
  if raw.has("intake") and int(workpiece.seed)!=Portfolio.seed_for(archived_count+1,raw.lot):return false
 if raw.has("saw"):
  if phase!="rough" or not raw.has("specimen"):return false
  if not Saw.valid(raw.saw,raw.specimen.id,int(raw.specimen.seed),raw.lot,int(raw.specimen.version)):return false
 if raw.has("finish"):
  if not raw.has("saw") or raw.saw.history.is_empty():return false
  if not Finish.idle(raw.finish,raw.saw.selected):
   if not raw.saw.draft.is_empty():return false
   var pieces:=Saw.replay(raw.saw.history,int(raw.specimen.seed),raw.lot,int(raw.specimen.version))
   var source:Dictionary=pieces.get(raw.saw.selected,{})
   if not Finish.valid(raw.finish,raw.specimen.id,raw.saw.selected,source):return false
 return true


static func _album_count(album:Dictionary)->int:
 var count:=0
 for faces:Dictionary in album.values():count+=faces.size()
 return count

static func _whole_between(value:Variant,lo:int,hi:int)->bool:
 if not (value is int or value is float):return false
 var number:=float(value)
 return is_finite(number) and number==floorf(number) and number>=lo and number<=hi

static func _valid_specimen(raw:Variant)->bool:
 if not raw is Dictionary or not raw.has_all(["version","id","seed"]):return false
 if not _whole_between(raw.version,SPECIMEN_VERSION,3) or not _whole_between(raw.seed,1,2147483647):return false
 if not raw.id is String or not raw.id.begins_with("j1-"):return false
 var suffix:String=raw.id.substr(3)
 return suffix.is_valid_int() and Portfolio.serial(raw.id)>0

func preview_specimen(lot:String)->Dictionary:
 if not LOTS.has(lot) or _data.phase!="empty":return {}
 var known:Dictionary=_data.album.get(lot,{})
 if known.size()>=FACES.size():
  # In a sold-out lot the most recent archived specimen can still be viewed,
  # but not bought. Entirely legacy lots continue using the old unowned sample.
  var newest:Dictionary={}
  for item:Dictionary in _data.get("specimens",{}).get(lot,{}).values():
   if newest.is_empty() or int(item.id.substr(3))>int(newest.id.substr(3)):newest=item
  return newest.duplicate(true)
 return _fresh_specimen(lot)

static func _normalize_numbers(record:Dictionary)->void:
 record.version=int(record.version)
 record.seed=int(record.seed)

func _block(message:String) -> bool:
 reason=message
 return false
func _available() -> bool:
 if _busy:return _block("正在收好这一份标本。")
 if _farm.paused:return _block("农场已暂停，操作尚未生效。")
 if _farm.save_blocked():return _block("存档受保护，金币与石料均未改变。")
 return true

func _commit(next:Dictionary, balance:int) -> bool:
 if not valid(next) or balance<0:return _block("本次操作未保存。")
 _busy=true
 _farm.lots.reconcile()
 var draft:Dictionary=_farm._save_data()
 draft["lapidary"]=next
 draft["coins"]=balance
 # Do not publish a save-status callback with stale live data after the disk write.
 var ok:bool=_farm._save_slot.write(_farm.save_dir,draft,_farm.SaveSlot.MAIN,true,_farm._saved_data_valid)
 if ok:
  _data=next
  _farm.coins=balance
  reason=""
 else:reason="存档未写入，金币与石料均未改变。"
 _farm.save_status_changed.emit()
 if ok:
  updated.emit()
  _farm.changed.emit()
 _busy=false
 return ok

func workshop_tier()->int:
 return Tier.tier(_data.get("workshop"))

func workshop_tool_profile()->Dictionary:
 return Tier.profile(workshop_tier())

func workshop_upgrades()->Dictionary:
 var now:=workshop_tier()
 var price:int=Tier.COST_TO_NEXT[now-1]
 var why:=""
 if now>=Tier.MAX_TIER:why="工坊已达最高等级。"
 elif not is_instance_valid(_farm):why="农场尚未准备好。"
 elif _busy:why="正在写入上一笔工坊操作。"
 elif _farm.paused:why="农场暂停时不能改建。"
 elif _farm.save_blocked():why="存档受保护，只能预览改建。"
 elif int(_farm.coins)<price:why="需要 %d 枚农场币，当前余额不足。"%price
 return {"tier":now,"next_tier":mini(now+1,Tier.MAX_TIER),"price":price,"can_upgrade":why.is_empty(),
  "reason":why,"profile":workshop_tool_profile()}

func workshop_upgrade(expected_tier:int)->bool:
 if not _available():return false
 var now:=workshop_tier()
 if expected_tier!=now:return _block("工坊改建报价已变化，请查看当前等级和价格。")
 var quote:=workshop_upgrades()
 if not quote.can_upgrade:return _block(quote.reason)
 var next:=snapshot()
 next["workshop"]=Tier.tier_record(int(quote.next_tier))
 return _commit(next,int(_farm.coins)-int(quote.price))


func _issued_count()->int:
 return _album_count(_data.album)+(_data.get("portfolio",Portfolio.empty()).records as Array).size()

func _fresh_specimen(lot:String,modern:bool=false)->Dictionary:
 var serial:=_issued_count()+1
 return {"version":3 if modern and lot=="dew" else SPECIMEN_VERSION,"id":"j1-%d"%serial,"seed":Portfolio.seed_for(serial,lot)}

func _stock_reason(lot:String,modern:bool)->String:
 if not LOTS.has(lot):return "请先选一份原石。"
 if _data.phase!="empty":return "台上已有一块石料，请先结束当前工件。"
 if (_data.get("portfolio",Portfolio.empty()).records as Array).size()>=Portfolio.JOURNAL_LIMIT:return "工坊交易簿已满，不能再购入新工件。"
 if not modern and _data.album.get(lot,{}).size()>=FACES.size():return "这份石料的两张旧图鉴均已收录；自由选料台仍可购入新料。"
 if not is_instance_valid(_farm):return "农场尚未准备好。"
 if _busy:return "上一笔操作仍在保存。"
 if _farm.paused:return "农场暂停时只能观察。"
 if _farm.save_blocked():return "存档受保护，只能观察。"
 if int(_farm.coins)<int(LOTS[lot].cost):return "农场币不足。"
 return ""

func stock_view(lot:String)->Dictionary:
 var why:=_stock_reason(lot,true)
 var candidate:=_fresh_specimen(lot,true) if LOTS.has(lot) and _data.phase=="empty" and _issued_count()<Portfolio.MAX_SPECIMEN_SERIAL else {}
 return {"lot":lot,"version":int(candidate.get("version",1)),"id":candidate.get("id",""),"seed":int(candidate.get("seed",-1)),"price":int(LOTS.get(lot,{}).get("cost",0)),
  "can_buy":why.is_empty(),"reason":why}

func buy_preview(lot:String,expected_id:String,expected_seed:int)->bool:
 if not _available():return false
 var view:=stock_view(lot)
 if not view.can_buy:return _block(view.reason)
 if expected_id!=view.id or expected_seed!=view.seed:return _block("这块原石的展示已更新，请重新观察并确认。")
 return _purchase(lot,_fresh_specimen(lot,true),true)

func buy(lot:String)->bool:
 if not _available():return false
 var why:=_stock_reason(lot,false)
 if not why.is_empty():return _block(why)
 return _purchase(lot,_fresh_specimen(lot),false)

func _purchase(lot:String,candidate:Dictionary,modern:bool)->bool:
 var next:=snapshot()
 next.phase="rough"
 next.lot=lot
 next["specimen"]=candidate
 if modern:next["intake"]="j6"
 return _commit(next,int(_farm.coins)-int(LOTS[lot].cost))

func exchange_view()->Dictionary:
 var out:={"ready":false,"id":"","seed":-1,"lot":"","piece_id":"","credit":0,"cost":0,"sibling_count":0,
  "can_collect":false,"can_sell":false,"collect_reason":"需要先完成加工并签发证书。","sell_reason":"需要先完成加工并签发证书。",
  "certificate":{},"retained_pct":0,"sibling_disposition":"余料随交易凭据保留，仅供查阅。"}
 if not _data.has("finish") or not _data.finish.certified:return out
 var state:=finish_view()
 if not state.enabled or state.certificate.is_empty():return out
 var raw_pieces:=Saw.replay([],int(state.specimen.seed),state.lot,int(state.specimen.version))
 if not raw_pieces.has(Saw.ROOT_ID):return out
 var full_volume:float=raw_pieces[Saw.ROOT_ID].volume
 var credit:=Portfolio.price(state.lot,float(state.volume_m3),full_volume,state.history.size())
 if credit<=0:return out
 out.merge({"ready":true,"id":state.specimen.id,"seed":state.specimen.seed,"lot":state.lot,"piece_id":state.selected,
  "credit":credit,"cost":int(Portfolio.V1_COST[state.lot]),"sibling_count":state.pieces.size()-1,"certificate":state.certificate,
  "retained_pct":roundi(100.*float(state.volume_m3)/full_volume)},true)
 var why:=""
 if _busy:why="上一笔工坊交易还在写入。"
 elif _farm.paused:why="农场暂停，尚未结算。"
 elif _farm.save_blocked():why="存档受保护，不能结算。"
 var archive:=Portfolio.counts(_data.get("portfolio",Portfolio.empty()))
 if why.is_empty() and int(archive.receipts)>=Portfolio.JOURNAL_LIMIT:why="交易凭据已满。"
 out.collect_reason=why
 out.sell_reason=why
 if why.is_empty() and int(archive.collectibles)>=Portfolio.COLLECTION_LIMIT:out.collect_reason="收藏展柜已满；不会覆盖旧藏品。"
 if why.is_empty() and int(_farm.coins)>Portfolio.MAX_WALLET-credit:out.sell_reason="钱袋已到上限，不能收下这笔款。"
 out.can_collect=out.collect_reason.is_empty()
 out.can_sell=out.sell_reason.is_empty()
 return out

func collection_view()->Dictionary:
 return Portfolio.catalog(_data.get("portfolio",Portfolio.empty()))

func collection_item(id:String)->Dictionary:
 return Portfolio.item(_data.get("portfolio",Portfolio.empty()),id)

func settle_collect(expected_id:String)->bool:
 return _settle_exchange(expected_id,0,false)

func settle_sell(expected_id:String,expected_credit:int)->bool:
 return _settle_exchange(expected_id,expected_credit,true)

func _settle_exchange(expected_id:String,expected_credit:int,sell:bool)->bool:
 if not _available():return false
 var quote:=exchange_view()
 if not quote.ready or expected_id!=quote.id:return _block("当前待交付工件已变化，请重新核对。")
 if sell and expected_credit!=int(quote.credit):return _block("出售报价已变化，请重新核对。")
 if sell and not quote.can_sell:return _block(quote.sell_reason)
 if not sell and not quote.can_collect:return _block(quote.collect_reason)
 var next:=snapshot()
 if not next.has("portfolio"):next["portfolio"]=Portfolio.empty()
 var credit:=int(quote.credit) if sell else 0
 next.portfolio.records.append({"id":expected_id,"disposition":"sell" if sell else "collect","credit":credit,
  "cost":quote.cost,"lot":next.lot,"specimen":next.specimen,"saw":next.saw,"finish":next.finish})
 next.phase="empty"
 next.lot=""
 next.face=""
 for key in ["intake","specimen","saw","finish"]:next.erase(key)
 return _commit(next,int(_farm.coins)+credit)


## The new machine works only on an owned, versioned specimen. Opening it is
## a view, not a new receipt or transport of another player's stone.
func _saw_enabled()->bool:
 return _data.phase=="rough" and _data.has("specimen")

func saw_view()->Dictionary:
 var blank:={"enabled":false,"lot":"","specimen":{},"selected":"","pieces":{},"active":{},"draft":{},"history":[],"limit":Saw.MAX_CUTS,"remaining":0}
 if not _saw_enabled():return blank
 var state:Dictionary=_data.get("saw",Saw.empty())
 var pieces:=Saw.replay(state.history,int(_data.specimen.seed),_data.lot,int(_data.specimen.version))
 if not pieces.has(state.selected):return blank
 var current:Dictionary=state.draft.duplicate(true)
 if not current.is_empty():
  current["normal"]=Saw.normal_of(current)
  current["offset_m"]=Saw.offset_of(current)
 return {"enabled":true,"lot":_data.lot,"specimen":_data.specimen.duplicate(true),"selected":state.selected,
  "pieces":pieces,"active":pieces[state.selected],"draft":current,"history":state.history.duplicate(true),
  "limit":Saw.MAX_CUTS,"remaining":Saw.MAX_CUTS-state.history.size()}

func saw_prepare(normal:Vector3,offset_m:float)->bool:
 if not _available():return false
 if not _saw_enabled():return _block("自由切割仅用于已买下、还没有固定切面的新版原石。")
 if _finish_locked():return _block("此工件已固定到加工台，不能覆盖已有的加工记录。")
 var plane:=Saw.plane(normal,offset_m)
 if plane.is_empty():return _block("切割平面无效。")
 var next:=snapshot()
 if not next.has("saw"):next["saw"]=Saw.empty()
 var state:Dictionary=next.saw
 if state.history.size()>=Saw.MAX_CUTS:return _block("此石已达到本轮允许的连续切割次数。")
 if state.stroke_seq>=Saw.MAX_STROKES:return _block("此石的切割操作序号已用完。")
 if not state.draft.is_empty() and int(state.draft.progress_q)>0:return _block("已有切缝；请先按原角度继续。")
 state.stroke_seq+=1
 plane["token"]=Saw.token_base(_data.specimen.id)+int(state.stroke_seq)
 plane["parent"]=state.selected
 plane["progress_q"]=0
 state.draft=plane
 if not Saw.valid(state,_data.specimen.id,int(_data.specimen.seed),_data.lot,int(_data.specimen.version)):
  return _block("锯缝没有形成两个有效工件，请调整角度或位置。")
 return _commit(next,int(_farm.coins))

func saw_advance(token:int,progress_q:int)->bool:
 if not _available():return false
 if not _saw_enabled() or not _data.has("saw"):return _block("当前没有已锁定的切缝。")
 var previous:Dictionary=_data.saw.draft
 if previous.is_empty() or token!=int(previous.token):return _block("这次锯切已结束或已被替换。")
 if progress_q<=int(previous.progress_q) or progress_q>1000:return _block("未增加有效切割进度。")
 var next:=snapshot()
 if progress_q==1000:
  var result:=Saw.completed(previous)
  next.saw.history.append(result)
  next.saw.selected=result.negative
  if next.has("finish"):next.finish.piece_id=result.negative
  next.saw.draft={}
 else:next.saw.draft.progress_q=progress_q
 return _commit(next,int(_farm.coins))

func saw_select(piece_id:String)->bool:
 if not _available():return false
 if not _saw_enabled() or not _data.has("saw"):return _block("台上没有已分开的工件。")
 if _finish_locked():return _block("加工记录已锁定当前工件。")
 var view:=saw_view()
 if not view.draft.is_empty():return _block("先完成或取消当前锯切，再更换工件。")
 if piece_id==view.selected or not view.pieces.has(piece_id):return _block("请选择仍在台上的另一块工件。")
 var next:=snapshot()
 next.saw.selected=piece_id
 if next.has("finish"):next.finish.piece_id=piece_id
 return _commit(next,int(_farm.coins))

func saw_cancel(token:int)->bool:
 if not _available():return false
 if not _saw_enabled() or not _data.has("saw"):return _block("当前没有可取消的切缝。")
 var draft:Dictionary=_data.saw.draft
 if draft.is_empty() or token!=int(draft.token):return _block("该切缝已经失效。")
 if int(draft.progress_q)!=0:return _block("刀已进入原石，不能擦除切缝。")
 var next:=snapshot()
 next.saw.draft={}
 return _commit(next,int(_farm.coins))

func _finish_locked()->bool:
 return _data.has("finish") and not Finish.idle(_data.finish,_data.saw.selected)

func _finish_eligible()->bool:
 return _saw_enabled() and _data.has("saw") and not _data.saw.history.is_empty() and _data.saw.draft.is_empty()

## The spoke of the saw never consumes a finishing receipt. The workbench can
## still render other J3 offspring, but this pass clamps just one surviving leaf.
func finish_view()->Dictionary:
 var empty:={"enabled":false,"locked":false,"lot":"","specimen":{},"selected":"","active":{},"pieces":{},
  "faces":[],"face":-1,"facet":{},"stage":"","draft":{},"history":[],"certificate":{},"volume_m3":0.,"dust_m3":0.}
 if not _finish_eligible():return empty
 var base:=saw_view()
 var selected:String=base.selected
 var state:Dictionary=_data.get("finish",Finish.empty(selected))
 var result:=Finish.replay(base.active,state.history)
 if result.is_empty():return empty
 var active:Dictionary=result.piece
 var faces:=Finish.Geom.faces(active)
 var facet:Dictionary=result.face.duplicate(true)
 var pending:Dictionary=state.draft.duplicate(true)
 var key:String=facet.get("key",pending.get("face_key",""))
 var index:=-1
 for i in faces.size():
  if faces[i].key==key:
   index=i
   break
 if index>=0:
  facet=faces[index].duplicate(true)
  facet["stage"]=state.history.size()
 if not pending.is_empty():pending["face_index"]=index
 var steps:int=state.history.size()
 var stage:String=Finish.STAGES[steps] if steps<Finish.STAGES.size() else ("complete" if state.certified else "inspect")
 var cert:=Finish.certificate(result,base.specimen.id,selected,base.lot) if state.certified else {}
 var pieces:Dictionary=base.pieces
 pieces[selected]=active
 return {"enabled":true,"locked":_finish_locked(),"lot":base.lot,"specimen":base.specimen,"selected":selected,
  "active":active,"pieces":pieces,"faces":faces,"face":index,"facet":facet,"draft":pending,"history":state.history.duplicate(true),
  "stage":stage,"certificate":cert,"volume_m3":float(active.volume),"dust_m3":result.dust_m3}

func finish_prepare(face_index:int=-1)->bool:
 if not _available():return false
 if not _finish_eligible():return _block("先在自由锯完成切割，再选择有真实切面的工件。")
 var current:=finish_view()
 if not current.draft.is_empty():return _block("已经夹紧这道工序。")
 var next:=snapshot()
 if not next.has("finish"):next["finish"]=Finish.empty(current.selected)
 var state:Dictionary=next.finish
 var step:int=state.history.size()
 if step>=Finish.STAGES.size():return _block("粗磨、细磨和抛光已完成，可以鉴定。")
 if int(state.seq)>=Finish.MAX_ATTEMPTS:return _block("当前工件的加工操作序号已用完。")
 var index:=face_index if face_index>=0 else int(current.face)
 if index<0 or index>=current.faces.size():return _block("请选择一个实际锯开的切面。")
 if step>0 and index!=int(current.face):return _block("后续工序要沿着已加工的同一切面。")
 state.seq+=1
 state.draft={"token":Finish.token_base(_data.specimen.id,state.piece_id)+int(state.seq),"stage":step,
  "face_key":current.faces[index].key,"depth_um":int(Finish.DEPTH_UM[step]),"progress_q":0}
 if not Finish.valid(state,_data.specimen.id,state.piece_id,saw_view().active):
  return _block("这个切面没有足够厚度或面积，不能再磨掉规定的石料。")
 return _commit(next,int(_farm.coins))

func finish_advance(token:int,progress_q:int)->bool:
 if not _available():return false
 if not _finish_eligible() or not _data.has("finish"):return _block("当前没有夹紧的加工工序。")
 var draft:Dictionary=_data.finish.draft
 if draft.is_empty() or int(draft.token)!=token:return _block("这道工序已完成、已取消或已更换。")
 if progress_q<=int(draft.progress_q) or progress_q>1000:return _block("未增加有效加工进度。")
 var next:=snapshot()
 if progress_q==1000:
  next.finish.history.append(Finish.completed(draft))
  next.finish.draft={}
 else:next.finish.draft.progress_q=progress_q
 return _commit(next,int(_farm.coins))

func finish_cancel(token:int)->bool:
 if not _available():return false
 if not _finish_eligible() or not _data.has("finish"):return _block("当前没有可取消的加工工序。")
 var draft:Dictionary=_data.finish.draft
 if draft.is_empty() or int(draft.token)!=token:return _block("该工序已经失效。")
 if int(draft.progress_q)!=0:return _block("工具已接触，请沿同一切面继续。")
 var next:=snapshot()
 next.finish.draft={}
 return _commit(next,int(_farm.coins))

func finish_certify()->bool:
 if not _available():return false
 if not _finish_eligible() or not _data.has("finish"):return _block("没有可鉴定的加工件。")
 var receipt:Dictionary=_data.finish
 if receipt.certified:return _block("此工件已签发证书。")
 if receipt.history.size()!=Finish.STAGES.size() or not receipt.draft.is_empty():return _block("请先完成粗磨、细磨和抛光。")
 var next:=snapshot()
 next.finish.certified=true
 return _commit(next,int(_farm.coins))


func cut(face:String) -> bool:
 if not _available():return false
 if _data.phase!="rough" or face not in FACES:return _block("请先选择原石及切面。")
 if int(_data.get("specimen",{}).get("version",1))>=2:return _block("这块翡翠请在实体切割台加工，旧手记不会替换其真实几何。")
 if _data.album.get(_data.lot,{}).has(face):return _block("这个切面已有标本，试试另一面。")
 var next:=snapshot()
 if _data.has("saw") and (not _data.saw.draft.is_empty() or not _data.saw.history.is_empty()):
  return _block("此石已进入自由切割，不能用固定切向覆盖已有工件。")
 next.erase("saw")
 next.phase="cut"
 next.face=face
 return _commit(next,int(_farm.coins))
func appraise() -> bool:
 if not _available():return false
 if _data.phase!="cut":return _block("请先切开石料，再送到鉴定灯下。")
 var next:=snapshot()
 if not next.album.has(next.lot):next.album[next.lot]={}
 next.album[next.lot][next.face]=true
 next.last={"lot":next.lot,"face":next.face}
 if next.has("specimen"):
  if not next.has("specimens"):next["specimens"]={}
  if not next.specimens.has(next.lot):next.specimens[next.lot]={}
  next.specimens[next.lot][next.face]=next.specimen
  next.erase("specimen")
 next.erase("intake")
 next.phase="empty"
 next.lot=""
 next.face=""
 return _commit(next,int(_farm.coins))
