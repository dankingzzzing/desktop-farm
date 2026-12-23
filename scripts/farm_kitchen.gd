extends RefCounted

const Accents := preload("res://scripts/kitchen_accents.gd")
const Methods := preload("res://scripts/cooking_methods.gd")

# Ingredients are reserved before cooking. Clearing the job before emitting a
# reward keeps reloads and signal callbacks from completing the same pot twice.
const RECIPES={
 "beef_stew":{"ingredients":{"beef":2,"carrot":1,"tomato":1},"seconds":24.,"note":"牛肉小火慢炖，番茄提供清甜。"},
 "star_milk":{"ingredients":{"starberry":2,"milk":1},"seconds":18.,"note":"蓝紫色莓汁在奶里画出小星河。"},
 "moon_pie":{"ingredients":{"moonpumpkin":1,"wheat":2,"honey":1},"seconds":26.,"note":"弯月形的馅料藏在酥皮里。"},
 "bread_pudding":{"ingredients":{"bread_tree":2,"milk":1,"egg":1},"seconds":20.,"note":"树梢的面包吸饱蛋奶，烤得暖暖的。"},
 "veg_soup":{"ingredients":{"carrot":2,"cabbage":1,"tomato":1},"seconds":12.,"note":"胡萝卜、卷心菜和番茄一起咕嘟。"},
 "pumpkin_soup":{"ingredients":{"pumpkin":2,"milk":1},"seconds":14.,"note":"奶香把南瓜煮得软软的。"},
 "strawberry_milk":{"ingredients":{"strawberry":3,"milk":1},"seconds":10.,"note":"摇一摇，留一圈草莓胡子。"},
 "corn_pancake":{"ingredients":{"corn":2,"egg":1,"wheat":1},"seconds":16.,"note":"金黄的小饼，边缘微微脆。"},
 "pan_fish":{"ingredients":{"fish":2,"carrot":1},"seconds":18.,"note":"猫带回来的溪鱼，也能端上餐桌。"},
 "pork_stew":{"ingredients":{"pork":1,"carrot":2,"pumpkin":1},"seconds":20.,"note":"一锅适合慢慢吃的乡村炖菜。"},
 "chicken_pie":{"ingredients":{"chicken_meat":1,"wheat":1,"egg":1},"seconds":22.,"note":"酥皮里藏着农场的好味道。"},
 "duck_stew":{"ingredients":{"duck_meat":1,"pumpkin":1,"carrot":1},"seconds":20.,"note":"暖锅端上桌，今天的忙碌就结束啦。"},
 "rabbit_pot":{"ingredients":{"rabbit_meat":1,"carrot":2,"cabbage":1},"seconds":20.,"note":"添一点蔬菜，炖到香味飘出厨房。"},
 "tomato_eggs":{"ingredients": {"tomato": 2, "egg": 2}, "seconds": 14.0, "note": "番茄先炒出汁，再让鸡蛋软软地凝住。"},
 "baked_pumpkin":{"ingredients": {"pumpkin": 2, "honey": 1}, "seconds": 18.0, "note": "表面薄薄一层蜜，烤到边角变金黄。"},
 "veggie_salad":{"ingredients": {"cabbage": 2, "tomato": 1, "corn": 1}, "seconds": 10.0, "note": "脆叶、番茄与玉米，拌成一盘清爽。"},
 "corn_chowder":{"ingredients": {"corn": 2, "milk": 2}, "seconds": 14.0, "note": "留下完整玉米粒，浓汤带着温柔奶香。"},
 "egg_custard":{"ingredients": {"egg": 2, "milk": 1}, "seconds": 14.0, "note": "火候轻一点，表面才会像布丁一样滑。"},
 "wheat_bread":{"ingredients": {"wheat": 3, "milk": 1}, "seconds": 20.0, "note": "麦香藏在柔软面包里，留一块明早吃。"},
 "mill_bread":{"ingredients":{"flour":2,"milk":1},"seconds":19.,"note":"把新磨的面粉和奶拌匀，烤到外壳泛金。"},
 "griddle_corn_cake":{"ingredients":{"corn":1,"flour":1,"egg":1},"seconds":14.,"note":"把玉米面糊摊薄，两边在铁板上煎出焦边。"},
 "claypot_beef":{"ingredients":{"beef":1,"tomato":2,"cabbage":1},"seconds":20.,"note":"番茄化进汤里，卷心菜最后煨软。"},
 "mortar_jam":{"ingredients":{"strawberry":2,"honey":1},"seconds":10.,"note":"把莓果一点点捣开，用蜂蜜带出果香。"},
 "strawberry_tart":{"ingredients": {"strawberry": 2, "wheat": 2, "egg": 1}, "seconds": 22.0, "note": "酥底托着红果，像一座小小果园。"},
 "honey_milk":{"ingredients": {"honey": 1, "milk": 2}, "seconds": 10.0, "note": "不烫嘴的时候，甜味刚刚好。"},
 "honey_pancake":{"ingredients": {"honey": 1, "wheat": 2, "egg": 1}, "seconds": 18.0, "note": "叠成小山，再慢慢浇上蜂蜜。"},
 "honey_roast_pork":{"ingredients": {"pork": 2, "honey": 1}, "seconds": 24.0, "note": "肉香裹着一层薄蜜，边缘微微焦。"},
 "cabbage_roll":{"ingredients": {"cabbage": 2, "pork": 1, "carrot": 1}, "seconds": 20.0, "note": "菜叶卷住肉馅，切开还能看见橙色小丁。"},
 "fish_soup":{"ingredients": {"fish": 1, "tomato": 2, "cabbage": 1}, "seconds": 18.0, "note": "番茄的酸甜让溪鱼汤更鲜。"},
 "tomato_pasta":{"ingredients": {"wheat": 2, "tomato": 2, "egg": 1}, "seconds": 22.0, "note": "手擀面裹满红色酱汁，趁热拌匀。"},
 "truffle_omelet":{"ingredients": {"truffle": 1, "egg": 2, "milk": 1}, "seconds": 18.0, "note": "蛋卷折三折，把林间的香气留在里面。"},
 "rabbit_pie":{"ingredients": {"rabbit_meat": 1, "wheat": 2, "carrot": 1}, "seconds": 24.0, "note": "酥皮里有兔肉与胡萝卜，适合分享。"},
 "pepper_steak":{"ingredients":{"beef":1,"carrot":1},"seconds":18.,"note":"黑胡椒与两面煎痕包着牛肉香。"},
 "roast_beef":{"ingredients":{"beef":1,"carrot":1},"seconds":20.,"note":"方盘里是烤牛肉与焦边胡萝卜。"},
 "steamed_fish":{"ingredients":{"fish":2,"carrot":1},"seconds":17.,"note":"竹屉蒸熟后点一点生抽和葱花。"},
 "crispy_fish":{"ingredients":{"fish":2,"carrot":1},"seconds":17.,"note":"金黄色时抬篮，沥掉多余的油。"},
 "garden_stir_fry":{"ingredients":{"carrot":2,"cabbage":1,"tomato":1},"seconds":14.,"note":"猛火炒得脆嫩，添一点生抽和米醋。"},
}
const INGREDIENTS=["carrot","pumpkin","wheat","flour","corn","tomato","cabbage","strawberry","milk","egg","duck_egg","fish","pork","chicken_meat","duck_meat","rabbit_meat","truffle","honey","beef","milk_tea_tree","bread_tree","starberry","moonpumpkin"]
const CLUES={"beef_stew":"双份牛肉，配胡萝卜与番茄。","star_milk":"双份星灯莓，一份奶香。","moon_pie":"弯月一份，双份小麦与蜂蜜。","bread_pudding":"树生面包双份，奶与蛋各一份。","veg_soup":"三种菜园蔬菜，橙色根茎要多一点。","pumpkin_soup":"两块金色果肉，配一份奶香。","strawberry_milk":"三颗红色小浆果，遇见一瓶奶。","corn_pancake":"金黄谷物多一点，再找鸡蛋和面粉的原料。","pan_fish":"两份溪里的收获，配一份橙色蔬菜。","pork_stew":"乡村肉香，配双份根茎和金色果肉。","chicken_pie":"鸡舍的两种收获，与麦田相遇。","duck_stew":"鸭肉、金色果肉与橙色根茎。","rabbit_pot":"兔肉、双份胡萝卜和一颗叶球。",
 "tomato_eggs":"两颗番茄，配双份鸡蛋。",
 "baked_pumpkin":"双份金色果肉，刷一层蜂箱的甜。",
 "veggie_salad":"双份叶球，添番茄和一份金黄谷物。",
 "corn_chowder":"玉米与奶香都要双份。",
 "egg_custard":"两颗鸡舍的收获，配一瓶奶。",
 "wheat_bread":"三份麦田原料，一份奶香。",
 "mill_bread":"两份磨坊面粉和一份牛奶，用烤箱烤成。",
 "griddle_corn_cake":"玉米、石磨面粉和鸡蛋各一份，用铁板煎熟。",
 "claypot_beef":"用砂锅炖牛肉、两份番茄和一份卷心菜。",
 "mortar_jam":"把双份草莓与一份蜂蜜放入石臼。",
 "strawberry_tart":"草莓和小麦各双份，添一颗鸡蛋。",
 "honey_milk":"两瓶鲜奶遇见一勺蜂蜜。",
 "honey_pancake":"小麦要双份，蛋与蜂蜜各一份。",
 "honey_roast_pork":"双份猪肉，加一份蜂箱里的甜。",
 "cabbage_roll":"双份叶球，卷住一份猪肉和胡萝卜。",
 "fish_soup":"番茄双份，溪鱼与叶球各一份。",
 "tomato_pasta":"小麦与番茄各两份，用一颗蛋和面。",
 "truffle_omelet":"松露一份，鸡蛋双份，鲜奶少许。",
 "rabbit_pie":"兔肉与胡萝卜各一份，用双份小麦做酥皮。",
 "pepper_steak":"牛肉和胡萝卜各一份，用平底锅把牛排两面煎香。",
 "roast_beef":"牛肉和胡萝卜各一份，换烤箱让表面上色。",
 "steamed_fish":"双份溪鱼、一份胡萝卜，放进竹蒸笼。",
 "crispy_fish":"双份溪鱼、一份胡萝卜，放进炸篮。",
 "garden_stir_fry":"胡萝卜双份、卷心菜和番茄各一份，用炒锅快炒。"}

# A ticket is valid only for the current manual session in this process.
var _manual_ticket: RefCounted
var _manual_recipe := ""
var _manual_amount := 0
var _manual_food: Dictionary={}
var _manual_method := ""
var _manual_experiment := false
var _practice := false

func mastery(farm: Node,key: String) -> int:
 if not RECIPES.has(key):return 0
 return clampi(int(farm.recipe_mastery.get(key,0)),0,100)

func mastery_tier(farm: Node,key: String) -> int:
 var points := mastery(farm,key)
 if points==100:return 3
 if points>=60:return 2
 if points>=30:return 1
 return 0

func mastery_label(farm: Node,key: String) -> String:
 return ["烹饪新手","初步掌握","熟练厨师","完全掌握"][mastery_tier(farm,key)]

func auto_unlocked(farm: Node,key: String) -> bool:
 return mastery(farm,key)==100

func restore_mastery(farm: Node,saved: Variant) -> void:
 farm.recipe_mastery.clear()
 for key in RECIPES:
  if saved is Dictionary:
   var points: Variant=saved.get(key,0)
   if points is int or points is float:farm.recipe_mastery[key]=clampi(int(points),0,100)
  elif is_known(farm,key):
   farm.recipe_mastery[key]=100

func begin_manual(farm: Node,key: String,amount: int) -> RefCounted:
 if not RECIPES.has(key):return null
 return _begin(farm,key,RECIPES[key]["ingredients"],amount,Methods.preferred(key),false)

func begin_experiment(farm: Node,selection: Dictionary,amount: int,method: String) -> RefCounted:
 if not Methods.TOOLS.has(method) or not _valid_selection(selection):return null
 return _begin(farm,match_recipe(selection,method),selection,amount,method,true)

# Practice still takes the stove lock, so changing farms cancels the lesson and
# two sessions cannot coexist. It is never a claim on ingredients or a reward.
func begin_practice(farm: Node,selection: Dictionary,method: String) -> RefCounted:
 if not Methods.TOOLS.has(method) or not _valid_selection(selection,1):return null
 return _begin(farm,match_recipe(selection,method),selection,1,method,true,true)

func _begin(farm: Node,key: String,selection: Dictionary,amount: int,method: String,free_cook: bool,practice:=false) -> RefCounted:
 if not farm.construction.built("kitchen"):return null
 if _manual_ticket!=null or not farm.kitchen_data.is_empty():return null
 if amount<1 or amount>10:return null
 if not practice:
  for ingredient in selection:
   if int(farm.inventory.get(ingredient,0))<int(selection[ingredient])*amount:return null
 _practice=practice
 _manual_ticket=RefCounted.new()
 _manual_recipe=key
 _manual_amount=amount
 _manual_food=selection.duplicate(true)
 _manual_method=method
 _manual_experiment=free_cook
 return _manual_ticket

func manual_active(ticket: RefCounted) -> bool:
 return ticket!=null and ticket==_manual_ticket

# One practice lock covers the entire lesson. Changing pans never reopens the
# stove, removes an ingredient already prepared, or creates an inventory claim.
func revise_practice(ticket: RefCounted,selection: Dictionary,method: String) -> bool:
 if not _practice or not manual_active(ticket) or not Methods.TOOLS.has(method):return false
 if not _valid_selection(selection,1):return false
 for id in _manual_food:
  if selection.get(id)!=_manual_food[id]:return false
 for id in selection:
  if not _manual_food.has(id) and selection[id]!=1:return false
 if method==_manual_method and selection.size()==_manual_food.size():return false
 _manual_food=selection.duplicate()
 _manual_method=method
 _manual_recipe=match_recipe(selection,method)
 return true

func cancel_manual(ticket: RefCounted=null) -> void:
 if ticket!=null and ticket!=_manual_ticket:return
 _manual_ticket=null
 _manual_recipe=""
 _manual_amount=0
 _manual_food={}
 _manual_method=""
 _manual_experiment=false
 _practice=false

func _mastery_gain(farm: Node,key: String,score: int) -> int:
 if not RECIPES.has(key):return 0
 var reward:=45 if score>=95 else (35 if score>=80 else 25)
 return mini(reward,100-mastery(farm,key))

# The minigame submits its final score with the ticket returned by begin_manual.
# The accepted reward is saved with the pot and awarded when its timer completes.
func submit_manual_score(farm: Node,ticket: RefCounted,score: int) -> Dictionary:
 if not manual_active(ticket) or _practice or _manual_experiment or score<60 or score>100:
  return {"accepted":false,"reward":0}
 var key := _manual_recipe
 var amount := _manual_amount
 cancel_manual(ticket)
 var reward := _mastery_gain(farm,key,score)
 var accepted := _reserve(farm,key,RECIPES[key]["ingredients"],amount,not is_known(farm,key),reward,score)
 return {"accepted":accepted,"reward":reward if accepted else 0}

func submit_manual_result(farm: Node,ticket: RefCounted,marks: Dictionary) -> Dictionary:
 if not manual_active(ticket) or _practice or not marks.has_all(["done","flavor","handling","plate"]):return {"accepted":false}
 var score:=Methods.total(marks)
 if score<60 and not _manual_experiment:return {"accepted":false}
 var key:=_manual_recipe if score>=60 else "hodgepodge"
 var amount:=_manual_amount
 var used:=_manual_food
 var method:=_manual_method
 var unknown_combination:=_manual_recipe=="hodgepodge"
 var details: Dictionary={"method":method,"marks":marks.duplicate(),"unknown_combination":unknown_combination}
 var accent:=accent_for(key,used)
 if not accent.is_empty():details["accent"]=accent
 var status:=_try_reserve(farm,key,used,amount,not is_known(farm,key),_mastery_gain(farm,key,score),score,details,ticket)
 # Only a write failure leaves the completed plate open for another attempt.
 if status==ERR_UNAVAILABLE:cancel_manual(ticket)
 return {"accepted":status==OK,"retry":status==ERR_FILE_CANT_WRITE,"recipe":key,"score":score}

func is_known(farm: Node,key: String) -> bool:return farm.recipe_book.has(key)

func match_recipe(selection: Dictionary,method: String="") -> String:
 for key in RECIPES:
  if not method.is_empty() and not Methods.can_cook_on(key,method):continue
  var wanted: Dictionary=RECIPES[key]["ingredients"]
  if wanted.size()!=selection.size():continue
  var exact=true
  for item in wanted:
   if int(selection.get(item,0))!=int(wanted[item]):exact=false;break
  if exact:return key
 # No-tool callers and automatic jobs still require the canonical formula.
 if not method.is_empty():
  for key in Accents.NOTES:
   if Methods.can_cook_on(key,method) and not accent_for(key,selection).is_empty():return key
 return "hodgepodge"

func accent_for(key: String,items: Dictionary) -> String:
 return Accents.extra(key,RECIPES[key].ingredients,items) if RECIPES.has(key) else ""

func recorded_accents(farm: Node,key: String) -> Dictionary:
 var entry:Variant=farm.recipe_book.get(key,{})
 if entry is Dictionary and entry.get("accents") is Dictionary:return entry["accents"]
 return {}

func dish_name(farm: Node,key: String,accent: String) -> String:
 var note:=Accents.note(key,accent)
 return (note+" · " if not note.is_empty() else "")+str(farm.PRODUCTS[key]["name"])

func _valid_selection(selection: Dictionary,minimum:=2) -> bool:
 if selection.size()<minimum or selection.size()>6:return false
 for item in selection:
  var units: Variant=selection[item]
  if item not in INGREDIENTS or (not units is int and not units is float):return false
  if not is_finite(float(units)) or units<1 or units>9 or float(units)!=floorf(float(units)):return false
 return true

func experiment(farm: Node,selection: Dictionary,amount: int=1,open_manual: Callable=Callable()) -> bool:
 if selection.size()<2 or selection.size()>6:
  farm.message.emit("至少放入两种食材，最多六种，试试它们会变成什么吧");return false
 if not _valid_selection(selection):
  farm.message.emit("每种食材放 1–9 份就好");return false
 var key := match_recipe(selection)
 if key=="hodgepodge":return _reserve(farm,key,selection,amount,true)
 if is_known(farm,key) and auto_unlocked(farm,key):return start(farm,key,amount)
 if open_manual.is_valid():return bool(open_manual.call(key,amount))
 farm.message.emit("正式菜谱需要完成手动烹饪工序")
 return false

func start(farm: Node,key: String,amount: int) -> bool:
 if not RECIPES.has(key) or not is_known(farm,key):
  farm.message.emit("这道菜的做法还没发现，先自由投料试一锅吧");return false
 if not auto_unlocked(farm,key):
  farm.message.emit("熟练度达到 100 后解锁自动烹饪")
  return false
 return _reserve(farm,key,RECIPES[key]["ingredients"],amount,false)

func estimate_duration(farm: Node,key: String,amount: int,manual_finish: bool=false) -> float:
 var base:=float(RECIPES.get(key,{"seconds":15.})["seconds"])
 if manual_finish:base=clampf(base*.28,3.5,8.)
 return base*sqrt(float(amount))*farm.campaign.cook_time()*[1.,1.,.85,.70][farm.construction.level("kitchen")]

func _reserve(farm: Node,key: String,selection: Dictionary,amount: int,trial: bool,mastery_reward: int=0,manual_score: int=-1,details: Dictionary={}) -> bool:
 return _try_reserve(farm,key,selection,amount,trial,mastery_reward,manual_score,details,null)==OK

func _try_reserve(farm: Node,key: String,selection: Dictionary,amount: int,trial: bool,mastery_reward: int,manual_score: int,details: Dictionary,ticket: RefCounted) -> Error:
 if not farm.construction.built("kitchen"):return ERR_UNAVAILABLE
 if amount<1 or amount>10:return ERR_UNAVAILABLE
 if _manual_ticket!=ticket or not farm.kitchen_data.is_empty():farm.message.emit("锅里正忙着，做好这一锅再来吧");return ERR_UNAVAILABLE
 for item in selection:
  if int(farm.inventory.get(item,0))<int(selection[item])*amount:
   farm.message.emit("还缺一些%s，可去市集买入或自己收获"%farm.PRODUCTS[item]["name"]);return ERR_UNAVAILABLE
 var counts: Dictionary=farm.inventory.duplicate(true)
 var lots: Dictionary=farm.inventory_lots.duplicate(true)
 var used: Array=[];var star_sum:=0.;var units:=0;var rare:=false
 for item in selection:
  var batch: Array=farm.lots.take(item,int(selection[item])*amount,1,"",farm.cooking_best)
  if batch.is_empty():
   farm.inventory=counts;farm.inventory_lots=lots
   return ERR_UNAVAILABLE
  for row in batch:
   used.append(row);star_sum+=int(row["stars"])*int(row["qty"]);units+=int(row["qty"]);rare=rare or row["variant"]!="plain"
 var stars:=clampi(roundi(star_sum/maxi(1,units)),1,5) if key!="hodgepodge" else 1
 if not details.is_empty():
  if key!="hodgepodge":
   var quality:=star_sum/maxi(1,units)*.60+float(manual_score)*.020
   var cap:=3 if manual_score<72 else (4 if manual_score<88 else 5)
   stars=clampi(roundi(quality),1,cap)
 var duration:=estimate_duration(farm,key,amount,not details.is_empty())
 farm.kitchen_data={"recipe":key,"amount":amount,"remaining":duration,"duration":duration,"ingredients":selection.duplicate(true),"trial":trial,"stars":stars,"rare":rare,"ingredient_lots":used,"mastery_reward":mastery_reward,"manual_score":manual_score}
 farm.kitchen_data.merge(details)
 if not farm.save_game():
  farm.kitchen_data.clear()
  farm.inventory=counts;farm.inventory_lots=lots
  if farm.save_blocked():
   farm.message.emit(farm.save_status_text()+"，食材已退回")
   return ERR_UNAVAILABLE
  farm.message.emit("存档暂时写不进去，食材已退回")
  return ERR_FILE_CANT_WRITE
 if ticket!=null:cancel_manual(ticket)
 farm.changed.emit();farm.message.emit("厨房收尾中 · 等一等香味揭晓" if trial else "厨房收尾中 · %d 份%s"%[amount,farm.PRODUCTS[key]["name"]]);return OK

func _next_hint(selection: Dictionary) -> String:
 var nearest="";var best=999
 for key in RECIPES:
  var wanted: Dictionary=RECIPES[key]["ingredients"];var distance=0
  for item in INGREDIENTS:distance+=absi(int(selection.get(item,0))-int(wanted.get(item,0)))
  if distance<best:best=distance;nearest=key
 if best<=2:
  var wanted: Dictionary=RECIPES[nearest]["ingredients"]
  for item in INGREDIENTS:
   var difference=int(wanted.get(item,0))-int(selection.get(item,0))
   if difference!=0:return "下次试着%s %d 份%s，香味好像很接近了。"%["多放" if difference>0 else "少放",absi(difference),Farm.PRODUCTS[item]["name"]]
 return "这一锅搭配失衡，味道有点灾难。试试手账里的线索，再换一种比例。"

func tick(farm: Node,delta: float) -> void:
 if farm.kitchen_data.is_empty():return
 farm.kitchen_data["remaining"]=maxf(0.,float(farm.kitchen_data["remaining"])-delta)
 if float(farm.kitchen_data["remaining"])>0:return
 # One pot commits its output, notebook, inventory lots and progress together.
 # Capture only on completion, not on each timer frame.
 var before_inventory:Dictionary=farm.inventory.duplicate(true)
 var before_lots:Dictionary=farm.inventory_lots.duplicate(true)
 var before_book:Dictionary=farm.recipe_book.duplicate(true)
 var before_trials:Array=farm.cooking_trials.duplicate(true)
 var before_mastery:Dictionary=farm.recipe_mastery.duplicate(true)
 var before_xp:Variant=farm.progress_data.get("xp")
 var before_seeds:int=farm.seeds
 var job=farm.kitchen_data.duplicate(true);farm.kitchen_data.clear()
 var key: String=job["recipe"];var amount=int(job["amount"])
 var ingredients: Dictionary=job.get("ingredients",RECIPES.get(key,{"ingredients":{}})["ingredients"])
 var reward := int(job.get("mastery_reward",0))
 var mastery_before := mastery(farm,key)
 if reward>0 and RECIPES.has(key):
  farm.recipe_mastery[key]=mini(100,mastery(farm,key)+reward)
 var discovered=RECIPES.has(key) and not farm.recipe_book.has(key)
 if discovered:farm.recipe_book[key]={"day":farm.day,"ingredients":RECIPES[key].ingredients.duplicate(true)}
 if key!="hodgepodge":farm.recipe_book[key]["best_stars"]=maxi(int(farm.recipe_book[key].get("best_stars",1)),int(job.get("stars",1)))
 var hint="做法已记进手账，下次可以直接照着做。" if key!="hodgepodge" else "味道失败，已打上像素马赛克。"+_next_hint(ingredients)
 if key=="hodgepodge" and job.has("method"):
  if int(job.get("manual_score",0))<60:hint="熟度或综合成绩没过线。留意两面进度、火候和调味份量。"
  elif job.get("unknown_combination",false):hint="这组食材与当前厨具还没配成菜。试着换一种做法。"+_next_hint(ingredients)
 # Old saves, standard recipes, failed dishes and practice never earn a note.
 var accent:String=job.get("accent","")
 var new_note:=false
 if not accent.is_empty() and job.has("method") and accent==accent_for(key,ingredients) and Methods.can_cook_on(key,job.method):
  var found:=recorded_accents(farm,key).duplicate()
  new_note=not found.has(accent)
  if new_note:
   found[accent]=farm.day
   farm.recipe_book[key]["accents"]=found
 else:accent=""
 farm.cooking_trials.append({"accent":accent,"new_accent":new_note,"day":farm.day,"result":key,"ingredients":ingredients.duplicate(true),"new":discovered,"hint":hint,"stars":int(job.get("stars",1)),"method":job.get("method",""),"score":int(job.get("manual_score",-1)),"marks":job.get("marks",{})})
 if farm.cooking_trials.size()>20:farm.cooking_trials.pop_front()
 farm.lots.add(key,amount,{"stars":int(job.get("stars",1)),"variant":"artisan" if job.get("rare",false) and key!="hodgepodge" else "plain"})
 var xp=amount*(1 if key=="hodgepodge" else 3)
 var level_message:String=farm.journey.award(xp,false)
 if not farm.save_game():
  farm.inventory=before_inventory
  farm.inventory_lots=before_lots
  farm.recipe_book=before_book
  farm.cooking_trials=before_trials
  farm.recipe_mastery=before_mastery
  if before_xp!=null:farm.progress_data["xp"]=before_xp
  else:farm.progress_data.erase("xp")
  farm.seeds=before_seeds
  # Avoid retry or notification on every frame while the disk is unavailable.
  job["remaining"]=5.
  var first_failure:bool=not job.get("waiting_for_save",false)
  job["waiting_for_save"]=true
  farm.kitchen_data=job
  if first_failure:farm.message.emit("成品还在锅里：存档暂时写不进去，恢复后再出锅。")
  return
 if not level_message.is_empty():farm.message.emit(level_message)
 farm.harvested.emit({"source":"kitchen","id":0,"product":key,"amount":amount,"xp":xp,"stars":int(job.get("stars",1)),"discovered":discovered})
 farm.changed.emit()
 var mastery_note := ""
 if reward>0 and RECIPES.has(key):
  var points := mastery(farm,key)
  mastery_note=" · 熟练度 +%d · %s（%d / 100）"%[points-mastery_before,mastery_label(farm,key),points]
  if int(job.get("manual_score",-1))>=0:mastery_note=" · 成绩 %d 分"%int(job["manual_score"])+mastery_note
  if points==100 and mastery_before<100:mastery_note+=" · 自动烹饪已解锁"
 farm.message.emit(("发现新食谱！" if discovered else "做好啦 · ")+"%d 份%s已放进仓库"%[amount,dish_name(farm,key,accent)]+(" · 新风味已记下" if new_note else "")+mastery_note)
