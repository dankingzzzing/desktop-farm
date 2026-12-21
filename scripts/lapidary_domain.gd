extends RefCounted
## Fixed fictional materials, entirely independent of casino chips or market prices.
## The slot receipt commits before publishing a new specimen, grade or balance.
signal updated

const LOT_ORDER := ["dew", "apricot", "violet"]
const FACES := ["along", "across"]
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
 return true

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
 return _commit(next,int(_farm.coins)-price)
func cut(face:String) -> bool:
 if not _available():return false
 if _data.phase!="rough" or face not in FACES:return _block("请先选择原石及切面。")
 if _data.album.get(_data.lot,{}).has(face):return _block("这个切面已有标本，试试另一面。")
 var next:=snapshot()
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
 next.phase="empty"
 next.lot=""
 next.face=""
 return _commit(next,int(_farm.coins))
