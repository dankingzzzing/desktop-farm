extends RefCounted

const STARTER_REWARD := {"coins":30,"wood":6,"stone":4}
const MILL_SECONDS := 6.
const FLOW_SECONDS := 7.
const STORAGE_CAPACITY := [0,8,24,40]

var farm: Node

func setup(owner: Node, old_homestead: Dictionary, fresh: bool) -> void:
 farm=owner
 var previous: Variant=old_homestead.get("operations")
 var saved: Dictionary=previous if previous is Dictionary else {}
 var old_campaign: Variant=farm.progress_data.get("valley_story")
 var inherited:=0
 if not fresh and old_campaign is Dictionary:
  inherited=_bounded(old_campaign.get("chapter"),0,2)
 var storage: Dictionary={}
 var stock: Variant=saved.get("storage")
 var remaining: int=capacity()
 if stock is Dictionary:
  for key in stock:
   if not farm.PRODUCTS.has(key) or not stock[key] is Array:continue
   var kept: Array=[]
   for row in stock[key]:
    if not row is Dictionary:continue
    var units:=mini(remaining,_bounded(row.get("qty"),0,STORAGE_CAPACITY.back()))
    if units<=0:continue
    var lot: Dictionary={"qty":units,"stars":_bounded(row.get("stars"),1,5),"variant":str(row.get("variant","plain")),"giant":bool(row.get("giant",false))}
    if key=="fish":lot.merge(farm.lots.fish_tags(row))
    kept.append(lot)
    remaining-=units
   if not kept.is_empty():storage[key]=kept
 var flows: Dictionary={}
 var old_flows: Variant=saved.get("flows")
 for side in ["north","south"]:
  var end: Variant=old_flows.get(side) if old_flows is Dictionary else 0.
  flows[side]=_deadline(end,FLOW_SECONDS)
 var batch: Dictionary={}
 var old_batch: Variant=saved.get("mill")
 if old_batch is Dictionary and not old_batch.is_empty() and farm.construction.built("mill"):
  batch={"finish":_deadline(old_batch.get("finish"),MILL_SECONDS),
   "qty":_bounded(old_batch.get("qty"),2,4),"stars":_bounded(old_batch.get("stars"),1,5)}
 farm.construction.data()["operations"]={
  "starter_claimed":bool(saved.get("starter_claimed",farm.construction.data()["established"])),
  "legacy_restoration":_bounded(saved.get("legacy_restoration",inherited),0,2),
  "storage":storage,"flows":flows,"mill":batch
 }

func _bounded(value: Variant,low: int,high: int) -> int:
 if (value is int or value is float) and is_finite(float(value)):return int(clampf(float(value),low,high))
 return low

func _deadline(value: Variant,seconds: float) -> float:
 if (value is int or value is float) and is_finite(float(value)):return clampf(float(value),0.,farm.active_seconds+seconds)
 return 0.

func state() -> Dictionary:
 return farm.construction.data()["operations"]

func first_dinner_delivered() -> bool:
 return farm.moon_story.stage(farm)>=farm.moon_story.Stage.REPLY

func starter_open() -> bool:
 return not bool(state()["starter_claimed"])

func claim_starter() -> bool:
 if farm.paused or not starter_open() or int(farm.inventory.get("carrot",0))<1:return false
 var counts: Dictionary=farm.inventory.duplicate(true)
 var lots: Dictionary=farm.inventory_lots.duplicate(true)
 var supplies: Dictionary=farm.construction.data()["materials"].duplicate()
 var coins: int=farm.coins
 if farm.lots.take("carrot",1).is_empty():return false
 grant_materials(6,4)
 farm.coins+=int(STARTER_REWARD["coins"])
 state()["starter_claimed"]=true
 if not farm.save_game():
  farm.inventory=counts
  farm.inventory_lots=lots
  farm.construction.data()["materials"]=supplies
  farm.coins=coins
  state()["starter_claimed"]=false
  farm.message.emit("备料单没有写入存档，胡萝卜已退回。")
  return false
 farm.changed.emit()
 farm.message.emit("邻居的菜篮交付 · 30 金币 · 木料 6 · 石料 4")
 return true

func grant_materials(wood: int,stone: int) -> void:
 var supplies: Dictionary=farm.construction.data()["materials"]
 supplies["wood"]=mini(9999,int(supplies["wood"])+wood)
 supplies["stone"]=mini(9999,int(supplies["stone"])+stone)

func flow_left(section: String) -> float:
 return maxf(0.,float(state()["flows"].get(section,0.))-farm.active_seconds)

func irrigate(section: String) -> bool:
 if farm.paused or farm.construction.level("fields")<2 or section not in ["north","south"]:return false
 var connected: bool=farm.construction.level("fields")>=3
 var sections: Array=["north","south"] if connected else [section]
 if sections.any(func(side):return flow_left(side)>0.):return false
 var previous: Dictionary={}
 for side in sections:
  var first:=0 if side=="north" else 6
  for i in range(first,mini(first+6,farm.plots.size())):
   var plot: Dictionary=farm.plots[i]
   var before:=plot.duplicate()
   if farm._water_plot(i):previous[i]=before
 if previous.is_empty():
  farm.message.emit("这一段水渠旁还没有需要补水的作物。")
  return false
 var flows: Dictionary=state()["flows"]
 var before_flow:=flows.duplicate()
 for side in sections:flows[side]=farm.active_seconds+FLOW_SECONDS
 if not farm.save_game():
  for i in previous:farm.plots[i]=previous[i]
  state()["flows"]=before_flow
  farm.message.emit("水闸没有开启，请再试一次。")
  return false
 for i in previous:farm.farm_action.emit("water",i)
 farm.changed.emit()
 farm.message.emit(("%s已开启 · 浇好了 %d 畦")%["联渠" if connected else "水渠",previous.size()])
 return true

func capacity() -> int:
 return STORAGE_CAPACITY[farm.construction.level("warehouse")]

func kept(key: String) -> int:
 var quantity:=0
 for row in state()["storage"].get(key,[]):quantity+=int(row["qty"])
 return quantity

func kept_total() -> int:
 var quantity:=0
 for key in state()["storage"]:quantity+=kept(key)
 return quantity

func store_goods(key: String,amount: int) -> bool:
 if farm.paused or capacity()==0 or not farm.PRODUCTS.has(key) or amount==0:return false
 var storage: Dictionary=state()["storage"]
 var rows: Array=storage.get(key,[])
 var counts: Dictionary=farm.inventory.duplicate(true)
 var lots: Dictionary=farm.inventory_lots.duplicate(true)
 var previous:=rows.duplicate(true)
 if amount>0:
  amount=mini(amount,mini(capacity()-kept_total(),int(farm.inventory.get(key,0))))
  if amount<=0:return false
  var chosen: Array=farm.lots.take(key,amount,1,"",true)
  if chosen.is_empty():return false
  rows.append_array(chosen)
 else:
  var release:=mini(-amount,kept(key))
  if release<=0:return false
  amount=-release
  for row in rows:
   var quantity:=mini(release,int(row["qty"]))
   if quantity<=0:break
   farm.lots.add(key,quantity,row)
   row["qty"]-=quantity
   release-=quantity
 rows=rows.filter(func(row):return int(row["qty"])>0)
 if rows.is_empty():storage.erase(key)
 else:storage[key]=rows
 if not farm.save_game():
  farm.inventory=counts
  farm.inventory_lots=lots
  if previous.is_empty():storage.erase(key)
  else:storage[key]=previous
  farm.message.emit("分箱没有保存，货物已归回原位。")
  return false
 farm.changed.emit()
 farm.message.emit(("%s ×%d 已预留" if amount>0 else "%s ×%d 已取回")%[farm.PRODUCTS[key]["name"],absi(amount)])
 return true

func mill_batch() -> Dictionary:
 return state()["mill"]

func start_mill() -> bool:
 if farm.paused or not farm.construction.built("mill"):return false
 if not mill_batch().is_empty():
  farm.message.emit("石磨正在转，面粉稍后入仓。")
  return false
 var counts: Dictionary=farm.inventory.duplicate(true)
 var lots: Dictionary=farm.inventory_lots.duplicate(true)
 var grain: Array=farm.lots.take("wheat",2)
 if grain.is_empty():
  farm.message.emit("投料斗需要两份小麦。")
  return false
 var total:=0
 for row in grain:total+=int(row["stars"])*int(row["qty"])
 var duration:=MILL_SECONDS*.75 if farm.construction.level("mill")>=3 else MILL_SECONDS
 state()["mill"]={"finish":farm.active_seconds+duration,
  "qty":1+farm.construction.level("mill"),"stars":roundi(total/2.)}
 if not farm.save_game():
  farm.inventory=counts
  farm.inventory_lots=lots
  state()["mill"]={}
  farm.message.emit("投料没有保存，两份小麦已退回。")
  return false
 farm.changed.emit()
 farm.message.emit("小麦已倒入料斗，石磨正在出粉。")
 return true

func tick() -> void:
 var job:=mill_batch()
 if job.is_empty() or farm.active_seconds<float(job["finish"]):return
 var counts: Dictionary=farm.inventory.duplicate(true)
 var lots: Dictionary=farm.inventory_lots.duplicate(true)
 var quantity: int=job["qty"]
 state()["mill"]={}
 farm.lots.add("flour",quantity,{"stars":job["stars"]})
 if not farm.save_game():
  farm.inventory=counts
  farm.inventory_lots=lots
  job["finish"]=farm.active_seconds+2.
  state()["mill"]=job
  return
 farm.message.emit("石磨面粉 ×%d 已入仓 · 可以去厨房烤面包"%quantity)

func refill_barns() -> bool:
 if farm.paused or farm.construction.level("barns")<2:return false
 var supplies: Dictionary=farm.pen_supplies.duplicate()
 var before: int=farm.feed
 var count:=0
 var watered:=0
 var piped: bool=farm.construction.level("barns")>=3
 for zone in farm.construction.BARN_ZONES:
  if not farm.animals.any(func(animal):return farm.Layout.zone_for(animal["type"])==zone):continue
  if piped and farm.zone_supply(zone,"water")<99.9:
   farm.pen_supplies[zone+"/water"]=100.
   watered+=1
  var current: float=farm.zone_supply(zone,"feed")
  var limit: float=farm.FEED_CAPACITY[zone]
  var needed:=mini(farm.feed,ceili((100.-current)*limit/100.))
  if needed<=0:continue
  farm.feed-=needed
  farm.pen_supplies[zone+"/feed"]=minf(100.,current+needed*100./limit)
  count+=1
 if count==0 and watered==0:
  farm.message.emit("已有住户的食槽和水槽无需补充，缺料时请先备牧草。" if piped else "已入住的畜棚粮槽很满，或背包中没有牧草。")
  return false
 farm._sync_supplies()
 if not farm.save_game():
  farm.pen_supplies=supplies
  farm.feed=before
  farm._sync_supplies()
  farm.message.emit("添料没有保存，牧草已退回。")
  return false
 farm.changed.emit()
 farm.message.emit("集中添料 · 补粮 %d 处，用去 %d 份牧草%s"%[count,before-farm.feed,"，补水 %d 处"%watered if piped else ""])
 return true
