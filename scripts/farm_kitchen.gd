extends RefCounted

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
 "strawberry_tart":{"ingredients": {"strawberry": 2, "wheat": 2, "egg": 1}, "seconds": 22.0, "note": "酥底托着红果，像一座小小果园。"},
 "honey_milk":{"ingredients": {"honey": 1, "milk": 2}, "seconds": 10.0, "note": "不烫嘴的时候，甜味刚刚好。"},
 "honey_pancake":{"ingredients": {"honey": 1, "wheat": 2, "egg": 1}, "seconds": 18.0, "note": "叠成小山，再慢慢浇上蜂蜜。"},
 "honey_roast_pork":{"ingredients": {"pork": 2, "honey": 1}, "seconds": 24.0, "note": "肉香裹着一层薄蜜，边缘微微焦。"},
 "cabbage_roll":{"ingredients": {"cabbage": 2, "pork": 1, "carrot": 1}, "seconds": 20.0, "note": "菜叶卷住肉馅，切开还能看见橙色小丁。"},
 "fish_soup":{"ingredients": {"fish": 1, "tomato": 2, "cabbage": 1}, "seconds": 18.0, "note": "番茄的酸甜让溪鱼汤更鲜。"},
 "tomato_pasta":{"ingredients": {"wheat": 2, "tomato": 2, "egg": 1}, "seconds": 22.0, "note": "手擀面裹满红色酱汁，趁热拌匀。"},
 "truffle_omelet":{"ingredients": {"truffle": 1, "egg": 2, "milk": 1}, "seconds": 18.0, "note": "蛋卷折三折，把林间的香气留在里面。"},
 "rabbit_pie":{"ingredients": {"rabbit_meat": 1, "wheat": 2, "carrot": 1}, "seconds": 24.0, "note": "酥皮里有兔肉与胡萝卜，适合分享。"}
}
const INGREDIENTS=["carrot","pumpkin","wheat","corn","tomato","cabbage","strawberry","milk","egg","duck_egg","fish","pork","chicken_meat","duck_meat","rabbit_meat","truffle","honey","beef","milk_tea_tree","bread_tree","starberry","moonpumpkin"]
const CLUES={"beef_stew":"双份牛肉，配胡萝卜与番茄。","star_milk":"双份星灯莓，一份奶香。","moon_pie":"弯月一份，双份小麦与蜂蜜。","bread_pudding":"树生面包双份，奶与蛋各一份。","veg_soup":"三种菜园蔬菜，橙色根茎要多一点。","pumpkin_soup":"两块金色果肉，配一份奶香。","strawberry_milk":"三颗红色小浆果，遇见一瓶奶。","corn_pancake":"金黄谷物多一点，再找鸡蛋和面粉的原料。","pan_fish":"两份溪里的收获，配一份橙色蔬菜。","pork_stew":"乡村肉香，配双份根茎和金色果肉。","chicken_pie":"鸡舍的两种收获，与麦田相遇。","duck_stew":"鸭肉、金色果肉与橙色根茎。","rabbit_pot":"兔肉、双份胡萝卜和一颗叶球。",
 "tomato_eggs":"两颗番茄，配双份鸡蛋。",
 "baked_pumpkin":"双份金色果肉，刷一层蜂箱的甜。",
 "veggie_salad":"双份叶球，添番茄和一份金黄谷物。",
 "corn_chowder":"玉米与奶香都要双份。",
 "egg_custard":"两颗鸡舍的收获，配一瓶奶。",
 "wheat_bread":"三份麦田原料，一份奶香。",
 "strawberry_tart":"草莓和小麦各双份，添一颗鸡蛋。",
 "honey_milk":"两瓶鲜奶遇见一勺蜂蜜。",
 "honey_pancake":"小麦要双份，蛋与蜂蜜各一份。",
 "honey_roast_pork":"双份猪肉，加一份蜂箱里的甜。",
 "cabbage_roll":"双份叶球，卷住一份猪肉和胡萝卜。",
 "fish_soup":"番茄双份，溪鱼与叶球各一份。",
 "tomato_pasta":"小麦与番茄各两份，用一颗蛋和面。",
 "truffle_omelet":"松露一份，鸡蛋双份，鲜奶少许。",
 "rabbit_pie":"兔肉与胡萝卜各一份，用双份小麦做酥皮。"}

# A ticket is valid only for the current manual session in this process.
var _manual_ticket: RefCounted
var _manual_recipe := ""
var _manual_amount := 0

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
 if _manual_ticket!=null or not farm.kitchen_data.is_empty():return null
 if not RECIPES.has(key) or amount<1 or amount>10:return null
 for ingredient in RECIPES[key]["ingredients"]:
  if int(farm.inventory.get(ingredient,0))<int(RECIPES[key]["ingredients"][ingredient])*amount:return null
 _manual_ticket=RefCounted.new()
 _manual_recipe=key
 _manual_amount=amount
 return _manual_ticket

func manual_active(ticket: RefCounted) -> bool:
 return ticket!=null and ticket==_manual_ticket

func cancel_manual(ticket: RefCounted=null) -> void:
 if ticket!=null and ticket!=_manual_ticket:return
 _manual_ticket=null
 _manual_recipe=""
 _manual_amount=0

# The minigame submits its final score with the ticket returned by begin_manual.
# The accepted reward is saved with the pot and awarded when its timer completes.
func submit_manual_score(farm: Node,ticket: RefCounted,score: int) -> Dictionary:
 if ticket==null or ticket!=_manual_ticket or score<60 or score>100:
  return {"accepted":false,"reward":0}
 var key := _manual_recipe
 var amount := _manual_amount
 cancel_manual(ticket)
 var reward := 0
 if score>=95:reward=45
 elif score>=80:reward=35
 elif score>=60:reward=25
 reward=mini(reward,100-mastery(farm,key))
 var accepted := _reserve(farm,key,RECIPES[key]["ingredients"],amount,not is_known(farm,key),reward,score)
 return {"accepted":accepted,"reward":reward if accepted else 0}

func is_known(farm: Node,key: String) -> bool:return farm.recipe_book.has(key)

func match_recipe(selection: Dictionary) -> String:
 for key in RECIPES:
  var wanted: Dictionary=RECIPES[key]["ingredients"]
  if wanted.size()!=selection.size():continue
  var exact=true
  for item in wanted:
   if int(selection.get(item,0))!=int(wanted[item]):exact=false;break
  if exact:return key
 return "hodgepodge"

func experiment(farm: Node,selection: Dictionary,amount: int=1,open_manual: Callable=Callable()) -> bool:
 if selection.size()<2 or selection.size()>6:
  farm.message.emit("至少放入两种食材，最多六种，试试它们会变成什么吧");return false
 for item in selection:
  if item not in INGREDIENTS or not (selection[item] is int or selection[item] is float) or float(selection[item])!=float(int(selection[item])) or int(selection[item])<1 or int(selection[item])>9:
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

func _reserve(farm: Node,key: String,selection: Dictionary,amount: int,trial: bool,mastery_reward: int=0,manual_score: int=-1) -> bool:
 if amount<1 or amount>10:return false
 if _manual_ticket!=null or not farm.kitchen_data.is_empty():farm.message.emit("锅里正忙着，做好这一锅再来吧");return false
 for item in selection:
  if int(farm.inventory.get(item,0))<int(selection[item])*amount:
   farm.message.emit("还缺一些%s，可去市集买入或自己收获"%farm.PRODUCTS[item]["name"]);return false
 var used: Array=[];var star_sum:=0.;var units:=0;var rare:=false
 for item in selection:
  var batch: Array=farm.lots.take(item,int(selection[item])*amount,1,"",farm.cooking_best)
  for row in batch:
   used.append(row);star_sum+=int(row["stars"])*int(row["qty"]);units+=int(row["qty"]);rare=rare or row["variant"]!="plain"
 var stars:=clampi(roundi(star_sum/maxi(1,units)),1,5) if key!="hodgepodge" else 1
 var duration=float(RECIPES.get(key,{"seconds":15.})["seconds"])*sqrt(float(amount))*farm.campaign.cook_time()
 farm.kitchen_data={"recipe":key,"amount":amount,"remaining":duration,"duration":duration,"ingredients":selection.duplicate(true),"trial":trial,"stars":stars,"rare":rare,"ingredient_lots":used,"mastery_reward":mastery_reward,"manual_score":manual_score}
 farm.save_game();farm.changed.emit();farm.message.emit("食材已下锅 · 等一等香味揭晓" if trial else "开始烹饪 · %d 份%s"%[amount,farm.PRODUCTS[key]["name"]]);return true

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
 var job=farm.kitchen_data.duplicate(true);farm.kitchen_data.clear()
 var key: String=job["recipe"];var amount=int(job["amount"])
 var ingredients: Dictionary=job.get("ingredients",RECIPES.get(key,{"ingredients":{}})["ingredients"])
 var reward := int(job.get("mastery_reward",0))
 var mastery_before := mastery(farm,key)
 if reward>0 and RECIPES.has(key):
  farm.recipe_mastery[key]=mini(100,mastery(farm,key)+reward)
 var discovered=RECIPES.has(key) and not farm.recipe_book.has(key)
 if discovered:farm.recipe_book[key]={"day":farm.day,"ingredients":ingredients.duplicate(true)}
 if key!="hodgepodge":farm.recipe_book[key]["best_stars"]=maxi(int(farm.recipe_book[key].get("best_stars",1)),int(job.get("stars",1)))
 var hint="做法已记进手账，下次可以直接照着做。" if key!="hodgepodge" else "味道失败，已打上像素马赛克。"+_next_hint(ingredients)
 farm.cooking_trials.append({"day":farm.day,"result":key,"ingredients":ingredients.duplicate(true),"new":discovered,"hint":hint,"stars":int(job.get("stars",1))})
 if farm.cooking_trials.size()>20:farm.cooking_trials.pop_front()
 farm.lots.add(key,amount,{"stars":int(job.get("stars",1)),"variant":"artisan" if job.get("rare",false) and key!="hodgepodge" else "plain"})
 var xp=amount*(1 if key=="hodgepodge" else 3);farm.journey.award(xp)
 farm.save_game();farm.harvested.emit({"source":"kitchen","id":0,"product":key,"amount":amount,"xp":xp,"stars":int(job.get("stars",1)),"discovered":discovered})
 farm.changed.emit()
 var mastery_note := ""
 if reward>0 and RECIPES.has(key):
  var points := mastery(farm,key)
  mastery_note=" · 熟练度 +%d · %s（%d / 100）"%[points-mastery_before,mastery_label(farm,key),points]
  if int(job.get("manual_score",-1))>=0:mastery_note=" · 成绩 %d 分"%int(job["manual_score"])+mastery_note
  if points==100 and mastery_before<100:mastery_note+=" · 自动烹饪已解锁"
 farm.message.emit(("发现新食谱！" if discovered else "做好啦 · ")+"%d 份%s已放进仓库"%[amount,farm.PRODUCTS[key]["name"]]+mastery_note)
