extends RefCounted

const SAVE_KEY := "smithy"
const STORY_BLANK := "moon"
const MAX_HITS := 12
const MIN_HITS := 3
const QUENCHES := 2
const GRADES := ["D","C","B","A","S"]
const STATS := ["sharp","body","tone"]
const BUFF_HITS := 3
const FPS_CAPS := [30,60,120]
const OUTCOMES := ["steady","crit","chip","shatter"]
const OUTCOME_NAMES := {"steady":"稳铸","crit":"暴击","chip":"损伤","shatter":"碎裂"}
const OUTCOME_COLORS := {"steady":"c5d3ae","crit":"fbd588","chip":"e6a476","shatter":"ff9688"}
const GIANTS := {
 "pumpkin":{"prefix":"瓜纹","tint":"e9a158","boost":Vector3i(0,10,7),"note":"金瓜甲片 · 韧性 +10、共鸣 +7"},
 "tomato":{"prefix":"赤玉","tint":"f0886b","boost":Vector3i(5,0,12),"note":"赤玉纹 · 锋利 +5、共鸣 +12"},
 "corn":{"prefix":"穗晶","tint":"f3d379","boost":Vector3i(10,0,6),"note":"金穗尖棱 · 锋利 +10、共鸣 +6"},
 "strawberry":{"prefix":"莓晶","tint":"eb8ea9","boost":Vector3i(0,6,12),"note":"莓晶护脊 · 韧性 +6、共鸣 +12"},
 "moonpumpkin":{"prefix":"月瓜","tint":"c7b3f4","boost":Vector3i(3,0,16),"note":"月瓜晶钩 · 锋利 +3、共鸣 +16"},
}
const MEALS := {
 "pumpkin_soup":{"note":"每锤应力少增 4，基础碎裂率最多降低 6 个百分点","shock":-4,"shatter":-6},
 "pan_fish":{"note":"基础暴击率提高 12 个百分点","crit":12},
 "tomato_eggs":{"note":"每个未碎裂的落锤韧性额外 +4","boost":Vector3i(0,4,0)},
 "honey_milk":{"note":"每个未碎裂的落锤共鸣额外 +5","boost":Vector3i(0,0,5)},
}
const STOCK := {
 "iron":{"name":"山炉铁坯","cost":18,"item":"","element":"余烬","tint":"e49362","base":Vector3i(21,27,12),"bias":Vector3i(1,1,0),
  "forms":["山炉铁坯","炭枝短锋","炉鲸翘尾","火山鹿角"],"lore":"暗红脉纹从护手流向刃尖，金属边缘像将熄的炭。"},
 "wheat":{"name":"金麦风钢","cost":23,"item":"wheat","element":"穗风","tint":"e5c56c","base":Vector3i(25,19,21),"bias":Vector3i(2,0,1),
  "forms":["金麦风钢","飞穗细锋","麦芒双叉","金穗风帆"],"lore":"刃脊分出纤细麦芒，移动时会从薄翼边滑出金色气旋。"},
 "honey":{"name":"蜜珀合金","cost":26,"item":"honey","element":"琥珀","tint":"f0a14e","base":Vector3i(19,28,24),"bias":Vector3i(0,2,2),
  "forms":["蜜珀合金","凝蜜刃","琥珀菌伞","六棱蜂冠"],"lore":"六角琥珀里封着光点，晶棱在炉火下透出温润的蜜色。"},
 "fish":{"name":"溪鳞钢坯","cost":23,"item":"fish","element":"溪潮","tint":"66c1c8","base":Vector3i(23,21,26),"bias":Vector3i(1,0,2),
  "forms":["溪鳞钢坯","溪梭弯刃","青鲤钩锋","双鳍潮羽"],"lore":"像鱼尾的刃梢微微翘起，青光一层层沿着鳞纹退去。"},
 STORY_BLANK:{"name":"守护者的封印坯","cost":0,"item":"","element":"月辉","tint":"a9dfed","base":Vector3i(23,24,27),"bias":Vector3i(1,1,2),
  "forms":["守护者的封印坯","月印短刃","月核封印剑","弦月封印剑"],"lore":"月辉会在剑尖汇合，亮起紫线时能沿着寄生连接切入月心。"}
}

var rng := RandomNumberGenerator.new()

func setup(farm: Node) -> void:
 var raw: Variant = farm.progress_data.get(SAVE_KEY)
 var saved: Dictionary = raw if raw is Dictionary else {}
 var source: Variant = saved.get("draft")
 var draft: Dictionary = {}
 if source is Dictionary:
  var id: String = str(source.get("id",""))
  if STOCK.has(id) and (id != STORY_BLANK or story_available(farm)):
   draft = {"id":id,"heat":_number(source,"heat",74,100),"strain":_number(source,"strain",0,100),
    "hits":_number(source,"hits",0,MAX_HITS),"quenches":_number(source,"quenches",QUENCHES,QUENCHES)}
   var base: Vector3i = STOCK[id]["base"]
   for index in STATS.size():
    draft[STATS[index]] = _number(source,STATS[index],base[index],100)
   draft["giant"] = _known(source,"giant",GIANTS)
   draft["meal"] = _known(source,"meal",MEALS)
   draft["meal_left"] = _number(source,"meal_left",0,BUFF_HITS) if draft["meal"]!="" else 0
   draft["quote"] = _number(source,"quote",0,1000)
   var last: String = String(source.get("last",""))
   draft["last"] = last if last in OUTCOMES else ""
 var saved_book: Variant = saved.get("book")
 var book: Dictionary = {}
 if saved_book is Dictionary:
  for id in STOCK:
   var entry: Variant = saved_book.get(id)
   if entry is Dictionary:
    var shape := _number(entry,"form",1,3)
    book[id] = {"id":id,"form":shape,"hits":_number(entry,"hits",[0,MIN_HITS,7,10][shape],MAX_HITS),
     "grade":_number(entry,"grade",0,4),"value":_number(entry,"value",0,1000),"giant":_known(entry,"giant",GIANTS)}
 var cap := _number(saved,"fps",60,120)
 farm.progress_data[SAVE_KEY] = {"draft":draft,"book":book,"fps":cap if cap in FPS_CAPS else 60}

func _known(data: Dictionary,key: String,catalog: Dictionary) -> String:
 var id := str(data.get(key,""))
 return id if catalog.has(id) else ""

func _number(data: Dictionary,key: String,fallback: int,limit: int) -> int:
 var raw: Variant = data.get(key)
 if (raw is int or raw is float) and is_finite(float(raw)):return clampi(int(raw),0,limit)
 return fallback

func story_available(farm: Node) -> bool:
 return farm.moon_story.stage(farm) == farm.moon_story.Stage.FORGE

func state(farm: Node) -> Dictionary:
 return farm.progress_data[SAVE_KEY]

func draft(farm: Node) -> Dictionary:
 return state(farm)["draft"]

func can_begin(farm: Node,id: String) -> bool:
 if not STOCK.has(id) or not draft(farm).is_empty():return false
 if id == STORY_BLANK:return story_available(farm)
 var stock: Dictionary = STOCK[id]
 return farm.coins >= int(stock["cost"]) and (stock["item"] == "" or int(farm.inventory.get(stock["item"],0)) > 0)

func begin(farm: Node,id: String) -> bool:
 if not can_begin(farm,id):return false
 var stock: Dictionary = STOCK[id]
 var old_inventory: Dictionary = farm.inventory.duplicate(true)
 var old_lots: Dictionary = farm.inventory_lots.duplicate(true)
 if stock["item"] != "" and farm.lots.take(stock["item"],1,1,"",false,true).is_empty():return false
 var cost: int = stock["cost"]
 var base: Vector3i = stock["base"]
 var data := state(farm)
 farm.coins -= cost
 data["draft"] = {"id":id,"heat":74,"strain":0,"hits":0,"quenches":QUENCHES,"sharp":base.x,"body":base.y,"tone":base.z,
  "giant":"","meal":"","meal_left":0,"quote":0,"last":""}
 if not farm.save_game():
  farm.coins += cost
  farm.inventory = old_inventory
  farm.inventory_lots = old_lots
  data["draft"] = {}
  return false
 farm.changed.emit()
 return true

func form(job: Dictionary) -> int:
 var hits: int = job["hits"]
 if hits >= 10:return 3
 if hits >= 7:return 2
 return 1 if hits >= MIN_HITS else 0

func title(job: Dictionary) -> String:
 var shape: int = job.get("form",form(job))
 var label: String = STOCK[job["id"]]["forms"][shape]
 var giant: String = job.get("giant","")
 if giant!="":label=String(GIANTS[giant]["prefix"])+" · "+label
 return "%s +%d"%[label,int(job["hits"])]

func tint(job: Dictionary) -> Color:
 var metal := Color(STOCK[job["id"]]["tint"])
 var giant: String = job.get("giant","")
 return metal if giant=="" else metal.lerp(Color(GIANTS[giant]["tint"]),.68)

func grade(job: Dictionary) -> int:
 var score := quality(job)
 if score >= 87:return 4
 if score >= 71:return 3
 if score >= 53:return 2
 return 1 if score >= 34 else 0

func quality(job: Dictionary) -> float:
 return .42 * int(job["sharp"]) + .30 * int(job["body"]) + .28 * int(job["tone"]) - maxf(0.,int(job["strain"])-62)*.32

func price(job: Dictionary) -> int:
 if job["id"] == STORY_BLANK:return 0
 if int(job["strain"]) >= 100:return 4
 return maxi(int(job.get("quote",0)),roundi((10. + quality(job)*.67 + int(job["hits"])*2.25)*(1.+grade(job)*.09)))

func finished(job: Dictionary) -> bool:
 return not job.is_empty() and int(job["hits"]) >= MIN_HITS and int(job["strain"]) < 100 and (job["id"] != STORY_BLANK or grade(job) >= 2)

func can_strike(job: Dictionary) -> bool:
 return not job.is_empty() and int(job["strain"])<100 and int(job["hits"])<MAX_HITS

func active_meal(job: Dictionary) -> Dictionary:
 return MEALS.get(job.get("meal",""),{}) if int(job.get("meal_left",0))>0 else {}

func odds(job: Dictionary) -> Dictionary:
 if not can_strike(job):return {}
 var heat: int = job["heat"]
 var hits: int = job["hits"]
 var ideal := heat>=60 and heat<=76
 var workable := heat>=49 and heat<=85
 var meal := active_meal(job)
 var unstable := 0 if ideal else (2 if workable else 8)
 var shatter := 0
 if hits>=3:
  shatter=clampi(1+roundi((hits-3)*(hits-2)/3.)+floori(maxi(0,int(job["strain"])-57)*.35)+unstable+int(meal.get("shatter",0)),0,65)
 var chip := mini(29,4+hits+unstable)
 var crit := mini(100-shatter-chip,(21 if ideal else (14 if workable else 7))+int(meal.get("crit",0)))
 var chart := {"steady":100-shatter-chip-crit,"crit":crit,"chip":chip,"shatter":shatter}
 # Any roll which would exceed the metal's strain limit counts toward the displayed break risk.
 for outcome in ["steady","crit","chip"]:
  if int(job["strain"])+_shock(job,outcome,meal)>=100:
   chart["shatter"]+=chart[outcome]
   chart[outcome]=0
 return chart

func _shock(job: Dictionary,outcome: String,meal: Dictionary) -> int:
 var heat: int = job["heat"]
 var base := 7 if heat>=60 and heat<=76 else (10 if heat>=49 and heat<=85 else 16)
 var shock := base+floori(int(job["hits"])*.56)+int(meal.get("shock",0))
 if outcome=="chip":shock+=6
 elif outcome=="crit":shock-=2
 return maxi(1,shock)

func choose_outcome(chart: Dictionary,roll: int) -> String:
 var cursor := roll
 for outcome in OUTCOMES:
  cursor-=int(chart[outcome])
  if cursor<=0:return outcome
 return "shatter"

func preview(job: Dictionary,outcome: String="steady") -> Dictionary:
 if not can_strike(job):return {}
 var next := job.duplicate()
 var heat: int = job["heat"]
 var meal := active_meal(job)
 next["hits"] = int(job["hits"])+1
 next["meal_left"] = maxi(0,int(job.get("meal_left",0))-1)
 next["heat"] = maxi(10,heat-(10 if outcome=="crit" else 8))
 next["strain"] = 100 if outcome=="shatter" else mini(100,int(job["strain"])+_shock(job,outcome,meal))
 next["last"] = "shatter" if next["strain"]>=100 else outcome
 if next["last"]=="shatter":return next
 var steady := heat>=60 and heat<=76
 var workable := heat>=49 and heat<=85
 var boost := Vector3i(8,6,6) if steady else (Vector3i(5,4,4) if workable else Vector3i(2,1,2))
 var bias: Vector3i = STOCK[job["id"]]["bias"]
 if workable:boost+=bias
 if outcome=="crit":boost=boost*2+Vector3i(2,1,2)
 elif outcome=="chip":boost=Vector3i(maxi(1,floori(boost.x/3.)),-2,maxi(1,floori(boost.z/3.)))
 var bonus: Vector3i = meal.get("boost",Vector3i.ZERO)
 boost+=bonus
 for index in STATS.size():
  var key: String=STATS[index]
  next[key]=clampi(int(job[key])+boost[index],0,100)
 var rise := 9 if outcome=="crit" else (1 if outcome=="chip" else 4)
 if job["id"]!=STORY_BLANK:next["quote"]=maxi(price(next),price(job)+rise)
 return next

func strike(farm: Node) -> bool:
 var job := draft(farm)
 var chart := odds(job)
 if chart.is_empty():return false
 var outcome := choose_outcome(chart,rng.randi_range(1,100))
 state(farm)["draft"]=preview(job,outcome)
 return true

func can_apply(job: Dictionary,kind: String) -> bool:
 if job.is_empty() or int(job["strain"])>=100:return false
 if kind=="giant":return job.get("giant","")==""
 return kind=="meal" and can_strike(job) and job.get("meal","")==""

func apply_supply(farm: Node,kind: String,id: String) -> bool:
 var job := draft(farm)
 if kind not in ["giant","meal"] or not can_apply(job,kind):return false
 var giant := kind=="giant"
 if not (GIANTS if giant else MEALS).has(id):return false
 var old_inventory: Dictionary = farm.inventory.duplicate(true)
 var old_lots: Dictionary = farm.inventory_lots.duplicate(true)
 if farm.lots.take(id,1,1,"giant" if giant else "",false,true).is_empty():return false
 var next := job.duplicate()
 next[kind]=id
 if giant:
  var bonus: Vector3i=GIANTS[id]["boost"]
  for i in STATS.size():
   var key: String=STATS[i]
   next[key]=mini(100,int(next[key])+bonus[i])
 else:next["meal_left"]=BUFF_HITS
 state(farm)["draft"]=next
 if not farm.save_game():
  farm.inventory=old_inventory
  farm.inventory_lots=old_lots
  state(farm)["draft"]=job
  return false
 farm.changed.emit()
 return true

func heat(farm: Node) -> bool:
 var job := draft(farm)
 if not can_heat(job):return false
 job["heat"] = mini(100,int(job["heat"])+24)
 return true

func can_heat(job: Dictionary) -> bool:
 return not job.is_empty() and int(job["strain"])<100 and int(job["heat"])<=76 and int(job["hits"])<MAX_HITS

func cool(farm: Node) -> bool:
 var job := draft(farm)
 if not can_cool(job):return false
 job["quenches"] = int(job["quenches"])-1
 job["heat"] = maxi(12,int(job["heat"])-18)
 job["strain"] = maxi(0,int(job["strain"])-26)
 return true

func can_cool(job: Dictionary) -> bool:
 return not job.is_empty() and int(job["strain"])>0 and int(job["strain"])<100 and int(job["heat"])>=45 and int(job["quenches"])>0

func settle(farm: Node,scrap: bool=false) -> bool:
 var job := draft(farm)
 if job.is_empty() or (not scrap and not finished(job)):return false
 var story: bool = job["id"] == STORY_BLANK
 if story and not story_available(farm):return false
 var data := state(farm)
 var old_book: Dictionary = data["book"].duplicate(true)
 var award := (0 if story else 4) if scrap else price(job)
 if not scrap:
  var existing: Dictionary = data["book"].get(job["id"],{})
  var result := {"id":job["id"],"form":form(job),"hits":job["hits"],"giant":job.get("giant",""),"grade":grade(job),"value":award}
  var prior_form: int = existing.get("form",-1)
  if result["form"]>prior_form or (result["form"]==prior_form and award>=int(existing.get("value",-1))):
   data["book"][job["id"]] = result
 data["draft"] = {}
 farm.coins += award
 # The story transition saves its sword result in the same snapshot as the chapter.
 var saved: bool = farm.moon_story.finish_route(farm,"forge") if story and not scrap else farm.save_game()
 if not saved:
  farm.coins -= award
  data["draft"] = job
  data["book"] = old_book
  return false
 if not (story and not scrap):farm.changed.emit()
 return true
