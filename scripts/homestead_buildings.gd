extends RefCounted

const SAVE_KEY := "homestead"
const ORDER := ["house","fields","coop","warehouse","barns","kitchen","mill"]
const FIELD_COUNTS := [3,6,12,12]
const MATERIALS := {
 "wood":{"name":"木料"},
 "stone":{"name":"石料"}
}
const WAREHOUSE := preload("res://scripts/ranch_layout.gd").WAREHOUSE
# Keep the loading aisle free between the sorting bench and the materials.
const GATHER_NODES := {
 "wood":{"material":"wood","name":"仓边落枝堆","site":"warehouse","point":WAREHOUSE+Vector2(-.76,5.99),"hits":3,"units":3,"seconds":42.,"speed":.80},
 "stone":{"material":"stone","name":"仓边石料堆","site":"warehouse","point":WAREHOUSE+Vector2(.47,6.07),"hits":3,"units":3,"seconds":46.,"speed":.83},
 "grove_wood":{"material":"wood","name":"林缘粗木","point":Vector2(-6.20,-12.45),"hits":4,"units":5,"seconds":72.,"speed":1.04},
 "bank_stone":{"material":"stone","name":"溪岸石脉","point":Vector2(-8.35,9.55),"hits":4,"units":5,"seconds":78.,"speed":1.08}
}
const SITES := {
 "house":{"name":"农舍","icon":"leaf","before":"帆布营地","stages":[
  {"name":"杉木小屋","coins":30,"wood":5,"stone":2,"seconds":12.,"needs":{},"perk":"开放鸡舍、仓库和厨房工地"},
  {"name":"暖灯农舍","coins":90,"wood":10,"stone":7,"seconds":34.,"needs":{"warehouse":1},"perk":"后续工程缩短 20%"},
  {"name":"晴窗农舍","coins":218,"wood":16,"stone":13,"seconds":58.,"needs":{"warehouse":2},"perk":"添带窗的工作厢，后续工程缩短 30%"}]},
 "fields":{"name":"菜田","icon":"seed","before":"3 畦试种田","stages":[
  {"name":"整垄菜园","coins":25,"wood":3,"stone":2,"seconds":14.,"needs":{},"perk":"拓到 6 畦，添上田边木围与水槽"},
  {"name":"双渠菜园","coins":90,"wood":8,"stone":8,"seconds":38.,"needs":{},"perk":"拓到 12 畦，打开一道水闸可浇相邻 6 畦"},
  {"name":"联渠菜园","coins":158,"wood":12,"stone":12,"seconds":52.,"needs":{"warehouse":1},"perk":"接上蓄水塔，开任一道水闸可给全部 12 畦补水"}]},
 "coop":{"name":"鸡舍","icon":"paw","before":"空置鸡院","stages":[
  {"name":"木瓦鸡舍","coins":45,"wood":6,"stone":4,"seconds":20.,"needs":{"house":1},"perk":"赠一只下过蛋的母鸡，最多住 4 只"},
  {"name":"通风鸡舍","coins":95,"wood":10,"stone":6,"seconds":34.,"needs":{"warehouse":1},"perk":"最多住 8 只，可在外侧集蛋柜收蛋，孵化需 6 分钟"},
  {"name":"暖巢鸡舍","coins":173,"wood":14,"stone":10,"seconds":51.,"needs":{"warehouse":2},"perk":"添保温育雏厢，鸡蛋孵化缩短到 4 分 30 秒"}]},
 "warehouse":{"name":"仓库","icon":"basket","before":"露天收货点","stages":[
  {"name":"木板仓库","coins":44,"wood":6,"stone":4,"seconds":22.,"needs":{"house":1},"perk":"预留 8 份货物，开放实验台和皮卡购买，采集时额外回收一份材料"},
  {"name":"装卸仓库","coins":108,"wood":11,"stone":9,"seconds":44.,"needs":{},"perk":"预留 24 份，批量出货加价 10%，开放皮卡高级改装"},
  {"name":"溪谷转运站","coins":235,"wood":16,"stone":15,"seconds":64.,"needs":{"fields":2},"perk":"增设分拣厢，预留 40 份，批量出货加价 15%"}]},
 "barns":{"name":"畜棚","icon":"paw","before":"空置牧圈","stages":[
  {"name":"避雨畜棚","coins":72,"wood":9,"stone":5,"seconds":26.,"needs":{"house":1,"fields":1},"perk":"可以领养牛、羊、猪、兔和羊驼"},
  {"name":"干燥畜舍","coins":142,"wood":13,"stone":10,"seconds":54.,"needs":{"warehouse":1},"perk":"各牧圈扩至标准容量，在粮台给有住户的畜棚集中添料"},
  {"name":"连槽牧舍","coins":205,"wood":17,"stone":14,"seconds":64.,"needs":{"warehouse":2},"perk":"添上稳流饮水槽，粮台可同时补水，饥渴下降减缓 28%"}]},
 "kitchen":{"name":"厨房","icon":"basket","before":"待建灶台","stages":[
  {"name":"木棚灶台","coins":48,"wood":5,"stone":4,"seconds":23.,"needs":{"house":1},"perk":"开放六类厨具、料理手账和手动作菜"},
  {"name":"砖砌暖炉厨房","coins":118,"wood":10,"stone":10,"seconds":43.,"needs":{"warehouse":1},"perk":"添上出餐台，开放两份料理委托，出品收尾缩短 15%"},
  {"name":"溪谷餐坊","coins":210,"wood":14,"stone":13,"seconds":57.,"needs":{"warehouse":2},"perk":"新设备餐厢，开放四份宴席委托，出品收尾缩短 30%"}]},
 "mill":{"name":"风车","icon":"leaf","before":"废磨台","stages":[
  {"name":"溪谷木磨坊","coins":85,"wood":8,"stone":9,"seconds":35.,"needs":{"fields":1},"perk":"投两份小麦磨两份面粉，小麦与玉米生长加快 12%"},
  {"name":"连轴风车","coins":156,"wood":13,"stone":12,"seconds":58.,"needs":{"fields":2},"perk":"投两份小麦出三份面粉，谷物生长加快 25%"},
  {"name":"石磨粮仓","coins":238,"wood":15,"stone":18,"seconds":73.,"needs":{"warehouse":2},"perk":"增加粮塔，约 4.5 秒磨出四份面粉，谷物生长加快 35%"}]}
}
const BARN_ZONES := ["cattle","sheep","pigs","rabbits","meadow"]

var farm: Node
var _retry_in := 0.
var operations := preload("res://scripts/homestead_operations.gd").new()

func setup(owner: Node, fresh: bool=false) -> void:
 farm=owner
 _retry_in=0.
 var raw: Variant=owner.progress_data.get(SAVE_KEY,{})
 var saved: Dictionary=raw if raw is Dictionary else {}
 var established:=bool(saved.get("established",not fresh and saved.is_empty()))
 var old_levels: Variant=saved.get("levels")
 var levels: Dictionary={}
 for id in ORDER:
  var fallback:=0 if not established else (2 if id=="fields" else 1)
  levels[id]=clampi(_number(old_levels.get(id),fallback),0,max_level(id)) if old_levels is Dictionary else fallback
 # Recover access to any fields and facilities already present in a save.
 for index in range(3,mini(farm.plots.size(),farm.Layout.STARTING_PLOTS)):
  if farm.plots[index].get("crop","")!="":levels["fields"]=maxi(levels["fields"],1 if index<6 else 2)
 for resident in farm.animals:
  var site_id:=habitat_site(resident["type"])
  if not site_id.is_empty():levels[site_id]=maxi(levels[site_id],1)
 if not farm.kitchen_data.is_empty():levels["kitchen"]=maxi(levels["kitchen"],1)
 var supplies: Variant=saved.get("materials")
 var materials: Dictionary={}
 var ready_at: Dictionary={}
 var timers: Variant=saved.get("ready_at")
 for material in MATERIALS:
  var initial:=6 if material=="wood" else 3
  materials[material]=clampi(_number(supplies.get(material),initial),0,9999) if supplies is Dictionary else initial
 for source in GATHER_NODES:
  var recorded: Variant=timers.get(source) if timers is Dictionary else null
  ready_at[source]=clampf(float(recorded),0.,farm.active_seconds+float(GATHER_NODES[source]["seconds"])) if _finite_number(recorded) else 0.
 var raw_job: Variant=saved.get("job")
 var active: Dictionary={}
 if raw_job is Dictionary:
  var id: String=str(raw_job.get("id",""))
  var target:=_number(raw_job.get("target"),0)
  if levels.has(id) and target<=max_level(id) and target==int(levels[id])+1:
   var seconds: Variant=raw_job.get("duration")
   var remaining: Variant=raw_job.get("remaining")
   if _finite_number(seconds) and _finite_number(remaining):
    var duration:=clampf(float(seconds),1.,float(SITES[id]["stages"][target-1]["seconds"]))
    active={"id":id,"target":target,"duration":duration,"remaining":clampf(float(remaining),0.,duration),
     "awaiting_materials":id=="house" and target==1 and bool(raw_job.get("awaiting_materials",false))}
 owner.progress_data[SAVE_KEY]={"established":established,"levels":levels,"materials":materials,"ready_at":ready_at,"job":active}
 operations.setup(owner,saved,fresh)

func _finite_number(value: Variant) -> bool:
 return (value is int or value is float) and is_finite(float(value))

func _number(value: Variant,fallback: int) -> int:
 return int(clampf(float(value),-1000000.,1000000.)) if _finite_number(value) else fallback

func data() -> Dictionary:
 return farm.progress_data[SAVE_KEY]

func level(id: String) -> int:
 return int(data()["levels"].get(id,0))

func built(id: String) -> bool:
 return level(id)>0

func active_job() -> Dictionary:
 return data()["job"]

func ready_in(material: String) -> float:
 return maxf(0.,float(data()["ready_at"].get(material,0.))-farm.active_seconds)

func stock(material: String) -> int:
 return int(data()["materials"].get(material,0))

func best_source(material: String) -> String:
 var best:=material
 for source in GATHER_NODES:
  if GATHER_NODES[source]["material"]==material and ready_in(source)<ready_in(best):best=source
 return best

func site_name(id: String) -> String:
 return SITES[id]["name"]

func max_level(id: String) -> int:
 return SITES[id]["stages"].size()

func stage_name(id: String,tier: int) -> String:
 return SITES[id]["before"] if tier==0 else SITES[id]["stages"][tier-1]["name"]

func next_stage(id: String) -> Dictionary:
 return quote_for(id,data()["levels"])

# Both the build button and the journal's projected route use the same tier tariff.
static func quote_for(id: String,levels: Dictionary) -> Dictionary:
 var tier: int=levels[id]
 if tier>=SITES[id]["stages"].size():return {}
 var quote: Dictionary=SITES[id]["stages"][tier].duplicate()
 var built_sites:=0
 for site in ORDER:built_sites+=int(int(levels[site])>0)
 var multiplier: float=[1.18,1.48,1.72][tier]+mini(6,built_sites)*.025
 quote["coins"]=roundi(float(quote["coins"])*multiplier)
 return quote

func work_time(seconds: float) -> float:
 return seconds*[1.,1.,.8,.7][level("house")]

func progress() -> float:
 var job:=active_job()
 if job.is_empty():return 0.
 return 1.-float(job["remaining"])/float(job["duration"])

func awaiting_materials() -> bool:
 return bool(active_job().get("awaiting_materials",false))

func missing_blueprint(id: String,target: int) -> String:
 if not bool(data()["established"]):
  if id=="fields" and target==2 and farm.campaign.chapter()<1:return "水渠图纸"
  if id=="mill" and target==1 and farm.campaign.chapter()<2:return "风车图纸"
 return ""

func get_block_reason(id: String) -> String:
 if not SITES.has(id):return "这里没有可用的施工地块。"
 var next:=next_stage(id)
 if next.is_empty():return "已建成最高阶段。"
 if not active_job().is_empty():return "%s正在施工，等它完工后再开工。"%site_name(active_job()["id"])
 if farm.paused:return "恢复农场时间后可以开工。"
 match missing_blueprint(id,level(id)+1):
  "水渠图纸":return "交完溪谷复兴的第一篮，取得水渠图纸。"
  "风车图纸":return "给邻居送一份料理和蜂蜜，取得风车图纸。"
 for prerequisite in next["needs"]:
  if level(prerequisite)<int(next["needs"][prerequisite]):
   return "先建成%s。"%stage_name(prerequisite,next["needs"][prerequisite])
 var missing:=PackedStringArray()
 if farm.coins<int(next["coins"]):missing.append("%d 金币"%(int(next["coins"])-farm.coins))
 for material in MATERIALS:
  var short:=int(next[material])-stock(material)
  if short>0:missing.append("%s ×%d"%[MATERIALS[material]["name"],short])
 return "" if missing.is_empty() else "还缺"+"、".join(missing)+"。"

func start(id: String) -> bool:
 var reason:=get_block_reason(id)
 if not reason.is_empty():
  farm.message.emit(reason)
  return false
 var current:=data()
 var costs:=next_stage(id)
 var before: Dictionary=current["materials"].duplicate()
 farm.coins-=int(costs["coins"])
 for material in MATERIALS:current["materials"][material]-=int(costs[material])
 var duration:=work_time(costs["seconds"])
 var bring_to_site:=id=="house" and level(id)==0 and not bool(current["established"])
 current["job"]={"id":id,"target":level(id)+1,"duration":duration,"remaining":duration,"awaiting_materials":bring_to_site}
 if not farm.save_game():
  farm.coins+=int(costs["coins"])
  current["materials"]=before
  current["job"]={}
  farm.message.emit("进度没有写入存档，金币和材料已退回。")
  return false
 farm.changed.emit()
 farm.message.emit("建材已配齐。到农舍工地的蓝图台交付。" if bring_to_site else "%s已开工，可以去收菜或准备下一个工程。"%site_name(id))
 return true

func deliver_materials() -> bool:
 if farm.paused or not awaiting_materials():return false
 var job:=active_job()
 job["awaiting_materials"]=false
 if not farm.save_game():
  job["awaiting_materials"]=true
  farm.message.emit("材料仍在等交付，可以再试一次。")
  return false
 farm.changed.emit()
 farm.message.emit("地基开工了。趁施工可以去取木料和石料。")
 return true

# The field gauge and settlement use the same warehouse bonus and capacity.
func gather_amount(source: String,precision: int) -> int:
 if not GATHER_NODES.has(source):return 0
 var spec: Dictionary=GATHER_NODES[source]
 var bonus:=clampi(precision,0,int(spec["hits"]))
 return mini(int(spec["units"])+int(level("warehouse")>0)+bonus,9999-stock(spec["material"]))

func finish_gather(source: String,precision: int) -> bool:
 if not GATHER_NODES.has(source) or farm.paused or ready_in(source)>0.:return false
 var spec: Dictionary=GATHER_NODES[source]
 var material: String=spec["material"]
 var amount:=gather_amount(source,precision)
 var bonus:=amount-gather_amount(source,0)
 if amount<=0:return false
 var current:=data()
 var before: float=current["ready_at"][source]
 current["materials"][material]+=amount
 current["ready_at"][source]=farm.active_seconds+float(spec["seconds"])
 if not farm.save_game():
  current["materials"][material]-=amount
  current["ready_at"][source]=before
  farm.message.emit("材料未能入账，请再试一次。")
  return false
 farm.changed.emit()
 farm.message.emit("%s ×%d 入库%s"%[MATERIALS[material]["name"],amount," · 精准落点 +%d"%bonus if bonus>0 else ""])
 return true

func tick(delta: float) -> void:
 operations.tick()
 var job:=active_job()
 if job.is_empty() or awaiting_materials():return
 var was_ready: bool=float(job["remaining"])<=0.
 job["remaining"]=maxf(0.,float(job["remaining"])-delta)
 _retry_in=maxf(0.,_retry_in-delta)
 if float(job["remaining"])>0. or _retry_in>0.:return
 var id: String=job["id"]
 var target: int=job["target"]
 var current:=data()
 var grant_hen: bool=id=="coop" and target==1 and farm.habitat_count("chicken")==0 and farm.animals.size()<farm.Layout.MAX_RESIDENTS
 var before_id: int=farm.next_id
 var previously_discovered: Dictionary
 var previous_coats: Dictionary
 current["levels"][id]=target
 current["job"]={}
 if grant_hen:
  previously_discovered=farm.discovered_animals.duplicate()
  previous_coats=farm.coat_samples.duplicate(true)
  var hen: Dictionary=farm.make_animal("chicken")
  hen["ready"]=1
  hen["produced_today"]=1
  hen["last_produced"]=farm.active_seconds
  if not data()["established"]:hen["starter_extra_egg"]=true
  farm.animals.append(hen)
  farm.discovered_animals["chicken"]=true
  farm._record_coat(hen)
 if not farm.save_game():
  if grant_hen:
   farm.animals.pop_back()
   farm.next_id=before_id
   farm.discovered_animals=previously_discovered
   farm.coat_samples=previous_coats
  current["levels"][id]=target-1
  current["job"]=job
  if not was_ready:farm.message.emit("工程已做完，正在等待存档写入。")
  _retry_in=4.
  return
 farm.message.emit("%s建好了%s。"%[stage_name(id,target),"，院里送来一只母鸡" if grant_hen else ""])

func field_count() -> int:
 return FIELD_COUNTS[level("fields")]

func plot_open(index: int) -> bool:
 if index>=farm.Layout.STARTING_PLOTS:return index<farm.plots.size()
 return index>=0 and index<field_count()

func habitat_site(type: String) -> String:
 match farm.Layout.zone_for(type):
  "poultry":return "coop"
  "cattle","sheep","pigs","rabbits","meadow":return "barns"
  _:return ""

func habitat_capacity(type: String,normal: int) -> int:
 var site:=habitat_site(type)
 if site.is_empty():return normal
 var tier:=level(site)
 if tier==0:return 0
 if tier>=2 or data()["established"]:return normal
 return mini(normal,4 if site=="coop" else 3)

func advice() -> String:
 var job:=active_job()
 if awaiting_materials():return "把预备好的建材放到农舍工地。"
 if not job.is_empty():return "%s正在施工。"%site_name(job["id"])
 if not built("house"):return "收第一篮胡萝卜，搭起杉木小屋。"
 if not built("coop"):return "建一座鸡舍，领来第一只母鸡。"
 if not built("kitchen"):return "备好两枚鸡蛋和两份番茄，建好厨房就能掌勺。"
 if not operations.first_dinner_delivered():return "去信箱接下月亮的第一份晚饭。"
 if not built("fields"):return "菜田能拓到六畦，第一篮复兴订单能换来水渠图纸。"
 if not built("warehouse"):return "建好仓库，每次采料都能多收一份。"
 if not farm.pickup.owned():return "仓库已开放购车。常送货时能在车库提高载货量。"
 if not built("barns") or not built("mill"):return "按经营方向选畜棚或风车。"
 return "设施都已建成，可以从手账安排扩建。"
