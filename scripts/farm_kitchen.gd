extends RefCounted

const Accents := preload("res://scripts/kitchen_accents.gd")
const Methods := preload("res://scripts/cooking_methods.gd")
const Sequences := preload("res://scripts/kitchen_sequences.gd")
const Week := preload("res://scripts/kitchen_week.gd")
const ROUND_STAGE_MIN := 60
const ROUND_NORMAL_MIN := 60
const ROUND_CHALLENGE_MIN := 80

# Ingredients are reserved before cooking. Clearing the job before emitting a
# reward keeps reloads and signal callbacks from completing the same pot twice.
const RECIPES={
 "pumpkin_mantou":{"ingredients":{"wheat":1,"pumpkin":1},"seconds":18.0,"note":"小麦为主料，搭配南瓜。"},
 "carrot_noodles":{"ingredients":{"wheat":1,"carrot":1},"seconds":18.0,"note":"小麦为主料，搭配胡萝卜。"},
 "garden_chow_mein":{"ingredients":{"wheat":1,"cabbage":1,"carrot":1},"seconds":18.0,"note":"小麦为主料，搭配卷心菜、胡萝卜。"},
 "tomato_pasta":{"ingredients":{"wheat":2,"tomato":2,"egg":1},"seconds":22.0,"note":"小麦为主料，搭配番茄、鸡蛋。"},
 "corn_pancake":{"ingredients":{"wheat":1,"corn":2,"egg":1},"seconds":16.0,"note":"小麦为主料，搭配玉米、鸡蛋。"},
 "veggie_buns":{"ingredients":{"wheat":1,"cabbage":1,"corn":1},"seconds":18.0,"note":"小麦为主料，搭配卷心菜、玉米。"},
 "honey_pancake":{"ingredients":{"wheat":2,"honey":1,"egg":1},"seconds":18.0,"note":"小麦为主料，搭配蜂蜜、鸡蛋。"},
 "strawberry_tart":{"ingredients":{"wheat":2,"strawberry":2,"egg":1},"seconds":22.0,"note":"小麦为主料，搭配草莓、鸡蛋。"},
 "moon_pie":{"ingredients":{"wheat":2,"moonpumpkin":1,"honey":1},"seconds":26.0,"note":"小麦为主料，搭配月牙南瓜、蜂蜜。"},
 "noodle_flake_soup":{"ingredients":{"wheat":1,"tomato":1,"cabbage":1},"seconds":18.0,"note":"小麦为主料，搭配番茄、卷心菜。"},
 "griddle_corn_cake":{"ingredients":{"flour":1,"corn":1,"egg":1},"seconds":14.0,"note":"石磨面粉为主料，搭配玉米、鸡蛋。"},
 "duck_yolk_pastry":{"ingredients":{"flour":1,"duck_egg":1},"seconds":18.0,"note":"石磨面粉为主料，搭配鸭蛋。"},
 "honey_pumpkin_cakes":{"ingredients":{"flour":1,"pumpkin":1,"honey":1},"seconds":18.0,"note":"石磨面粉为主料，搭配南瓜、蜂蜜。"},
 "forest_tea_cake":{"ingredients":{"flour":1,"milk_tea_tree":1,"egg":1},"seconds":18.0,"note":"石磨面粉为主料，搭配树生奶茶、鸡蛋。"},
 "strawberry_bun":{"ingredients":{"flour":1,"strawberry":1},"seconds":18.0,"note":"石磨面粉为主料，搭配草莓。"},
 "pumpkin_soup":{"ingredients":{"milk":1,"pumpkin":2},"seconds":14.0,"note":"牛奶为主料，搭配南瓜。"},
 "strawberry_milk":{"ingredients":{"milk":1,"strawberry":3},"seconds":10.0,"note":"牛奶为主料，搭配草莓。"},
 "corn_chowder":{"ingredients":{"milk":2,"corn":2},"seconds":14.0,"note":"牛奶为主料，搭配玉米。"},
 "egg_custard":{"ingredients":{"milk":1,"egg":2},"seconds":14.0,"note":"牛奶为主料，搭配鸡蛋。"},
 "honey_milk":{"ingredients":{"milk":2,"honey":1},"seconds":10.0,"note":"牛奶为主料，搭配蜂蜜。"},
 "truffle_omelet":{"ingredients":{"milk":1,"truffle":1,"egg":2},"seconds":18.0,"note":"牛奶为主料，搭配松露、鸡蛋。"},
 "star_milk":{"ingredients":{"milk":1,"starberry":2},"seconds":18.0,"note":"牛奶为主料，搭配星灯莓。"},
 "bread_pudding":{"ingredients":{"milk":1,"bread_tree":2,"egg":1},"seconds":20.0,"note":"牛奶为主料，搭配树生面包、鸡蛋。"},
 "pan_fish":{"ingredients":{"fish":2,"carrot":1},"seconds":18.0,"note":"溪鱼为主料，搭配胡萝卜。"},
 "fish_soup":{"ingredients":{"fish":1,"tomato":2,"cabbage":1},"seconds":18.0,"note":"溪鱼为主料，搭配番茄、卷心菜。"},
 "golden_fish_strips":{"ingredients":{"fish":1,"duck_egg":1},"seconds":18.0,"note":"溪鱼为主料，搭配鸭蛋。"},
 "corn_steamed_fish":{"ingredients":{"fish":1,"corn":1},"seconds":18.0,"note":"溪鱼为主料，搭配玉米。"},
 "pork_stew":{"ingredients":{"pork":1,"carrot":2,"pumpkin":1},"seconds":20.0,"note":"猪肉为主料，搭配胡萝卜、南瓜。"},
 "honey_roast_pork":{"ingredients":{"pork":2,"honey":1},"seconds":24.0,"note":"猪肉为主料，搭配蜂蜜。"},
 "cabbage_roll":{"ingredients":{"pork":1,"cabbage":2,"carrot":1},"seconds":20.0,"note":"猪肉为主料，搭配卷心菜、胡萝卜。"},
 "tomato_egg_pork":{"ingredients":{"pork":1,"tomato":1,"egg":1},"seconds":18.0,"note":"猪肉为主料，搭配番茄、鸡蛋。"},
 "corn_chicken_soup":{"ingredients":{"chicken_meat":1,"corn":1,"carrot":1},"seconds":18.0,"note":"鸡肉为主料，搭配玉米、胡萝卜。"},
 "chicken_salad":{"ingredients":{"chicken_meat":1,"cabbage":1,"tomato":1},"seconds":18.0,"note":"鸡肉为主料，搭配卷心菜、番茄。"},
 "fried_chicken":{"ingredients":{"chicken_meat":1,"egg":1},"seconds":18.0,"note":"鸡肉为主料，搭配鸡蛋。"},
 "pumpkin_chicken":{"ingredients":{"chicken_meat":1,"pumpkin":1},"seconds":18.0,"note":"鸡肉为主料，搭配南瓜。"},
 "beef_stew":{"ingredients":{"beef":2,"carrot":1,"tomato":1},"seconds":24.0,"note":"牛肉为主料，搭配胡萝卜、番茄。"},
 "claypot_beef":{"ingredients":{"beef":1,"tomato":2,"cabbage":1},"seconds":20.0,"note":"牛肉为主料，搭配番茄、卷心菜。"},
 "pepper_steak":{"ingredients":{"beef":1,"carrot":1},"seconds":18.0,"note":"牛肉为主料，搭配胡萝卜。"},
 "duck_stew":{"ingredients":{"duck_meat":1,"pumpkin":1,"carrot":1},"seconds":20.0,"note":"鸭肉为主料，搭配南瓜、胡萝卜。"},
 "peking_duck":{"ingredients":{"duck_meat":1,"honey":1},"seconds":18.0,"note":"鸭肉为主料，搭配蜂蜜。"},
 "rabbit_pot":{"ingredients":{"rabbit_meat":1,"carrot":2,"cabbage":1},"seconds":20.0,"note":"兔肉为主料，搭配胡萝卜、卷心菜。"},
 "truffle_rabbit":{"ingredients":{"rabbit_meat":1,"truffle":1},"seconds":18.0,"note":"兔肉为主料，搭配松露。"},
}
const INGREDIENTS=["carrot","pumpkin","wheat","flour","corn","tomato","cabbage","strawberry","milk","egg","duck_egg","fish","pork","chicken_meat","duck_meat","rabbit_meat","truffle","honey","beef","milk_tea_tree","bread_tree","starberry","moonpumpkin"]
const CLUES={
 "pumpkin_mantou":"小麦＋南瓜",
 "carrot_noodles":"小麦＋胡萝卜",
 "garden_chow_mein":"小麦＋卷心菜＋胡萝卜",
 "tomato_pasta":"小麦＋番茄＋鸡蛋",
 "corn_pancake":"小麦＋玉米＋鸡蛋",
 "veggie_buns":"小麦＋卷心菜＋玉米",
 "honey_pancake":"小麦＋蜂蜜＋鸡蛋",
 "strawberry_tart":"小麦＋草莓＋鸡蛋",
 "moon_pie":"小麦＋月牙南瓜＋蜂蜜",
 "noodle_flake_soup":"小麦＋番茄＋卷心菜",
 "griddle_corn_cake":"石磨面粉＋玉米＋鸡蛋",
 "duck_yolk_pastry":"石磨面粉＋鸭蛋",
 "honey_pumpkin_cakes":"石磨面粉＋南瓜＋蜂蜜",
 "forest_tea_cake":"石磨面粉＋树生奶茶＋鸡蛋",
 "strawberry_bun":"石磨面粉＋草莓",
 "pumpkin_soup":"牛奶＋南瓜",
 "strawberry_milk":"牛奶＋草莓",
 "corn_chowder":"牛奶＋玉米",
 "egg_custard":"牛奶＋鸡蛋",
 "honey_milk":"牛奶＋蜂蜜",
 "truffle_omelet":"牛奶＋松露＋鸡蛋",
 "star_milk":"牛奶＋星灯莓",
 "bread_pudding":"牛奶＋树生面包＋鸡蛋",
 "pan_fish":"溪鱼＋胡萝卜",
 "fish_soup":"溪鱼＋番茄＋卷心菜",
 "golden_fish_strips":"溪鱼＋鸭蛋",
 "corn_steamed_fish":"溪鱼＋玉米",
 "pork_stew":"猪肉＋胡萝卜＋南瓜",
 "honey_roast_pork":"猪肉＋蜂蜜",
 "cabbage_roll":"猪肉＋卷心菜＋胡萝卜",
 "tomato_egg_pork":"猪肉＋番茄＋鸡蛋",
 "corn_chicken_soup":"鸡肉＋玉米＋胡萝卜",
 "chicken_salad":"鸡肉＋卷心菜＋番茄",
 "fried_chicken":"鸡肉＋鸡蛋",
 "pumpkin_chicken":"鸡肉＋南瓜",
 "beef_stew":"牛肉＋胡萝卜＋番茄",
 "claypot_beef":"牛肉＋番茄＋卷心菜",
 "pepper_steak":"牛肉＋胡萝卜",
 "duck_stew":"鸭肉＋南瓜＋胡萝卜",
 "peking_duck":"鸭肉＋蜂蜜",
 "rabbit_pot":"兔肉＋胡萝卜＋卷心菜",
 "truffle_rabbit":"兔肉＋松露",
}

# A ticket is valid only for the current manual session in this process.
var _manual_ticket: RefCounted
var _manual_recipe := ""
var _manual_amount := 0
var _manual_food: Dictionary={}
var _manual_method := ""
var _manual_experiment := false
var _practice := false
# Only the ticket's own ordered stage receipts qualify for a dish or challenge.
# These fields are transient: nothing is reserved until the entire chain passes.
var _round_route: Array=[]
var _round_ratings: Dictionary={}
var _round_period := -1
var _round_repeat := false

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
 # Retain retired dishes on disk without adding them to the current handbook.
 if saved is Dictionary:
  for key in saved:
   if RECIPES.has(key) or not farm.PRODUCTS.has(key):continue
   var old_points:Variant=saved[key]
   if old_points is int or old_points is float:farm.recipe_mastery[key]=clampi(int(old_points),0,100)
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

# Formal dishes use a stable route; unknown free-cook combinations also use
# two or three distinct operations instead of bypassing the cooking workflow.
func routes_for(key: String,foods: Dictionary={},method: String="",challenge: bool=false) -> Array:
 var route:=Sequences.steps_for(key,challenge)
 if not route.is_empty() or challenge:return route
 if key!="hodgepodge":return []
 match method:
  "wok","pan":return ["cut","flip","salt"]
  "pot","steam","oven","claypot","fry":return ["cut","heat"]
  "mortar":return ["cut","mince"]
  _:
   if foods.keys().any(func(id):return id in ["pork","beef","rabbit_meat","chicken_meat","duck_meat"]):return ["cut","mince"]
   return ["cut","salt"]

func begin_round(farm: Node,key: String,selection: Dictionary,amount: int,method: String,period: int=-1,custom: bool=false,practice_round: bool=false,repeat: bool=false) -> RefCounted:
 if not Methods.TOOLS.has(method):return null
 var is_challenge:=period>=0
 if is_challenge:
  if repeat or custom or practice_round or period!=Week.week(farm) or Week.current(farm).get("challenge",false):return null
  if key!=Week.menu(farm,period)[6]:return null
 elif repeat:
  if custom or practice_round or not is_known(farm,key) or (amount>1 and not auto_unlocked(farm,key)):return null
 elif practice_round and (custom or not is_known(farm,key)):return null
 if custom:
  if not _valid_selection(selection) or key!=match_recipe(selection,method):return null
 elif not RECIPES.has(key) or selection!=RECIPES[key]["ingredients"] or method!=Methods.preferred(key):return null
 if (is_challenge or practice_round) and amount!=1:return null
 var route:=routes_for(key,selection,method,is_challenge)
 if is_challenge and route.size()!=5:return null
 if not is_challenge and route.size() not in [2,3]:return null
 var ticket:=_begin(farm,key,selection,amount,method,custom,is_challenge or practice_round)
 if ticket==null:return null
 _round_route=route.duplicate()
 _round_period=period
 _round_repeat=repeat
 return ticket

func round_route(ticket: RefCounted) -> Array:
 return _round_route.duplicate() if manual_active(ticket) else []

func record_round_stage(ticket: RefCounted,kind: String,score: int) -> bool:
 if not manual_active(ticket) or score<0 or score>100:return false
 var index:=_round_ratings.size()
 if index>=_round_route.size() or _round_route[index]!=kind or _round_ratings.has(kind):return false
 _round_ratings[kind]=score
 return true

func retry_round(ticket: RefCounted) -> bool:
 if not manual_active(ticket) or _round_route.is_empty():return false
 _round_ratings.clear()
 return true

func _round_passed(ticket: RefCounted,ratings: Dictionary) -> bool:
 if not manual_active(ticket) or _round_route.is_empty() or ratings.size()!=_round_route.size() or ratings!=_round_ratings:return false
 var total:=0
 for kind in _round_route:
  var value:Variant=ratings.get(kind)
  # A missed or failed operation may not be compensated by other stages.
  if not value is int or value<ROUND_STAGE_MIN or value>100:return false
  total+=value
 return roundi(float(total)/_round_route.size())>=(ROUND_CHALLENGE_MIN if _round_period>=0 else ROUND_NORMAL_MIN)

func submit_challenge_round(farm: Node,ticket: RefCounted,ratings: Dictionary) -> Dictionary:
 if not _practice or _round_period<0 or not _round_passed(ticket,ratings):return {"accepted":false}
 if _round_period!=Week.week(farm) or _manual_recipe!=Week.menu(farm,_round_period)[6] or Week.current(farm).get("challenge",false):return {"accepted":false,"expired":true}
 var accepted:=Week.claim(farm,true,_round_period)
 if accepted:cancel_manual(ticket)
 return {"accepted":accepted,"retry":not accepted}

func submit_practice_round(ticket: RefCounted,ratings: Dictionary) -> bool:
 if not _practice or _round_period>=0 or not _round_passed(ticket,ratings):return false
 cancel_manual(ticket)
 return true

func manual_active(ticket: RefCounted) -> bool:
 return ticket!=null and ticket==_manual_ticket

# One practice lock covers the entire lesson. Changing pans never reopens the
# stove, removes an ingredient already prepared, or creates an inventory claim.
func revise_practice(ticket: RefCounted,selection: Dictionary,method: String) -> bool:
 if not _practice or not _round_route.is_empty() or not manual_active(ticket) or not Methods.TOOLS.has(method):return false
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
 _round_route.clear()
 _round_ratings.clear()
 _round_period=-1
 _round_repeat=false

func _mastery_gain(farm: Node,key: String,score: int) -> int:
 if not RECIPES.has(key):return 0
 var reward:=45 if score>=95 else (35 if score>=80 else 25)
 return mini(reward,100-mastery(farm,key))

# The minigame submits its final score with the ticket returned by begin_manual.
# The accepted reward is saved with the pot and awarded when its timer completes.
func submit_manual_score(farm: Node,ticket: RefCounted,score: int) -> Dictionary:
 if not manual_active(ticket) or _practice or not _round_route.is_empty() or _manual_experiment or score<60 or score>100:
  return {"accepted":false,"reward":0}
 var key := _manual_recipe
 var amount := _manual_amount
 cancel_manual(ticket)
 var reward := _mastery_gain(farm,key,score)
 var accepted := _reserve(farm,key,RECIPES[key]["ingredients"],amount,not is_known(farm,key),reward,score)
 return {"accepted":accepted,"reward":reward if accepted else 0}

func submit_round(farm: Node,ticket: RefCounted,ratings: Dictionary) -> Dictionary:
 if _practice or _round_period>=0 or not _round_passed(ticket,ratings):return {"accepted":false}
 var total:=0
 for value in ratings.values():
  if not value is int or value<0 or value>100:return {"accepted":false}
  total+=value
 var score:=roundi(float(total)/ratings.size())
 if score<60:return {"accepted":false}
 var key:=_manual_recipe
 var details:={"method":_manual_method,"round_scores":ratings.duplicate(),"unknown_combination":key=="hodgepodge"}
 var accent:=accent_for(key,_manual_food)
 if not accent.is_empty():details["accent"]=accent
 var reward:=0 if _round_repeat else _mastery_gain(farm,key,score)
 var status:=_try_reserve(farm,key,_manual_food,_manual_amount,not is_known(farm,key),reward,score,details,ticket)
 if status==ERR_UNAVAILABLE:cancel_manual(ticket)
 return {"accepted":status==OK,"retry":status==ERR_FILE_CANT_WRITE}

func repeat_known(farm: Node,key: String,count: int) -> bool:
 if not is_known(farm,key) or not RECIPES.has(key):return false
 return _reserve(farm,key,RECIPES[key].ingredients,count,false)

func submit_manual_result(farm: Node,ticket: RefCounted,marks: Dictionary) -> Dictionary:
 if not manual_active(ticket) or _practice or not _round_route.is_empty() or not marks.has_all(["done","flavor","handling","plate"]):return {"accepted":false}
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

func known_count(farm: Node) -> int:
 var total:=0
 for key in RECIPES:
  if farm.recipe_book.has(key):total+=1
 return total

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
 if farm.recipe_book.has(key):farm.recipe_book[key]["best_stars"]=maxi(int(farm.recipe_book[key].get("best_stars",1)),int(job.get("stars",1)))
 var hint="做法已记进手账，下次可以直接照着做。" if key!="hodgepodge" else "味道失败，已打上像素马赛克。"+_next_hint(ingredients)
 if not RECIPES.has(key) and key!="hodgepodge":hint="旧版料理已做好，成品保留在仓库。"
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
 var previous_progress:Dictionary=farm.progress_data.duplicate(true)
 preload("res://scripts/kitchen_week.gd").served(farm,key,discovered)
 var xp=amount*(1 if key=="hodgepodge" else 3)
 var level_message:String=farm.journey.award(xp,false)
 if not farm.save_game():
  farm.progress_data=previous_progress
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
  if points==100 and mastery_before<100:mastery_note+=" · 批量烹饪已解锁"
 farm.message.emit(("发现新食谱！" if discovered else "做好啦 · ")+"%d 份%s已放进仓库"%[amount,dish_name(farm,key,accent)]+(" · 新风味已记下" if new_note else "")+mastery_note)
