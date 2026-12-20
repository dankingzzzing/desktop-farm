extends RefCounted

const Layout=preload("res://scripts/ranch_layout.gd")
const EXTENSION:=2
const BREEDING:=3
const DEW:=4
const SUN:=5
const CLEARING_COST:=150
const DEW_COST:=320
const SUN_COST:=460
const RESERVOIR_COST:=180
const SPECIALTY_COST:=300
const SOIL_COST:=240
const CONDUIT_COST:=360
const SOIL_GROWTH:=1.20
const HARVEST_TARGET:=6
const VARIETY_TARGET:=2
const ELEMENT_VARIETY_TARGET:=2
const MAX_LEVEL:=5
const SPECIALTIES:={"quality":"精品","giant":"育种"}
const UPGRADES:={
 "":{"name":"蓄水设施","coins":RESERVOIR_COST,"cargo":{},"effect":"有效浇水储存一次补浇。"},
 "quality":{"name":"精品专精","coins":SPECIALTY_COST,"cargo":{},"effect":"湿润且无草无虫的作物更容易长成高星。"},
 "giant":{"name":"育种专精","coins":SPECIALTY_COST,"cargo":{},"effect":"巨果试验的巨果概率提高 3 个百分点。"},
 "soil":{"name":"沃土改良","coins":SOIL_COST,"cargo":{"wheat":6},"effect":"下一轮播种的作物生长速度提高 20%。"},
 "conduit":{"name":"元素晶埂","coins":CONDUIT_COST,"cargo":{"ember_pepper":1,"dew_mint":1,"wind_bell":1},"effect":"下一轮播种的元素作物多收 1 份，可与田地适性叠加。"}
}
var farm: Node

func setup(owner: Node) -> void:
 farm=owner
 var saved: Variant=farm.progress_data.get("fields")
 var data: Dictionary=saved if saved is Dictionary else {}
 var previous: Variant=data.get("upgrades")
 var upgrades: Dictionary={}
 for section in Layout.FIELD_SECTIONS.size():
  if not is_open(section):continue
  var key:=str(section)
  var row: Variant=previous.get(key) if previous is Dictionary else null
  if not row is Dictionary:continue
  var crop_specialty: Variant=row.get("specialty","")
  if not crop_specialty is String or not SPECIALTIES.has(crop_specialty):crop_specialty=""
  var field_level:=clampi(int(row.get("level",1)),1,MAX_LEVEL)
  if field_level==1:crop_specialty=""
  elif crop_specialty=="":field_level=mini(field_level,2)
  else:field_level=maxi(field_level,3)
  upgrades[key]={"level":field_level,"specialty":crop_specialty}
 var crops: Dictionary={}
 var known: Variant=data.get("quality_crops")
 if known is Dictionary:
  for crop in known:
   if farm.CROP_DATA.has(crop) and known[crop]==true:crops[crop]=true
 farm.progress_data["fields"]={"upgrades":upgrades,"quality_crops":crops,"quality_harvests":clampi(int(data.get("quality_harvests",0)),0,HARVEST_TARGET)}

func state() -> Dictionary:
 return farm.progress_data["fields"]

func is_open(section: int) -> bool:
 return section>=0 and section<Layout.FIELD_SECTIONS.size() and farm.construction.plot_open(section*Layout.PLOTS_PER_FIELD)

func level(section: int) -> int:
 return int(state().upgrades.get(str(section),{}).get("level",1)) if is_open(section) else 0

func specialty(section: int) -> String:
 return state().upgrades.get(str(section),{}).get("specialty","") if is_open(section) else ""

func progress_text(compact: bool=false) -> String:
 var pattern: String="三星 %d/%d · 品种 %d/%d" if compact else "三星及以上收获 %d / %d 畦 · 作物品种 %d / %d"
 return pattern%[state().quality_harvests,HARVEST_TARGET,mini(state().quality_crops.size(),VARIETY_TARGET),VARIETY_TARGET]

func affinity(section: int) -> String:
 return Layout.FIELD_SECTIONS[section].get("affinity","")

func element_varieties() -> int:
 var count:=0
 for spec in farm.elements.TYPES.values():
  if int(farm.harvest_records.get(spec.crop,0))>0:count+=1
 return count

func unlock_cost(section: int) -> int:
 return {EXTENSION:CLEARING_COST,DEW:DEW_COST,SUN:SUN_COST}.get(section,0)

func unlock_hint(section: int,compact: bool=false) -> String:
 var requirements:=""
 match section:
  1:return "开荒手账 · 菜田升到二级，接通南渠。"
  EXTENSION:
   if not is_open(1):return "接通南渠" if compact else "先从开荒手账将菜田升到二级，接通南渠。"
   requirements="修通水渠" if compact else "完成溪谷复兴第 1 章，修通水渠"
   if farm.campaign.chapter()>=1:requirements="水渠已修通"
   if compact and farm.campaign.chapter()>=1:return "清整 %d 金币"%CLEARING_COST
  BREEDING:
   if is_open(EXTENSION):return progress_text(compact)
   return "先开垦扩建田" if compact else "先开垦扩建田，再累计收获 6 畦三星及以上作物，涵盖至少 2 种。"
  DEW:
   if compact:
    if not is_open(BREEDING):return "先开垦试验田"
    return "复兴第 2 章" if farm.campaign.chapter()<2 else "清整 %d 金币"%DEW_COST
   requirements="开垦育种试验田，完成溪谷复兴第 2 章（%d / 2）。"%mini(farm.campaign.chapter(),2)
  SUN:
   if compact:
    if not is_open(DEW):return "先开垦露水田"
    if element_varieties()>=ELEMENT_VARIETY_TARGET:return "清整 %d 金币"%SUN_COST
    return "元素作物 %d / %d"%[mini(element_varieties(),ELEMENT_VARIETY_TARGET),ELEMENT_VARIETY_TARGET]
   requirements="开垦露水田，并亲自收获过 %d 种元素作物（%d / %d）。"%[ELEMENT_VARIETY_TARGET,mini(element_varieties(),ELEMENT_VARIETY_TARGET),ELEMENT_VARIETY_TARGET]
 var cost:=unlock_cost(section)
 return requirements+"\n清整费 %d / %d 金币"%[mini(farm.coins,cost),cost]

func can_unlock(section: int) -> bool:
 if farm.paused or section<EXTENSION or section>=Layout.FIELD_SECTIONS.size() or is_open(section):return false
 if not is_open(section-1) or farm.coins<unlock_cost(section):return false
 match section:
  EXTENSION:return farm.campaign.chapter()>=1
  BREEDING:return int(state().quality_harvests)>=HARVEST_TARGET and state().quality_crops.size()>=VARIETY_TARGET
  DEW:return farm.campaign.chapter()>=2
  SUN:return element_varieties()>=ELEMENT_VARIETY_TARGET
 return false

func unlock(section: int) -> bool:
 if not can_unlock(section):return false
 var original_size: int=farm.plots.size()
 var original_coins: int=farm.coins
 var original_gates: Dictionary=farm.gates.duplicate()
 farm.coins-=unlock_cost(section)
 if section==EXTENSION:farm.gates["field_link"]=true
 farm.gates[Layout.FIELD_SECTIONS[section].gate]=true
 for index in Layout.field_plots(section):
  var plot: Dictionary={"crop":"","progress":0.0,"watered":false}
  farm.cultivation.upgrade(plot,index)
  farm.plots.append(plot)
 if not farm.save_game():
  farm.plots.resize(original_size)
  farm.coins=original_coins
  farm.gates=original_gates
  farm.message.emit("开地暂未保存，请重试")
  return false
 farm.changed.emit()
 farm.message.emit("%s已开垦 · 新增 %d 畦"%[Layout.FIELD_SECTIONS[section].name,Layout.PLOTS_PER_FIELD])
 return true

func record_harvest(crop: String,stars: int) -> void:
 if stars<3 or not is_open(EXTENSION) or is_open(BREEDING):return
 var data:=state()
 data.quality_harvests=mini(HARVEST_TARGET,int(data.quality_harvests)+1)
 data.quality_crops[crop]=true

func available_upgrades(section: int) -> Array:
 match level(section):
  1:return [""]
  2:return SPECIALTIES.keys()
  3:return ["soil"]
  4:return ["conduit"]
 return []

func can_upgrade(section: int,choice: String="") -> bool:
 if farm.paused or choice not in available_upgrades(section):return false
 var spec: Dictionary=UPGRADES[choice]
 if farm.coins<int(spec.coins):return false
 for item in spec.cargo:
  if int(farm.inventory.get(item,0))<int(spec.cargo[item]):return false
 return true

func upgrade(section: int,choice: String="") -> bool:
 if not can_upgrade(section,choice):return false
 var next:=level(section)+1
 var upgrades: Dictionary=state().upgrades
 var key:=str(section)
 var previous: Variant=upgrades.get(key)
 var original_coins: int=farm.coins
 var spec: Dictionary=UPGRADES[choice]
 var original_inventory: Dictionary=farm.inventory.duplicate(true)
 var original_lots: Dictionary=farm.inventory_lots.duplicate(true)
 for item in spec.cargo:farm.lots.take(item,int(spec.cargo[item]),1,"",false,true)
 farm.coins-=int(spec.coins)
 upgrades[key]={"level":next,"specialty":choice if next==3 else specialty(section)}
 if not farm.save_game():
  if previous==null:upgrades.erase(key)
  else:upgrades[key]=previous
  farm.coins=original_coins
  farm.inventory=original_inventory;farm.inventory_lots=original_lots
  farm.message.emit("田区升级暂未保存，请重试")
  return false
 farm.changed.emit()
 farm.message.emit("%s升至 Lv.%d · %s"%[Layout.FIELD_SECTIONS[section].name,next,spec.name])
 return true

func status(section: int) -> Dictionary:
 var empty:=0
 var ripe:=0
 var reserve:=0
 var dry:=0
 var growing:=0
 for index in Layout.field_plots(section):
  if not farm.construction.plot_open(index):continue
  var plot: Dictionary=farm.plots[index]
  if plot.crop=="":empty+=1
  elif float(plot.progress)>=1.:ripe+=1
  else:
   growing+=1
   if float(plot.get("moisture",0.))<=82.:dry+=1
   if int(plot.get("reserve",0))==farm.cultivation.RESERVE_READY:reserve+=1
 return {"empty":empty,"ripe":ripe,"reserve":reserve,"growing":growing,"dry":dry}

func replant_plan(section: int) -> Dictionary:
 var rows: Array[Dictionary]=[]
 var cost:=0
 if is_open(section):
  for index in Layout.field_plots(section):
   if not farm.construction.plot_open(index):continue
   var plot: Dictionary=farm.plots[index]
   var crop: String=plot.get("last_crop","")
   if plot.crop!="" or not farm.CROP_DATA.has(crop):continue
   if not farm.crop_lock_reason(crop).is_empty():continue
   var mode: int=farm.cultivation.seed_mode(crop,int(plot.get("last_style",0)))
   rows.append({"index":index,"crop":crop,"mode":mode})
   cost+=farm.cultivation.seed_cost(crop,mode)
 return {"rows":rows,"cost":cost}

# Never trust a total displayed before a change of section, stock or crop.
func seed_quote(rows: Array) -> Dictionary:
 var total:=0
 var seen: Dictionary={}
 for row in rows:
  if not row is Dictionary or not row.get("index") is int or not row.get("mode") is int or not row.get("crop") is String:
   return {"error":"播种计划不完整"}
  var index: int=row.index
  if index<0 or index>=farm.plots.size() or not farm.construction.plot_open(index):return {"error":"这畦还未整地"}
  if seen.has(index) or farm.plots[index].crop!="":return {"error":"第 %02d 畦已有安排，请检查计划"%(index+1)}
  seen[index]=true
  if not farm.CROP_DATA.has(row.crop):return {"error":"请选择种子"}
  var lock: String=farm.crop_lock_reason(row.crop)
  if lock!="":return {"error":lock}
  if farm.cultivation.seed_mode(row.crop,row.mode)!=row.mode:return {"error":"请选择合适的培育方式"}
  total+=farm.cultivation.seed_cost(row.crop,row.mode)
 return {"cost":total,"shortage":maxi(0,total-farm.seeds)}
