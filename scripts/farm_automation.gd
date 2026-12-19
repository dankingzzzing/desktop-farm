extends RefCounted
## Online crop helpers. One durable work order per interval; irrigation can
## cover three beds on the same physical row. No offline or catch-up jobs.
const Layout := preload("res://scripts/ranch_layout.gd")
const KINDS := ["water","harvest","sow"]
const INTERVAL := 8.0
const DRY_THRESHOLD := 25.0
const ROW_BEDS := 3

var farm: Node
var _rows: Dictionary = {}
var _clock := 0.0
var _kind_cursor := 0
var _plot_cursors := [0,0,0]
var _working := false
var _last_write_failed := false

func setup(owner: Node, saved: Variant = null) -> void:
 farm=owner
 _rows.clear()
 var rows: Variant=saved.get("rows") if saved is Dictionary else null
 if rows is Dictionary:
  for section in Layout.FIELD_SECTIONS.size():
   var key:=str(section)
   if not farm.fields.is_open(section) or not rows.get(key) is Dictionary:continue
   for kind: String in KINDS:
    var flag: Variant=rows[key].get(kind,false)
    if flag is bool and flag: _rows.get_or_add(key,{})[kind]=true
 _clock=0.
 _kind_cursor=0
 _plot_cursors=[0,0,0]
 _working=false
 _last_write_failed=false

func settings() -> Dictionary:
 return {"rows":_rows.duplicate(true)}

func set_option(section: int, kind: String, enabled: bool) -> bool:
 if farm==null or kind not in KINDS or not farm.fields.is_open(section) or farm.save_blocked() or _working:return false
 var key:=str(section)
 var current: Dictionary=_rows.get(key,{})
 if bool(current.get(kind,false))==enabled:return true
 var draft: Dictionary=_rows.duplicate(true)
 var proposed: Dictionary=draft.get(key,{})
 if enabled:proposed[kind]=true
 else:proposed.erase(kind)
 if proposed.is_empty(): draft.erase(key)
 else:draft[key]=proposed
 _working=true
 var success: bool=farm._write_automation_settings({"rows":draft})
 if success:
  _rows=draft
  _last_write_failed=false
  if _rows.is_empty():_clock=0.
 _working=false
 farm.save_status_changed.emit()
 if success:farm.changed.emit()
 return success

func status(section: int) -> Dictionary:
 var open: bool=farm!=null and farm.fields.is_open(section)
 var out:={"open":open}
 var chosen: Dictionary=_rows.get(str(section),{})
 for kind: String in KINDS:
  out[kind]=open and bool(chosen.get(kind,false))
  out[kind+"_count"]=0
  out[kind+"_reason"]="未开垦"
 if not open:return out

 var empties:=0
 var least_seeds:=0
 var recipe_locked:=false
 for index in Layout.field_plots(section):
  if not _open_bed(index):continue
  var plot: Dictionary=farm.plots[index]
  if water_ready(index):out.water_count+=1
  if harvest_ready(index):out.harvest_count+=1
  if plot.crop!="":continue
  empties+=1
  var plan:=_sow_recipe(index)
  if not plan.is_empty():
   if not plan.lock.is_empty():recipe_locked=true
   elif farm.seeds>=int(plan.cost):out.sow_count+=1
   elif least_seeds==0 or int(plan.cost)<least_seeds:least_seeds=int(plan.cost)
 out.water_reason="雨天无需浇灌" if farm.weather=="rain" else ("待浇 %d 畦"%out.water_count if out.water_count>0 else "等待土壤变干")
 out.harvest_reason="待收 %d 畦 · 入库存"%out.harvest_count if out.harvest_count>0 else "等待作物成熟"
 if out.sow_count>0:out.sow_reason="可补种 %d 畦 · 消耗种子"%out.sow_count
 elif empties==0:out.sow_reason="等待空畦"
 elif least_seeds>0:out.sow_reason="种子不足 · 最少需要 %d 颗"%least_seeds
 elif recipe_locked:out.sow_reason="上茬作物尚未解锁"
 else:out.sow_reason="先手动种一次，记录上茬"
 for kind: String in KINDS:
  if out[kind] and (farm.paused or farm.save_blocked() or _last_write_failed):
   out[kind+"_reason"]="已暂停" if farm.paused else ("存档不可写 · 停工" if farm.save_blocked() else "上次未保存 · 未执行")
 return out

func _open_bed(index: int) -> bool:
 return index>=0 and index<farm.plots.size() and farm.construction.plot_open(index)

func water_ready(index: int) -> bool:
 if not _open_bed(index) or farm.weather=="rain":return false
 var p: Dictionary=farm.plots[index]
 return p.crop!="" and float(p.progress)<1.0 and float(p.get("moisture",0.))<=DRY_THRESHOLD and int(p.get("reserve",0))!=farm.cultivation.RESERVE_READY

func harvest_ready(index: int) -> bool:
 if not _open_bed(index):return false
 var p: Dictionary=farm.plots[index]
 return p.crop!="" and float(p.progress)>=1.0

func _sow_recipe(index: int) -> Dictionary:
 if not _open_bed(index):return {}
 var p: Dictionary=farm.plots[index]
 var crop: String=str(p.get("last_crop",""))
 if p.crop!="" or not farm.CROP_DATA.has(crop):return {}
 var mode: int=farm.cultivation.seed_mode(crop,int(p.get("last_style",0)))
 return {"crop":crop,"mode":mode,"cost":farm.cultivation.seed_cost(crop,mode),"lock":farm.crop_lock_reason(crop)}

func sow_plan(index: int) -> Dictionary:
 var plan:=_sow_recipe(index)
 return plan if not plan.is_empty() and plan.lock.is_empty() and farm.seeds>=int(plan.cost) else {}

func _enabled(kind: String,index: int) -> bool:
 var section:=Layout.field_for_plot(index)
 return farm.fields.is_open(section) and bool(_rows.get(str(section),{}).get(kind,false))

func _ready_for(kind: String,index: int) -> bool:
 if not _enabled(kind,index):return false
 match kind:
  "water":return water_ready(index)
  "harvest":return harvest_ready(index)
  "sow":return not sow_plan(index).is_empty()
 return false

func job_indices(kind: String,index: int) -> Array[int]:
 var indices: Array[int]=[]
 if not _ready_for(kind,index):return indices
 if kind!="water":
  indices.append(index)
  return indices
 var start:=index-posmod(index,ROW_BEDS)
 for i in range(start,start+ROW_BEDS):
  if _ready_for(kind,i):indices.append(i)
 return indices

func tick(delta: float) -> void:
 if _rows.is_empty() or farm.paused or farm.save_blocked() or _working or delta<=0. or not is_finite(delta):return
 _clock+=minf(delta,INTERVAL)
 if _clock<INTERVAL:return
 # Discard overshoot so reopening or a long frame never queues missed orders.
 _clock=0.
 var count: int=farm.plots.size()
 if count==0:return
 _working=true
 for cursor in KINDS.size():
  var mode:=(_kind_cursor+cursor)%KINDS.size()
  var kind: String=KINDS[mode]
  for offset in count:
   var index: int=posmod(_plot_cursors[mode]+offset,count)
   var indices:=job_indices(kind,index)
   if indices.is_empty():continue
   _kind_cursor=(mode+1)%KINDS.size()
   _plot_cursors[mode]=indices[-1]+1
   _last_write_failed=not farm._commit_automation_job(kind,indices)
   _working=false
   return
 _working=false
