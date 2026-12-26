extends Node

signal changed
signal save_status_changed
signal resident_records_restored
signal message(text: String)
signal harvested(item: Dictionary)
signal delivery_completed(value: int)
signal farm_action(kind: String,index: int)
signal automation_action(kind: String,index: int)
signal irrigation_changed(section: int)
var inventory_lots: Dictionary={}
var lots=preload("res://scripts/inventory_lots.gd").new()
var cultivation=preload("res://scripts/farm_cultivation.gd").new()
var fields=preload("res://scripts/farm_fields.gd").new()
var automation=preload("res://scripts/farm_automation.gd").new()
var irrigation=preload("res://scripts/farm_irrigation.gd").new()
# Inactive old-save payload; no workshop model, economy or simulation consumes it.
var _retired_lapidary:Variant=null
var _has_retired_lapidary:=false
var compost=preload("res://scripts/farm_compost.gd").new()
var _automation_receipts:=preload("res://scripts/farm_automation_receipts.gd").new()
var outposts=preload("res://scripts/farm_outposts.gd").new()
var elements=preload("res://scripts/farm_elements.gd").new()
var planting_mode:=0
var plant_serial:=0
var cooking_best:=false
var progress_data: Dictionary={}
var market_data: Dictionary={}
var recipe_mastery: Dictionary={}
var dish_mail=preload("res://scripts/dish_mail.gd").new()
var kitchen_data: Dictionary={}
var apiary_data: Dictionary={}
var apiary=preload("res://scripts/farm_apiary.gd").new()
var recipe_book: Dictionary={}
var cooking_trials: Array=[]
var kitchen=preload("res://scripts/farm_kitchen.gd").new()
var market=preload("res://scripts/town_market.gd").new()
var rabbit_breed_day: int=-1
var campaign=preload("res://scripts/valley_campaign.gd").new()
var construction=preload("res://scripts/homestead_buildings.gd").new()
var pickup=preload("res://scripts/pickup_service.gd").new()
var smithy=preload("res://scripts/forge_progress.gd").new()
var journey=preload("res://scripts/ranch_journey.gd").new()
var yard=preload("res://scripts/farm_yard.gd").new()
const Coats=preload("res://scripts/coat_catalog.gd")

const CATALOG := {
 "cow": {"name":"奶牛", "nick":"牛奶糖", "price":100, "product":"milk", "period":420.0, "height":1.32, "radius":0.62},
 "sheep": {"name":"绵羊", "nick":"云朵", "price":70, "product":"wool", "period":900.0, "height":1.06, "radius":0.52},
 "pig": {"name":"小猪", "nick":"桃桃", "price":85, "product":"pork", "period":900.0, "height":0.87, "radius":0.48},
 "rabbit": {"name":"兔子", "nick":"糯米", "price":40, "product":"rabbit_meat", "period":720.0, "height":0.63, "radius":0.28},
 "chicken": {"name":"母鸡", "nick":"蛋挞", "price":45, "product":"egg", "period":420.0, "height":0.65, "radius":0.30},
 "chick": {"name":"小鸡", "nick":"布丁", "price":30, "product":"egg", "period":110.0, "height":0.34, "radius":0.20},
 "duck": {"name":"鸭子", "nick":"青团", "price":45, "product":"duck_egg", "period":480.0, "height":0.60, "radius":0.31},
 "cat": {"name":"小猫", "nick":"奶盖", "price":95, "product":"fish", "period":150.0, "height":0.60, "radius":0.30},
 "dog": {"name":"小狗", "nick":"小麦", "price":95, "product":"treasure", "period":145.0, "height":0.73, "radius":0.35},
 "alpaca": {"name":"羊驼", "nick":"棉花", "price":150, "product":"wool", "period":1080.0, "height":1.55, "radius":0.48},
 "milk_goat": {"name":"牧场山羊", "nick":"奶霜", "price":125, "product":"goat_milk", "period":360.0, "height":1.03, "radius":0.44, "model":"goata"},
 "goata": {"name":"山羊", "nick":"栗子", "price":115, "product":"milk", "period":105.0, "height":1.15, "radius":0.44}
}
const PROCESSING:={"cow":{"product":"beef","amount":30,"seconds":1500.},"pig":{"product":"pork","amount":5,"seconds":900.},"rabbit":{"product":"rabbit_meat","amount":3,"seconds":720.},"chicken":{"product":"chicken_meat","amount":2,"seconds":600.},"duck":{"product":"duck_meat","amount":3,"seconds":720.}}
const PRODUCTS := {
 "pumpkin_mantou":{"name":"黄金南瓜馒头","price":26},
 "carrot_noodles":{"name":"胡萝卜手擀面","price":17},
 "garden_chow_mein":{"name":"田园蔬菜炒面","price":28},
 "veggie_buns":{"name":"三鲜素包","price":33},
 "noodle_flake_soup":{"name":"田园蔬菜面片汤","price":32},
 "duck_yolk_pastry":{"name":"金黄鸭蛋酥","price":19},
 "honey_pumpkin_cakes":{"name":"蜜香南瓜饼","price":50},
 "forest_tea_cake":{"name":"森林奶茶蛋糕","price":63},
 "strawberry_bun":{"name":"草莓夹心面包","price":24},
 "golden_fish_strips":{"name":"金沙鸭蛋鱼柳","price":35},
 "corn_steamed_fish":{"name":"玉米清蒸鱼","price":38},
 "tomato_egg_pork":{"name":"番茄滑蛋肉片","price":51},
 "corn_chicken_soup":{"name":"玉米炖鸡汤","price":41},
 "chicken_salad":{"name":"田园鸡肉沙拉","price":42},
 "fried_chicken":{"name":"黄金炸鸡块","price":28},
 "pumpkin_chicken":{"name":"南瓜焖鸡","price":36},
 "peking_duck":{"name":"北京烤鸭","price":45},
 "truffle_rabbit":{"name":"松露烤兔腿","price":50},
 "ember_pepper":{"name":"炽焰椒","price":23},
 "dew_mint":{"name":"露滴薄荷","price":18},
 "wind_bell":{"name":"风铃花","price":25},
 "goat_milk":{"name":"山羊奶","price":22},
 "flour":{"name":"石磨面粉","price":8},
 "mill_bread":{"name":"石磨奶香面包","price":48},
 "griddle_corn_cake":{"name":"铁板玉米饼","price":55},
 "claypot_beef":{"name":"砂锅番茄牛肉","price":91},
 "mortar_jam":{"name":"石臼蜜莓蓉","price":62},
 "beef":{"name":"牛肉","price":26},
 "milk_tea_tree":{"name":"树生奶茶","price":45},
 "bread_tree":{"name":"树生面包","price":52},
 "starberry":{"name":"星灯莓","price":76},
 "moonpumpkin":{"name":"月牙南瓜","price":110},
 "beef_stew":{"name":"田园炖牛肉","price":105},
 "pepper_steak":{"name":"香煎牛排","price":88},
 "roast_beef":{"name":"炉烤牛肉","price":91},
 "steamed_fish":{"name":"竹屉葱香鱼","price":76},
 "crispy_fish":{"name":"酥炸溪鱼","price":84},
 "garden_stir_fry":{"name":"爆炒时蔬","price":75},
 "star_milk":{"name":"星灯奶昔","price":180},
 "moon_pie":{"name":"月牙蜜派","price":220},
 "bread_pudding":{"name":"树梢布丁","price":125},
 "hodgepodge": {
  "name": "黑暗大杂烩",
  "price": 1
 },
 "rabbit_pot": {
  "name": "农家炖兔",
  "price": 62
 },
 "duck_stew": {
  "name": "暖锅炖鸭",
  "price": 58
 },
 "chicken_pie": {
  "name": "鸡肉派",
  "price": 44
 },
 "pork_stew": {
  "name": "乡村炖肉",
  "price": 76
 },
 "pan_fish": {
  "name": "香煎溪鱼",
  "price": 68
 },
 "corn_pancake": {
  "name": "玉米松饼",
  "price": 54
 },
 "strawberry_milk": {
  "name": "草莓奶昔",
  "price": 80
 },
 "pumpkin_soup": {
  "name": "南瓜浓汤",
  "price": 66
 },
 "veg_soup": {
  "name": "田园蔬菜汤",
  "price": 54
 },
 "chicken_meat": {
  "name": "鸡肉",
  "price": 18
 },
 "duck_meat": {
  "name": "鸭肉",
  "price": 21
 },
 "fish": {
  "name": "溪鱼",
  "price": 24
 },
 "treasure": {
  "name": "林间宝物",
  "price": 38
 },
 "rabbit_meat": {
  "name": "兔肉",
  "price": 24
 },
 "duck_egg": {
  "name": "鸭蛋",
  "price": 11
 },
 "pork": {
  "name": "猪肉",
  "price": 28
 },
 "milk": {
  "name": "牛奶",
  "price": 18
 },
 "wool": {
  "name": "羊毛",
  "price": 22
 },
 "egg": {
  "name": "鸡蛋",
  "price": 10
 },
 "truffle": {
  "name": "松露",
  "price": 26
 },
 "carrot": {
  "name": "胡萝卜",
  "price": 9
 },
 "pumpkin": {
  "name": "南瓜",
  "price": 18
 },
 "wheat": {
  "name": "小麦",
  "price": 8
 },
 "heart": {
  "name": "爱心礼物",
  "price": 16
 },
 "corn": {
  "name": "玉米",
  "price": 14
 },
 "tomato": {
  "name": "番茄",
  "price": 13
 },
 "cabbage": {
  "name": "卷心菜",
  "price": 11
 },
 "strawberry": {
  "name": "草莓",
  "price": 16
 },
 "honey": {
  "name": "蜂蜜",
  "price": 24
 },
 "tomato_eggs": {
  "name": "番茄炒蛋",
  "price": 59
 },
 "baked_pumpkin": {
  "name": "蜜烤南瓜",
  "price": 77
 },
 "veggie_salad": {
  "name": "田园沙拉",
  "price": 63
 },
 "corn_chowder": {
  "name": "奶油玉米汤",
  "price": 82
 },
 "egg_custard": {
  "name": "鲜奶蒸蛋",
  "price": 49
 },
 "wheat_bread": {
  "name": "鲜奶小面包",
  "price": 54
 },
 "strawberry_tart": {
  "name": "草莓小挞",
  "price": 74
 },
 "honey_milk": {
  "name": "蜂蜜热牛奶",
  "price": 77
 },
 "honey_pancake": {
  "name": "蜂蜜松饼",
  "price": 64
 },
 "honey_roast_pork": {
  "name": "蜜汁叉烧",
  "price": 102
 },
 "cabbage_roll": {
  "name": "翡翠肉卷",
  "price": 76
 },
 "fish_soup": {
  "name": "番茄酸汤鱼",
  "price": 78
 },
 "tomato_pasta": {
  "name": "番茄鸡蛋面",
  "price": 67
 },
 "truffle_omelet": {
  "name": "松露煎蛋卷",
  "price": 82
 },
 "rabbit_pie": {
  "name": "田园兔肉派",
  "price": 63
 }
}
const CROPS := ["carrot","pumpkin","wheat","carrot","pumpkin","wheat"]
const CropCatalog = preload("res://scripts/crop_catalog.gd")
const Layout = preload("res://scripts/ranch_layout.gd")
const LayoutMigration=preload("res://scripts/j15_layout_migration.gd")
var layout_migration_error:=""
var layout_migration_pending:=false
var layout_migration_plan:Dictionary={}
const CROP_DATA = CropCatalog.DATA
const PLOT_COUNT := Layout.STARTING_PLOTS
const SAVE_SCHEMA := 15
var coins: int = 260
var feed: int = 120
var seeds: int = 24
var food: float = 75.0:
 set(value):
  food=clampf(value,0.,100.)
  if not _supply_sync:
   for zone in FEED_CAPACITY:pen_supplies[zone+"/feed"]=food
var water: float = 80.0:
 set(value):
  water=clampf(value,0.,100.)
  if not _supply_sync:
   for zone in WATER_CAPACITY:pen_supplies[zone+"/water"]=water
var minute: float = 620.0
var day: int = 1
var weather: String = "sun"
var weather_mode: String = "auto"
var paused: bool = false
var quality: int = 1
const FRAME_LIMITS := [30,60,120]
var frame_limit := 60
var muted: bool = false
var animals: Array = []
var plots: Array = []
var inventory: Dictionary = {}
var tasks: Dictionary = {"feed":false,"water":false,"harvest":false,"reward":false}
var decorations: Dictionary = {"lanterns":false,"garden":false}
var save_dir: String
var primary_save_dir: String
var single_debug_slot := false
var skip_next_intro := false
var test_mode: bool = false
var offline_report: String = ""
var _save_timer: float = 0.0
const SaveSlot=preload("res://scripts/farm_storage.gd")
var _save_slot:=SaveSlot.new()
var last_saved_at: float:
 get:return _save_slot.saved_at
var _weather_timer: float = 0.0
var next_id: int = 1
var selected_crop := "carrot"
var discovered_animals: Dictionary = {}
var discovered_crops: Dictionary = {}
var harvest_records: Dictionary = {}
var discovered_coats: Dictionary = {}
var wild_residents: Array = []
var delivery: Dictionary = {}
var gates: Dictionary = {}
var rain_direction: float = -22.0
const EGG_HATCH_SECONDS := 480.0
const BABY_GROW_SECONDS := 7200.0
const DAILY_QUOTA := {"cow":2,"sheep":1,"alpaca":1,"milk_goat":2,"chicken":1,"duck":1,"pig":1,"rabbit":1,"cat":0,"dog":0,"chick":0}
const BODY_MASS := {"cow":1.8,"sheep":1.05,"pig":1.1,"rabbit":.25,"chicken":.28,"chick":.12,"duck":.35,"cat":.4,"dog":.55,"alpaca":1.25,"milk_goat":.9}
var active_seconds:=0.0
var market_seed: int=826413
var coat_samples: Dictionary={}
const FEED_CAPACITY: Dictionary={"rabbits":8.,"cattle":30.,"sheep":22.,"pigs":22.,"poultry":8.,"companions":6.,"meadow":10.,"pond":2.}
const WATER_CAPACITY: Dictionary={"rabbits":10.,"cattle":34.,"sheep":20.,"pigs":20.,"poultry":8.,"companions":6.,"meadow":12.}
var pen_supplies: Dictionary={}
var _supply_sync:=false
var _harvesting: Dictionary={}
var _publishing_automation_job:=false
const Harvest=preload("res://scripts/farm_harvest.gd")

func _ready() -> void:
 var options:=OS.get_cmdline_user_args()
 test_mode = "--test" in options
 save_dir = ProjectSettings.globalize_path("res://../tmp/test_save") if test_mode else OS.get_user_data_dir()
 for arg in options:
  if arg.begins_with("--save-dir="):
   save_dir = arg.trim_prefix("--save-dir=")
 primary_save_dir=save_dir
 single_debug_slot=FileAccess.file_exists(primary_save_dir.path_join("single-debug-slot"))
 if "--homestead" in options and not single_debug_slot:save_dir=save_dir.path_join("homestead")
 DirAccess.make_dir_recursive_absolute(save_dir)
 if not load_game():
  new_farm(true,_save_slot.status==SaveSlot.Status.EMPTY)

func homestead_slot() -> bool:
 return save_dir==primary_save_dir.path_join("homestead")

func switch_homestead_slot() -> void:
 if single_debug_slot:return
 var previous:=save_dir
 var target:=primary_save_dir if homestead_slot() else primary_save_dir.path_join("homestead")
 if not save_game():
  message.emit("当前存档没有写入，稍后再切换。")
  return
 if DirAccess.make_dir_recursive_absolute(target)!=OK:
  message.emit("无法打开目标存档目录，已留在当前农场。")
  return
 # Inspect the target before moving either the live farm or its write guard.
 var slot:=SaveSlot.new()
 var data:=slot.read(target,SAVE_SCHEMA,_saved_data_valid,true)
 if slot.blocked():
  message.emit("目标存档暂时无法安全写入，已留在当前农场。")
  return
 if not data.is_empty():
  var plan:=LayoutMigration.inspect(data.get("progress_data",{}))
  if not plan.ok:
   message.emit("目标存档布局无法升级，仍保留当前农场："+str(plan.reason))
   return
 var original_report:=offline_report
 save_dir=target
 _adopt_slot(slot,data,true)
 if data.is_empty():
  new_farm(false,true)
  if not save_game():
   save_dir=previous
   if load_game() and not save_blocked():offline_report=original_report
   changed.emit()
   message.emit("新农场没有写入，已回到原来的农场。")
   return
 paused=false
 _save_timer=0.
 _weather_timer=0.
 skip_next_intro=true
 if get_tree().reload_current_scene()!=OK:
  skip_next_intro=false
  save_dir=previous
  load_game()
  changed.emit()

# Only an explicitly empty slot starts a new Tier I workshop. Unreadable
# existing saves still get the protected legacy default, never overwritten.
func new_farm(announce: bool=true, fresh_slot:bool=false) -> void:
 if not layout_migration_error.is_empty() or layout_migration_pending:return
 layout_migration_plan.clear()
 _save_slot.write_hold_reason=""
 _automation_receipts.clear()
 dish_mail.data.clear()
 recipe_mastery.clear()
 kitchen.cancel_manual()
 inventory.clear();inventory_lots.clear();planting_mode=0;plant_serial=0
 progress_data.clear();preload("res://scripts/j18_cobble_migration.gd").mark_new(progress_data);market_data.clear();kitchen_data.clear();apiary_data.clear();recipe_book.clear();cooking_trials.clear();rabbit_breed_day=-1
 animals.clear();wild_residents.clear();discovered_coats.clear();delivery.clear()
 pen_supplies.clear();food=75.;water=80.;coat_samples.clear();active_seconds=0.
 coins=100;feed=24;seeds=8;day=1;minute=620.;weather="sun";weather_mode="auto";paused=false
 tasks={"feed":false,"water":false,"harvest":false,"reward":false}
 decorations={"lanterns":false,"garden":false}
 selected_crop="carrot"
 market_seed=826413
 _harvesting.clear()
 next_id=1
 plots.clear()
 discovered_animals.clear();discovered_crops.clear();harvest_records.clear();gates.clear()
 for i in PLOT_COUNT:
  plots.append({"crop":"","progress":0.,"watered":false})
 plots[0]={"crop":"carrot","progress":1.,"watered":true}
 plots[1]={"crop":"tomato","progress":.62,"watered":true}
 construction.setup(self,true)
 pickup.setup(self,true)
 _upgrade_garden()
 fields.setup(self)
 irrigation.setup(self)
 automation.setup(self)
 outposts.setup(self)
 compost.setup(self)
 _retired_lapidary=null;_has_retired_lapidary=false
 journey.setup(self)
 yard.setup(self)
 campaign.setup(self)
 smithy.setup(self)
 lots.setup(self);cultivation.setup(self)
 market.setup(self)
 progress_data[LayoutMigration.KEY]=LayoutMigration.VERSION
 if announce:changed.emit()

func ensure_pond_ducks(wanted: int=3) -> void:
 # This habitat revision introduces a flock of three without charging the player.
 var count := 0
 for a in animals:
  if a["type"]=="duck":count += 1
 while count<wanted and animals.size()<Layout.MAX_RESIDENTS:
  animals.append(make_animal("duck"))
  count += 1
 var ordinal:=0
 for a in animals:
  if a["type"]!="duck":continue
  if not a.has("variant"):a["variant"]="gold" if ordinal%2==1 else ""
  ordinal+=1

func enrich_ranch() -> void:
 # One habitat revision adds companions only where an existing indoor bed exists.
 var targets: Dictionary={"cow":2,"sheep":2,"pig":2,"rabbit":2,"alpaca":1}
 for type in targets:
  var count:=0
  for a in animals:
   if a["type"]==type:count+=1
  while count<int(targets[type]) and animals.size()<Layout.MAX_RESIDENTS:
   animals.append(make_animal(type));count+=1

func make_animal(type: String) -> Dictionary:
 var result := {"id":next_id,"type":type,"name":CATALOG[type]["nick"],"hunger":82.0,"thirst":86.0,"bond":0,"progress":0.0,"ready":0,"pet_at":-999.0}
 var count:=0
 for a in animals:
  if a["type"]==type:count+=1
 var alternates: Dictionary={"duck":"gold","alpaca":"dark","goata":"dark","rabbit":"brown","cat":"grey","dog":"husky"}
 result["variant"]=alternates.get(type,"") if count%2==1 else ""
 if type=="duck":result["variant"]=""
 if type=="chick":result["baby"]=true;result["age_seconds"]=0.0
 Coats.roll(result)
 if type=="chick":result["adult_variant"]=result["variant"]
 result["meat_age"]=0.
 result["hobby"]="basketball" if type in ["chicken","chick"] and next_id%4==0 else ""
 result["egg_clock"]=0.0
 result["production_day"]=day;result["produced_today"]=0;result["last_produced"]=-99999.0;result["fleece_age"]=1200.0
 next_id += 1
 return result

func advance(delta: float,tick_kitchen: bool=true) -> void:
 if paused or delta<=0. or not is_finite(delta):return
 if journey.farm!=self:journey.setup(self)
 if market.farm!=self:market.setup(self)
 active_seconds+=delta
 yard.nursery.tick()
 yard.courtyard.tick()
 construction.tick(delta)
 minute += delta * 0.65
 if minute >= 1440.0:
  minute -= 1440.0
  day += 1
 market.sync()
 if dish_mail.sync_and_save(self):
  changed.emit()
  if not dish_mail.order("dish-%d"%int(dish_mail.data.cycle)).is_empty():message.emit("信箱收到新的料理委托")
 journey.refresh_board()
 _advance_delivery(delta)
 if tick_kitchen:kitchen.tick(self,delta)
 apiary.tick(self,delta)
 # Feed disappears when an animal actually eats, rather than at an unrelated timer.
 for a in animals:
  var care_time:=delta
  if construction.habitat_site(a["type"])=="barns":care_time*=[1.,1.,.85,.72][construction.level("barns")]
  a["hunger"] = maxf(20.0,float(a["hunger"]) - care_time * 0.045)
  a["thirst"] = maxf(20.0,float(a["thirst"]) - care_time * 0.055)
  if is_baby(a):
   a["age_seconds"]=float(a.get("age_seconds",0.0))+delta
   if float(a["age_seconds"])>=BABY_GROW_SECONDS:
    a["baby"]=false;a["variant"]=a.get("adult_variant",a.get("variant",""));a["progress"]=0.0
    if a["variant"]=="gold":a["variant"]=""
    if a["type"]=="chick":
     a["type"]="chicken";_record_coat(a);discovered_animals["chicken"]=true
    message.emit("%s长大啦，仍然是原来的小伙伴"%a["name"])
   continue
  if PROCESSING.has(a["type"]) and minf(float(a["hunger"]),float(a["thirst"]))>=45.:a["meat_age"]=minf(PROCESSING[a["type"]]["seconds"],float(a.get("meat_age",0.))+delta)
  if a["type"] in ["sheep","alpaca"]:a["fleece_age"]=minf(1200.,float(a.get("fleece_age",1200.))+delta)
  if int(a.get("production_day",day))!=day:a["production_day"]=day;a["produced_today"]=0
  if a["type"]=="chicken" and a.get("starter_extra_egg",false) and int(a["ready"])==0 and active_seconds-float(a["last_produced"])>=18.:
   a.erase("starter_extra_egg")
   a["ready"]=1
   a["progress"]=0.
   a["produced_today"]=maxi(1,int(a["produced_today"]))
   a["last_produced"]=active_seconds
   a["yield_ready"]=cultivation.animal_result(a)
   message.emit("第一窝又备好一枚鸡蛋，可以凑两枚下锅了。")
   continue
  var quota: int=DAILY_QUOTA.get(a["type"],0)
  var can_produce: bool=not is_night() and int(a.get("produced_today",0))<quota and int(a["ready"])<1 and float(a["hunger"])>=45. and float(a["thirst"])>=45.
  if can_produce:
   var period: float=CATALOG[a["type"]]["period"]
   a["progress"]=minf(1.,float(a["progress"])+delta/period)
   if float(a["progress"])>=1. and active_seconds-float(a.get("last_produced",-99999.))>=period:
    a["progress"]=0.;a["ready"]=1;a["produced_today"]=int(a.get("produced_today",0))+1;a["last_produced"]=active_seconds;a["yield_ready"]=cultivation.animal_result(a)
 _advance_eggs(delta)
 irrigation.catch_rain(delta,weather)
 for p in plots:cultivation.tick(p,delta,weather)
 _save_timer += delta
 _weather_timer += delta
 if _weather_timer > 420.0 and weather_mode == "auto":
  _weather_timer = 0.0
  weather = "rain" if randf() < 0.22 else "sun"
 compost.tick(delta)
 automation.tick(delta)
 if _save_timer > 30.0:
  _save_timer = 0.0
  save_game()
 changed.emit()

func is_night() -> bool:
 return minute >= 1230.0 or minute < 360.0

func get_animal(id: int) -> Dictionary:
 for a in animals:
  if int(a["id"]) == id:return a
 return {}

func care(kind: String) -> void:
 if kind == "feed":
  if feed < 1:
   message.emit("粮仓见底了，去小商店补一些牧草吧")
   return
  if food >= 99.0:
   message.emit("食槽已经满满的啦")
   return
  var needed:=mini(feed,maxi(1,ceili((100.-food)*.32)))
  feed-=needed
  food=minf(100.,food+needed/.32)
  tasks["feed"] = true
  message.emit("添好牧草了，大家饿了会自己过来吃")
 elif kind == "water":
  water = 100.0
  if construction.data()["established"]:
   for i in plots.size():
    if not construction.plot_open(i):continue
    if _water_plot(i):farm_action.emit("water",i)
   message.emit("水槽添满，也顺手浇好了菜园")
  else:
   var driest:=-1
   var moisture:=83.
   for i in plots.size():
    if not construction.plot_open(i):continue
    var plot: Dictionary=plots[i]
    if plot["crop"]=="" or float(plot["progress"])>=1.:continue
    if float(plot.get("moisture",0.))<moisture:
     driest=i
     moisture=float(plot.get("moisture",0.))
   if driest>=0 and _water_plot(driest):
    farm_action.emit("water",driest)
    message.emit("水槽添满，也浇好了最干的一畦。")
   else:message.emit("水槽已经添满。")
  tasks["water"] = true
 _task_reward()
 changed.emit()

func replenish(id: int, kind: String) -> void:
 var a := get_animal(id)
 if a.is_empty():return
 var key: String="hunger" if kind=="eat" else "thirst"
 if kind not in ["eat","drink"]:return
 var missing:=maxf(0.,98.-float(a[key]))
 var mass: float=BODY_MASS.get(a["type"],.5)*(.42 if is_baby(a) else 1.)
 var unit_cost:=mass*(.11 if kind=="eat" else .14)
 var role: String="feed" if kind=="eat" else "water"
 var zone: String=Layout.zone_for(a["type"])
 if zone=="pond" and role=="water":a["thirst"]=98.;changed.emit();return
 var capacity: float=(FEED_CAPACITY if kind=="eat" else WATER_CAPACITY).get(zone,10.)
 var available: float=zone_supply(zone,role)*capacity/100.
 var used:=minf(available,missing*unit_cost)
 a[key]=minf(98.,float(a[key])+used/maxf(.001,unit_cost))
 pen_supplies[zone+"/"+role]=maxf(0.,(available-used)/capacity*100.)
 _sync_supplies()
 changed.emit()

func zone_supply(zone: String,role: String) -> float:
 if Layout.OUTPOSTS.has(zone):zone=Layout.zone_for(Layout.OUTPOSTS[zone].animal)
 if zone=="pond" and role=="water":return 100.
 var key:=zone+"/"+role
 if not pen_supplies.has(key):pen_supplies[key]=food if role=="feed" else water
 return float(pen_supplies[key])

func supply_level(type: String,role: String) -> float:
 return zone_supply(Layout.zone_for(type),role)

func _sync_supplies() -> void:
 var feed_units:=0.;var water_units:=0.
 for zone in FEED_CAPACITY:feed_units+=zone_supply(zone,"feed")*float(FEED_CAPACITY[zone])/100.
 for zone in WATER_CAPACITY:water_units+=zone_supply(zone,"water")*float(WATER_CAPACITY[zone])/100.
 _supply_sync=true;food=feed_units;water=water_units;_supply_sync=false

func supply_warning() -> String:
 for zone in FEED_CAPACITY:
  var inhabited:=animals.any(func(a):return Layout.zone_for(a["type"])==zone)
  if not inhabited:continue
  if zone_supply(zone,"feed")<8.:return Layout.ZONES[zone]["name"]+"缺牧草 · 点击添粮"
  if zone_supply(zone,"water")<8.:return Layout.ZONES[zone]["name"]+"缺水 · 点击加水"
 return ""

func unit_price(key: String,on_day: int=-1) -> int:
 if market.farm!=self:market.setup(self)
 return market.price(key,on_day)

func production_note(a: Dictionary) -> String:
 if is_baby(a):return "幼年 · %d%% · 约 %d 分钟后长大"%[int(float(a.get("age_seconds",0.))/BABY_GROW_SECONDS*100.),ceili(maxf(0.,BABY_GROW_SECONDS-float(a.get("age_seconds",0.)))/60.)]
 if int(a.get("ready",0))>0:return "已备好 %d 份 · 收取后需重新等待"%int(a.get("yield_ready",cultivation.animal_result(a)).get("amount",1))
 if a.get("starter_extra_egg",false):return "第一窝的第二枚蛋正在准备"
 if a["type"] in ["cat","dog"]:return "白天出门探索 · 每天带回一次小收获"
 if int(a.get("produced_today",0))>=int(DAILY_QUOTA.get(a["type"],0)):return "今天的产出已完成 · 明天继续"
 return "慢慢准备中 · 每天最多 %d 份"%int(DAILY_QUOTA.get(a["type"],0))

func adventure_reward(id: int) -> bool:
 var a:=get_animal(id)
 if a.is_empty() or a["type"] not in ["cat","dog"] or int(a.get("adventure_day",-1))==day:return false
 a["adventure_day"]=day
 var product: String="fish" if a["type"]=="cat" else "treasure"
 lots.add(product,1,{"stars":2})
 var item: Dictionary={"product":product,"amount":1,"source":"animal","id":id}
 journey.harvest(item);harvested.emit(item)
 message.emit("%s%s · 已送入仓库"%[a["name"],"在溪边抓到一尾鱼" if a["type"]=="cat" else "在林间找到一份小宝物"])
 changed.emit();save_game();return true

func pet(id: int) -> void:
 var a := get_animal(id)
 if a.is_empty():return
 var now := float(Time.get_ticks_msec()) / 1000.0
 if now - float(a["pet_at"]) < 12.0:
  message.emit("%s 正享受刚才的摸摸" % a["name"])
  return
 a["pet_at"] = now
 a["bond"] = mini(100,int(a["bond"]) + 5)
 journey.pet_reward(a)
 coins += 2
 message.emit("%s 更喜欢你了  ·  亲密 +5" % a["name"])
 changed.emit()

func collect(id: int = -1) -> int:
 var basket:=Harvest.new(self)
 for a in animals:
  if id<0 or a.id==id:basket.animal(a)
 if id==-1:
  for index in plots.size():basket.plot(index)
  for index in 2:basket.hive(index)
 if basket.count==0:
  message.emit("还在慢慢长大，陪它们待一会儿吧")
  return 0
 var count:=basket.commit()
 if count>0:
  message.emit("收获 %d 份已入仓库，可在小商店出售换金币"%count)
  changed.emit()
 return count

func harvest_field(section: int) -> int:
 if paused or not fields.is_open(section):return 0
 var basket:=Harvest.new(self)
 for index in Layout.field_plots(section):basket.plot(index)
 var count:=basket.commit()
 if count>0:
  changed.emit()
  message.emit("%s收获了 %d 份作物"%[Layout.FIELD_SECTIONS[section].name,count])
 return count

func water_field(section: int) -> int:
 if paused or not fields.is_open(section):return 0
 var count:=0
 for index in Layout.field_plots(section):
  if _water_plot(index):
   count+=1
   farm_action.emit("water",index)
 if count>0:
  tasks["water"]=true
  _task_reward()
  changed.emit()
  message.emit("%s浇好了 %d 畦"%[Layout.FIELD_SECTIONS[section].name,count])
 return count

func irrigation_status(section: int) -> Dictionary:
 return irrigation.status(section)

func irrigation_network_state(section: int) -> Dictionary:
 return irrigation.network_state(section)

func irrigation_network_quote(section: int,action: String,cell: String) -> Dictionary:
 return irrigation.quote(section,action,cell)

func edit_irrigation_network(section: int,action: String,cell: String) -> bool:
 return irrigation.edit(section,action,cell)

func build_irrigation(section: int) -> bool:
 return irrigation.build(section)

func set_irrigation_valve(section: int,opened: bool) -> bool:
 return irrigation.set_valve(section,opened)

func _write_irrigation_settings(next: Dictionary,next_coins: int) -> bool:
 if save_blocked() or next_coins<0:return false
 var draft:=_save_data()
 draft["irrigation"]=next
 draft["coins"]=next_coins
 return _save_slot.write(save_dir,draft,SaveSlot.MAIN,true,_saved_data_valid)

func compost_status(index: int=-1) -> Dictionary:
 return compost.status(index)

func collect_manure(pen: String) -> bool:
 return compost.collect_manure(pen)

func start_compost() -> bool:
 return compost.start()

func collect_compost() -> bool:
 return compost.collect()

func fertilize_plot(index: int) -> bool:
 return compost.fertilize(index)

# Work-in-progress never leaks a live plot or a resource debit into save
# listeners: the caller publishes the two committed values together.
func _write_compost(next: Dictionary,index: int,next_plot: Dictionary) -> bool:
 if paused or save_blocked() or _publishing_automation_job:return false
 var draft:=_save_data()
 draft["compost"]=next
 if index>=0:
  if index>=plots.size() or next_plot.is_empty():return false
  var beds:=plots.duplicate()
  beds[index]=next_plot
  draft["plots"]=beds
 var ok:=_save_slot.write(save_dir,draft,SaveSlot.MAIN,true,_saved_data_valid)
 if ok:_save_timer=0.
 return ok

func automation_settings() -> Dictionary:
 return automation.settings()

func automation_status(section: int) -> Dictionary:
 return automation.status(section)

func automation_upgrade_status(section: int) -> Dictionary:
 return automation.upgrade_status(section)

func upgrade_automation(section: int) -> bool:
 return automation.upgrade(section)

func automation_receipt(section: int,kind: String) -> Dictionary:
 return _automation_receipts.latest(section,kind)

func set_automation_option(section: int,kind: String,enabled: bool) -> bool:
 return automation.set_option(section,kind,enabled)

# Write the new plan first; callers publish live settings only after success.
func _write_automation_settings(next: Dictionary,next_coins: int=-1) -> bool:
 if save_blocked() or next_coins < -1:return false
 var draft:=_save_data()
 draft["automation"]=next
 if next_coins>=0:draft["coins"]=next_coins
 return _save_slot.write(save_dir,draft,SaveSlot.MAIN,true,_saved_data_valid)

# Synchronous snapshot + mutation + durable write. The transaction never calls
# signal-bearing manual actions; all automatic events describe committed state.
func _commit_automation_job(kind: String,indices: Array[int]) -> bool:
 if _publishing_automation_job or paused or save_blocked() or indices.is_empty():return false
 # Direct work requests must pass the same installed-valve gate as the scheduler.
 if kind=="water" and irrigation.blocks_auto_water(Layout.field_for_plot(indices[0])):return false
 var verified: Array[int]=automation.job_indices(kind,indices[0])
 if verified!=indices or indices.any(func(i):return _harvesting.has(i)):return false
 var section:=Layout.field_for_plot(indices[0])
 var water_batch:Dictionary=irrigation.delivery(section,indices) if kind=="water" else {}
 if water_batch.get("blocked",false):return false
 var before_plots: Dictionary={}
 for index in indices:before_plots[index]=plots[index].duplicate(true)
 var was_seeds:=seeds
 var was_serial:=plant_serial
 var was_coins:=coins
 var was_tasks:=tasks.duplicate()
 var was_discovered:=discovered_crops.duplicate()
 var was_harvest: Dictionary={}
 if kind=="harvest":
  # Roll back only harvest-owned counters, not unrelated workshop or yard state.
  was_harvest={"inventory":inventory.duplicate(),"lots":inventory_lots.duplicate(true),
   "records":harvest_records.duplicate(),"quality_harvests":fields.state().quality_harvests,
   "quality_crops":fields.state().quality_crops.duplicate(),"xp":progress_data["xp"],
   "harvests":progress_data["harvests"],"cared_harvests":progress_data["cared_harvests"]}
 var items:Array[Dictionary]=[]
 var resolved:Array[String]=[]
 var completed: Array[int]=[]
 var product: String=""
 var amount:=0
 match kind:
  "water":
   for index in indices:
    if water_batch.is_empty():
     if _water_plot(index):completed.append(index)
    else:
     var p:Dictionary=plots[index]
     p.moisture=minf(100.,float(p.moisture)+float(water_batch.doses[index]))
     p.watered=float(p.moisture)>8.
     p.waters=int(p.get("waters",0))+1
     completed.append(index)
   tasks["water"]=true
   _task_reward(false)
  "harvest":
   for index in indices:
    var item:=_harvest_plot_item(index,false)
    if item.is_empty():continue
    items.append(item)
    product=item.product
    amount+=int(item.amount)
    completed.append(index)
   tasks["harvest"]=true
   _task_reward(false)
  "sow":
   var plans:Array[Dictionary]=[]
   var total_cost:=0
   # Validate every actual sowing plan before changing the first plot.
   for index in indices:
    var plan:Dictionary=automation.sow_plan(index)
    if plan.is_empty():return false
    plans.append(plan)
    total_cost+=int(plan.cost)
   if total_cost>seeds:return false
   # The ordinary planting routine charges each variant's real cost,
   # without the manual action's XP or level-up seed award.
   for i in indices.size():
    _seed_plot(indices[i],plans[i].crop,int(plans[i].mode))
    product=plans[i].crop
    completed.append(indices[i])
  "care":
   if indices.size()!=1:return false
   var index:=indices[0]
   if index<0 or index>=plots.size() or not construction.plot_open(index):return false
   var plot:Dictionary=plots[index]
   if plot.crop=="" or float(plot.progress)>=1.:return false
   for hazard:String in ["weed","pest"]:
    if _care_mask(plot,hazard)==0:continue
    plot["weeds" if hazard=="weed" else "pests"]=false
    plot[hazard+"_done"]=true
    plot[hazard+"_mask"]=0
    resolved.append(hazard)
   if resolved.is_empty():return false
   cultivation.care(plot)
   completed.append(index)
  _:return false
 var draft:=_save_data()
 if not water_batch.is_empty():draft.irrigation=irrigation.draft_delivery(section,water_batch)
 var ok:=completed.size()==indices.size() and _save_slot.write(save_dir,draft,SaveSlot.MAIN,true,_saved_data_valid)
 if not ok:
  for index in before_plots:
   plots[index].clear()
   plots[index].merge(before_plots[index])
  seeds=was_seeds
  plant_serial=was_serial
  coins=was_coins
  tasks.assign(was_tasks)
  discovered_crops.assign(was_discovered)
  if kind=="harvest":
   inventory.assign(was_harvest.inventory)
   inventory_lots.assign(was_harvest.lots)
   harvest_records.assign(was_harvest.records)
   var field_data: Dictionary=fields.state()
   field_data.quality_harvests=was_harvest.quality_harvests
   field_data.quality_crops.assign(was_harvest.quality_crops)
   for key in ["xp","harvests","cared_harvests"]:progress_data[key]=was_harvest[key]
 else:
  _save_timer=0.
  # Publish before external observers run; a failed write never changes the
  # last completed work, and no animation can fabricate a receipt.
  if not water_batch.is_empty():irrigation.publish_delivery(section,water_batch)
  _automation_receipts.publish(kind,completed,day,minute,product,amount,was_seeds-seeds if kind=="sow" else 0,resolved)
 # Observers of the first bed must see the same receipt as observers of
 # the second; a callback cannot publish a nested batch between notices.
 _publishing_automation_job=true
 save_status_changed.emit()
 if ok:
  for item in items:harvested.emit(item)
  for hazard in resolved:farm_action.emit(hazard,completed[0])
  for index in completed:automation_action.emit(kind,index)
 _publishing_automation_job=false
 return ok

func harvest_plot(i: int) -> bool:
 if i<0 or i>=plots.size() or _harvesting.has(i):return false
 _harvesting[i]=true
 var basket:=Harvest.new(self)
 basket.plot(i)
 var saved:=basket.commit()>0
 _harvesting.erase(i)
 return saved

func _harvest_plot_item(i: int,notify: bool=true) -> Dictionary:
 var p: Dictionary=plots[i]
 var cared: bool=p["watered"] and not p.get("pests",false) and not p.get("weeds",false)
 var crop: String = p["crop"]
 var harvest_meta: Dictionary=cultivation.result(p)
 var amount: int=harvest_meta["amount"]
 lots.add(crop,amount,harvest_meta)
 harvest_records[crop] = int(harvest_records.get(crop,0))+amount
 discovered_crops[crop] = true
 p["crop"] = ""
 p["progress"] = 0.0
 p["watered"] = false;p["moisture"]=0.
 p["reserve"]=cultivation.RESERVE_EMPTY
 p["weeds"] = false;p["pests"] = false;p["weed_mask"] = 0;p["pest_mask"] = 0;p["care_clock"] = 0.0
 var item: Dictionary={"product":crop,"amount":amount,"source":"plot","id":i,"stars":harvest_meta["stars"],"variant":harvest_meta["variant"],"giant":harvest_meta["giant"]}
 fields.record_harvest(crop,int(harvest_meta["stars"]))
 journey.harvest(item,cared,notify)
 return item

func plant_plot(i: int,kind: String = "") -> bool:
 if i<0 or i>=plots.size():return false
 if not construction.plot_open(i):
  message.emit("这畦还未整地，扩建菜田后可以播种。")
  return false
 var p: Dictionary = plots[i]
 if p["crop"] != "":
  if float(p.progress)>=1.:
   if not harvest_plot(i):return false
   message.emit("收好了！空田可以再种一轮")
   changed.emit()
   return true

  message.emit("土壤水分 %d%% · %s正在生长" % [int(p.get("moisture",0.)),PRODUCTS[p["crop"]]["name"]])
  changed.emit()
  return true
 if seeds <= 0:
  message.emit("种子用完了，小商店里有补给")
  return false
 var crop := selected_crop if kind=="" else kind
 if not CROP_DATA.has(crop):return false
 var lock:=crop_lock_reason(crop)
 if not lock.is_empty():message.emit(lock);return false
 var mode:=cultivation.seed_mode(crop,planting_mode)
 var cost:=cultivation.seed_cost(crop,mode)
 if seeds<cost:message.emit("这一畦需要 %d 颗种子"%cost);return false
 _seed_plot(i,crop,mode)
 farm_action.emit("seed",i)
 journey.award(2)
 message.emit("种下一畦%s" % CROP_DATA[crop]["name"])
 changed.emit()
 return true

func crop_lock_reason(crop: String) -> String:
 var spec: Dictionary=CROP_DATA[crop]
 if spec.has("element") and not fields.is_open(fields.EXTENSION):return "开垦扩建田后解锁元素种子。"
 var required:=int(spec.get("level",1))
 return "牧场达到 Lv.%d 后解锁这种种子。"%required if journey.level()<required else ""

func _seed_plot(i: int,crop: String,mode: int) -> void:
 var p: Dictionary=plots[i]
 seeds -= cultivation.seed_cost(crop,mode)
 p["crop"] = crop
 var section:=Layout.field_for_plot(i)
 var level: int=fields.level(section)
 cultivation.plant(p,i,mode,fields.specialty(section))
 p["soil_growth"]=fields.SOIL_GROWTH if level>=4 else 1.
 var element: String=CROP_DATA[crop].get("element","")
 p["element_yield"]=0 if element=="" else int(fields.affinity(section)==element)+int(level>=5)
 p["progress"] = 0.02
 p["watered"] = false
 p["weeds"] = false;p["pests"] = false;p["weed_mask"] = 0;p["pest_mask"] = 0;p["weed_done"] = false;p["pest_done"] = false;p["care_clock"] = 0.0
 discovered_crops[crop] = true

func replant_field(section: int) -> int:
 var plan:=fields.replant_plan(section)
 if plan.rows.is_empty():return 0
 return plant_batch(plan.rows,Layout.FIELD_SECTIONS[section].name+"沿用上轮布局补种")

func plant_batch(rows: Array,label: String="按计划播种") -> int:
 if paused or rows.is_empty():return 0
 var quote:=fields.seed_quote(rows)
 if quote.has("error"):
  message.emit(quote.error)
  return 0
 if quote.shortage>0:
  message.emit("需要 %d 颗种子，还差 %d 颗"%[quote.cost,quote.shortage])
  return 0
 var old_seeds:=seeds
 var old_serial:=plant_serial
 var old_xp: int=progress_data.xp
 var old_crops:=discovered_crops.duplicate()
 var previous: Dictionary={}
 var indices: Array[int]=[]
 for row in rows:
  indices.append(row.index)
  previous[row.index]=plots[row.index].duplicate(true)
  _seed_plot(row.index,row.crop,row.mode)
 var reward:=journey.award(indices.size()*2,false)
 if not save_game():
  for index in indices:plots[index]=previous[index]
  discovered_crops=old_crops
  plant_serial=old_serial
  progress_data.xp=old_xp
  seeds=old_seeds
  message.emit("播种未保存，田地与种子已还原。")
  return 0
 for index in indices:farm_action.emit("seed",index)
 changed.emit()
 message.emit("%s %d 畦 · 用掉 %d 颗种子"%[label,indices.size(),quote.cost]+(" · "+reward if reward!="" else ""))
 return indices.size()

func plant_empty(section: int=-1) -> void:
 if paused or (section>=0 and not fields.is_open(section)):return
 var lock:=crop_lock_reason(selected_crop)
 if not lock.is_empty():message.emit(lock);return
 var mode:=cultivation.seed_mode(selected_crop,planting_mode)
 var cost:=cultivation.seed_cost(selected_crop,mode)
 var indices: Array=range(plots.size()) if section<0 else Layout.field_plots(section)
 var rows: Array=[]
 for i in indices:
  if not construction.plot_open(i) or plots[i].crop!="":continue
  if (rows.size()+1)*cost>seeds:
   if rows.is_empty():message.emit("每畦需要 %d 颗种子，还差 %d 颗"%[cost,cost-seeds]);return
   break
  rows.append({"index":i,"crop":selected_crop,"mode":mode})
 if rows.is_empty():message.emit("当前没有可播种的空畦。")
 else:plant_batch(rows,"种下"+CROP_DATA[selected_crop].name)

func animal_model(type: String) -> String:
 return CATALOG.get(type,{}).get("model",type)

func buy(type: String) -> bool:
 if not CATALOG.has(type) or type=="goata":return false
 var site: String=construction.habitat_site(type)
 if not site.is_empty() and not construction.built(site):
  message.emit("先建好%s，才能领养%s。"%[construction.site_name(site),CATALOG[type]["name"]])
  return false
 if type=="milk_goat" and not fields.is_open(fields.EXTENSION):
  message.emit("开垦扩建田后可领养牧场山羊。")
  return false
 if animals.size() >= resident_capacity():
  message.emit("牧场已住满，当前可陪伴 %d 位朋友"%resident_capacity())
  return false
 if habitat_count(type)>=habitat_capacity(type):
  message.emit("%s已住满 %d 位朋友，先留出活动和休息空间"%[Layout.ZONES[Layout.zone_for(type)]["name"],habitat_capacity(type)])
  return false
 var price: int = CATALOG[type]["price"]
 if coins < price:
  message.emit("金币还差 %d，卖一些收获就好" % (price - coins))
  return false
 coins -= price
 var a := make_animal(type)
 animals.append(a)
 _record_coat(a)
 discovered_animals[type] = true
 message.emit("欢迎%s · %s · 纹样 #%06d" % [a["name"],Coats.NAMES[Coats.index(a)],int(a["coat_seed"])])
 changed.emit()
 save_game()
 return true

func habitat_count(type:String) -> int:
 var count:=0;var zone:=Layout.zone_for(type)
 for animal in animals:
  if outposts.habitat(animal)!=animal["type"]:continue
  if (animal["type"]==type if type in ["cat","dog"] else Layout.zone_for(animal["type"])==zone):count+=1
 return count

func resident_capacity() -> int:
 return Layout.MAX_RESIDENTS+outposts.developed_count()*Layout.OUTPOST_CAPACITY

func habitat_capacity(type:String) -> int:
 var normal:=2 if type in ["cat","dog"] else int(Layout.HABITAT_CAPACITY[Layout.zone_for(type)])
 return construction.habitat_capacity(type,normal)

func buy_supply(kind: String) -> void:
 if kind not in ["seed","feed"]:return
 var price: int = 18 if kind == "feed" else 12
 if coins < price:
  message.emit("金币不够了，仓库里的收获可以出售")
  return
 coins -= price
 if kind == "feed":feed += 60
 else:seeds += 12
 if not save_game():
  if kind=="feed":feed-=60
  else:seeds-=12
  coins+=price
  message.emit("补给未保存，金币已退回")
  return
 message.emit("补给已送到仓库")
 changed.emit()

func inventory_value() -> int:
 return warehouse_quote(lots.all_value())

func warehouse_quote(value: int) -> int:
 return roundi(value*[1.,1.,1.10,1.15][construction.level("warehouse")])

func sell() -> int:
 var value := inventory_value()
 if value == 0:
  message.emit("仓库还是空的，先收一次获吧")
  return 0
 market.record_sale(inventory,value)
 coins += value
 inventory.clear();inventory_lots.clear()
 message.emit("卖出今天的收获  ·  +%d 金币" % value)
 changed.emit()
 save_game()
 return value

func buy_decoration(key: String) -> void:
 if key not in ["lanterns","garden"] or decorations.get(key,false):return
 var price := 90 if key == "lanterns" else 65
 if coins < price:
  message.emit("再攒 %d 金币就能带回家了" % (price - coins))
  return
 coins -= price
 decorations[key] = true
 if not save_game():
  decorations[key]=false
  coins+=price
  message.emit("装饰未保存，金币已退回")
  return
 message.emit("新的小装饰已经摆好了")
 changed.emit()

func _task_reward(notify: bool=true) -> String:
 if tasks["feed"] and tasks["water"] and tasks["harvest"] and not tasks["reward"]:
  tasks["reward"] = true
  coins += 80
  var note:="第一天的小事都做完了  ·  收下 80 金币"
  if notify:message.emit(note)
  return note
 return ""

func ready_count() -> int:
 var n := 0
 for a in animals:n+=Harvest.animal_count(a,Harvest.animal_yield(self,a))
 for i in plots.size():
  var p: Dictionary=plots[i]
  if p.crop!="" and float(p.progress)>=1. and construction.plot_open(i):n+=int(cultivation.result(p).amount)
 for index in 2:n+=int(apiary_data.get(str(index),{}).get("ready",0))
 return n

func _save_data() -> Dictionary:
 var snapshot:Dictionary={"schema":SAVE_SCHEMA,"automation":automation.settings(),"irrigation":irrigation.settings(),"compost":compost.settings(),"dish_mail":dish_mail.data,"recipe_mastery":recipe_mastery,"inventory_lots":inventory_lots,"planting_mode":planting_mode,"plant_serial":plant_serial,"cooking_best":cooking_best,"apiary_data":apiary_data,"recipe_book":recipe_book,"cooking_trials":cooking_trials,"kitchen_data":kitchen_data,"market_data":market_data,"rabbit_breed_day":rabbit_breed_day,"progress_data":progress_data,"active_seconds":active_seconds,"market_seed":market_seed,"pen_supplies":pen_supplies,"coat_samples":coat_samples,"coins":coins,"feed":feed,"seeds":seeds,"food":food,"water":water,"minute":minute,"day":day,"weather":weather,"weather_mode":weather_mode,"quality":quality,"muted":muted,"animals":animals,"plots":plots,"inventory":inventory,"tasks":tasks,"decorations":decorations,"next_id":next_id,"selected_crop":selected_crop,"discovered_animals":discovered_animals,"discovered_crops":discovered_crops,"harvest_records":harvest_records,"discovered_coats":discovered_coats,"wild_residents":wild_residents,"delivery":delivery,"gates":gates,"rain_direction":rain_direction,"frame_limit":frame_limit,"saved_at":Time.get_unix_time_from_system()}

 if _has_retired_lapidary:
  snapshot["lapidary"]=_retired_lapidary.duplicate(true) if _retired_lapidary is Dictionary or _retired_lapidary is Array else _retired_lapidary
 return snapshot

func save_snapshot() -> Dictionary:
 return _save_data().duplicate(true)

func save_status_text() -> String:
 if not layout_migration_error.is_empty():return "只读保护 · 旧布局无法安全迁移"
 if layout_migration_pending:return "布局预检中，暂不写入存档"
 return _save_slot.label()

func save_blocked() -> bool:
 return not layout_migration_error.is_empty() or layout_migration_pending or _save_slot.blocked()

func reject_layout_migration(reason:String)->void:
 layout_migration_error=reason
 layout_migration_pending=false
 layout_migration_plan.clear()
 # Guard the underlying storage as well as the normal save entry point.
 _save_slot.status=SaveSlot.Status.CHANGED
 _save_slot.write_hold_reason="只读保护 · 旧布局未完成升级"
 offline_report=reason
 paused=true
 save_status_changed.emit()

func cancel_layout_migration()->void:
 if layout_migration_pending:reject_layout_migration("启动尚未完成；已保留原有存档及备份。")

# Only the actual fully assembled Main scene is permitted to release both
# guards. Successful static preflight alone never authorizes persistence.
func complete_layout_migration(game:Node)->void:
 if not layout_migration_pending or not layout_migration_error.is_empty():return
 if not is_instance_valid(game) or not game.is_inside_tree() or not bool(game.get("_world_ready")):return
 var land:Variant=game.get("world")
 if not land is Node3D or not is_instance_valid(land) or not land.is_inside_tree() or not bool(land.get("build_completed")):return
 progress_data[LayoutMigration.SAVE_KEY]=Dictionary(layout_migration_plan.get("offsets",{})).duplicate(true)
 progress_data[LayoutMigration.KEY]=LayoutMigration.VERSION
 layout_migration_pending=false;layout_migration_plan.clear()
 _save_slot.write_hold_reason=""
 save_status_changed.emit()

func save_game() -> bool:
 if save_blocked():return false
 lots.reconcile()
 return _write_save(_save_data(),SaveSlot.MAIN,true)

func _write_save(data: Dictionary,filename: String,rotate_backup: bool=false) -> bool:
 if save_blocked():return false
 var ok:=_save_slot.write(save_dir,data,filename,rotate_backup,_saved_data_valid)
 save_status_changed.emit()
 return ok

func _save_numbers_valid(values: Dictionary,keys: Array) -> bool:
 for key in keys:
  if not values.has(key):continue
  var value: Variant=values[key]
  if not (value is int or value is float) or not is_finite(float(value)):return false
 return true

func _save_containers_valid(data: Dictionary) -> bool:
 for key in ["inventory","inventory_lots","tasks","decorations","discovered_animals","discovered_crops",
  "harvest_records","discovered_coats","coat_samples","gates","progress_data","market_data","pen_supplies",
  "delivery","kitchen_data","apiary_data","recipe_book"]:
  if data.has(key) and not data[key] is Dictionary:return false
 for key in ["wild_residents","cooking_trials"]:
  if data.has(key) and not data[key] is Array:return false
 for key in ["inventory","pen_supplies"]:
  if data.has(key) and not _save_numbers_valid(data[key],data[key].keys()):return false
 for key in data.get("tasks",{}):
  if not data.tasks[key] is bool:return false
 var cargo: Dictionary=data.get("delivery",{})
 if not cargo.is_empty() and (not cargo.has_all(["value","seconds","cargo"]) or not cargo["cargo"] is Dictionary):return false
 var pot: Dictionary=data.get("kitchen_data",{})
 if not pot.is_empty() and (not pot.has_all(["recipe","remaining","duration","amount"]) or not PRODUCTS.has(pot["recipe"])):return false
 for key in data.get("inventory_lots",{}):
  var rows=data["inventory_lots"][key]
  if not rows is Array or not rows.all(func(row):return row is Dictionary):return false
 var progress: Dictionary=data.get("progress_data",{})
 for key in ["orders","decor"]:
  if progress.has(key) and (not progress[key] is Array or not progress[key].all(func(row):return row is Dictionary)):return false
 for key in ["pets","bond_gifts"]:
  if progress.has(key) and not progress[key] is Dictionary:return false
 return true

func _saved_data_valid(data: Variant) -> bool:
 if not data is Dictionary or not data.get("animals") is Array or not data.get("plots") is Array:return false
 var version: Variant=data.get("schema")
 if not (version is int or version is float) or not is_finite(float(version)):return false
 var schema:=int(version)
 if schema!=version or schema<1 or schema>SAVE_SCHEMA or not _save_containers_valid(data):return false
 if schema>=14:
  if not data.has_all(["coins","day","minute","inventory","tasks","progress_data","saved_at"]):return false
  if not data.tasks.has_all(["feed","water","harvest","reward"]):return false
 if data.has("muted") and not data.muted is bool:return false
 if not _save_numbers_valid(data,["saved_at","coins","day","minute","active_seconds","market_seed","food","water",
  "feed","seeds","quality","rain_direction","plant_serial","planting_mode","rabbit_breed_day","next_id"]):return false
 var raw_chips:Variant=data.get("casino_chips",0)
 if not (raw_chips is int or raw_chips is float) or not is_finite(float(raw_chips)) or raw_chips<0 or raw_chips>9007199254740991 or raw_chips!=int(raw_chips):return false
 # Old wallets represented coins and redeemable chips separately. Refuse lossy JSON totals.
 if raw_chips>0 and (data.get("coins",260)<0 or data.get("coins",260)>9007199254740991-int(raw_chips)):return false
 for key in ["weather","weather_mode","selected_crop"]:
  if data.has(key) and not data[key] is String:return false
 var plot_count: int=data["plots"].size()
 if schema<14:
  if plot_count<6 or plot_count>PLOT_COUNT:return false
 elif plot_count<PLOT_COUNT or plot_count>Layout.MAX_PLOTS or plot_count%Layout.PLOTS_PER_FIELD!=0:return false
 var animal_ids: Dictionary={}
 for a in data["animals"]:
  if not a is Dictionary or not CATALOG.has(a.get("type","")) or not a.has_all(["id","hunger","thirst","bond","progress","ready"]):return false
  if not _save_numbers_valid(a,["hunger","thirst","bond","progress","ready"]):return false
  var number: Variant=a["id"]
  if not (number is int or number is float) or not is_finite(float(number)):return false
  var id:=int(number)
  if id!=number or id<1 or animal_ids.has(id):return false
  animal_ids[id]=true
 for p in data["plots"]:
  if not p is Dictionary or not p.has_all(["crop","progress","watered"]) or (p["crop"] != "" and not CROP_DATA.has(p["crop"])):return false
  if not p.watered is bool or not _save_numbers_valid(p,["progress","care_clock","moisture"]):return false
 return true

func load_game(simulate_offline: bool=true,allow_backup: bool=true) -> bool:
 var slot:=SaveSlot.new()
 var data:=slot.read(save_dir,SAVE_SCHEMA,_saved_data_valid,allow_backup)
 # Creator mode can still roll back a failed draft verification.
 if data.is_empty() and not allow_backup:return false
 _adopt_slot(slot,data,simulate_offline)
 return not data.is_empty()

func _adopt_slot(slot: SaveSlot,data: Dictionary,simulate_offline: bool) -> void:
 _automation_receipts.clear()
 _save_slot=slot
 offline_report=""
 layout_migration_error="";layout_migration_pending=false;layout_migration_plan={}
 if not data.is_empty():
  var plan:=LayoutMigration.inspect(data.get("progress_data",{}))
  if not plan.ok:
   reject_layout_migration(plan.reason)
   return
  if plan.get("legacy",false):
   layout_migration_plan=plan;layout_migration_pending=true
   _save_slot.write_hold_reason="布局升级待场景验收 · 暂不写入"
  _restore_save(data,simulate_offline)
  # A live scene (e.g. rollback/reload) must rebind actors to the new rows.
  resident_records_restored.emit()
 # Even a wholly default legacy farm stays pending until Main is ready.
 if not layout_migration_pending and _save_slot.blocked():
  offline_report=save_status_text()+"。本次进度不会保存，请检查存档和版本后重启。"
 elif slot.status==SaveSlot.Status.RECOVERED:
  offline_report="主存档无法读取，已从上一份有效存档恢复。"+offline_report
 save_status_changed.emit()

func _restore_save(data: Dictionary,simulate_offline: bool) -> void:
 inventory_lots=data.get("inventory_lots",{}).duplicate(true) if data.get("inventory_lots",{}) is Dictionary else {}
 planting_mode=clampi(int(data.get("planting_mode",0)),0,2);plant_serial=int(data.get("plant_serial",0));cooking_best=bool(data.get("cooking_best",false))
 recipe_book=data.get("recipe_book",{}).duplicate(true) if data.get("recipe_book",{}) is Dictionary else {}
 cooking_trials=data.get("cooking_trials",[]).duplicate(true) if data.get("cooking_trials",[]) is Array else []
 dish_mail.data=data.get("dish_mail",{}).duplicate(true) if data.get("dish_mail",{}) is Dictionary else {}
 kitchen.cancel_manual()
 kitchen.restore_mastery(self,data.get("recipe_mastery",null))
 kitchen_data=data.get("kitchen_data",{}).duplicate(true)
 apiary_data=data.get("apiary_data",{}).duplicate(true) if data.get("apiary_data",{}) is Dictionary else {}
 market_data=data.get("market_data",{}).duplicate(true)
 rabbit_breed_day=int(data.get("rabbit_breed_day",-1))
 # Legacy saves may omit fields. Never inherit a different farm's resources
 # or task progress when changing slots.
 var defaults:={"active_seconds":0.0,"market_seed":826413,"coat_samples":{},"coins":260,"feed":120,
  "seeds":24,"minute":620.,"day":1,"weather":"sun","weather_mode":"auto","quality":1,"muted":false,
  "inventory":{},"next_id":1,"selected_crop":"carrot","discovered_animals":{},"discovered_crops":{},
  "harvest_records":{},"discovered_coats":{},"wild_residents":[],"gates":{},"rain_direction":-22.}
 for key in defaults:set(key,data.get(key,defaults[key]))
 # Legacy exchange was 1:1. _save_data writes only coins; loading again cannot double-credit.
 coins+=int(data.get("casino_chips",0))
 animals=data.animals
 plots=data.plots
 tasks={"feed":false,"water":false,"harvest":false,"reward":false}
 tasks.merge(data.get("tasks",{}),true)
 decorations={"lanterns":false,"garden":false}
 decorations.merge(data.get("decorations",{}),true)
 pen_supplies={}
 food=float(data.get("food",75.));water=float(data.get("water",80.))
 if data.has("pen_supplies"):pen_supplies=data["pen_supplies"]
 progress_data=data.get("progress_data",{})
 delivery=data.get("delivery",{})
 construction.setup(self)
 pickup.setup(self)
 for animal in animals:next_id=maxi(next_id,int(animal["id"])+1)
 campaign.setup(self)
 var old_smithy: Variant=progress_data.get("smithy")
 var legacy_rate: Variant=old_smithy.get("fps",60) if old_smithy is Dictionary else 60
 var rate: Variant=data.get("frame_limit",legacy_rate)
 frame_limit=int(rate) if (rate is int or rate is float) and is_finite(float(rate)) and int(rate) in FRAME_LIMITS else 60
 # Keep original records only on the first nested armory migration. Older builds must not erase new ownership.
 var had_armory: bool=old_smithy is Dictionary and old_smithy.get("armory") is Dictionary and old_smithy["armory"].has("version")
 var historical_guild: Variant=progress_data.get("forge_guild") if not had_armory else null
 smithy.setup(self)
 if not had_armory:
  var archived: Dictionary=smithy.state(self).get("armory",{})
  if archived.get("version")==1:
   if historical_guild!=null and not archived.has("pre_inventory_guild"):archived["pre_inventory_guild"]=historical_guild
   if old_smithy!=null and not old_smithy is Dictionary:archived["unparsed_pre_inventory_smithy"]=old_smithy
 for a in animals:a["pet_at"] = -999.0
 lots.setup(self);cultivation.setup(self)
 _retire_story_save()
 var elapsed := clampf(Time.get_unix_time_from_system() - float(data.get("saved_at",Time.get_unix_time_from_system())),0.0,28800.0)
 if simulate_offline and elapsed>120. and not test_mode:
  for a in animals:
   if a["type"] in ["sheep","alpaca"]:a["fleece_age"]=minf(1200.,float(a.get("fleece_age",1200.))+elapsed)
   if is_baby(a) or a["type"] not in ["cow","sheep","alpaca","milk_goat","chicken","duck"]:continue
   var period: float=CATALOG[a["type"]]["period"]
   var quota: int=DAILY_QUOTA[a["type"]]
   if elapsed>=period and int(a["ready"])==0 and int(a.get("produced_today",0))<quota and minf(float(a["hunger"]),float(a["thirst"]))>=45.:
    a["ready"]=1;a["progress"]=0.;a["produced_today"]=int(a.get("produced_today",0))+1;a["last_produced"]=active_seconds
  for p in plots:
   if p["crop"]!="":cultivation.tick(p,minf(elapsed,1800.),weather)
  offline_report="离开期间每只朋友最多备好一份，收取后仍要等待下一次产出。"
 if int(data.get("schema",0))<4:ensure_pond_ducks()
 if int(data.get("schema",0))<3:enrich_ranch()
 _upgrade_families(int(data.get("schema",0))<4)
 _upgrade_garden()
 fields.setup(self)
 irrigation.setup(self,data.get("irrigation"))
 automation.setup(self,data.get("automation"))
 _upgrade_ranch(int(data.get("schema",0)))
 outposts.setup(self)
 compost.setup(self,data.get("compost"))
 _has_retired_lapidary=data.has("lapidary")
 var archived:Variant=data.get("lapidary")
 _retired_lapidary=archived.duplicate(true) if archived is Dictionary or archived is Array else archived
 _sync_supplies()
 journey.setup(self)
 coins+=preload("res://scripts/j18_cobble_migration.gd").retire(progress_data)
 yard.setup(self)
 if simulate_offline and not test_mode:yard.nursery.resume_after(elapsed)
 if simulate_offline and not test_mode:yard.courtyard.resume_after(elapsed)
 dish_mail.restore_open_orders(self)
 lots.setup(self);cultivation.setup(self)
 market.setup(self)

# Old story shipments already deducted their cargo: finish the existing
# manifest normally. Unused combat meal reservations return as original lots.
func _retire_story_save() -> void:
 delivery.erase("moon_order_id")
 progress_data.erase("moon_story")
 progress_data.erase("expedition_element")
 var reservation: Variant=progress_data.get("expedition_meals")
 if reservation is Dictionary and reservation.get("lots") is Dictionary:
  for product in ["pumpkin_soup","pan_fish","strawberry_milk"]:
   var rows: Variant=reservation["lots"].get(product,[])
   if not rows is Array:continue
   for row in rows:
    if not row is Dictionary:continue
    var amount: Variant=row.get("qty")
    if not (amount is int or amount is float) or not is_finite(float(amount)):continue
    if amount!=int(amount) or int(amount)<1 or int(amount)>2:continue
    lots.add(product,int(amount),row)
 progress_data.erase("expedition_meals")

func _demo_plot(i: int) -> Dictionary:
 var progress: float = 1.0 if i<2 else (.12+i*.10 if i<6 else [.22,.57,.80,1.0,.42,.72][i-6])
 return {"crop":CropCatalog.DEMO[i],"progress":progress,"watered":true,"weeds":i==6,"pests":i==8,"weed_done":false,"pest_done":false,"care_clock":0.0}

func _upgrade_garden() -> void:
 while plots.size()<PLOT_COUNT:plots.append(_demo_plot(plots.size()))
 for p in plots:
  for key in ["weeds","pests","weed_done","pest_done"]:
   if not p.has(key):p[key] = false
  if not p.has("care_clock"):p["care_clock"] = 0.0
  for kind in ["weed","pest"]:
   var flag: String = "weeds" if kind=="weed" else "pests"
   p[kind+"_mask"] = _care_mask(p,kind)
   p[flag] = int(p[kind+"_mask"])!=0
  if p["crop"]!="":discovered_crops[p["crop"]] = true
 for a in animals:discovered_animals[a["type"]] = true
 if not CROP_DATA.has(selected_crop):selected_crop = "carrot"

func _care_mask(plot: Dictionary,kind: String) -> int:
 var flag := "weeds" if kind=="weed" else "pests"
 if not plot.get(flag,false):return 0
 return clampi(int(plot.get(kind+"_mask",7)),0,7)

func _care_count(mask: int) -> int:
 return (mask&1)+((mask>>1)&1)+((mask>>2)&1)

func plot_care_mask(index: int,kind: String) -> int:
 if index<0 or index>=plots.size() or kind not in ["weed","pest"]:return 0
 return _care_mask(plots[index],kind)

func remove_plot_hazard(index: int,kind: String,slot: int) -> bool:
 if index<0 or index>=plots.size() or kind not in ["weed","pest"] or slot<0 or slot>2:return false
 var p: Dictionary = plots[index]
 var mask := _care_mask(p,kind)
 if (mask&(1<<slot))==0:return false
 mask &= ~(1<<slot)
 p[kind+"_mask"] = mask
 if mask==0:
  p["weeds" if kind=="weed" else "pests"] = false
  p[kind+"_done"] = true
  cultivation.care(p)
  message.emit("清理好了 · 生长进度增加" if kind=="weed" else "小虫请走了 · 生长进度增加")
 journey.award(1)
 farm_action.emit(kind,index)
 changed.emit()
 return true

func tend_plot(i: int,action: String) -> bool:
 if i<0 or i>=plots.size() or not construction.plot_open(i):return false
 var p: Dictionary = plots[i]
 if action=="harvest":
  var result := harvest_plot(i)
  if result:message.emit("收获已放进仓库")
  changed.emit();return result
 if p["crop"]=="":return false
 if action=="weed" and p.get("weeds",false):
  p["weeds"] = false;p["weed_done"] = true;p["weed_mask"] = 0
  cultivation.care(p);message.emit("杂草拔干净了 · 生长加速")
 elif action=="pest" and p.get("pests",false):
  p["pests"] = false;p["pest_done"] = true;p["pest_mask"] = 0
  cultivation.care(p);message.emit("把小虫请走了 · 生长加速")
 elif action=="water" and _water_plot(i):message.emit("浇好了 · 土壤水分会逐渐消耗，再次缺水时可以补浇")
 else:return false
 journey.award(2);farm_action.emit(action,i)
 changed.emit();return true

func toggle_gate(zone: String) -> void:
 gates[zone] = not gates.get(zone,false)
 message.emit("栏门打开了" if gates[zone] else "栏门关好了")
 changed.emit()

func is_baby(a: Dictionary) -> bool:
 return bool(a.get("baby",false)) or a["type"]=="chick"

func _parent_for(type: String) -> int:
 var adult_type: String="chicken" if type=="chick" else type
 for a in animals:
  if a["type"]==adult_type and not is_baby(a) and not (adult_type=="duck" and a.get("variant","")=="gold"):return int(a["id"])
 return -1

func _make_baby(type: String,parent_id: int) -> Dictionary:
 var a:=make_animal(type)
 a["baby"]=true;a["age_seconds"]=0.0;a["parent_id"]=parent_id
 a["ready"]=0;a["progress"]=0.0
 if type=="duck":a["adult_variant"]=a["variant"];a["variant"]="gold";a["name"]="小蛋黄"
 _record_coat(a)
 return a

func _upgrade_families(add_demo: bool) -> void:
 # Migrate records in place: keep IDs, bonds and all already-earned products.
 for a in animals:
  if not a.has("egg_clock"):a["egg_clock"]=0.0
  if a["type"]=="chick" or a["type"]=="duck" and a.get("variant","")=="gold":
   if int(a["ready"])>0:
    inventory["egg"]=int(inventory.get("egg",0))+int(a["ready"]);a["ready"]=0
   a["baby"]=true
   if not a.has("age_seconds"):a["age_seconds"]=0.0
   if int(a.get("parent_id",-1))<0:a["parent_id"]=_parent_for(a["type"])
 if not add_demo:return
 for type in ["alpaca","duck","chick"]:
  var wanted: int=2 if type in ["alpaca","chick"] else 3
  var current:=0
  for a in animals:
   if a["type"]==type and (type=="alpaca" or is_baby(a)):current+=1
  while current<wanted and animals.size()<Layout.MAX_RESIDENTS and habitat_count(type)<habitat_capacity(type):
   animals.append(make_animal(type) if type=="alpaca" else _make_baby(type,_parent_for(type)))
   current+=1

func _advance_eggs(delta: float) -> void:
 var newborns: Array=[]
 for a in animals:
  if a["type"] not in ["chicken","duck"] or is_baby(a):continue
  if int(a["ready"])<=0:a["egg_clock"]=0.0;continue
  # Only active play incubates eggs. Pausing or leaving the game cannot cause
  # an unseen population burst. A full house keeps its egg available to collect.
  var hatch_time: float=[EGG_HATCH_SECONDS,EGG_HATCH_SECONDS,360.,270.][construction.level("coop")] if a["type"]=="chicken" else EGG_HATCH_SECONDS
  a["egg_clock"]=minf(hatch_time,float(a.get("egg_clock",0.0))+delta)
  if float(a["egg_clock"])<hatch_time:continue
  var child_type: String="chick" if a["type"]=="chicken" else "duck"
  var pending:=0
  for child in newborns:
   if Layout.zone_for(child["type"])==Layout.zone_for(child_type):pending+=1
  if animals.size()+newborns.size()>=resident_capacity() or habitat_count(child_type)+pending>=habitat_capacity(child_type):continue
  newborns.append(_make_baby(child_type,int(a["id"])))
  a["ready"]=int(a["ready"])-1;a["egg_clock"]=0.0
 for child in newborns:
  animals.append(child);discovered_animals[child["type"]]=true
  message.emit("窝里的蛋孵出了%s！它会跟着家长慢慢长大"%("小鸭子" if child["type"]=="duck" else "小鸡"))

func collect_nest(type: String) -> int:
 if type not in ["chicken","duck"]:return 0
 var basket:=Harvest.new(self)
 basket.nest(type)
 var count:=basket.commit()
 if count>0:
  message.emit("从%s收起 %d 枚蛋 · 已放入仓库"%["鸭窝" if type=="duck" else "鸡窝",count])
  changed.emit()
 return count

func _record_coat(a: Dictionary) -> void:
 Coats.ensure(a)
 var key: String=String(a["type"])+"/"+String(a["coat_id"])
 var entry: Dictionary=discovered_coats.get(key,{"count":0,"best":1.0,"last_seed":0})
 entry["count"]=int(entry["count"])+1
 entry["best"]=minf(float(entry["best"]),float(a["coat_finish"]))
 entry["last_seed"]=int(a["coat_seed"])
 discovered_coats[key]=entry
 a["coat_recorded"]=true
 var samples: Array=coat_samples.get(key,[])
 if not samples.any(func(row):return int(row["seed"])==int(a["coat_seed"])):
  samples.append({"seed":int(a["coat_seed"]),"finish":float(a["coat_finish"]),"name":a["name"],"palette_version":int(a.get("coat_palette_version",1)),"variant":a.get("variant","")})
 coat_samples[key]=samples

func _upgrade_ranch(schema: int) -> void:
 var has_player=false
 for bird in animals:
  if bird["type"] not in ["chicken","chick"]:continue
  if not bird.has("hobby"):bird["hobby"]="basketball" if int(bird["id"])%4==0 else ""
  if bird["hobby"]=="basketball" and bird["type"]=="chicken":has_player=true
 if not has_player and schema<9:
  var grown=animals.filter(func(b):return b["type"]=="chicken" and not is_baby(b))
  if not grown.is_empty():grown[0]["hobby"]="basketball"
 for a in animals:
  if not a.has("meat_age"):a["meat_age"]=PROCESSING.get(a["type"],{"seconds":0.})["seconds"] if not is_baby(a) else 0.
  if schema<8 and a["type"]=="rabbit":a.erase("shelter_slot")
  if not a.has("production_day"):a["production_day"]=day
  if not a.has("produced_today"):a["produced_today"]=1 if int(a["ready"])>0 else 0
  if not a.has("last_produced"):a["last_produced"]=-99999.
  if not a.has("fleece_age"):a["fleece_age"]=1200.
  if schema<6 and a["type"]=="rabbit":
   inventory["carrot"]=int(inventory.get("carrot",0))+int(a["ready"]);a["ready"]=0;a["progress"]=0.
  if schema<6 and a["type"] in ["cat","dog"]:
   inventory["heart"]=int(inventory.get("heart",0))+int(a["ready"]);a["ready"]=0;a["progress"]=0.
  if schema<6 and is_baby(a):a["age_seconds"]=minf(float(a.get("age_seconds",0.)),BABY_GROW_SECONDS*.75)
 # Former owned goats become identifiable wild residents. Never discard their
 # old names, bonds, IDs or earned milk while removing the captive habitat.
 for i in range(animals.size()-1,-1,-1):
  var a: Dictionary=animals[i]
  if a["type"]=="goata":
   if int(a.get("ready",0))>0:inventory["milk"]=int(inventory.get("milk",0))+int(a["ready"])
   a["ready"]=0
   if not wild_residents.any(func(w):return w["id"]==a["id"]):wild_residents.append(a.duplicate(true))
   animals.remove_at(i)
  else:
   Coats.ensure(a)
   if schema<5 and a["type"]=="pig":
    inventory["truffle"]=int(inventory.get("truffle",0))+int(a["ready"])
    a["ready"]=0;a["progress"]=0.0
   if schema<5 or not a.get("coat_recorded",false):_record_coat(a)
 if schema<6:
  # Earlier families matured after only 30 minutes. Keep every grown animal
  # and add two juvenile family places where the 32 resident limit permits.
  for type in ["duck","chick"]:
   var young:=0
   for a in animals:
    if a["type"]==type and is_baby(a):young+=1
   while young<2 and animals.size()<Layout.MAX_RESIDENTS and habitat_count(type)<habitat_capacity(type):
    animals.append(_make_baby(type,_parent_for(type)));young+=1
  # Archive known palette seeds once, including animals acquired in schema 5.
  for a in animals:
   var key: String=String(a["type"])+"/"+String(a["coat_id"])
   var samples: Array=coat_samples.get(key,[])
   if not samples.any(func(row):return int(row["seed"])==int(a["coat_seed"])):samples.append({"seed":int(a["coat_seed"]),"finish":float(a["coat_finish"]),"name":a["name"],"palette_version":int(a.get("coat_palette_version",1)),"variant":a.get("variant","")})
   coat_samples[key]=samples

func rename_animal(id: int,new_name: String) -> bool:
 var a:=get_animal(id)
 var clean:=new_name.strip_edges()
 if a.is_empty() or clean.length()<1 or clean.length()>12:
  message.emit("名字请用 1–12 个字")
  return false
 for i in clean.length():
  if clean.unicode_at(i)<32:return false
 a["name"]=clean
 changed.emit();save_game()
 message.emit("以后就叫你%s啦"%clean)
 return true

func _water_plot(index: int) -> bool:
 if not construction.plot_open(index):return false
 return cultivation.water(plots[index],fields.level(Layout.field_for_plot(index))>=2)

func can_process_animal(a: Dictionary) -> bool:
 if a.is_empty() or not PROCESSING.has(a["type"]) or is_baby(a):return false
 return float(a.get("meat_age",0.))>=float(PROCESSING[a["type"]]["seconds"]) or a["type"] in ["pig","rabbit"] and int(a["ready"])>0

func breed_rabbits(minimum_care: float=65.) -> bool:
 if rabbit_breed_day==day:message.emit("兔子小院今天已经迎接过宝宝，明天再来");return false
 if habitat_count("rabbit")>=habitat_capacity("rabbit") or animals.size()>=resident_capacity():message.emit("先给小兔留一个空位置，小院最多 6 位朋友");return false
 var adults=animals.filter(func(a):return a["type"]=="rabbit" and not is_baby(a) and minf(float(a["hunger"]),float(a["thirst"]))>=minimum_care)
 if adults.size()<2:message.emit("需要两只吃饱喝足的成年兔子");return false
 rabbit_breed_day=day
 for parent in adults.slice(0,2):parent["hunger"]-=8.;parent["thirst"]-=6.
 var baby=_make_baby("rabbit",int(adults[0]["id"]));baby["name"]="小糯米";animals.append(baby)
 journey.award(8);changed.emit();save_game();message.emit("兔子小院迎来一只小兔，陪它慢慢长大吧");return true

func slaughter(id: int) -> int:
 var a:=get_animal(id)
 if not can_process_animal(a):return 0
 var harvest_meta:=cultivation.animal_result(a,true)
 var amount: int=harvest_meta["amount"]
 var product: String=PROCESSING[a["type"]]["product"]
 var index:=animals.find(a)
 var before:={"inventory":inventory.duplicate(),"lots":inventory_lots.duplicate(true),
  "xp":progress_data.get("xp",0),"seeds":seeds,"tasks":tasks.duplicate(),"coins":coins}
 lots.add(product,amount,harvest_meta)
 # Remove the record before broadcasting. A second click or signal callback
 # cannot process the same animal twice. Its visual survives until sync ends.
 animals.erase(a)
 var item: Dictionary={"product":product,"amount":amount,"source":"animal","id":id,"stars":harvest_meta["stars"]}
 var level_note:=journey.harvest(item,true,false)
 tasks["harvest"]=true
 var task_note:=_task_reward(false)
 if not save_game():
  animals.insert(index,a)
  inventory=before.inventory
  inventory_lots=before.lots
  progress_data["xp"]=before.xp
  seeds=before.seeds
  tasks=before.tasks
  coins=before.coins
  message.emit("加工未保存，伙伴仍在牧场，没有扣除或增加物品")
  return 0
 if level_note!="":message.emit(level_note)
 if task_note!="":message.emit(task_note)
 harvested.emit(item)
 changed.emit()
 message.emit("加工完成 · %d 份%s已入库，可装车出售"%[amount,PRODUCTS[product]["name"]])
 return amount

func transfer_chicken(id: int) -> int:
 var a=get_animal(id);var quote=market.animal_quote(a)
 if quote<=0 or not delivery.is_empty():return 0
 var shipment: Dictionary=pickup.manifest(quote,{},{"live_transfer":true,"animal_name":a["name"]})
 if shipment.is_empty():
  message.emit("这笔转会费不足以支付油费，可以换小车。")
  return 0
 var index:=animals.find(a)
 animals.remove_at(index)
 delivery=shipment
 if not save_game():
  animals.insert(index,a)
  delivery.clear()
  message.emit("运单未保存，篮球鸡仍在农场。")
  return 0
 changed.emit()
 message.emit("篮球鸡已出发 · %.1f 秒后净到账 %d 金币"%[delivery["duration"],delivery["value"]])
 return int(shipment["value"])

func dispatch_delivery() -> bool:
 if not delivery.is_empty():message.emit("皮卡正在送货，稍等它回来");return false
 var quote: Dictionary=pickup.preview_bulk()
 var value: int=quote["value"]
 if value<=0:
  message.emit("这批货不够付油费，可以换小车。" if int(quote["units"])>0 else "仓库里还没有可运的货物")
  return false
 var before:=inventory.duplicate(true)
 var before_lots:=inventory_lots.duplicate(true)
 for key in quote["cargo"]:
  if not lots.take(key,quote["cargo"][key]).is_empty():continue
  inventory=before
  inventory_lots=before_lots
  return false
 delivery=pickup.manifest(quote["gross"],quote["cargo"])
 if not save_game():
  inventory=before
  inventory_lots=before_lots
  delivery.clear()
  message.emit("运单未保存，货物已放回仓库。")
  return false
 changed.emit()
 message.emit("装车 %d 份 · %.1f 秒后结算 %d 金币"%[quote["units"],delivery["duration"],value])
 return true

func _advance_delivery(delta: float) -> void:
 if delivery.is_empty():return
 delivery["seconds"]=maxf(0.,float(delivery["seconds"])-delta)
 if float(delivery["seconds"])>0:return
 var payload:=delivery.duplicate(true)
 var value:=int(payload["value"])
 if payload.has("dish_order_id"):
  _settle_dish_delivery(payload)
  return
 var previous_market:=market_data.duplicate(true)
 var previous_progress:=progress_data.duplicate(true)
 var previous_seeds:=seeds
 delivery.clear()
 coins+=value
 market.record_sale(payload["cargo"],value)
 var level_notice: String=journey.delivered(payload)
 if not save_game():
  delivery=payload
  delivery["seconds"]=1.
  coins-=value
  seeds=previous_seeds
  market_data=previous_market
  progress_data=previous_progress
  return
 changed.emit()
 delivery_completed.emit(value)
 message.emit("货物送达 · 运货收入 +%d 金币"%value+(" · "+level_notice if not level_notice.is_empty() else ""))

func _settle_dish_delivery(payload: Dictionary) -> void:
 var row: Dictionary=dish_mail.order(payload["dish_order_id"])
 if row.get("state")=="done" and row.get("settled",false):
  delivery.clear()
  if not save_game():delivery=payload
  return
 if row.get("state")!="shipping" or row.get("settled",false):
  delivery["seconds"]=1.
  return

 var previous_order:=row.duplicate(true)
 var previous_market:=market_data.duplicate(true)
 var previous_progress:=progress_data.duplicate(true)
 var previous_coins:=coins
 var previous_seeds:=seeds
 if not dish_mail.settle(self,payload):
  delivery["seconds"]=1.
  return
 var level_notice: String=journey.award(int(row.xp),false)
 var value:=int(row.get("locked_value",payload["value"]))
 coins+=value
 market.record_sale(payload["cargo"],value)
 delivery.clear()
 if not save_game():
  dish_mail.data.orders[payload["dish_order_id"]]=previous_order
  market_data=previous_market
  progress_data=previous_progress
  coins=previous_coins
  seeds=previous_seeds
  delivery=payload
  delivery["seconds"]=1.
  return
 changed.emit()
 delivery_completed.emit(value)
 message.emit("料理委托已送达 · +%d 金币 · +%d 经验"%[value,int(row.xp)]+(" · "+level_notice if not level_notice.is_empty() else ""))
