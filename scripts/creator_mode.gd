extends RefCounted

const Moon=preload("res://scripts/moon_story.gd")
const Layout=preload("res://scripts/ranch_layout.gd")
const Lots=preload("res://scripts/inventory_lots.gd")
const BACKUP:="farm.creator.backup.json"
const MAX_EXACT_INTEGER:=9007199254740991
const MOON_PHASES:=["未读来信","首单备餐","首单送餐中","未读回信","旧桥","遗迹","检测样本","安全送餐","铸造封印剑","月心","尾声"]
const ANIMAL_FIELDS:={"id":1,"type":"","name":"","hunger":0.0,"thirst":0.0,"bond":0,"progress":0.0,"ready":0}
const PLOT_FIELDS:={"crop":"","progress":0.0,"watered":false}
const LOT_FIELDS:={"qty":1,"stars":1,"variant":"","giant":false}
const NEIGHBOR_FIELDS:={"id":"","name":"","cargo":{},"status":"","premium":0,"xp":0}
const DISH_FIELDS:={"id":"","mail_id":"","recipe":"","tier":0,"quantity":1,"stars":1,"bonus":0,"xp":0,"issued":1,"deadline":1,"state":""}
const DAILY_TASKS:={"feed":false,"water":false,"harvest":false,"reward":false}
const NEWS_FIELDS:={"id":"","kind":"","day":1,"event":{},"table":[],"weather":"","revenue":0,"completed":0}
const ARTICLE_FIELDS:={"title":"","body":"","effects":{}}

static func enabled() -> bool:
 return OS.has_feature("editor") and OS.is_debug_build() and "--creator" in OS.get_cmdline_user_args()

static func backup_exists(farm: Node) -> bool:
 return enabled() and FileAccess.file_exists(farm.save_dir.path_join(BACKUP))

static func read_backup(farm: Node) -> Dictionary:
 if not backup_exists(farm):return {}
 var data: Variant=JSON.parse_string(FileAccess.get_file_as_string(farm.save_dir.path_join(BACKUP)))
 return data if data is Dictionary else {}

static func set_plot_count(draft: Dictionary,count: int) -> void:
 var plots: Array=draft.plots
 var before:=plots.size()
 if count<before:plots.resize(count)
 for index in range(before,count):plots.append({"crop":"","progress":0.0,"watered":false})
 var gates: Dictionary=draft.gates
 if count<=Layout.STARTING_PLOTS:gates.erase("field_link")
 elif before<=Layout.STARTING_PLOTS:gates["field_link"]=true
 for section in range(Layout.field_for_plot(Layout.STARTING_PLOTS),Layout.FIELD_SECTIONS.size()):
  var required: int=(section+1)*Layout.PLOTS_PER_FIELD
  var gate: String=Layout.FIELD_SECTIONS[section].gate
  if count<required:gates.erase(gate)
  elif before<required:gates[gate]=true

static func set_moon_phase(draft: Dictionary,phase: int) -> String:
 var story: Dictionary=draft.progress_data.get(Moon.SAVE_KEY,{})
 var previous:=int(story.get("stage",Moon.Stage.LETTER))
 if previous==phase:return ""
 var cargo: Dictionary=draft.delivery
 if phase==Moon.Stage.SHIPPING and not cargo.is_empty() and cargo.get("moon_order_id")!=Moon.DELIVERY_ID:
  return "皮卡已有在途订单。可先在「运输单」中调整，再设为首单送餐中。"
 if cargo.get("moon_order_id") in [Moon.DELIVERY_ID,Moon.DAILY_ID] and phase!=Moon.Stage.SHIPPING:
  for key in cargo.get("cargo",{}):
   draft.inventory[key]=int(draft.inventory.get(key,0))+int(cargo.cargo[key])
  draft.delivery={}
 if phase==Moon.Stage.SHIPPING:
  var duration:=preload("res://scripts/pickup_service.gd").travel_seconds(draft.progress_data.get("pickup",{}))
  draft.delivery={"moon_order_id":Moon.DELIVERY_ID,"value":Moon.REWARD,"seconds":duration,"duration":duration,"cargo":{Moon.RECIPE:1},"quote_day":draft.day}
 if phase==Moon.Stage.LETTER:story["supplies_claimed"]=false
 if phase<Moon.Stage.STUDY or (phase==Moon.Stage.STUDY and previous>phase):story["sample_step"]=0
 elif phase>Moon.Stage.STUDY:story["sample_step"]=Moon.SAMPLE_ACTIONS.size()
 if previous==Moon.Stage.EPILOGUE or phase==Moon.Stage.EPILOGUE:
  story["daily_dispatched"]=-1;story["daily_paid"]=-1
 story["stage"]=phase
 draft.progress_data[Moon.SAVE_KEY]=story
 return ""

static func apply(farm: Node,draft: Dictionary) -> String:
 if not enabled():return "创建者模式需要开发版引擎及启动参数。"
 var before: Dictionary=farm.save_snapshot()
 var candidate:=draft.duplicate(true)
 var problem:=_validate(farm,candidate,before)
 if not problem.is_empty():return problem
 _sync_inventory(candidate,before)
 Lots.reconcile_data(candidate.inventory,candidate.inventory_lots)
 _sync_supply(candidate,before,"food","feed",farm.FEED_CAPACITY)
 _sync_supply(candidate,before,"water","water",farm.WATER_CAPACITY)
 if int(candidate.day)<int(before.day):
  for key in ["days","issues"]:
   if candidate.market_data.has(key):
    candidate.market_data[key]=candidate.market_data[key].filter(func(row):return int(row.day)<=int(candidate.day))
 candidate["saved_at"]=Time.get_unix_time_from_system()
 if not farm._write_save(before,BACKUP):return "无法创建备份，本次修改未应用。"
 if not farm._write_save(candidate,"farm.json"):return "无法写入存档，请检查存档目录。"
 if not farm.load_game(false,false):
  if farm._write_save(before,"farm.json") and farm.load_game(false,false):return "无法重载修改，已恢复原存档。"
  return "无法重载修改或自动恢复。修改前的数据已保存至 "+BACKUP+"。"
 return ""

static func _number(value: Variant) -> bool:
 return (value is int or value is float) and is_finite(float(value))

static func _whole(value: Variant) -> bool:
 return _number(value) and absf(float(value))<=MAX_EXACT_INTEGER and float(value)==floorf(float(value))

static func _shape(value: Variant,example: Variant,path: String) -> String:
 if example is int:
  if not _whole(value):return path+" 需要整数"
 elif example is float:
  if not _number(value):return path+" 需要有限数值"
 elif example!=null and typeof(value)!=typeof(example):
  return path+" 类型与存档格式不符"
 if value is float and not is_finite(value):return path+" 含有无效数值"
 if value is Dictionary:
  for key in value:
   var prior: Variant=example.get(key) if example is Dictionary else null
   var error:=_shape(value[key],prior,path+"/"+str(key))
   if not error.is_empty():return error
 elif value is Array:
  for i in value.size():
   var prior: Variant=example[i] if example is Array and i<example.size() else null
   var error:=_shape(value[i],prior,path+"/"+str(i))
   if not error.is_empty():return error
 return ""

static func _required(value: Variant,fields: Dictionary,path: String) -> String:
 if not value is Dictionary:return path+" 需要对象"
 for key in fields:
  if not value.has(key):return path+"/"+key+" 缺少必填项"
  var error:=_shape(value[key],fields[key],path+"/"+key)
  if not error.is_empty():return error
 return ""

static func _products(farm: Node,stock: Dictionary,path: String) -> String:
 for key in stock:
  if not farm.PRODUCTS.has(key):return path+"/"+str(key)+" 找不到该物品 ID"
  if not _whole(stock[key]) or int(stock[key])<0:return path+"/"+key+" 需要非负整数"
 return ""

static func _validate(farm: Node,data: Dictionary,before: Dictionary) -> String:
 for key in before:
  if not data.has(key):return "/"+key+" 缺少必填项，可选中对应数据区编辑。"
 var error:=_shape(data,before,"")
 if not error.is_empty():return error
 if int(data.schema)!=farm.SAVE_SCHEMA:return "/schema 必须使用当前存档版本。"
 for key in ["coins","feed","seeds","plant_serial","day","next_id"]:
  var minimum:=1 if key in ["day","next_id"] else 0
  if not _whole(data[key]) or int(data[key])<minimum:return "/"+key+" 需要不小于 %d 的整数。"%minimum
 if float(data.minute)<0. or float(data.minute)>=1440.:return "/minute 需要在 0 到 1440 分钟之间。"
 for key in ["food","water"]:
  if float(data[key])<0. or float(data[key])>100.:return "/"+key+" 需要在 0 到 100 之间。"
 for key in data.pen_supplies:
  var value: Variant=data.pen_supplies[key]
  if not _number(value) or float(value)<0. or float(value)>100.:return "/pen_supplies/"+str(key)+" 需要在 0 到 100 之间。"
 if data.weather not in ["sun","rain"] or data.weather_mode not in ["sun","rain","auto"]:return "天气请使用 sun、rain 或 auto（自动模式）。"
 if int(data.quality) not in [0,1] or int(data.frame_limit) not in farm.FRAME_LIMITS:return "画面或帧率参数超出游戏支持范围。"
 if data.plots.size() not in range(Layout.STARTING_PLOTS,Layout.MAX_PLOTS+1,Layout.PLOTS_PER_FIELD):
  return "田畦数量可在「任务进度」中按每区 6 畦调整，最多 %d 畦。"%Layout.MAX_PLOTS
 var ids:={}
 for i in data.animals.size():
  var animal: Variant=data.animals[i]
  var path:="/animals/%d"%i
  error=_required(animal,ANIMAL_FIELDS,path)
  if not error.is_empty():return error
  var id:=int(animal.id)
  if id<1 or ids.has(id):return path+"/id 需要正整数且各动物 ID 唯一"
  if not farm.CATALOG.has(animal.type):return path+"/type 不是已登记的动物种类"
  ids[id]=true
 for i in data.plots.size():
  var plot: Variant=data.plots[i]
  var path:="/plots/%d"%i
  error=_required(plot,PLOT_FIELDS,path)
  if not error.is_empty():return error
  if plot.crop!="" and not farm.CROP_DATA.has(plot.crop):return path+"/crop 找不到该作物 ID"
  if float(plot.progress)<0. or float(plot.progress)>1.:return path+"/progress 需要在 0 到 1 之间"
  if plot.has("result"):
   error=_required(plot.result,{"amount":0,"stars":1,"variant":"","giant":false},path+"/result")
   if not error.is_empty():return error
 error=_products(farm,data.inventory,"/inventory")
 if not error.is_empty():return error
 for key in data.inventory_lots:
  var path:="/inventory_lots/"+str(key)
  if not farm.PRODUCTS.has(key) or not data.inventory_lots[key] is Array:return path+" 需要已登记物品的批次数组"
  var total:=0
  for lot in data.inventory_lots[key]:
   error=_required(lot,LOT_FIELDS,path)
   if not error.is_empty():return error
   if int(lot.qty)<0 or int(lot.stars)<1 or int(lot.stars)>5:return path+" 的数量须为非负整数，品质须为 1–5 星"
   total+=int(lot.qty)
   if total>MAX_EXACT_INTEGER:return path+" 的批次合计超出可保存的整数精度"
 error=_validate_tasks(farm,data)
 if not error.is_empty():return error
 error=_validate_records(farm,data)
 if not error.is_empty():return error
 return "" if farm._saved_data_valid(data) else "存档结构未通过游戏读档检查。"

static func _validate_tasks(farm: Node,data: Dictionary) -> String:
 var task_error:=_required(data.tasks,DAILY_TASKS,"/tasks")
 if not task_error.is_empty():return task_error
 var progress: Dictionary=data.progress_data
 var story: Variant=progress.get(Moon.SAVE_KEY,{})
 var valley: Variant=progress.get("valley_story",{})
 if not story is Dictionary or not valley is Dictionary:return "主线和溪谷复兴的状态需要对象。"
 var phase: Variant=story.get("stage",Moon.Stage.LETTER)
 var chapter: Variant=valley.get("chapter",0)
 if not _whole(phase) or int(phase)<0 or int(phase)>=MOON_PHASES.size():return "/progress_data/moon_story/stage 超出主线阶段范围"
 if not _whole(chapter) or int(chapter)<0 or int(chapter)>farm.campaign.CHAPTERS.size():return "/progress_data/valley_story/chapter 超出溪谷复兴范围"
 var orders: Variant=progress.get("orders",[])
 if not orders is Array:return "/progress_data/orders 需要数组"
 for i in orders.size():
  var row: Variant=orders[i]
  var path:="/progress_data/orders/%d"%i
  var error:=_required(row,NEIGHBOR_FIELDS,path)
  if not error.is_empty():return error
  if row.status not in ["open","shipping","done"]:return path+"/status 使用 open、shipping 或 done"
  if not _whole(row.get("minimum_stars",1)) or int(row.get("minimum_stars",1)) not in range(1,6):return path+"/minimum_stars 需要 1–5 星"
  if row.get("feature","") not in ["","giant","rare","special"]:return path+"/feature 不是有效的品质要求"
  error=_products(farm,row.cargo,path+"/cargo")
  if not error.is_empty():return error
 var dish_orders: Variant=data.dish_mail.get("orders",{})
 if not dish_orders is Dictionary:return "/dish_mail/orders 需要对象"
 for id in dish_orders:
  var row: Variant=dish_orders[id]
  var path:="/dish_mail/orders/"+str(id)
  var error:=_required(row,DISH_FIELDS,path)
  if not error.is_empty():return error
  if row.id!=id or not farm.kitchen.RECIPES.has(row.recipe) or int(row.tier) not in [0,1,2] or int(row.stars)<1 or int(row.stars)>5 or int(row.quantity)<1:return path+" 的 ID、菜谱、档位、星级或数量有误"
  if row.state not in ["unread","pending","accepted","shipping","done","expired"]:return path+"/state 不是料理委托的有效状态"
 var shipment: Dictionary=data.delivery
 if int(phase)==Moon.Stage.SHIPPING and shipment.get("moon_order_id")!=Moon.DELIVERY_ID:return "首单送餐中需要对应的运输单，可使用「任务进度」切换阶段。"
 if not shipment.is_empty():
  var error:=_required(shipment,{"value":0,"seconds":0.0,"cargo":{}},"/delivery")
  if not error.is_empty():return error
  error=_products(farm,shipment.cargo,"/delivery/cargo")
  if not error.is_empty():return error
  if shipment.has("dish_order_id") and dish_orders.get(shipment.dish_order_id,{}).get("state")!="shipping":
   return "在途料理委托需要一笔状态为 shipping 的对应订单。"
 return ""

static func _validate_records(farm: Node,data: Dictionary) -> String:
 var decor: Variant=data.progress_data.get("decor",[])
 if not decor is Array:return "/progress_data/decor 需要数组"
 for row in decor:
  var error:=_required(row,{"id":1,"key":"","x":0.0,"z":0.0,"yaw":0.0},"/progress_data/decor")
  if not error.is_empty():return error
  if not farm.journey.DECOR.has(row.key):return "/progress_data/decor 找不到该装饰 ID"
 for key in data.apiary_data:
  var error:=_required(data.apiary_data[key],{"clock":0.0,"ready":0,"harvests":0},"/apiary_data/"+key)
  if not error.is_empty():return error
 if not data.kitchen_data.is_empty():
  var error:=_required(data.kitchen_data,{"recipe":"","remaining":0.0,"duration":0.0,"amount":1},"/kitchen_data")
  if not error.is_empty():return error
  if data.kitchen_data.recipe!="hodgepodge" and not farm.kitchen.RECIPES.has(data.kitchen_data.recipe):return "/kitchen_data/recipe 找不到该菜谱 ID"
 for key in ["days","issues"]:
  var rows: Variant=data.market_data.get(key,[])
  if not rows is Array or not rows.all(func(row):return row is Dictionary):return "/market_data/"+key+" 需要对象数组"
 for row in data.market_data.get("days",[]):
  var error:=_required(row,{"day":1,"prices":{},"factors":{},"volumes":{},"event":{}},"/market_data/days")
  if not error.is_empty():return error
  error=_required(row.event,ARTICLE_FIELDS,"/market_data/days/event")
  if not error.is_empty():return error
 for i in data.market_data.get("issues",[]).size():
  var issue: Dictionary=data.market_data.issues[i]
  var path:="/market_data/issues/%d"%i
  var error:=_required(issue,NEWS_FIELDS,path)
  if not error.is_empty():return error
  if issue.kind not in ["daily","weekly","extra"]:return path+"/kind 需要 daily、weekly 或 extra"
  error=_required(issue.event,ARTICLE_FIELDS,path+"/event")
  if not error.is_empty():return error
  var stories: Variant=issue.get("stories",[])
  if not stories is Array:return path+"/stories 需要数组"
  for article in stories:
   error=_required(article,ARTICLE_FIELDS,path+"/stories")
   if not error.is_empty():return error
  for item in issue.table:
   error=_required(item,{"key":"","price":0,"change":0.0},path+"/table")
   if not error.is_empty():return error
 return ""

static func _sync_supply(data: Dictionary,before: Dictionary,field: String,role: String,capacities: Dictionary) -> void:
 var previous:=float(before[field])
 var level:=float(data[field])
 var capacity_total:=0.0
 var zone_edited:=false
 for zone in capacities:
  var key: String=zone+"/"+role
  capacity_total+=float(capacities[zone])
  if not is_equal_approx(float(data.pen_supplies.get(key,previous)),float(before.pen_supplies.get(key,previous))):zone_edited=true
 var total:=0.0
 for zone in capacities:
  var key: String=zone+"/"+role
  var amount:=float(data.pen_supplies.get(key,level))
  if not zone_edited and not is_equal_approx(level,previous):amount=level*100./capacity_total
  data.pen_supplies[key]=amount
  total+=amount*float(capacities[zone])/100.
 data[field]=clampf(total,0.,100.)

static func _sync_inventory(data: Dictionary,before: Dictionary) -> void:
 var keys: Array=data.inventory_lots.keys()
 for key in before.inventory_lots:
  if key not in keys:keys.append(key)
 for key in keys:
  var rows: Array=data.inventory_lots.get(key,[])
  if int(data.inventory.get(key,0))!=int(before.inventory.get(key,0)):continue
  if JSON.stringify(rows)==JSON.stringify(before.inventory_lots.get(key,[])):continue
  var total:=0
  for row in rows:total+=int(row.qty)
  if total>0:data.inventory[key]=total
  else:data.inventory.erase(key)
