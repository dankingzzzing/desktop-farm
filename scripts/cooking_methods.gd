extends RefCounted

const ORDER := ["steam","pan","griddle","oven","pot","claypot","fry","wok","mix","mortar"]
const RACK_ORDER := ["pan","wok","pot","steam","oven","mix"]
const RACK := {
 "pan":{"name":"平底锅","methods":["pan","griddle"]},
 "wok":{"name":"炒锅","methods":["wok","fry"]},
 "pot":{"name":"炖锅","methods":["pot","claypot"]},
 "steam":{"name":"蒸笼","methods":["steam"]},
 "oven":{"name":"烤箱","methods":["oven"]},
 "mix":{"name":"调理碗","methods":["mix","mortar"]},
}
const TOOLS := {
 "steam":{"name":"蒸","tool":"竹蒸笼","dish":"竹蒸屉","band":Vector2(61,77),"seconds":8.8,"action":"盖上蒸笼","hint":"补水、上屉，盖好后稳住蒸汽。蒸到刻度就可以揭盖。","spices":["salt","scallion","soy","sugar","oil"]},
 "pan":{"name":"煎","tool":"铸铁平底锅","dish":"椭圆煎盘","band":Vector2(66,82),"seconds":4.4,"action":"用铲翻面","hint":"热锅下料。第一面到目标刻度时翻面，等另一面也上色。","spices":["salt","pepper","garlic","oil","sugar"]},
 "griddle":{"name":"铁板","tool":"铸铁煎板","dish":"铸铁方盘","family":"pan","band":Vector2(64,82),"seconds":4.7,"action":"铁板翻面","hint":"把食材铺在热铁板上，等底面上色后用铲翻面。","spices":["salt","pepper","oil","scallion","sugar"]},
 "oven":{"name":"烤","tool":"砖炉烤箱","dish":"方形烤盘","band":Vector2(68,84),"seconds":10.5,"action":"关上炉门","hint":"预热后入炉，关门保温。表面上色后及时开门出炉。","spices":["salt","pepper","garlic","oil","sugar"]},
 "pot":{"name":"煮","tool":"双耳汤锅","dish":"深口汤碗","band":Vector2(57,73),"seconds":9.3,"action":"用汤勺搅动","hint":"让汤保持轻沸，隔一会儿划动汤勺，水位低时补汤。","spices":["salt","pepper","scallion","soy","sugar"]},
 "claypot":{"name":"炖","tool":"陶制砂锅","dish":"釉陶汤钵","family":"pot","band":Vector2(58,73),"seconds":10.2,"action":"沿边搅动","hint":"砂锅升温和冷却都慢。火候稳定后沿锅边搅动，水位低时补汤。","spices":["salt","scallion","soy","sugar"]},
 "fry":{"name":"炸","tool":"提篮炸锅","dish":"衬纸炸篮","band":Vector2(72,88),"seconds":6.8,"action":"放下炸篮","hint":"油热后放下炸篮，金黄后提起，沥油完成再装盘。","spices":["salt","pepper","garlic","oil","scallion"]},
 "wok":{"name":"炒","tool":"圆底炒锅","dish":"浅口炒菜盘","band":Vector2(69,85),"seconds":7.5,"action":"用锅铲翻炒","hint":"热锅下料，沿锅面划动或点锅铲翻炒。别让食材一直贴底。","spices":["salt","garlic","soy","oil","vinegar"]},
 "mix":{"name":"拌","tool":"搅拌碗","dish":"手作餐碗","band":Vector2.ZERO,"seconds":0.,"action":"搅拌一下","hint":"沿碗边划动，把食材拌匀。","spices":["salt","pepper","sugar","oil","vinegar"]},
 "mortar":{"name":"捣","tool":"研磨石臼","dish":"砂岩浅碗","family":"mix","band":Vector2.ZERO,"seconds":0.,"action":"压下石杵","hint":"放入食材后，点石杵捣压六次。看到食材变成泥状时就能入碗。","spices":["salt","sugar"]},
}
const SPICES := {
 "salt":["盐","ddd9c9"], "pepper":["黑胡椒","75493d"], "garlic":["蒜末","be9669"],
 "soy":["生抽","563c36"], "oil":["食用油","c38e43"], "sugar":["白糖","d1bd9d"],
 "scallion":["葱花","758c63"], "vinegar":["米醋","ab7357"],
}
const SWEET := ["star_milk","moon_pie","bread_pudding","strawberry_milk","egg_custard","wheat_bread","mill_bread","strawberry_tart","honey_milk","honey_pancake","baked_pumpkin","duck_yolk_pastry","honey_pumpkin_cakes","forest_tea_cake","strawberry_bun"]
const POINTS := {"prep":12.,"heat":18.,"done":24.,"handling":16.,"flavor":20.,"plate":10.}
const LABELS := {"prep":"切配","heat":"火候","done":"熟度","handling":"手法","flavor":"调味","plate":"摆盘"}
const TARGET := Vector2(.91,1.12)

var mode := "pan"
var cookware := "pan"
var recipe := ""
var band := Vector2.ZERO
var seconds := 1.
var temperature := 20.
var power := 0.
var loaded := false
var covered := false
var dipped := false
var side := 0
var cooked := Vector2.ZERO
var clock := 0.
var active_time := 0.
var moves := 0
var last_move := -.9
var drain := 0.
var water := .69
var scorch := 0.
var heat_quality := 0.
var start_quality := 0.
var target_spices: Dictionary = {}
var doses: Dictionary = {}
var timing_losses := 0
var late_additions := 0.

static func preferred(recipe_key: String) -> String:
 match recipe_key:
  "pumpkin_mantou","veggie_buns","egg_custard","bread_pudding","corn_steamed_fish","cabbage_roll":return "steam"
  "carrot_noodles","tomato_pasta","noodle_flake_soup","pumpkin_soup","corn_chowder","honey_milk","fish_soup","pork_stew","corn_chicken_soup","pumpkin_chicken","beef_stew","duck_stew","rabbit_pot":return "pot"
  "garden_chow_mein","tomato_egg_pork":return "wok"
  "corn_pancake","honey_pancake","honey_pumpkin_cakes","truffle_omelet","pan_fish","pepper_steak":return "pan"
  "strawberry_tart","moon_pie","duck_yolk_pastry","forest_tea_cake","strawberry_bun","honey_roast_pork","peking_duck","truffle_rabbit":return "oven"
  "griddle_corn_cake":return "griddle"
  "strawberry_milk","star_milk","chicken_salad":return "mix"
  "golden_fish_strips","fried_chicken":return "fry"
  "claypot_beef":return "claypot"
  "mortar_jam":return "mortar"
  "tomato_eggs","garden_stir_fry":return "wok"
  "steamed_fish":return "steam"
  "crispy_fish":return "fry"
  "chicken_pie","baked_pumpkin","wheat_bread","mill_bread","rabbit_pie","roast_beef":return "oven"
  "veg_soup":return "pot"
  "veggie_salad":return "mix"
  _:return "pan"

static func family(method: String) -> String:
 return TOOLS.get(method,{}).get("family",method)

static func rack_key(method: String) -> String:
 for key in RACK_ORDER:
  if method in RACK[key]["methods"]:return key
 return ""

static func can_cook_on(recipe_key: String,method: String) -> bool:
 var preferred_tool:=preferred(recipe_key)
 if preferred_tool==method:return true
 return (preferred_tool=="pan" and method=="griddle") or (preferred_tool=="pot" and method=="claypot")

func _init(method: String,recipe_key: String,ingredients: Dictionary) -> void:
 cookware=method
 mode=family(method)
 recipe=recipe_key
 var tool: Dictionary=TOOLS[cookware]
 band=tool["band"]
 seconds=maxf(1.,float(tool["seconds"]))
 for id in tool["spices"]:
  target_spices[id]=0
  doses[id]=0
 if recipe=="mortar_jam":
  target_spices["sugar"]=1
  return
 if recipe in SWEET:
  target_spices["sugar"]=1 if recipe in ["baked_pumpkin","honey_pancake","honey_milk"] else 2
  return
 target_spices["salt"]=2 if (ingredients.has("beef") or mode in ["pot","wok"]) else 1
 for id in target_spices:
  match id:
   "pepper":target_spices[id]=int(mode in ["pan","fry","oven"])
   "garlic":target_spices[id]=int(mode in ["pan","wok","oven"] and recipe!="truffle_omelet")
   "soy":target_spices[id]=int(mode in ["steam","wok"])
   "oil":target_spices[id]=int(mode in ["pan","wok"])
   "scallion":target_spices[id]=int(mode in ["steam","pot"])
   "vinegar":target_spices[id]=int(mode=="mix" or (mode=="wok" and ingredients.has("cabbage")))

func load_food() -> bool:
 if loaded:return false
 loaded=true
 covered=false
 start_quality=_temperature_quality()
 return true

func note_addition() -> void:
 var progress:=maxf(cooked.x,cooked.y) if mode=="pan" else completion()
 late_additions+=maxf(0.,progress-.35)

func add_spice(id: String) -> bool:
 if not doses.has(id) or int(doses[id])>=6:return false
 doses[id]+=1
 if target_spices[id]>0:
  if id=="oil" and loaded and completion()>.33:timing_losses+=1
  if id=="scallion" and completion()<.30:timing_losses+=1
 return true

func replenish() -> bool:
 if mode not in ["steam","pot"] or water>.86:return false
 water=minf(1.,water+.34)
 temperature=maxf(20.,temperature-6.)
 return true

func action() -> bool:
 if mode in ["steam","oven"]:
  covered=not covered
  return true
 if not loaded or clock-last_move<(.36 if cookware=="mortar" else .48):return false
 last_move=clock
 match mode:
  "pan":side=1-side
  "fry":
   dipped=not dipped
   if dipped:drain=0.
  "mix":cooked.x=minf(1.,cooked.x+(.18 if cookware=="mortar" else .20))
 moves+=1
 return true

func heat_range() -> Vector2i:
 var span:=_heat_span()
 return Vector2i(ceili((band.x-20.)*100./span),floori((band.y-20.)*100./span))

func _heat_span() -> float:
 return 91.*.81 if mode=="oven" and not covered else 91.

func _heat_target() -> float:
 return minf(105.,20.+_heat_span()*power)

func _heat_response() -> float:
 return .87 if cookware=="claypot" else 1.45

func stir_goal() -> int:
 return 4 if mode=="wok" else 3

func update(delta: float) -> void:
 if mode=="mix":
  if loaded:clock+=delta
  return
 temperature=lerpf(temperature,_heat_target(),1.-exp(-delta*_heat_response()))
 if not loaded:return
 clock+=delta
 if mode=="fry" and not dipped:drain+=delta if cooked.x>.50 else 0.
 if not _cooking_now():return
 var overshoot:=_overheat(temperature)
 var rate:=_progress_rate(temperature,overshoot)
 if rate<=0.:return
 active_time+=delta
 heat_quality+=_temperature_quality()*delta
 var unturned:=clampf((clock-last_move-2.7)/2.7,0.,1.) if mode in ["wok","pot"] else 0.
 if mode in ["steam","pot"]:
  water=maxf(0.,water-delta*_evaporation(overshoot))
 scorch+=delta*(overshoot*.12+unturned*(.051 if mode=="wok" else .024))
 var advance:=delta*rate
 if mode=="pan":cooked[side]=minf(1.6,cooked[side]+advance)
 else:cooked.x=minf(1.6,cooked.x+advance)

func _overheat(temp: float) -> float:
 return maxf(0.,temp-band.y)/17.

func _progress_rate(temp: float,overshoot: float) -> float:
 return smoothstep(band.x-22.,band.x+1.,temp)*(1.+overshoot*.17)/seconds

func _evaporation(overshoot: float) -> float:
 return (.015 if cookware=="claypot" else .024)+.023*overshoot

# Project the next edge at fixed power. Once the stove settles, the remaining
# time is linear. Keep this preview independent of the live food and score.
func time_to_edge() -> float:
 if not loaded or mode=="mix" or not _cooking_now():return -1.
 var face:=cooked[side] if mode=="pan" else cooked.x
 var left:=(TARGET.x if face<TARGET.x else TARGET.y)-face
 if left<=0.:return 0.
 var temp:=temperature
 var goal:=_heat_target()
 var wet:=mode in ["steam","pot"]
 var supply:=water-.05
 var elapsed:=0.
 var step:=.1
 var response:=1.-exp(-step*_heat_response())
 while elapsed<60.:
  var stable:=absf(temp-goal)<.1
  temp=goal if stable else lerpf(temp,goal,response)
  var overshoot:=_overheat(temp)
  var rate:=_progress_rate(temp,overshoot)
  if rate<=0. and temp>=goal:return -1.
  var duration:=left/rate if rate>0. else INF
  if wet:
   supply-=_evaporation(overshoot)*(duration if stable else minf(step,duration))
   if supply<0.:return -1.
  if stable or duration<=step:return elapsed+duration
  left-=rate*step
  elapsed+=step
 return -1.

func _cooking_now() -> bool:
 match mode:
  "steam":return covered and water>.05
  "oven":return covered
  "fry":return dipped
  "pot":return water>.05
  _:return true

func _temperature_quality() -> float:
 return clampf(1.-maxf(maxf(band.x-temperature,temperature-band.y),0.)/27.,0.,1.)

func completion() -> float:
 return minf(cooked.x,cooked.y) if mode=="pan" else cooked.x

func done_review() -> String:
 if mode=="mix":return "拌匀或捣细到 100% 再盛出。"
 var i:=1 if mode=="pan" and _doneness(cooked.y)<_doneness(cooked.x) else 0
 var face:="熟度" if mode!="pan" else ("正面" if i==0 else "反面")
 var reading:="%s %d%%"%[face,roundi(cooked[i]*100.)]
 if cooked[i]>TARGET.y:return reading+" 已过火，下次在绿区内及时离火。"
 if cooked[i]<TARGET.x:
  var action_text:="翻面或出锅" if mode=="pan" else "出锅"
  return reading+" 还没熟，等到 %d%% 再%s。"%[roundi(TARGET.x*100.),action_text]
 if late_additions>0.:return "有食材下锅太晚，下次在熟度 35% 前放齐。"
 if scorch>0.:return "锅底焦了，下次调低火力并勤搅动。" if mode in ["pot","wok"] else "温度偏高导致焦糊，下次保持在温度绿区。"
 return ""

func _doneness(face: float) -> float:
 if face<TARGET.x:return clampf(face/TARGET.x,0.,1.)
 return clampf(1.-maxf(0.,face-TARGET.y)*1.60,0.,1.)

func grade() -> Dictionary:
 var doneness:=_doneness(cooked.x)
 if mode=="pan":doneness=minf(doneness,_doneness(cooked.y))
 doneness=clampf(doneness-scorch*.34-minf(.36,late_additions*.20),0.,1.)
 var handling:=1.
 match mode:
  "pan":handling=clampf(completion()/.9-maxi(0,moves-5)*.035,0.,1.)
  "pot","wok":handling=clampf(float(moves)/stir_goal()-scorch*.36,0.,1.)
  "fry":handling=clampf(drain/1.15,0.,1.) if not dipped else 0.
  "steam","oven":handling=clampf(active_time/maxf(1.,clock)*1.15,0.,1.)
  "mix":handling=clampf(cooked.x,0.,1.)
 var flavor:=100-timing_losses*11
 for id in target_spices:
  var difference: int=doses[id]-target_spices[id]
  flavor-=absi(difference)*(18 if difference>0 else 15)
 var marks: Dictionary={"done":roundi(doneness*100.),"handling":roundi(handling*100.),"flavor":clampi(flavor,0,100)}
 if mode!="mix":
  var stability:=heat_quality/maxf(.001,active_time)
  marks["heat"]=roundi(clampf(stability*.80+start_quality*.20-scorch*.20,0.,1.)*100.)
 return marks

static func total(marks: Dictionary) -> int:
 var score:=0.
 var weight:=0.
 for key in POINTS:
  if not marks.has(key):continue
  score+=clampi(int(marks[key]),0,100)*POINTS[key]
  weight+=POINTS[key]
 var result:=roundi(score/maxf(1.,weight))
 if int(marks.get("done",0))<65:return mini(result,59)
 if int(marks.get("flavor",0))<45 or int(marks.get("plate",0))<45:return mini(result,74)
 return result
