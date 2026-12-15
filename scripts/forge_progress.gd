extends RefCounted

const Guild := preload("res://scripts/forge_guild.gd")
const SAVE_KEY := "smithy"
const STORY_BLANK := "moon"
const FRENZY_SECONDS := 3.60
const FRENZY_MIN_SECONDS := 1.85
const FRENZY_CHANCE := 5
const FRENZY_COOLDOWN := 7
const FIRING_ZONE := Vector2(60.,78.)
const FIRING_HOLD := .42
const FORM_LEVELS := [3,7,10,20,25,35,50]
const QUENCH_WINDOW := Vector2(.42,1.29)
const QUENCH_ORDER := ["spring","balance","edge"]
const QUENCH_PROFILES := {
 "spring":{"label":"柔韧","band":Vector2(.42,.69),"color":"81b9af","relief":25,"brittle":-4,"shatter":-4,"shock":-3,"chip":-2,"boost":Vector3i(0,3,0),"hint":"降低下一锤碎裂和应力，额外增加韧性"},
 "balance":{"label":"均衡","band":Vector2(.69,1.02),"color":"9fbc76","relief":35,"brittle":-1,"shatter":-2,"shock":0,"chip":0,"boost":Vector3i(1,1,1),"hint":"卸去最多应力，三项属性均有小幅加成"},
 "edge":{"label":"硬锋","band":Vector2(1.02,1.29),"color":"d9a96d","relief":23,"brittle":4,"shatter":0,"shock":0,"chip":0,"crit":4,"boost":Vector3i(4,0,0),"hint":"锋利和暴击更高，脆化也会增加"},
}
const RISK_LEVELS := [Vector2(3,0),Vector2(7,2),Vector2(12,5),Vector2(18,10),Vector2(25,16),Vector2(35,23),Vector2(50,32),Vector2(75,44),Vector2(110,54)]
const THERMAL_LIMIT := 2.15
const COIN_LIMIT := 9007199254740991
const MUTATION_NAMES := ["","藤络","霜晶","蜜纹"]
const TEMPER_FINISHES := {
 "spring":{"name":"湖蓝回火纹","color":"679da8"},
 "balance":{"name":"虹砂水纹","color":"b48ab7"},
 "edge":{"name":"金棱淬色","color":"b68d58"}
}
const HIGH_FORMS := {
 "iron":["焰脊双锋","熔岩环刃","断火双极","炉心巨翼"],
 "wheat":["风芒双翎","麦冠环刃","金穗双极","万穗风翼"],
 "honey":["蜂巢王刃","蜜琥双环","蜜珀双极","金巢王座"],
 "fish":["涌潮双鳍","潮汐环刃","双鱼潮极","回海巨翼"],
 "carrot_rapier":["红芯双刺","缠根环剑","丹根连锋","赤萝天梭"],
 "cabbage_blade":["青脉双叶","裹叶环锋","冠心阔剑","卷叶巨翼"],
 "starberry_saber":["星莓叠弧","流萤环刃","双弦星芒","莓光长夜"],
 "mill_twin":["云麦并锋","粉月环剑","双梢破云","苍麦双冠"],
 "reed_spear":["谷浪双芒","风轮穗枪","谷潮连锋","长风冠枪"],
 "field_shield":["田纹环盾","麦垛护盾","金谷塔盾","四季护阵"],
 "mill_hammer":["磨坊双响","月轮砧锤","石磨回声","万谷雷锤"],
 "moon":["望月双锋","皎轮封印剑","双月封印剑","环月封印剑"],
 "pumpkin":["裂瓜斧锤","藤环堡锤","双瓜重锤","金田巨锤"],
 "tomato":["赤萼双弯","熟霞环刀","双果赤锋","霞冠巨刃"],
 "corn":["分穗三叉枪","金箍叉枪","双向谷枪","万穗长戟"],
 "strawberry":["双心莓匕","露籽环刃","双瓣莓锋","糖露巨翎"],
 "moonpumpkin":["双环月镰","星环收获镰","双首星镰","月轮巨镰"],
}
const MIN_HITS := 3

const GRADES := ["D","C","B","A","S"]
const STATS := ["sharp","body","tone"]
const BUFF_HITS := 3

const OUTCOMES := ["steady","crit","chip","shatter"]
const OUTCOME_NAMES := {"steady":"稳铸","crit":"暴击","chip":"损伤","shatter":"碎裂"}
const OUTCOME_COLORS := {"steady":"c5d3ae","crit":"fbd588","chip":"e6a476","shatter":"ff9688"}
const GIANTS := {
 "pumpkin":{"forms":["南瓜锤坯","金瓜钉锤","藤冠南瓜锤","丰年王锤"],"prefix":"瓜纹","tint":"e9a158","boost":Vector3i(0,10,7),"note":"韧性 +10、共鸣 +7","lore":"厚实的瓜棱环成锤头，果梗和细藤护住铜箍，异变后会长出一圈锤钉。"},
 "tomato":{"forms":["番茄刀坯","花萼短刀","赤藤弯刀","熟霞双萼刃"],"prefix":"赤玉","tint":"f0886b","boost":Vector3i(5,0,12),"note":"锋利 +5、共鸣 +12","lore":"透红弯刀沿着果皮弧线收锋，绿色花萼围住短柄。"},
 "corn":{"forms":["玉米枪坯","甜穗短枪","金穗长枪","千粒芒枪"],"prefix":"穗晶","tint":"f3d379","boost":Vector3i(10,0,6),"note":"锋利 +10、共鸣 +6","lore":"金色穗粒排列成枪头，草叶护住杆颈，异变时尖芒进一步伸展。"},
 "strawberry":{"forms":["莓心匕坯","莓花匕首","赤籽心刃","糖露双叶匕"],"prefix":"莓晶","tint":"eb8ea9","boost":Vector3i(0,6,12),"note":"韧性 +6、共鸣 +12","lore":"心形莓刃上点缀果籽，短柄以嫩叶护手，晶化时边缘像裹了糖霜。"},
 "moonpumpkin":{"forms":["月瓜镰坯","弯月果镰","星藤镰","月轮收获镰"],"prefix":"月瓜","tint":"c7b3f4","boost":Vector3i(3,0,16),"note":"锋利 +3、共鸣 +16","lore":"淡紫镰锋向内回弯，月瓜的细藤一路缠到柄尾。"},
}
const MEALS := {
 "pumpkin_soup":{"note":"每锤应力少增 4，基础碎裂率最多降低 6 个百分点","shock":-4,"shatter":-6},
 "pan_fish":{"note":"基础暴击率提高 12 个百分点","crit":12},
 "tomato_eggs":{"note":"每个未碎裂的落锤韧性额外 +4","boost":Vector3i(0,4,0)},
 "honey_milk":{"note":"每个未碎裂的落锤共鸣额外 +5","boost":Vector3i(0,0,5)},
}
const STOCK := {
 "iron":{"name":"山炉铁坯","cost":24,"item":"","element":"余烬","tint":"e49362","base":Vector3i(21,27,12),"bias":Vector3i(1,1,0),
  "forms":["山炉铁坯","炭枝短锋","炉鲸翘尾","火山鹿角"],"lore":"暗红脉纹从护手流向刃尖，金属边缘像将熄的炭。"},
 "wheat":{"name":"金麦风钢","cost":23,"item":"wheat","element":"穗风","tint":"e5c56c","base":Vector3i(25,19,21),"bias":Vector3i(2,0,1),
  "forms":["金麦风钢","飞穗细锋","麦芒双叉","金穗风帆"],"lore":"刃脊分出纤细麦芒，移动时会从薄翼边滑出金色气旋。"},
 "honey":{"name":"蜜珀合金","cost":26,"item":"honey","element":"琥珀","tint":"f0a14e","base":Vector3i(19,28,24),"bias":Vector3i(0,2,2),
  "forms":["蜜珀合金","凝蜜刃","琥珀菌伞","六棱蜂冠"],"lore":"六角琥珀里封着光点，晶棱在炉火下透出温润的蜜色。"},
 "fish":{"name":"溪鳞钢坯","cost":23,"item":"fish","element":"溪潮","tint":"66c1c8","base":Vector3i(23,21,26),"bias":Vector3i(1,0,2),
  "forms":["溪鳞钢坯","溪梭弯刃","青鲤钩锋","双鳍潮羽"],"lore":"像鱼尾的刃梢微微翘起，青光一层层沿着鳞纹退去。"},
 "carrot_rapier":{"name":"赤萝钢坯","cost":21,"item":"carrot","element":"暖土","tint":"ef8553","base":Vector3i(27,18,19),"bias":Vector3i(2,0,1),
  "forms":["赤萝钢坯","赤芯刺剑","萝缨长锋","丹根细剑"],"lore":"细红剑脊像切开的萝卜芯，弧形护手从嫩缨向柄尾合拢。"},
 "cabbage_blade":{"name":"青叶合钢","cost":24,"item":"cabbage","element":"青生","tint":"89b467","base":Vector3i(19,30,20),"bias":Vector3i(0,2,1),
  "forms":["青叶合钢","青脉叶剑","卷叶阔刃","翠心冠锋"],"lore":"层层卷叶包住铸坯，锤打后长出宽厚叶刃，保留一条发亮的叶脉。"},
 "starberry_saber":{"name":"星莓晶坯","cost":41,"item":"starberry","element":"星露","tint":"a980da","base":Vector3i(23,21,30),"bias":Vector3i(1,0,2),
  "forms":["星莓晶坯","星莓弧剑","暮露弯锋","流萤牙剑"],"lore":"莓晶在弯刃内侧聚成一弧紫光，熟透的星莓凝在柄首。"},
 "mill_twin":{"name":"石磨霜钢","cost":28,"item":"flour","element":"谷霜","tint":"e7dabc","base":Vector3i(23,26,20),"bias":Vector3i(1,1,1),
  "forms":["石磨霜钢","麦霜双叉剑","面穗并刃","云麦双尖"],"lore":"石磨细粉在钢里凝成乳白纹。坯首沿中缝分出同柄双锋，磨石环压住剑尾。"},
 "reed_spear":{"name":"穗杆枪坯","cost":25,"item":"corn","element":"风谷","tint":"d9c275","base":Vector3i(26,20,21),"bias":Vector3i(2,1,0),
  "forms":["穗杆枪坯","金穗长枪","披叶穗枪","三芒谷枪"],"lore":"木杆上绕一圈细藤，枪头沿谷穗的形状拉长，强化后长出侧芒。"},
 "field_shield":{"name":"青垛盾胚","cost":27,"item":"cabbage","element":"田守","tint":"83a87a","base":Vector3i(15,32,24),"bias":Vector3i(0,3,1),
  "forms":["青垛盾胚","田脊圆盾","叶沿护盾","垄纹金盾"],"lore":"盾沿层层叠合，背面有两条握带。铆钉沿田垄一样的轮廓排开。"},
 "mill_hammer":{"name":"磨石锤胚","cost":29,"item":"flour","element":"磨霜","tint":"c7ba9e","base":Vector3i(20,29,20),"bias":Vector3i(0,3,1),
  "forms":["磨石锤胚","双箍工锤","厚脊磨锤","石纹重锤"],"lore":"双面锤头压着石磨的细白纹，横向铁箍随强化逐渐加厚。"},
 STORY_BLANK:{"name":"守护者的封印坯","cost":0,"item":"","element":"月辉","tint":"a9dfed","base":Vector3i(23,24,27),"bias":Vector3i(1,1,2),
  "forms":["守护者的封印坯","月印短刃","月核封印剑","弦月封印剑"],"lore":"月辉会在剑尖汇合，亮起紫线时能沿着寄生连接切入月心。"}
}

var rng := RandomNumberGenerator.new()
var guild := Guild.new()

func setup(farm: Node) -> void:
 rng.randomize()
 var raw: Variant=farm.progress_data.get(SAVE_KEY)
 var saved: Dictionary=raw if raw is Dictionary else {}
 var saved_draft: Dictionary={}
 var source: Variant=saved.get("draft")
 if source is Dictionary:
  var id:=_known(source,"id",STOCK)
  if id!="" and (id!=STORY_BLANK or story_available(farm)):
   saved_draft=_new_job(id)
   for key in STATS+["heat","strain","brittle","soaks","mutation","meal_left","quench_left","rainbow_lock","quenches"]:
    var limit: int={"brittle":60,"soaks":5,"rainbow_lock":FRENZY_COOLDOWN,"mutation":3,"meal_left":BUFF_HITS,"quench_left":2}.get(key,100)
    saved_draft[key]=clampi(_number(source,key,saved_draft[key]),0,limit)
   saved_draft["hits"]=_number(source,"hits")
   saved_draft["begun"]=_number(source,"begun")
   saved_draft["giant"]=_known(source,"giant",GIANTS)
   saved_draft["meal"]=_known(source,"meal",MEALS)
   saved_draft["quench"]=_known(source,"quench",QUENCH_PROFILES)
   saved_draft["finish"]=_known(source,"finish",TEMPER_FINISHES)
   saved_draft["quench_checked"]=bool(source.get("quench_checked",false))
   if saved_draft["meal"]=="":saved_draft["meal_left"]=0
   var last: String=String(source.get("last",""))
   saved_draft["last"]=last if last in OUTCOMES else ""
 var saved_book: Variant=saved.get("book")
 var book: Dictionary={}
 if saved_book is Dictionary:
  for id in STOCK.keys()+GIANTS.keys():
   var entry: Variant=saved_book.get(id)
   if entry is Dictionary:
    var shape:=clampi(_number(entry,"form",1),0,FORM_LEVELS.size())
    var stock_id:=_known(entry,"id",STOCK)
    if stock_id=="":stock_id=id if STOCK.has(id) else "iron"
    var fallback_hits: int=FORM_LEVELS[shape-1] if shape>0 else 0
    var record: Dictionary={"id":stock_id,"hits":_number(entry,"hits",fallback_hits),
     "grade":clampi(_number(entry,"grade"),0,4),"value":mini(_number(entry,"value"),Guild.MAX_ESTIMATE),
     "giant":id if GIANTS.has(id) else _known(entry,"giant",GIANTS),"mutation":clampi(_number(entry,"mutation"),0,3),"finish":_known(entry,"finish",TEMPER_FINISHES)}
    record["form"]=form(record)
    var family_id:=family(record)
    if not book.has(family_id) or int(record["value"])>int(book[family_id]["value"]):book[family_id]=record
 farm.progress_data[SAVE_KEY]={"draft":saved_draft,"book":book}
 guild.setup(farm)

func _known(data: Dictionary,key: String,catalog: Dictionary) -> String:
 var id:=str(data.get(key,""))
 return id if catalog.has(id) else ""

func _number(data: Dictionary,key: String,fallback: int=0) -> int:
 var raw: Variant=data.get(key)
 if raw is int:return maxi(0,raw)
 if raw is float and is_finite(raw):return maxi(0,int(minf(raw,9.0e18)))
 return fallback

func _new_job(id: String) -> Dictionary:
 var base: Vector3i=STOCK[id]["base"]
 return {"id":id,"heat":74,"strain":0,"brittle":0,"soaks":0,"hits":0,"sharp":base.x,"body":base.y,"tone":base.z,
  "giant":"","meal":"","meal_left":0,"quench":"","quench_left":0,"last":"","rainbow_lock":0,"frenzy":0.,"mutation":0,
  "quenches":0,"finish":"","quench_checked":false,"begun":0}

func story_available(farm: Node) -> bool:
 return farm.moon_story.stage(farm)==farm.moon_story.Stage.FORGE

func state(farm: Node) -> Dictionary:
 return farm.progress_data[SAVE_KEY]

func draft(farm: Node) -> Dictionary:
 return state(farm)["draft"]

func can_begin(farm: Node,id: String) -> bool:
 if not STOCK.has(id) or not draft(farm).is_empty():return false
 if id==STORY_BLANK:return story_available(farm)
 var stock: Dictionary=STOCK[id]
 return farm.coins>=int(stock["cost"]) and (stock["item"]=="" or int(farm.inventory.get(stock["item"],0))>0)

func begin(farm: Node,id: String) -> bool:
 if not can_begin(farm,id):return false
 var stock: Dictionary=STOCK[id]
 var old_inventory: Dictionary=farm.inventory.duplicate(true)
 var old_lots: Dictionary=farm.inventory_lots.duplicate(true)
 if stock["item"]!="" and farm.lots.take(stock["item"],1,1,"",false,true).is_empty():return false
 var cost: int=stock["cost"]
 var data:=state(farm)
 farm.coins-=cost
 data["draft"]=_new_job(id)
 data["draft"]["begun"]=int(Time.get_unix_time_from_system()*1000.)
 if not farm.save_game():
  farm.coins+=cost
  farm.inventory=old_inventory
  farm.inventory_lots=old_lots
  data["draft"]={}
  return false
 farm.changed.emit()
 return true

func form(job: Dictionary) -> int:
 var hits: int=job["hits"]
 var tier:=0
 for edge in FORM_LEVELS:
  if hits<edge:break
  tier+=1
 return tier

func mutations(job: Dictionary) -> int:
 var tier:=mini(3,form(job))
 @warning_ignore("integer_division")
 return tier+maxi(0,int(job["hits"])-10)/5

func next_morph(job: Dictionary) -> int:
 var hits: int=job["hits"]
 if hits<3:return 3
 if hits<7:return 7
 if hits<10:return 10
 return hits+5-(hits-10)%5

func family(job: Dictionary) -> String:
 var fruit: String=job.get("giant","")
 return fruit if fruit!="" and job["id"]!=STORY_BLANK else job["id"]

func weapon_kind(job: Dictionary) -> String:
 match family(job):
  "corn","reed_spear":return "spear"
  "field_shield":return "shield"
  "pumpkin","mill_hammer":return "hammer"
  _:return "sword"

func appraisal(job: Dictionary) -> Dictionary:
 return {"name":title(job),"kind":weapon_kind(job),"family":family(job),"hits":job["hits"],"grade":grade(job),"value":price(job),
  "begun":job.get("begun",0),"quenches":job.get("quenches",0)}

func title(job: Dictionary) -> String:
 var shape: int=job.get("form",form(job))
 var line: String=family(job)
 var names: Array=GIANTS[line]["forms"] if GIANTS.has(line) else STOCK[line]["forms"]
 var name_copy: String=names[shape] if shape<4 else HIGH_FORMS[line][shape-4]
 var style: int=job.get("mutation",0)
 var adornment: String=MUTATION_NAMES[style]+" · " if style>0 else ""
 var finish: Dictionary=TEMPER_FINISHES.get(job.get("finish",""),{})
 if not finish.is_empty():adornment+=finish["name"]+" · "
 return "%s%s +%d"%[adornment,name_copy,int(job["hits"])]

func tint(job: Dictionary) -> Color:
 var metal:=Color(STOCK[job["id"]]["tint"])
 var fruit: String=job.get("giant","")
 return metal if fruit=="" else metal.lerp(Color(GIANTS[fruit]["tint"]),.80)

func grade(job: Dictionary) -> int:
 var score:=quality(job)
 if score>=87:return 4
 if score>=71:return 3
 if score>=53:return 2
 return 1 if score>=34 else 0

func quality(job: Dictionary) -> float:
 return .42*int(job["sharp"])+.30*int(job["body"])+.28*int(job["tone"])-maxf(0.,int(job["strain"])-62)*.32

func multiplier(job: Dictionary) -> float:
 return 1.+.36*(1.-exp(-float(mutations(job))/5.))

func price(job: Dictionary) -> int:
 if job["id"]==STORY_BLANK:return 0
 if int(job["strain"])>=100:return 4
 var refinement:=67.*(1.-exp(-float(job["hits"])/18.))
 var finish:=8. if TEMPER_FINISHES.has(job.get("finish","")) else 0.
 var base:=9.+clampf(quality(job),0.,100.)*.60+float(grade(job))*7.+refinement+finish
 return mini(Guild.MAX_ESTIMATE,roundi(base*multiplier(job)))

func finished(job: Dictionary) -> bool:
 return can_strike(job) and int(job["hits"])>=MIN_HITS and (job["id"]!=STORY_BLANK or grade(job)>=2)

func can_strike(job: Dictionary) -> bool:
 return not job.is_empty() and int(job["strain"])<100

func is_frenzy(job: Dictionary) -> bool:
 return float(job.get("frenzy",0.))>0.

func active_meal(job: Dictionary) -> Dictionary:
 return MEALS.get(job.get("meal",""),{}) if int(job.get("meal_left",0))>0 else {}

func active_quench(job: Dictionary) -> Dictionary:
 return QUENCH_PROFILES.get(job.get("quench",""),{}) if int(job.get("quench_left",0))>0 else {}

func level_risk(level: int) -> int:
 if level<=3:return 0
 for i in range(1,RISK_LEVELS.size()):
  var upper: Vector2=RISK_LEVELS[i]
  if level>upper.x:continue
  var lower: Vector2=RISK_LEVELS[i-1]
  return roundi(lerpf(lower.y,upper.y,inverse_lerp(lower.x,upper.x,float(level))))
 return roundi(54.+13.*(1.-exp(-(float(level)-110.)/75.)))

func odds(job: Dictionary) -> Dictionary:
 if not can_strike(job):return {}
 var meal:=active_meal(job)
 var treatment:=active_quench(job)
 var focus_bonus:=int(meal.get("crit",0))+int(treatment.get("crit",0))
 var rainbow:=is_frenzy(job)
 var heat: int=job["heat"]
 var hits: int=job["hits"]
 var ideal:=heat>=60 and heat<=78
 var workable:=heat>=48 and heat<=87
 var unstable:=0 if ideal else (2 if workable else (11 if heat<35 else 7))
 var shatter:=0
 if hits>=3 and not rainbow:
  shatter=clampi(level_risk(hits)+floori(maxi(0,int(job["strain"])-61)*.29)+unstable+
   roundi(int(job["brittle"])*.24)+int(meal.get("shatter",0))+int(treatment.get("shatter",0)),0,83)
 var chip:=clampi(4+mini(12,hits)+unstable+int(treatment.get("chip",0)),0,25)
 chip=mini(100-shatter,chip)
 var crit:=mini(100-shatter-chip,(16 if ideal else (10 if workable else 5))+focus_bonus+(17 if rainbow else 0))
 var chart:={"steady":100-shatter-chip-crit,"crit":crit,"chip":chip,"shatter":shatter}
 # The same roll shown on the board includes outcomes that would exhaust the metal.
 for outcome in ["steady","crit","chip"]:
  if not rainbow and int(job["strain"])+_shock(job,outcome,meal)>=100:
   chart["shatter"]+=chart[outcome]
   chart[outcome]=0
 return chart

func _shock(job: Dictionary,outcome: String,meal: Dictionary) -> int:
 var heat: int=job["heat"]
 var base:=5 if heat>=60 and heat<=78 else (8 if heat>=48 and heat<=87 else 13)
 var shock:=base+mini(17,floori(log(1.+float(job["hits"]))*3.3))+floori(int(job["brittle"])*.10)+int(meal.get("shock",0))+int(active_quench(job).get("shock",0))
 if outcome=="chip":shock+=6
 elif outcome=="crit":shock-=2
 return maxi(1,shock)

func choose_outcome(chart: Dictionary,roll: int) -> String:
 var cursor:=roll
 for outcome in OUTCOMES:
  cursor-=int(chart[outcome])
  if cursor<=0:return outcome
 return "shatter"

func preview(job: Dictionary,outcome: String="steady",variant_roll: int=0) -> Dictionary:
 if not can_strike(job):return {}
 var next:=job.duplicate()
 var fast:=is_frenzy(job)
 var heat: int=job["heat"]
 var meal:=active_meal(job)
 var treatment:=active_quench(job)
 next["hits"]=int(job["hits"])+1
 next["soaks"]=0
 next["meal_left"]=maxi(0,int(job.get("meal_left",0))-1)
 next["quench_left"]=maxi(0,int(job.get("quench_left",0))-1)
 next["heat"]=maxi(9,heat-(5 if fast else (10 if outcome=="crit" else 8)))
 var shock:=_shock(job,outcome,meal)
 # An accepted rainbow strike freezes fatigue, even at 99. The next normal roll is still risky.
 if fast:shock=0
 next["strain"]=100 if outcome=="shatter" else mini(100,int(job["strain"])+shock)
 next["last"]="shatter" if next["strain"]>=100 else outcome
 if next["last"]=="shatter":
  next["frenzy"]=0.
  return next
 if not fast:next["rainbow_lock"]=maxi(0,int(job.get("rainbow_lock",0))-1)
 if mutations(next)>mutations(job):
  var before: int=job["mutation"]
  next["mutation"]=1+variant_roll%3 if before==0 else 1+(before+variant_roll%2)%3
 var optimal:=heat>=60 and heat<=78
 var usable:=heat>=48 and heat<=87
 var boost:=Vector3i(8,6,6) if optimal else (Vector3i(5,4,4) if usable else Vector3i(2,1,2))
 var bias: Vector3i=STOCK[job["id"]]["bias"]
 if usable:boost+=bias
 if outcome=="crit":boost=boost*2+Vector3i(2,1,2)
 elif outcome=="chip":boost=Vector3i(maxi(1,floori(boost.x/3.)),-2,maxi(1,floori(boost.z/3.)))
 var bonus: Vector3i=meal.get("boost",Vector3i.ZERO)
 boost+=bonus+Vector3i(treatment.get("boost",Vector3i.ZERO))
 for i in STATS.size():
  var key: String=STATS[i]
  next[key]=clampi(int(job[key])+boost[i],0,100)
 return next

func strike(farm: Node) -> bool:
 var job:=draft(farm)
 var chart:=odds(job)
 if chart.is_empty():return false
 var outcome:=choose_outcome(chart,rng.randi_range(1,100))
 var roll:=rng.randi_range(0,179) if int(job["hits"])+1==next_morph(job) else 0
 var next:=preview(job,outcome,roll)
 if next["last"] in ["steady","crit"] and int(next["hits"])>=3 and not is_frenzy(job) and int(next["rainbow_lock"])==0:
  if rng.randi_range(1,100)<=FRENZY_CHANCE:
   next["frenzy"]=rng.randf_range(FRENZY_MIN_SECONDS,FRENZY_SECONDS)
   next["frenzy_total"]=next["frenzy"]
   next["rainbow_lock"]=FRENZY_COOLDOWN
 state(farm)["draft"]=next
 return true

func can_apply(job: Dictionary,kind: String) -> bool:
 if not can_strike(job):return false
 if kind=="giant":return job.get("giant","")==""
 return kind=="meal" and job.get("meal","")==""

func apply_supply(farm: Node,kind: String,id: String) -> bool:
 var job:=draft(farm)
 if not can_apply(job,kind):return false
 var giant:=kind=="giant"
 if not (GIANTS if giant else MEALS).has(id):return false
 var old_inventory: Dictionary=farm.inventory.duplicate(true)
 var old_lots: Dictionary=farm.inventory_lots.duplicate(true)
 if farm.lots.take(id,1,1,"giant" if giant else "",false,true).is_empty():return false
 var next:=job.duplicate()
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

func can_treat(job: Dictionary,mode: String) -> bool:
 if not can_strike(job) or is_frenzy(job):return false
 if mode=="heat":return true
 return mode=="quench" and int(job["heat"])>=38 and int(job["strain"])>0

func start_firing(job: Dictionary) -> Dictionary:
 return {"faces":Vector2.ONE*float(job["heat"]),"pressure":.0,"exposed":0,"hold":.0,"peak":float(job["heat"])}

func stoke(farm: Node) -> bool:
 if draft(farm).get("id")==STORY_BLANK:return true
 var stocks: Dictionary=farm.construction.data()["materials"]
 if int(stocks["wood"])<1:return false
 stocks["wood"]-=1
 if farm.save_game():return true
 stocks["wood"]+=1
 return false

func fan_fire(firing: Dictionary,pump: bool,delta: float) -> void:
 var pressure:=lerpf(float(firing["pressure"]),1. if pump else 0.,1.-exp(-delta*(8. if pump else 4.9)))
 firing["pressure"]=pressure
 var faces: Vector2=firing["faces"]
 var exposed: int=firing["exposed"]
 var sheltered:=1-exposed
 var exchange:=(faces[exposed]-faces[sheltered])*1.30
 var transfer:=clampf(delta,0.,.08)
 faces[exposed]=clampf(faces[exposed]+(pressure*48.-(faces[exposed]-22.)*.28-exchange)*transfer,22.,100.)
 faces[sheltered]=clampf(faces[sheltered]+(pressure*15.-(faces[sheltered]-22.)*.24+exchange)*transfer,22.,100.)
 firing["faces"]=faces
 firing["peak"]=maxf(float(firing["peak"]),maxf(faces.x,faces.y))
 var together:=minf(faces.x,faces.y)>=FIRING_ZONE.x and maxf(faces.x,faces.y)<=FIRING_ZONE.y
 firing["hold"]=minf(FIRING_HOLD,float(firing["hold"])+transfer) if together else 0.

func finish_firing(job: Dictionary,firing: Dictionary) -> Dictionary:
 var next:=job.duplicate()
 var faces: Vector2=firing["faces"]
 var mean:=roundi((faces.x+faces.y)*.5)
 var new_peak:=maxf(0.,float(firing["peak"])-maxf(84.,float(job["heat"])))
 var scorched:=roundi(new_peak*.65+maxi(0,mean-84)*.31)
 var even: bool=float(firing["hold"])>=FIRING_HOLD
 var uneven:=absf(faces.x-faces.y)>15.
 next["heat"]=mean
 next["brittle"]=clampi(int(job["brittle"])+scorched+(3 if uneven else 0)-(5 if even else 0),0,60)
 next["strain"]=mini(99,int(job["strain"])+maxi(0,mean-86))
 var timing:="均热" if even else ("火势过旺" if mean>78 or scorched>0 else ("受热不匀" if uneven else ("火候偏低" if mean<60 else "火候合适")))
 return {"job":next,"timing":timing,"good":even}

func quench(job: Dictionary,elapsed: float) -> Dictionary:
 var profile: Dictionary={}
 var timing:="early" if elapsed<QUENCH_WINDOW.x else "late"
 for id in QUENCH_ORDER:
  var item: Dictionary=QUENCH_PROFILES[id]
  if elapsed>=item.band.x and elapsed<=item.band.y:
   profile=item
   timing=id
   break
 var next:=job.duplicate()
 next["heat"]=maxi(9,int(job["heat"])-roundi(34.*elapsed))
 var relief:=int(profile.get("relief",5 if timing=="early" else 15))
 next["strain"]=maxi(0,int(job["strain"])-maxi(2,relief-int(job["soaks"])*10))
 next["soaks"]=mini(5,int(job["soaks"])+1)
 next["brittle"]=clampi(int(job["brittle"])+int(profile.get("brittle",0 if timing=="early" else 12)),0,60)
 next["quench"]=timing if not profile.is_empty() else ""
 next["quench_left"]=2 if not profile.is_empty() else 0
 return {"job":next,"timing":timing,"good":not profile.is_empty()}

func resolve_quench(job: Dictionary,elapsed: float) -> Dictionary:
 var attempt:=quench(job,elapsed)
 if not attempt["good"]:return attempt
 var next: Dictionary=attempt["job"]
 next["quenches"]=mini(100,int(job.get("quenches",0))+1)
 if not bool(job.get("quench_checked",false)) and int(job["heat"])>=56 and int(job["hits"])>=3:
  next["quench_checked"]=true
  if rng.randi_range(1,100)<=24:next["finish"]=attempt["timing"]
 return attempt

func settle(farm: Node,scrap: bool=false,destination: String="sell",reserve: int=105) -> bool:
 var job:=draft(farm)
 if job.is_empty() or (not scrap and not finished(job)):return false
 var story: bool=job["id"]==STORY_BLANK
 if story and not story_available(farm):return false
 if (story or scrap) and destination!="sell":return false
 var data:=state(farm)
 var old_book: Dictionary=data["book"].duplicate(true)
 var award: int=(0 if story else 4) if scrap else price(job)
 var old_guild: Dictionary={}
 if not story and not scrap:
  old_guild=guild.data(farm).duplicate(true)
  var transfer:=guild.receive(farm,appraisal(job),destination,reserve)
  if transfer.is_empty():return false
  award=transfer["coins"]
 if not scrap:
  var id: String=family(job)
  var existing: Dictionary=data["book"].get(id,{})
  var value:=price(job)
  var record:={"id":job["id"],"form":form(job),"hits":job["hits"],"giant":job["giant"],"mutation":job["mutation"],"grade":grade(job),"value":value,"finish":job.get("finish","")}
  if story or record["hits"]>int(existing.get("hits",-1)) or value>int(existing.get("value",-1)):
   data["book"][id]=record
 data["draft"]={}
 farm.coins+=award
 var saved: bool=farm.moon_story.finish_route(farm,"forge") if story and not scrap else farm.save_game()
 if not saved:
  farm.coins-=award
  data["draft"]=job
  data["book"]=old_book
  if not old_guild.is_empty():farm.progress_data[Guild.SAVE_KEY]=old_guild
  return false
 if not (story and not scrap):farm.changed.emit()
 return true
