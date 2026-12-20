extends RefCounted
## Manure is an additive pen by-product, entirely separate from animal yield.
## One deliberate active-time batch. Only a persisted completion is collectible.
signal manure_deposited(pen: String)

const Layout:=preload("res://scripts/ranch_layout.gd")
const PENS:=["poultry","cattle","sheep","pigs","rabbits"]
const PEN_CAP:=2
const PEN_INTERVAL:=30.0
const MANURE_CAP:=8
const FERTILIZER_CAP:=6
const COST:=2
const BATCH:=2
const DURATION:=40.0

var farm: Node
var _data:Dictionary={}
var _working:=false
var _retry:=0.0

func setup(owner: Node,saved: Variant=null) -> void:
 farm=owner
 _working=false
 _retry=0.
 var source:Dictionary=saved if saved is Dictionary else {}
 _data={"manure":_count(source.get("manure",0),MANURE_CAP),
  "fertilizer":_count(source.get("fertilizer",0),FERTILIZER_CAP),"remaining":-1.0,"pens":{}}
 var left:Variant=source.get("remaining",-1.)
 if _number(left) and left>=0. and left<=DURATION:_data.remaining=float(left)
 var stored:Variant=source.get("pens",{})
 for key:String in PENS:
  var pen:Variant=stored.get(key,{}) if stored is Dictionary else {}
  if not pen is Dictionary:continue
  var ready:=_count(pen.get("ready",0),PEN_CAP)
  var progress:Variant=pen.get("progress",0.)
  _data.pens[key]={"ready":ready,"progress":float(progress) if ready<PEN_CAP and _number(progress) and progress>=0. and progress<PEN_INTERVAL else 0.}

# Fast world view for the five physical pen bedding spots; no deep copies,
# roster walks, save writes or gameplay transitions during aiming.
func ready_in_pen(pen:String)->int:
 return int(_data.get("pens",{}).get(pen,{}).get("ready",0))

func bucket_room()->int:
 return MANURE_CAP-int(_data.get("manure",0))

# Narrow, allocation-light lookup for the one close-up bin, unlike the
# management report which also counts every eligible resident.
func world_bin()->Dictionary:
 var st:float=_data.get("remaining",-1.)
 var why:String=_block()
 if st>0.:return {"stage":"processing","label":"发酵中 · 还需 %d 秒"%ceili(st),"enabled":false}
 if st==0.:
  why=_collect_reason(why)
  return {"stage":"ready","label":"取出熟肥 ×%d"%BATCH if why.is_empty() else why,"enabled":why.is_empty()}
 why=_start_reason(why)
 return {"stage":"idle","label":"投入 %d 份粪料"%COST if why.is_empty() else why,"enabled":why.is_empty()}

func can_dress_plot(index:int)->bool:
 return _fertilize_reason(index,_block()).is_empty()

func _number(value: Variant) -> bool:
 return (value is int or value is float) and is_finite(float(value))

func _count(value: Variant,maximum: int) -> int:
 if not _number(value) or value<0 or value>maximum or value!=floorf(float(value)):return 0
 return int(value)

func settings() -> Dictionary:
 return _data.duplicate(true)

func _occupants() -> Dictionary:
 var counts:Dictionary={}
 for animal:Dictionary in farm.animals:
  var type:=str(animal.get("type",""))
  var zone:=Layout.zone_for(type)
  if zone not in PENS or farm.is_baby(animal) or farm.outposts.habitat(animal)!=type:continue
  if not farm.construction.built("coop" if zone=="poultry" else "barns"):continue
  if minf(float(animal.get("hunger",0.)),float(animal.get("thirst",0.)))<45.:continue
  counts[zone]=int(counts.get(zone,0))+1
 return counts

func _block() -> String:
 if _working:return "这项操作正在保存，请稍候。"
 if farm.paused:return "请先解除暂停。"
 if farm.save_blocked():return "存档不可写，原有材料和进度保持不变。"
 return ""

func _start_reason(block: String) -> String:
 if not block.is_empty():return block
 if float(_data.remaining)>0.:return "已经有一批正在堆肥。"
 if float(_data.remaining)==0.:return "先收取已经成熟的堆肥。"
 if int(_data.manure)<COST:return "投料需要 %d 份粪肥。"%COST
 return ""

func _collect_reason(block: String) -> String:
 if not block.is_empty():return block
 if float(_data.remaining)>0.:return "这一批还在堆肥。"
 if float(_data.remaining)<0.:return "目前没有堆肥。"
 if int(_data.fertilizer)+BATCH>FERTILIZER_CAP:return "肥料箱放不下整批；先给田畦施肥。"
 return ""

func _fertilize_reason(index: int,block: String) -> String:
 if not block.is_empty():return block
 if index<0 or index>=farm.plots.size() or not farm.fields.is_open(Layout.field_for_plot(index)) or not farm.construction.plot_open(index):
  return "请选择已开垦的田畦。"
 var reason:String=farm.cultivation.compost_block_reason(farm.plots[index])
 if not reason.is_empty():return reason
 if int(_data.fertilizer)<1:return "肥料箱是空的，先收取成熟堆肥。"
 return ""

func status(index: int=-1) -> Dictionary:
 var remaining:=float(_data.get("remaining",-1.))
 var block:=_block()
 var counts:=_occupants()
 var pens:Array[Dictionary]=[]
 for key:String in PENS:
  var pen:Dictionary=_data.pens.get(key,{})
  var occupants:=int(counts.get(key,0))
  var ready:=int(pen.get("ready",0))
  var reason:=block
  if reason.is_empty() and ready>0 and int(_data.manure)>=MANURE_CAP:reason="粪肥桶已满，先去堆肥。"
  if reason.is_empty() and ready==0:
   reason="等待健康成年动物留在已建圈舍。" if occupants==0 else "等待圈舍积攒。"
  pens.append({"key":key,"name":Layout.ZONES[key].name,"ready":ready,"occupants":occupants,
   "progress":float(pen.get("progress",0.)),"can_collect":reason.is_empty(),"reason":reason})
 var start_reason:=_start_reason(block)
 var collect_reason:=_collect_reason(block)
 var fertilize_reason:=_fertilize_reason(index,block)
 var applied:bool=index>=0 and index<farm.plots.size() and farm.plots[index].get("crop","")!="" and farm.plots[index].get("gene_compost",false)==true
 return {"stage":"idle" if remaining<0. else ("ready" if remaining==0. else "processing"),
  "manure":_data.manure,"manure_cap":MANURE_CAP,"fertilizer":_data.fertilizer,"fertilizer_cap":FERTILIZER_CAP,
  "remaining":maxf(0.,remaining),"duration":DURATION,"pen_interval":PEN_INTERVAL,"pen_cap":PEN_CAP,
  "active":remaining>=0.,"ready":remaining==0.,"cost":COST,"batch":BATCH,"pens":pens,"applied":applied,
  "can_start":start_reason.is_empty(),"start_reason":start_reason,"can_collect":collect_reason.is_empty(),
  "collect_reason":collect_reason,"can_fertilize":fertilize_reason.is_empty(),"fertilize_reason":fertilize_reason}

func collect_manure(key: String) -> bool:
 if key not in PENS or not _block().is_empty():return false
 var next:=settings()
 var pen:Dictionary=next.pens.get(key,{})
 var amount:=mini(MANURE_CAP-int(next.manure),int(pen.get("ready",0)))
 if amount<=0:return false
 next.manure+=amount
 pen.ready-=amount
 return _commit(next,"已收集 %d 份粪肥。"%amount)

func start() -> bool:
 if not _start_reason(_block()).is_empty():return false
 var next:=settings()
 next.manure-=COST
 next.remaining=DURATION
 return _commit(next,"堆肥开始了，在线照料时会逐渐成熟。")

func collect() -> bool:
 if not _collect_reason(_block()).is_empty():return false
 var next:=settings()
 next.fertilizer+=BATCH
 next.remaining=-1.
 return _commit(next,"已收好 %d 份肥料。"%BATCH)

func fertilize(index: int) -> bool:
 if not _fertilize_reason(index,_block()).is_empty():return false
 var plot:Dictionary=farm.cultivation.compost_plan(farm.plots[index])
 if plot.is_empty():return false
 var next:=settings()
 next.fertilizer-=1
 return _commit(next,"这一畦已施肥；只影响本茬尚未揭晓的性状。",index,plot)

func tick(delta: float) -> void:
 if farm==null or not _block().is_empty() or delta<=0. or not is_finite(delta):return
 # Skip during setup, when a script is called as part of a snapshot load, or
 # when no online ticks reach this simulation. Never use calendar wall time.
 _retry=maxf(0.,_retry-delta)
 var counts:=_occupants()
 if counts.is_empty() and float(_data.remaining)<=0.:return
 var next:=settings()
 var boundary:=false
 var deposits:Array[String]=[]
 for key:String in counts:
  var pen:Dictionary=next.pens.get_or_add(key,{"ready":0,"progress":0.})
  if int(pen.ready)>=PEN_CAP:continue
  pen.progress=minf(PEN_INTERVAL,float(pen.progress)+delta)
  if float(pen.progress)>=PEN_INTERVAL:
   pen.ready+=1
   deposits.append(key)
   pen.progress=0.0
   boundary=true
 if float(next.remaining)>0.:
  next.remaining=maxf(0.,float(next.remaining)-delta)
  boundary=boundary or float(next.remaining)==0.
 if not boundary:
  _data=next
 elif _retry<=0.:
  # An entire set of accrued pen/compost transitions in one slot revision.
  # On write failure keep both previous resources and progress visible.
  if not _commit(next,"",-1,{},false):_retry=4.
  else:
   for pen in deposits:manure_deposited.emit(pen)

func _commit(next: Dictionary,text: String,index: int=-1,plot: Dictionary={},notify: bool=true) -> bool:
 if not _block().is_empty():return false
 _working=true
 var ok:bool=farm._write_compost(next,index,plot)
 if ok:
  _data=next
  if index>=0:
   farm.plots[index].clear()
   farm.plots[index].merge(plot)
 # Keep the reentry guard until all synchronous listeners have returned.
 farm.save_status_changed.emit()
 if ok and notify:
  if not text.is_empty():farm.message.emit(text)
  if index>=0:farm.farm_action.emit("fertilize",index)
 _working=false
 if ok and notify:farm.changed.emit()
 return ok
