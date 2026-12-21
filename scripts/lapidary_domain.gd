extends RefCounted
## Fixed fictional materials, entirely independent of casino chips or market prices.
## The slot receipt commits before publishing a new specimen, grade or balance.
signal updated

const LOT_ORDER := ["dew", "apricot", "violet"]
const FACES := ["along", "across"]
const SPECIMEN_VERSION := 1
const Saw = preload("res://scripts/lapidary_saw_receipt.gd")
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
func setup(owner:Node, saved:Variant=null) -> void:
 _farm=owner
 _data=saved.duplicate(true) if valid(saved) else EMPTY.duplicate(true)
 # JSON numbers parse as floats; keep the public runtime snapshot stable.
 if _data.has("specimen"):_normalize_numbers(_data.specimen)
 if _data.has("saw"):Saw.normalize(_data.saw)
 for faces:Dictionary in _data.get("specimens",{}).values():
  for record:Dictionary in faces.values():_normalize_numbers(record)
 _busy=false
 reason=""
func snapshot() -> Dictionary:
 return _data.duplicate(true)
static func valid(raw:Variant) -> bool:
 if not raw is Dictionary or not raw.has_all(["phase","lot","face","album","last"]):return false
 if not raw.phase is String or not raw.lot is String or not raw.face is String or not raw.album is Dictionary or not raw.last is Dictionary:return false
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
 if phase=="rough" and raw.album.get(raw.lot,{}).size()==FACES.size():return false
 if phase=="cut" and raw.album.get(raw.lot,{}).has(raw.face):return false
 var used:Dictionary={}
 var archive:Variant=raw.get("specimens",{})
 if not archive is Dictionary:return false
 var archived_count:=_album_count(raw.album)
 for lot in archive:
  if not raw.album.has(lot) or not archive[lot] is Dictionary or archive[lot].is_empty():return false
  for face in archive[lot]:
   var record:Variant=archive[lot][face]
   if not raw.album[lot].has(face) or not _valid_specimen(record):return false
   if used.has(record.id) or int(record.id.substr(3))>archived_count:return false
   used[record.id]=true
 if raw.has("specimen"):
  var workpiece:Variant=raw.specimen
  if phase=="empty" or not _valid_specimen(workpiece):return false
  if used.has(workpiece.id) or workpiece.id!="j1-%d"%(archived_count+1):return false
 if raw.has("saw"):
  if phase!="rough" or not raw.has("specimen"):return false
  if not Saw.valid(raw.saw,raw.specimen.id,int(raw.specimen.seed),raw.lot):return false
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
 if not _whole_between(raw.version,SPECIMEN_VERSION,SPECIMEN_VERSION) or not _whole_between(raw.seed,1,2147483647):return false
 if not raw.id is String or not raw.id.begins_with("j1-"):return false
 var suffix:String=raw.id.substr(3)
 return suffix.is_valid_int() and _whole_between(int(suffix),1,LOT_ORDER.size()*FACES.size()) and suffix==str(int(suffix))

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
 var serial:=_album_count(_data.album)+1
 # Local identity/seed: never depends on RNG, the wallet, clock or preview count.
 var seed:=posmod((serial*104729+LOT_ORDER.find(lot)*1299709)*48271,2147483646)+1
 return {"version":SPECIMEN_VERSION,"id":"j1-%d"%serial,"seed":seed}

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

func buy(lot:String) -> bool:
 if not _available():return false
 if not LOTS.has(lot):return _block("请从料架上选一块原石。")
 if _data.phase!="empty":return _block("台上已有一块石料，请先切割和鉴定。")
 if _data.album.get(lot,{}).size()>=FACES.size():return _block("此石的两枚标本已经收齐，无须再购买。")
 var price:int=LOTS[lot].cost
 if _farm.coins<price:return _block("需要 %d 枚农场金币，当前余额不足。"%price)
 var next:=snapshot()
 next.phase="rough"
 next.lot=lot
 next["specimen"]=preview_specimen(lot)
 return _commit(next,int(_farm.coins)-price)
## The new machine works only on an owned, versioned specimen. Opening it is
## a view, not a new receipt or transport of another player's stone.
func _saw_enabled()->bool:
 return _data.phase=="rough" and _data.has("specimen")

func saw_view()->Dictionary:
 var blank:={"enabled":false,"lot":"","specimen":{},"selected":"","pieces":{},"active":{},"draft":{},"history":[],"limit":Saw.MAX_CUTS,"remaining":0}
 if not _saw_enabled():return blank
 var state:Dictionary=_data.get("saw",Saw.empty())
 var pieces:=Saw.replay(state.history,int(_data.specimen.seed),_data.lot)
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
 if not Saw.valid(state,_data.specimen.id,int(_data.specimen.seed),_data.lot):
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
  next.saw.draft={}
 else:next.saw.draft.progress_q=progress_q
 return _commit(next,int(_farm.coins))

func saw_select(piece_id:String)->bool:
 if not _available():return false
 if not _saw_enabled() or not _data.has("saw"):return _block("台上没有已分开的工件。")
 var view:=saw_view()
 if not view.draft.is_empty():return _block("先完成或取消当前锯切，再更换工件。")
 if piece_id==view.selected or not view.pieces.has(piece_id):return _block("请选择仍在台上的另一块工件。")
 var next:=snapshot()
 next.saw.selected=piece_id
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

func cut(face:String) -> bool:
 if not _available():return false
 if _data.phase!="rough" or face not in FACES:return _block("请先选择原石及切面。")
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
 next.phase="empty"
 next.lot=""
 next.face=""
 return _commit(next,int(_farm.coins))
