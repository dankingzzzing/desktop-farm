extends RefCounted
## Online crop helpers. One durable work order per interval. A paid workbench
## increases batch breadth, never cadence, output per bed or offline work.
const Layout := preload("res://scripts/ranch_layout.gd")
const KINDS := ["water","harvest","sow","care"]
const INTERVAL := 8.0
const DRY_THRESHOLD := 25.0
const ROW_BEDS := 3
const COOP_LEVEL := 2
const UPGRADE_COST := 120

var farm: Node
var _rows: Dictionary = {}
var _levels: Dictionary = {}
var _manual_holds: Dictionary = {}
var _resume_delays: Dictionary = {}
var _failed_jobs: Dictionary = {}
var _clock := 0.0
var _kind_cursor := 0
var _plot_cursors := [0,0,0,0]
var _working := false

func setup(owner: Node, saved: Variant = null) -> void:
 farm=owner
 _rows.clear()
 _levels.clear()
 var rows: Variant=saved.get("rows") if saved is Dictionary else null
 if rows is Dictionary:
  for section in Layout.FIELD_SECTIONS.size():
   var key:=str(section)
   if not farm.fields.is_open(section) or not rows.get(key) is Dictionary:continue
   for kind: String in KINDS:
    var flag: Variant=rows[key].get(kind,false)
    if flag is bool and flag: _rows.get_or_add(key,{})[kind]=true
 # JSON may decode numbers as float. Accept exactly level 2, not truthy
 # strings/bools or out-of-range and unopened field entries.
 var levels:Variant=saved.get("levels") if saved is Dictionary else null
 if levels is Dictionary:
  for section in Layout.FIELD_SECTIONS.size():
   if not farm.fields.is_open(section):continue
   var lvl:Variant=levels.get(str(section))
   if (lvl is int or lvl is float) and lvl==COOP_LEVEL:_levels[str(section)]=COOP_LEVEL
 for key: String in _rows.keys():
  if not _levels.has(key):_rows[key].erase("care")
  if _rows[key].is_empty():_rows.erase(key)
 _manual_holds.clear()
 _resume_delays.clear()
 _failed_jobs.clear()
 _clock=0.
 _kind_cursor=0
 _plot_cursors=[0,0,0,0]
 _working=false

func _settings_for(rows: Dictionary,levels: Dictionary) -> Dictionary:
 var data:Dictionary={"rows":rows.duplicate(true)}
 if not levels.is_empty():data.levels=levels.duplicate()
 return data

func settings() -> Dictionary:
 return _settings_for(_rows,_levels)

func level(section: int) -> int:
 if farm==null or not farm.fields.is_open(section):return 0
 return COOP_LEVEL if _levels.has(str(section)) else 1

func _water_cap(section: int,lvl: int) -> int:
 return Layout.PLOTS_PER_FIELD if lvl==COOP_LEVEL and farm.irrigation.status(section).installed else ROW_BEDS

func upgrade_status(section: int) -> Dictionary:
 var lvl:=level(section)
 var code:="available"
 if lvl==0:code="locked"
 elif lvl==COOP_LEVEL:code="max_level"
 elif farm.paused:code="paused"
 elif farm.save_blocked():code="save_blocked"
 elif _working:code="busy"
 elif farm.coins<UPGRADE_COST:code="afford"
 var reason:String={
  "locked":"先开垦这块田区。",
  "max_level":"已安装协作工位。",
  "paused":"解除暂停后可以安装。",
  "save_blocked":"存档不可写，未安装或扣费。",
  "busy":"有自动作业正在保存，请稍候。",
  "afford":"安装协作工位需要 %d 金币。"%UPGRADE_COST,
  "available":"一次购买，扩大同一工单覆盖；不会开启自动照料。",
 }.get(code,"")
 return {"level":lvl,"cost":UPGRADE_COST,"can_upgrade":code=="available","reason":reason,"code":code,
  "water_cap":_water_cap(section,lvl) if lvl>0 else 0,
  "harvest_cap":2 if lvl==COOP_LEVEL else lvl,"sow_cap":2 if lvl==COOP_LEVEL else lvl,
  "care_cap":1 if lvl==COOP_LEVEL else 0}

func upgrade(section: int) -> bool:
 if not upgrade_status(section).can_upgrade:return false
 var next:=_levels.duplicate()
 next[str(section)]=COOP_LEVEL
 var next_coins:int=farm.coins-UPGRADE_COST
 _working=true
 var saved:bool=farm._write_automation_settings(_settings_for(_rows,next),next_coins)
 if saved:
  _levels=next
  farm.coins=next_coins
 _working=false
 farm.save_status_changed.emit()
 if saved:farm.changed.emit()
 return saved


func manual_hold(section: int) -> bool:
 return _manual_holds.has(section)

func set_manual_hold(section: int, held: bool) -> bool:
 if farm==null or not farm.fields.is_open(section) or _working:return false
 if manual_hold(section)==held:return true
 if held:
  _manual_holds[section]=true
  _resume_delays.erase(section)
 else:
  _manual_holds.erase(section)
  # Respect the normal cadence after handing the field back. Never wake it on
  # another field's nearly elapsed tick or rewind another field's progress.
  if _rows.has(str(section)):_resume_delays[section]=INTERVAL
 farm.changed.emit()
 return true

func set_option(section: int, kind: String, enabled: bool) -> bool:
 if farm==null or kind not in KINDS or not farm.fields.is_open(section) or farm.save_blocked() or _working:return false
 if enabled and kind=="care" and level(section)!=COOP_LEVEL:return false
 var key:=str(section)
 var current: Dictionary=_rows.get(key,{})
 if bool(current.get(kind,false))==enabled:return true
 var proposed: Dictionary=current.duplicate()
 if enabled:proposed[kind]=true
 else:proposed.erase(kind)
 return _commit_options(section,proposed,[kind])

# One save for the complete plan. Never buy seeds or open a valve implicitly.
func set_rotation(section:int,enabled:bool)->bool:
 if farm==null or _working or farm.save_blocked() or not farm.fields.is_open(section):return false
 var proposed:Dictionary={}
 if enabled:
  for kind in KINDS:
   if kind!="care" or level(section)==COOP_LEVEL:proposed[kind]=true
 if _rows.get(str(section),{})==proposed:return true
 return _commit_options(section,proposed,KINDS)

func _commit_options(section:int,proposed:Dictionary,changed:Array)->bool:
 var key:=str(section)
 var draft:Dictionary=_rows.duplicate(true)
 if proposed.is_empty(): draft.erase(key)
 else:draft[key]=proposed
 _working=true
 var success: bool=farm._write_automation_settings(_settings_for(draft,_levels))
 if success:
  _rows=draft
  for kind in changed:_failed_jobs.erase(_job_key(section,kind))
  if not _rows.has(key):_resume_delays.erase(section)
  if _rows.is_empty():_clock=0.
 _working=false
 farm.save_status_changed.emit()
 if success:farm.changed.emit()
 return success

func _section_block(section: int) -> String:
 if farm==null or not farm.fields.is_open(section):return "locked"
 if manual_hold(section):return "manual_hold"
 if farm.save_blocked():return "save_blocked"
 if farm.paused:return "paused"
 if _resume_delays.has(section):return "resume_wait"
 return ""

func _job_key(section: int, kind: String) -> String:
 return "%d/%s"%[section,kind]

func _record_code(seen: Dictionary, code: String) -> void:
 seen[code]=int(seen.get(code,0))+1

func _first_code(seen: Dictionary, kinds: Array) -> String:
 for code: String in kinds:
  if seen.has(code):return code
 return str(kinds[-1])

func status(section: int) -> Dictionary:
 var block:=_section_block(section)
 var open:=block!="locked"
 var out:={"open":open,"manual_hold":open and manual_hold(section)}
 var chosen: Dictionary=_rows.get(str(section),{})
 var seen:={"water":{},"harvest":{},"sow":{},"care":{}}
 var care_targets: Array[Dictionary]=[]
 var least_seeds:=0
 var crop_lock:=""
 if open:
  for index in Layout.field_plots(section):
   if not _open_bed(index):continue
   _record_code(seen.water,_water_code(index))
   _record_code(seen.harvest,_harvest_code(index))
   var care_state:=_care_code(index)
   _record_code(seen.care,care_state)
   if care_state=="ready":
    care_targets.append({"index":index,"weed":farm.plot_care_mask(index,"weed")!=0,"pest":farm.plot_care_mask(index,"pest")!=0})
   var recipe:=_sow_recipe(index)
   var sow_state:=_sow_code(index,recipe)
   _record_code(seen.sow,sow_state)
   if sow_state=="seed_shortage" and (least_seeds==0 or int(recipe.cost)<least_seeds):
    least_seeds=int(recipe.cost)
   elif sow_state=="crop_locked" and crop_lock.is_empty():crop_lock=recipe.lock
 var intrinsic:={"water":_first_code(seen.water,["ready","valve_closed","rain","pump_off","source_dry","unconnected","reservoir_wait","adequate","no_growing"]),
  "harvest":_first_code(seen.harvest,["ready","growing","no_crop"]),
  "sow":_first_code(seen.sow,["ready","seed_shortage","crop_locked","no_history","occupied"]),
  "care":_first_code(seen.care,["ready","needs_station","clean"])}
 for kind: String in KINDS:
  var count: int=seen[kind].get("ready",0)
  var enabled:=open and bool(chosen.get(kind,false))
  var code: String=block if not block.is_empty() else intrinsic[kind]
  var available:=enabled and block.is_empty() and count>0
  if available and _failed_jobs.has(_job_key(section,kind)):code="write_retry"
  out[kind]=enabled
  # Count is intrinsic plot readiness. The separate available flag includes
  # live dispatch conditions and opt-in, so held work is never described as running.
  out[kind+"_count"]=count
  out[kind+"_available"]=available
  out[kind+"_code"]=code
  var copy:=_status_copy(kind,code,count,least_seeds,crop_lock,enabled,section)
  out[kind+"_reason"]=copy[0]
  out[kind+"_hint"]=copy[1]
 out["care_targets"]=care_targets
 # Primary reason describes the work type as a whole. Also surface the
 # actionable per-bed counts even when another bed is already eligible.
 # Do not treat intentionally unseeded, growing, or otherwise waiting beds
 # as unfinished chores. This is a fresh read-only diagnostic snapshot.
 out["water_fixable"]=_fixable_counts(seen.water,["unconnected"])
 out["sow_fixable"]=_fixable_counts(seen.sow,["seed_shortage","crop_locked"])
 return out

func _fixable_counts(seen: Dictionary,codes: Array) -> Dictionary:
 var out: Dictionary={}
 for code: String in codes:
  if seen.has(code):out[code]=int(seen[code])
 return out

func _status_copy(kind: String,code: String,count: int,least_seeds: int,crop_lock: String,enabled: bool,section:int) -> Array[String]:
 match code:
  "locked":return ["未开垦","先开垦这块田区。"]
  "manual_hold":return ["手动接管中","手动照料不受限制，恢复后沿用原有开关。"]
  "save_blocked":return ["存档不可写 · 停工","先排除存档问题，恢复可写后才能继续。"]
  "paused":return ["已暂停","解除全局暂停后继续。"]
  "resume_wait":return ["已恢复 · 等待下一次检查","不会补做接管期间错过的工作。"]
  "write_retry":return ["上次写入失败 · 没有执行","下个正常间隔再检查，不会再次结算未写入的结果。"]
  "needs_station":return ["工位 II 解锁","升级后可单独启用；仍可手动拔草和除虫。"]
  "clean":return ["暂无待清理的生长中作物","不处理空畦或成熟作物，不消耗堆肥。"]
  "pump_off":return ["水泵已停","在田间铺管的泵站菜单启动水泵；不会改用浇水车。"]
  "source_dry":return ["蓄水池已空","切回泉水补给，或等下雨补充蓄水。"]
  "valve_closed":return ["灌溉阀门已关","打开阀门或手动浇水；该区不会改用浇水车。"]
  "unconnected":return ["缺水田畦未接通管网","在田畦外缘安装喷头，并用连续的水管接回水源。"]
  "rain":return ["雨天无需浇灌","雨水会润湿作物，不会启动灌溉设备。"]
  "reservoir_wait":return ["蓄水设施等待补浇","让已有的蓄水先补浇，不会抢先重复浇。"]
  "adequate":return ["水分足 · 等待土壤变干","水分降到 %d%% 或以下才会灌溉。"%int(DRY_THRESHOLD)]
  "no_growing":return ["没有生长中的作物","空畦和成熟作物不浇；先播种或收获。"]
  "growing":return ["等待作物成熟","未成熟不会收取；你也可以手动照料。"]
  "no_crop":return ["当前没有作物","先播种，成熟后再收获。"]
  "occupied":return ["等待空畦","不会替换还在田里的作物。"]
  "no_history":return ["先手动种一次，记录上茬","空畦有上茬记录后才会按原品种和种植档补种。"]
  "seed_shortage":return ["种子不足 · 最少需要 %d 颗"%least_seeds,"去小商店补充种子；不会自动购买。"]
  "crop_locked":return ["上茬作物尚未解锁",crop_lock]
  "ready":
   var next := "按正常间隔处理。" if enabled else "启用这一项后才会自动处理。"
   match kind:
    "water":
     var cap:=_water_cap(section,level(section))
     var scope:=" 只浇管线可达的待浇田畦；可贯通两排，每次最多六畦。" if cap>ROW_BEDS else " 每次最多浇同排三畦。"
     return ["待浇 %d 畦"%count,next+scope]
    "harvest":
     var scope:=" 同排同作物最多两畦，不自动出售。" if level(section)==COOP_LEVEL else " 不会自动出售。"
     return ["待收 %d 畦 · 入库存"%count,next+scope]
    "sow":
     var scope:=" 同排同作物同种植档最多两畦，按实际种子成本补种。" if level(section)==COOP_LEVEL else " 按上茬的实际种子成本补种。"
     return ["可补种 %d 畦 · 消耗种子"%count,next+scope]
    "care":return ["待巡护 %d 畦"%count,next+" 每次只处理 1 畦的杂草和小虫，不施肥。"]
 return ["等待检查",""]

func _open_bed(index: int) -> bool:
 return index>=0 and index<farm.plots.size() and farm.construction.plot_open(index)

func _water_code(index: int) -> String:
 if not _open_bed(index):return "locked"
 if farm.irrigation.blocks_auto_water(Layout.field_for_plot(index)):return "valve_closed"
 if farm.weather=="rain":return "rain"
 var supply_reason:String=farm.irrigation.supply_block(Layout.field_for_plot(index))
 if not supply_reason.is_empty():return supply_reason
 var p: Dictionary=farm.plots[index]
 if p.crop=="" or float(p.progress)>=1.0:return "no_growing"
 if int(p.get("reserve",0))==farm.cultivation.RESERVE_READY:return "reservoir_wait"
 if float(p.get("moisture",0.))>DRY_THRESHOLD:return "adequate"
 if farm.irrigation.custom_misses_plot(Layout.field_for_plot(index),index):return "unconnected"
 return "ready"

func water_ready(index: int) -> bool:
 return _water_code(index)=="ready"

func _harvest_code(index: int) -> String:
 if not _open_bed(index):return "locked"
 var p: Dictionary=farm.plots[index]
 if p.crop=="":return "no_crop"
 return "ready" if float(p.progress)>=1.0 else "growing"

func harvest_ready(index: int) -> bool:
 return _harvest_code(index)=="ready"

func _care_code(index: int) -> String:
 if not _open_bed(index):return "locked"
 if level(Layout.field_for_plot(index))!=COOP_LEVEL:return "needs_station"
 var p: Dictionary=farm.plots[index]
 if p.crop=="" or float(p.progress)>=1.0:return "clean"
 return "ready" if farm.plot_care_mask(index,"weed")>0 or farm.plot_care_mask(index,"pest")>0 else "clean"

func _sow_recipe(index: int) -> Dictionary:
 if not _open_bed(index):return {}
 var p: Dictionary=farm.plots[index]
 var crop: String=str(p.get("last_crop",""))
 if p.crop!="" or not farm.CROP_DATA.has(crop):return {}
 var mode: int=farm.cultivation.seed_mode(crop,int(p.get("last_style",0)))
 return {"crop":crop,"mode":mode,"cost":farm.cultivation.seed_cost(crop,mode),"lock":farm.crop_lock_reason(crop)}

func _sow_code(index: int, recipe: Dictionary) -> String:
 if not _open_bed(index):return "locked"
 if farm.plots[index].crop!="":return "occupied"
 if recipe.is_empty():return "no_history"
 if not recipe.lock.is_empty():return "crop_locked"
 return "ready" if farm.seeds>=int(recipe.cost) else "seed_shortage"

func sow_plan(index: int) -> Dictionary:
 var plan:=_sow_recipe(index)
 return plan if _sow_code(index,plan)=="ready" else {}

func _enabled(kind: String,index: int) -> bool:
 var section:=Layout.field_for_plot(index)
 return _section_block(section).is_empty() and bool(_rows.get(str(section),{}).get(kind,false))

func _ready_for(kind: String,index: int) -> bool:
 # A manual harvest can synchronously notify observers before its bed clears.
 # Never offer this in-flight bed as an anchor or as an irrigation batch member.
 if not _enabled(kind,index) or farm._harvesting.has(index):return false
 match kind:
  "water":return water_ready(index)
  "harvest":return harvest_ready(index)
  "sow":return not sow_plan(index).is_empty()
  "care":return _care_code(index)=="ready"
 return false

func job_indices(kind: String,index: int) -> Array[int]:
 var indices: Array[int]=[]
 if not _ready_for(kind,index):return indices
 var section:=Layout.field_for_plot(index)
 var lvl:=level(section)
 var row_start:=index-posmod(index,ROW_BEDS)
 if kind=="water":
  var cap:=_water_cap(section,lvl)
  var start:=section*Layout.PLOTS_PER_FIELD if cap>ROW_BEDS else row_start
  for i in range(start,start+cap):
   if _ready_for(kind,i):indices.append(i)
  return indices
 indices.append(index)
 if lvl!=COOP_LEVEL or kind=="care":return indices
 # Keep the anchor first, so the transaction can reproduce the exact choice.
 # Pick at most one other ready plot in the same physical row. Never mix crops
 # or sowing modes; if only one bed is affordable it still gets seeded.
 var primary:=sow_plan(index) if kind=="sow" else {}
 for offset in range(1,ROW_BEDS):
  var other:=row_start+posmod(index-row_start+offset,ROW_BEDS)
  if not _ready_for(kind,other):continue
  if kind=="harvest":
   if farm.plots[other].crop!=farm.plots[index].crop:continue
  else:
   var companion:=sow_plan(other)
   if companion.crop!=primary.crop or companion.mode!=primary.mode:continue
   if farm.seeds<int(primary.cost)+int(companion.cost):continue
  indices.append(other)
  break
 return indices

# Both the actual scheduler and the settings inspector use this exact search.
# A section filter answers a conditional question, not which section wins the
# next global tick. It never advances the cursor or reserves a resource.
func _first_batch(mode: int,section: int=-1) -> Array[int]:
 var none: Array[int]=[]
 var count: int=farm.plots.size()
 if count==0:return none
 var start:=section*Layout.PLOTS_PER_FIELD if section>=0 else 0
 var span:=mini(Layout.PLOTS_PER_FIELD,count-start) if section>=0 else count
 if span<=0:return none
 # A field is contiguous. If the global cursor is outside it, the first bed
 # seen on a circular pass is its first bed. Inspect no unrelated plots.
 var cursor:=posmod(int(_plot_cursors[mode]),count)
 var local_start:=cursor-start if cursor>=start and cursor<start+span else 0
 for offset in span:
  var index:=start+posmod(local_start+offset,span)
  var indices:=job_indices(KINDS[mode],index)
  if not indices.is_empty():return indices
 return none

func preview_batch(section: int,kind: String) -> Dictionary:
 var indices: Array[int]=[]
 var result: Dictionary={"code":"idle","indices":indices,"seed_cost":0}
 var mode:=KINDS.find(kind)
 var block:=_section_block(section)
 if mode<0:result.code="unknown_kind"
 elif not block.is_empty():result.code=block
 elif not bool(_rows.get(str(section),{}).get(kind,false)):result.code="off"
 elif _working or farm._publishing_automation_job:result.code="busy"
 else:
  indices=_first_batch(mode,section)
  if not indices.is_empty():
   if _failed_jobs.has(_job_key(section,kind)):
    result.code="write_retry"
    return result
   result.code="ready"
   result.indices=indices
   if kind=="sow":
    for index in indices:result.seed_cost+=int(sow_plan(index).cost)
 return result

func tick(delta: float) -> void:
 if farm==null or farm.paused or farm.save_blocked() or _working or delta<=0. or not is_finite(delta):return
 var step:=minf(delta,INTERVAL)
 for section: int in _resume_delays.keys():
  var left:=float(_resume_delays[section])-step
  if left<=0.000001:_resume_delays.erase(section)
  else:_resume_delays[section]=left
 if _rows.is_empty():return
 _clock+=step
 if _clock<INTERVAL:return
 # Discard overshoot so reopening or a long frame never queues missed orders.
 _clock=0.
 _working=true
 for cursor in KINDS.size():
  var mode:=(_kind_cursor+cursor)%KINDS.size()
  var kind: String=KINDS[mode]
  var indices:=_first_batch(mode)
  if indices.is_empty():continue
  _kind_cursor=(mode+1)%KINDS.size()
  _plot_cursors[mode]=indices[-1]+1
  var key:=_job_key(Layout.field_for_plot(indices[0]),kind)
  if farm._commit_automation_job(kind,indices):_failed_jobs.erase(key)
  else:_failed_jobs[key]=true
  _working=false
  return
 _working=false
