extends RefCounted

const Guild := preload("res://scripts/forge_guild.gd")
const Armory := preload("res://scripts/forge_owned.gd")
const SAVE_KEY := "smithy"
const FORMAL_SERIES := ["iron","carrot_rapier","ember_pepper_blade","pumpkin_blade","milk_tea_blade","egg_blade","wool_blade","milk_blade","world_tree_blade","streamfish_blade"]
const GUILD_STOCK := ["reed_spear","field_shield","mill_hammer"]
const INDEPENDENT := ["world_tree_blade","streamfish_blade"]
const FORMAL_LEVELS := [3,6,9,12,15,18,21,24,27,30]
const FRENZY_SECONDS := 3.60
const FRENZY_MIN_SECONDS := 1.85
const FRENZY_CHANCE := 5
const FRENZY_COOLDOWN := 7
const FORM_LEVELS := [3,7,10,20,25,35,50]
# Visual progression is independent of the legacy form IDs, prices and rolls.
const SWORD_EVOLUTION_STEP := 3
const SWORD_EVOLUTION_MAX := 30
const IRON_MAX := 9
const IRON_VISUAL_LEVELS := [3,6]
const CARROT_BRANCH_LEVEL := 9
const PEPPER_BRANCH_LEVEL := 9
const PUMPKIN_BRANCH_LEVEL := 9
const MILK_TEA_BRANCH_LEVEL := 9
const EGG_BRANCH_LEVEL := 9
const MILK_BRANCH_LEVEL := 9
const STREAMFISH_TITLES := ["银溪小鱼","跃浪虹鳟","赤鳍噬鱼","幽灯鮟鱇","多瞳异鱼","紫须渊口","渊瞳之握","深湾章灵","闭翼渊像","巡渊翼尊","金环深渊主"]
const WORLD_TREE_TITLES := ["琥珀种心","破壳初芽","双叶新生","叶脉成刃","藤心盘绕","木芽藏脉","池中幼树","盘根云冠","双冠孕种","流金果树","世界之树"]
const WOOL_BRANCH_LEVEL := 9

static func sword_evolution(hits: int) -> int:
 @warning_ignore("integer_division")
 return clampi(hits,0,SWORD_EVOLUTION_MAX)/SWORD_EVOLUTION_STEP

static func base_iron_stage(hits: int) -> int:
 return mini(IRON_VISUAL_LEVELS.size(),sword_evolution(hits))

static func carrot_stage(hits: int) -> int:
 if hits<CARROT_BRANCH_LEVEL:return -1
 return sword_evolution(hits)-sword_evolution(CARROT_BRANCH_LEVEL)

static func pepper_stage(hits: int) -> int:
 if hits<PEPPER_BRANCH_LEVEL:return -1
 return sword_evolution(hits)-sword_evolution(PEPPER_BRANCH_LEVEL)

static func pumpkin_stage(hits: int) -> int:
 if hits<PUMPKIN_BRANCH_LEVEL:return -1
 return sword_evolution(hits)-sword_evolution(PUMPKIN_BRANCH_LEVEL)

static func milk_tea_stage(hits: int) -> int:
 if hits<MILK_TEA_BRANCH_LEVEL:return -1
 return sword_evolution(hits)-sword_evolution(MILK_TEA_BRANCH_LEVEL)

static func egg_stage(hits: int) -> int:
 if hits<EGG_BRANCH_LEVEL:return -1
 return sword_evolution(hits)-sword_evolution(EGG_BRANCH_LEVEL)

static func milk_stage(hits: int) -> int:
 if hits<MILK_BRANCH_LEVEL:return -1
 return sword_evolution(hits)-sword_evolution(MILK_BRANCH_LEVEL)

static func wool_stage(hits: int) -> int:
 if hits<WOOL_BRANCH_LEVEL:return -1
 return sword_evolution(hits)-sword_evolution(WOOL_BRANCH_LEVEL)

static func next_sword_evolution(hits: int) -> int:
 if hits>=SWORD_EVOLUTION_MAX:return -1
 return (sword_evolution(hits)+1)*SWORD_EVOLUTION_STEP

const COIN_LIMIT := 9007199254740991
const HIGH_FORMS := {
 "iron":["焰脊双锋","熔岩环刃","断火双极","炉心巨翼"],
 "wheat":["风芒双翎","麦冠环刃","金穗双极","万穗风翼"],
 "honey":["蜂巢王刃","蜜琥双环","蜜珀双极","金巢王座"],
 "fish":["涌潮双鳍","潮汐环刃","双鱼潮极","回海巨翼"],
 "carrot_rapier":["红芯双刺","缠根环剑","丹根连锋","赤萝天梭"],
 "ember_pepper_blade":["熔晶双萼","椒牙幻焰","炽翼龙锋","赤阳椒冠"],
 "cabbage_blade":["青脉双叶","裹叶环锋","冠心阔剑","卷叶巨翼"],
 "pumpkin_blade":["南瓜幽灵","女巫瓜塔","幽灯钟楼","万灯瓜堡"],
 "milk_tea_blade":["奶茶旋风","琥珀珠涡","三珠天轨","奶茶黑洞"],
 "egg_blade":["日轮蛋华","星裂蛋旋","壳中山河","一卵星河"],
 "milk_blade":["乳海孕星","三曜天轨","紫乳星涡","乳源银河"],
 "streamfish_blade":["深湾章灵","闭翼渊像","巡渊翼尊","金环深渊主"],
 "world_tree_blade":["盘根云冠","双冠孕种","流金果树","世界之树"],
 "wool_blade":["卷具绒风","卷仓绒浪","卷毯牧境","吞星绒羊"],
 "starberry_saber":["星莓叠弧","流萤环刃","双弦星芒","莓光长夜"],
 "mill_twin":["云麦并锋","粉月环剑","双梢破云","苍麦双冠"],
 "reed_spear":["谷浪双芒","风轮穗枪","谷潮连锋","长风冠枪"],
 "field_shield":["田纹环盾","麦垛护盾","金谷塔盾","四季护阵"],
 "mill_hammer":["磨坊双响","月轮砧锤","石磨回声","万谷雷锤"],
 "pumpkin":["裂瓜斧锤","藤环堡锤","双瓜重锤","金田巨锤"],
 "tomato":["赤萼双弯","熟霞环刀","双果赤锋","霞冠巨刃"],
 "corn":["分穗三叉枪","金箍叉枪","双向谷枪","万穗长戟"],
 "strawberry":["双心莓匕","露籽环刃","双瓣莓锋","糖露巨翎"],
 "moonpumpkin":["双环月镰","星环收获镰","双首星镰","月轮巨镰"],
}

const PHASES := ["cold","heated","forge","finishing","final_heated","finished"]

const OUTCOMES := ["crit","steady","chip","shatter"]
const OUTCOME_NAMES := {"steady":"成功","crit":"大成功","chip":"保持","shatter":"碎裂"}
const OUTCOME_COLORS := {"steady":"c5d3ae","crit":"fbd588","chip":"e6a476","shatter":"ff9688"}
const GIANTS := {
 "pumpkin":{"forms":["南瓜锤坯","金瓜钉锤","藤冠南瓜锤","丰年王锤"],"prefix":"瓜纹","tint":"e9a158","lore":"厚实的瓜棱环成锤头，果梗和细藤护住铜箍，强化后会长出一圈锤钉。"},
 "tomato":{"forms":["番茄刀坯","花萼短刀","赤藤弯刀","熟霞双萼刃"],"prefix":"赤玉","tint":"f0886b","lore":"透红弯刀沿着果皮弧线收锋，绿色花萼围住短柄。"},
 "corn":{"forms":["玉米枪坯","甜穗短枪","金穗长枪","千粒芒枪"],"prefix":"穗晶","tint":"f3d379","lore":"金色穗粒排列成枪头，草叶护住杆颈，强化时尖芒进一步伸展。"},
 "strawberry":{"forms":["莓心匕坯","莓花匕首","赤籽心刃","糖露双叶匕"],"prefix":"莓晶","tint":"eb8ea9","lore":"心形莓刃上点缀果籽，短柄以嫩叶护手，晶化时边缘像裹了糖霜。"},
 "moonpumpkin":{"forms":["月瓜镰坯","弯月果镰","星藤镰","月轮收获镰"],"prefix":"月瓜","tint":"c7b3f4","lore":"淡紫镰锋向内回弯，月瓜的细藤一路缠到柄尾。"},
}
const STOCK := {
 "iron":{"name":"山炉铁坯","cost":24,"item":"","element":"余烬","tint":"e49362",
  "forms":["山炉铁坯","炭枝短锋","炉鲸翘尾","火山鹿角"],"lore":"暗红脉纹从护手流向刃尖，金属边缘像将熄的炭。"},
 "wheat":{"name":"金麦风钢","cost":23,"item":"wheat","element":"穗风","tint":"e5c56c",
  "forms":["金麦风钢","飞穗细锋","麦芒双叉","金穗风帆"],"lore":"刃脊分出纤细麦芒，移动时会从薄翼边滑出金色气旋。"},
 "honey":{"name":"蜜珀合金","cost":26,"item":"honey","element":"琥珀","tint":"f0a14e",
  "forms":["蜜珀合金","凝蜜刃","琥珀菌伞","六棱蜂冠"],"lore":"六角琥珀里封着光点，晶棱在炉火下透出温润的蜜色。"},
 "fish":{"name":"溪鳞钢坯","cost":23,"item":"fish","element":"溪潮","tint":"66c1c8",
  "forms":["溪鳞钢坯","溪梭弯刃","青鲤钩锋","双鳍潮羽"],"lore":"像鱼尾的刃梢微微翘起，青光一层层沿着鳞纹退去。"},
 "carrot_rapier":{"name":"赤萝钢坯","cost":21,"item":"carrot","element":"暖土","tint":"ef8553",
  "forms":["赤萝钢坯","赤芯刺剑","萝缨长锋","丹根细剑"],"lore":"一把 +9 基础剑与一根胡萝卜转铸成赤萝直根；螺旋梯田最终长成赤萝星球。"},
 "ember_pepper_blade":{"name":"炽焰椒钢坯","cost":26,"item":"ember_pepper","element":"椒火","tint":"c75532",
  "forms":["炽焰椒钢坯","炽椒单槽坯","炽椒青纹坯","炽椒焰坯"],"lore":"一把 +9 基础剑与一枚炽焰椒转铸成赤椒初形；熔纹渐深，终阶化为环抱赤阳的双翼巨龙。"},
 "pumpkin_blade":{"name":"幽灯南瓜钢坯","cost":25,"item":"pumpkin","element":"幽灯","tint":"db7b32",
  "forms":["幽灯南瓜钢坯","南瓜单槽坯","南瓜青纹坯","初熟南瓜"],"lore":"一把 +9 基础剑与一个南瓜转铸成初熟南瓜；灯火与幽灵最终筑成永夜万圣城。"},
 "milk_tea_blade":{"name":"树生奶茶钢坯","cost":25,"item":"milk_tea_tree","element":"茶韵","tint":"ce8e4b",
  "forms":["奶茶钢坯","奶茶单槽坯","奶茶青纹坯","树生奶茶"],"lore":"一把 +9 基础剑与一杯树生奶茶转铸成奶茶剑；珍珠卷入旋涡，终阶凝成奶茶黑洞。"},
 "egg_blade":{"name":"鸡蛋钢坯","cost":25,"item":"egg","element":"卵光","tint":"dca659",
  "forms":["鸡蛋钢坯","鸡蛋单槽坯","鸡蛋青纹坯","斑点鲜蛋"],"lore":"一把 +9 基础剑与一枚鸡蛋转铸成斑点鲜蛋；蛋壳逐渐裂开，终阶可见一卵星河。"},
 "milk_blade":{"name":"牧场牛奶钢坯","cost":25,"item":"milk","element":"星乳","tint":"e5cca2",
  "forms":["牧场牛奶钢坯","牛奶单槽坯","牛奶青纹坯","牧场鲜奶"],"lore":"一把 +9 基础剑与一份牛奶转铸成牧场鲜奶；倾乳成刃，螺旋奶浪终成银河。"},
 "streamfish_blade":{"name":"溪鱼灵胚","cost":25,"item":"fish","element":"渊潮","tint":"629aba",
  "forms":["银溪小鱼","跃浪虹鳟","赤鳍噬鱼","幽灯鮟鱇"],"lore":"从一尾溪鱼直接开锻，不需钢坯。入渊后点亮鮟鱇灯、长出异瞳和触须，终阶展开双翼与金色符阵。"},
 "world_tree_blade":{"name":"世界树种心","cost":25,"item":"","seeds":1,"element":"生息","tint":"82b84a",
  "forms":["琥珀种心","破壳初芽","双叶新生","叶脉成刃"],"lore":"用一颗种子唤醒种心。由种子萌发，最终长成金果满枝的世界之树；自 +0 起即为独立系列。"},
 "wool_blade":{"name":"羊毛钢坯","cost":25,"item":"wool","element":"绒灵","tint":"cf9b87",
  "forms":["羊毛钢坯","羊毛单槽坯","羊毛青纹坯","束绒原毛"],"lore":"一把 +9 基础剑与一份羊毛转铸成束绒原毛；绒灵卷起牧场，终阶化为吞星绒羊。"},
 "cabbage_blade":{"name":"青叶合钢","cost":24,"item":"cabbage","element":"青生","tint":"89b467",
  "forms":["青叶合钢","青脉叶剑","卷叶阔刃","翠心冠锋"],"lore":"层层卷叶包住铸坯，锤打后长出宽厚叶刃，保留一条发亮的叶脉。"},
 "starberry_saber":{"name":"星莓晶坯","cost":41,"item":"starberry","element":"星露","tint":"a980da",
  "forms":["星莓晶坯","星莓弧剑","暮露弯锋","流萤牙剑"],"lore":"莓晶在弯刃内侧聚成一弧紫光，熟透的星莓凝在柄首。"},
 "mill_twin":{"name":"石磨霜钢","cost":28,"item":"flour","element":"谷霜","tint":"e7dabc",
  "forms":["石磨霜钢","麦霜双叉剑","面穗并刃","云麦双尖"],"lore":"石磨细粉在钢里凝成乳白纹。坯首沿中缝分出同柄双锋，磨石环压住剑尾。"},
 "reed_spear":{"name":"穗杆枪坯","cost":25,"item":"corn","element":"风谷","tint":"d9c275",
  "forms":["穗杆枪坯","金穗长枪","披叶穗枪","三芒谷枪"],"lore":"木杆上绕一圈细藤，枪头沿谷穗的形状拉长，强化后长出侧芒。"},
 "field_shield":{"name":"青垛盾胚","cost":27,"item":"cabbage","element":"田守","tint":"83a87a",
  "forms":["青垛盾胚","田脊圆盾","叶沿护盾","垄纹金盾"],"lore":"盾沿层层叠合，背面有两条握带。铆钉沿田垄一样的轮廓排开。"},
 "mill_hammer":{"name":"磨石锤胚","cost":29,"item":"flour","element":"磨霜","tint":"c7ba9e",
  "forms":["磨石锤胚","双箍工锤","厚脊磨锤","石纹重锤"],"lore":"双面锤头压着石磨的细白纹，横向铁箍随强化逐渐加厚。"},
}

var rng := RandomNumberGenerator.new()
var guild := Guild.new()
# A local editor playtest override, never part of the serialized smithy/draft.
var manual_frenzy := false

static func can_test_frenzy() -> bool:
 return OS.has_feature("editor") and OS.is_debug_build()

func setup(farm: Node) -> void:
 manual_frenzy=false
 rng.randomize()
 var raw: Variant=farm.progress_data.get(SAVE_KEY)
 var saved: Dictionary=raw if raw is Dictionary else {}
 var saved_draft: Dictionary={}
 var source: Variant=saved.get("draft")
 if source is Dictionary:
  var id:=_known(source,"id",STOCK)
  var uninfused:=str(source.get("giant",""))==""
  if uninfused and ((is_formal_series(id) and _formal_saved_level(source,false)>=0) or id in GUILD_STOCK):
   saved_draft=_new_job(id)
   if int(source.get("strain",0))>=100 or source.get("last","")=="shatter":
    if source.has("uid"):saved_draft["uid"]=source.uid
    saved_draft["last"]="shatter"
    saved_draft["hits"]=_number(source,"hits")
   else:
    saved_draft["hits"]=_number(source,"hits")
    saved_draft["strikes"]=_number(source,"strikes",saved_draft.hits)
    saved_draft["begun"]=_number(source,"begun")
    saved_draft["rainbow_lock"]=clampi(_number(source,"rainbow_lock"),0,FRENZY_COOLDOWN)
    if source.has("uid"):saved_draft["uid"]=source.uid
    var phase:=str(source.get("phase","forge"))
    saved_draft["phase"]=phase if phase in PHASES else "forge"
    if id in INDEPENDENT and saved_draft.phase!="finished":saved_draft.phase="forge"
    var last:=str(source.get("last",""))
    saved_draft["last"]=last if last in OUTCOMES else ""
 var saved_book: Variant=saved.get("book")
 var book: Dictionary={}
 if saved_book is Dictionary:
  for id in FORMAL_SERIES+GUILD_STOCK:
   var entry: Variant=saved_book.get(id)
   if not entry is Dictionary or str(entry.get("id",id))!=id or str(entry.get("giant",""))!="":continue
   var hits:int=_formal_saved_level(entry,not saved.has("armory")) if is_formal_series(id) else _number(entry,"hits")
   if hits<0:continue
   if id in GUILD_STOCK and not entry.has("hits"):
    var shape:=clampi(_number(entry,"form",1),0,FORM_LEVELS.size())
    hits=FORM_LEVELS[shape-1] if shape>0 else 0
   var record: Dictionary={"id":id,"hits":hits,
    "value":mini(_number(entry,"value"),Guild.MAX_ESTIMATE),"giant":"","mutation":0}
   record["form"]=form(record)
   # Older saves only have the original series order.
   record["order"]=_number(entry,"order",book.size()+1)
   book[id]=record
 var discovered: Dictionary={}
 var old_discovery: Variant=saved.get("discovered",{})
 if old_discovery is Dictionary:
  for id in FORMAL_SERIES:
   if not old_discovery.has(id):continue
   var proven:=_formal_saved_level({"hits":old_discovery[id]},false)
   if proven<0:continue
   discovered[id]=visual_milestone({"id":id,"hits":proven})
 farm.progress_data[SAVE_KEY]={"draft":saved_draft,"book":book,"discovered":discovered}
 for record in book.values():
  _discover(farm,record)
 var old_guild: Variant= farm.progress_data.get(Guild.SAVE_KEY,{})
 guild.setup(farm)
 # Keep a recoverable copy of unmappable IDs, report-only records, and interrupted old designs.
 Armory.setup(farm,saved)
 if saved_draft.has("uid"):Armory.check_in_flight(farm,source)
 Armory.restore_legacy_escrow(farm,old_guild,source)
 # Older builds kept a shattered piece on the bench for a 4-coin payout.
 # Normalize it after UID validation without claiming rewards or losing armory history.
 if _is_destroyed(draft(farm)):state(farm)["draft"]={}
 var live:=draft(farm)
 if not live.is_empty() and (live.id not in INDEPENDENT or int(live.hits)>0):
  _discover(farm,live)
 for item in Armory.owned_weapons(farm):
  _discover(farm,item)

static func is_formal_series(id: String) -> bool:
 return id in FORMAL_SERIES

static func is_branch(id: String) -> bool:
 return id in FORMAL_SERIES and id!="iron" and id not in INDEPENDENT

func at_cap(job: Dictionary) -> bool:
 if job.is_empty():return false
 var id:=family(job)
 return int(job.get("hits",0))>=(IRON_MAX if id=="iron" else SWORD_EVOLUTION_MAX)

# An older form records a minimum observed level only; there is no reliable inference above +30.
func _formal_saved_level(row: Dictionary,allow_old_form: bool) -> int:
 var v: Variant=row.get("hits")
 if not row.has("hits"):
  if not allow_old_form or not row.has("form"):return -1
  var shape: Variant=row.get("form")
  if not (shape is int or shape is float) or not is_finite(float(shape)) or floorf(float(shape))!=float(shape) or float(shape)<0 or float(shape)>FORM_LEVELS.size():return -1
  v=0 if int(shape)==0 else FORM_LEVELS[int(shape)-1]
 # Keep explicit historical iron levels; do not remint a +10 or higher sword as +9.
 var limit:int=COIN_LIMIT if row.get("id","")=="iron" and row.has("hits") else SWORD_EVOLUTION_MAX
 if not (v is int or v is float) or not is_finite(float(v)) or floorf(float(v))!=float(v) or float(v)<0 or float(v)>limit:return -1
 return int(v)

func unlocked_levels(farm: Node,id: String) -> Array:
 var ledger: Dictionary=state(farm).get("discovered",{})
 if not is_formal_series(id) or not ledger.has(id):return []
 var result: Array=[] if is_branch(id) else [0]
 for level in visual_levels({"id":id}):
  if is_branch(id) and level<IRON_MAX:continue
  if level<=int(ledger[id]):result.append(level)
 return result

func _discover(farm: Node,job: Dictionary) -> void:
 var id:=family(job)
 if not is_formal_series(id):return
 var ledger: Dictionary=state(farm)["discovered"]
 ledger[id]=maxi(int(ledger.get(id,-1)),visual_milestone(job))

func record_completion(farm: Node,job: Dictionary) -> void:
 var data:=state(farm)
 var id:=family(job)
 var existing: Dictionary=data["book"].get(id,{})
 var value:=price(job)
 var record:={"id":job["id"],"form":form(job),"hits":job["hits"],"giant":"","mutation":0,"value":value}
 if int(record["hits"])>int(existing.get("hits",-1)) or value>int(existing.get("value",-1)):
  var latest:=0
  for previous in data["book"].values():
   latest=maxi(latest,int(previous.get("order",0)))
  record["order"]=latest+1
  data["book"][id]=record
 _discover(farm,job)

func owned_weapons(farm: Node) -> Array:
 return Armory.owned_weapons(farm)

func sell_owned_weapon(farm: Node,uid: String) -> bool:
 return Armory.sell_owned_weapon(farm,uid)

func deliver_owned_weapon(farm: Node,uid: String,expected_contract_id: String="") -> bool:
 return Armory.deliver_owned_weapon(farm,uid,expected_contract_id)

func _known(data: Dictionary,key: String,catalog: Dictionary) -> String:
 var id:=str(data.get(key,""))
 return id if catalog.has(id) else ""

func _number(data: Dictionary,key: String,fallback: int=0) -> int:
 var raw: Variant=data.get(key)
 if raw is int:return maxi(0,raw)
 if raw is float and is_finite(raw):return maxi(0,int(minf(raw,9.0e18)))
 return fallback

func _new_job(id: String) -> Dictionary:
 return {"id":id,"hits":0,"strikes":0,"phase":"forge" if id in INDEPENDENT or is_branch(id) else "cold",
  "giant":"","last":"","rainbow_lock":0,"frenzy":0.,"mutation":0,"begun":0}

func state(farm: Node) -> Dictionary:
 return farm.progress_data[SAVE_KEY]

func draft(farm: Node) -> Dictionary:
 return state(farm)["draft"]

func eligible_bases(farm: Node) -> Array:
 return Armory.eligible_bases(farm)

func can_branch(farm: Node,id: String,uid: String) -> bool:
 if not is_branch(id) or not draft(farm).is_empty() or not Armory.can_convert(farm,uid):return false
 return int(farm.inventory.get(STOCK[id].item,0))>=1

func begin_branch(farm: Node,id: String,uid: String) -> bool:
 if not can_branch(farm,id,uid):return false
 var old_inventory:Dictionary=farm.inventory.duplicate(true)
 var old_lots:Dictionary=farm.inventory_lots.duplicate(true)
 var data:=state(farm)
 var old_discovery:Dictionary=data.discovered.duplicate()
 # Move the input record, not a clone of the weapon. The saved draft exclusively
 # holds its UID until settled; cost, discovery and ownership commit together.
 var owned:Dictionary=data[Armory.KEY].items
 var source:Dictionary=owned[uid]
 if farm.lots.take(STOCK[id].item,1,1,"",false,true).is_empty():
  farm.inventory=old_inventory
  farm.inventory_lots=old_lots
  return false
 var next:=_new_job(id)
 for key in next:
  if source.has(key) and key not in ["id","frenzy","mutation","giant","phase","strikes","last","rainbow_lock","begun"]:
   next[key]=source[key]
 next["uid"]=uid
 next["begun"]=int(Time.get_unix_time_from_system()*1000.)
 var wall_before:Variant=data[Armory.KEY].get(Armory.Gallery.KEY)
 Armory.Gallery.detach(data[Armory.KEY],uid)
 owned.erase(uid)
 data.draft=next
 _discover(farm,next)
 if not farm.save_game():
  farm.inventory=old_inventory
  farm.inventory_lots=old_lots
  owned[uid]=source
  Armory.Gallery.restore(data[Armory.KEY],wall_before)
  data.draft={}
  data.discovered=old_discovery
  return false
 farm.changed.emit()
 return true

func can_begin(farm: Node,id: String) -> bool:
 if (id!="iron" and id not in INDEPENDENT) or not draft(farm).is_empty():return false
 var stock: Dictionary=STOCK[id]
 return farm.seeds>=int(stock.get("seeds",0)) and farm.coins>=int(stock["cost"]) and (stock["item"]=="" or int(farm.inventory.get(stock["item"],0))>0)

func begin(farm: Node,id: String) -> bool:
 if not can_begin(farm,id):return false
 var stock: Dictionary=STOCK[id]
 var old_inventory: Dictionary=farm.inventory.duplicate(true)
 var old_lots: Dictionary=farm.inventory_lots.duplicate(true)
 if stock["item"]!="" and farm.lots.take(stock["item"],1,1,"",false,true).is_empty():return false
 var seed_cost:=int(stock.get("seeds",0))
 farm.seeds-=seed_cost
 var cost: int=stock["cost"]
 var data:=state(farm)
 farm.coins-=cost
 var old_discovery: Dictionary=data["discovered"].duplicate()
 data["draft"]=_new_job(id)
 if id not in INDEPENDENT:_discover(farm,data["draft"])
 data["draft"]["begun"]=int(Time.get_unix_time_from_system()*1000.)
 if not farm.save_game():
  farm.coins+=cost
  farm.seeds+=seed_cost
  farm.inventory=old_inventory
  farm.inventory_lots=old_lots
  data["draft"]={}
  data["discovered"]=old_discovery
  return false
 farm.changed.emit()
 return true

func form(job: Dictionary) -> int:
 var hits:=int(job.get("hits",0))
 var tier:=0
 for edge in FORM_LEVELS:
  if hits<edge:break
  tier+=1
 return tier

# These are the milestones that the normal workbench can actually render.
func visual_levels(job: Dictionary) -> Array:
 var id:=family(job)
 if id=="iron":return IRON_VISUAL_LEVELS.duplicate()
 if is_formal_series(id):return FORMAL_LEVELS.duplicate()
 return FORM_LEVELS.duplicate()

func visual_milestone(job: Dictionary) -> int:
 var hits: int=job["hits"]
 var level:=0
 for threshold in visual_levels(job):
  if hits<threshold:break
  level=threshold
 return level

func next_visual_change(job: Dictionary) -> int:
 var hits: int=job["hits"]
 for threshold in visual_levels(job):
  if hits<threshold:return threshold
 return -1

func family(job: Dictionary) -> String:
 var fruit: String=job.get("giant","")
 return fruit if fruit!="" else job["id"]

func weapon_kind(job: Dictionary) -> String:
 match family(job):
  "corn","reed_spear":return "spear"
  "field_shield":return "shield"
  "pumpkin","mill_hammer":return "hammer"
  _:return "sword"

func appraisal(job: Dictionary) -> Dictionary:
 return {"name":title(job),"kind":weapon_kind(job),"family":family(job),"hits":job["hits"],"value":price(job),
  "uid":job.get("uid",""),"begun":job.get("begun",0),"finished":finished(job)}

func title(job: Dictionary) -> String:
 var shape: int=job.get("form",form(job))
 var line: String=family(job)
 var names: Array=GIANTS[line]["forms"] if GIANTS.has(line) else STOCK[line]["forms"]
 var name_copy: String=names[shape] if shape<4 else HIGH_FORMS[line][shape-4]
 if line=="iron":
  name_copy=["裂锈铁剑","单槽钢剑","青纹宝石剑"][base_iron_stage(int(job["hits"]))]
 elif line=="ember_pepper_blade":
  var step:=pepper_stage(int(job["hits"]))
  name_copy=["炽焰椒钢坯","炽椒单槽坯","炽椒青纹坯"][base_iron_stage(int(job["hits"]))] if step<0 else ["赤椒初形","熔纹赤椒","椒晶双刃","吞焰椒口","炽翼幼龙","熔脊游龙","火山盘龙","赤阳椒龙"][step]
 elif line=="pumpkin_blade":
  var step:=pumpkin_stage(int(job["hits"]))
  name_copy=["幽灯南瓜钢坯","南瓜单槽坯","南瓜青纹坯"][base_iron_stage(int(job["hits"]))] if step<0 else ["初熟南瓜","微笑南瓜灯","出壳幽灵","女巫瓜塔","烟囱瓜屋","午夜钟楼","幽冥之门","永夜万圣城"][step]
 elif line=="milk_tea_blade":
  var step:=milk_tea_stage(int(job["hits"]))
  name_copy=["树生奶茶钢坯","奶茶单槽坯","奶茶青纹坯"][base_iron_stage(int(job["hits"]))] if step<0 else ["树生奶茶","奶盖珍珠","沸珠飞溅","三叠茶泉","奶茶旋风","琥珀珠涡","三珠天轨","奶茶黑洞"][step]
 elif line=="egg_blade":
  var step:=egg_stage(int(job["hits"]))
  name_copy=["鸡蛋钢坯","鸡蛋单槽坯","鸡蛋青纹坯"][base_iron_stage(int(job["hits"]))] if step<0 else ["斑点鲜蛋","流金裂壳","悬心双壳","三黄凝晶","日轮蛋华","星裂蛋旋","壳中山河","一卵星河"][step]
 elif line=="milk_blade":
  var step:=milk_stage(int(job["hits"]))
  name_copy=["牧场牛奶钢坯","牛奶单槽坯","牛奶青纹坯"][base_iron_stage(int(job["hits"]))] if step<0 else ["牧场鲜奶","星溅奶瓶","倾乳凝刃","双旋乳浪","乳海孕星","三曜天轨","紫乳星涡","乳源银河"][step]
 elif line=="streamfish_blade":
  name_copy=STREAMFISH_TITLES[sword_evolution(int(job["hits"]))]
 elif line=="world_tree_blade":
  name_copy=WORLD_TREE_TITLES[sword_evolution(int(job["hits"]))]
 elif line=="wool_blade":
  var step:=wool_stage(int(job["hits"]))
  name_copy=["羊毛钢坯","羊毛单槽坯","羊毛青纹坯"][base_iron_stage(int(job["hits"]))] if step<0 else ["束绒原毛","勾月线团","初醒绒灵","举臂绒灵","卷具绒风","卷仓绒浪","卷毯牧境","吞星绒羊"][step]
 elif line=="carrot_rapier":
  var step:=carrot_stage(int(job["hits"]))
  name_copy=["赤萝钢坯","赤萝单槽坯","赤萝青纹坯"][base_iron_stage(int(job["hits"]))] if step<0 else ["赤萝直根","旋皮赤萝","浮岩赤萝","金根梯田","水轮农庄","风车村落","悬岛农境","赤萝星球"][step]
 return "%s +%d"%[name_copy,int(job["hits"])]

func tint(job: Dictionary) -> Color:
 var metal:=Color(STOCK[job["id"]]["tint"])
 var fruit: String=job.get("giant","")
 return metal if fruit=="" else metal.lerp(Color(GIANTS[fruit]["tint"]),.80)

func _is_destroyed(job: Dictionary) -> bool:
 return job.get("last","")=="shatter"

func price(job: Dictionary) -> int:
 if job.is_empty() or _is_destroyed(job):return 0
 var level:=clampi(int(job.get("hits",0)),0,30)
 var milestones:Array=[10,22,35,49,70,100,138,185,250,340,450]
 var lower:=sword_evolution(level)
 var higher:=mini(10,lower+1)
 var within:=float(level%3)/3.
 # Stage premiums are awarded at the evolution node, not one level early.
 var base:=float(milestones[lower])+within*(float(milestones[higher])-float(milestones[lower]))*.75
 var id:=family(job)
 var material:=float(MATERIAL_ESTIMATE.get(id,0))
 if is_branch(id):base+=material*(.80+maxf(0.,float(level)-9.)*.09)
 elif id in INDEPENDENT:base+=material*(.30+float(level)*.035)
 return mini(Guild.MAX_ESTIMATE,roundi(base))

func finished(job: Dictionary) -> bool:
 return not job.is_empty() and not _is_destroyed(job) and job.get("phase","")=="finished"

func can_strike(job: Dictionary) -> bool:
 return not job.is_empty() and not _is_destroyed(job) and job.get("phase","forge")=="forge" and not at_cap(job)

func is_frenzy(job: Dictionary) -> bool:
 return float(job.get("frenzy",0.))>0. or (manual_frenzy and can_test_frenzy() and can_strike(job))

func odds(job: Dictionary) -> Dictionary:
 if not can_strike(job):return {}
 var chart:=level_odds(int(job["hits"]))
 if is_frenzy(job):
  var bonus:=mini(170,int(chart.steady))
  chart.crit+=int(chart.shatter)+bonus
  chart.shatter=0
  chart.steady-=bonus
 return chart

func choose_outcome(chart: Dictionary,roll: int) -> String:
 var cursor:=roll
 for outcome in OUTCOMES:
  cursor-=int(chart[outcome])
  if cursor<=0:return outcome
 return "shatter"

func preview(job: Dictionary,outcome: String="steady",_legacy_roll: int=0) -> Dictionary:
 if not can_strike(job) or outcome not in OUTCOMES:return {}
 var next:=job.duplicate()
 var fast:=is_frenzy(job)
 next["strikes"]=int(job.get("strikes",job.hits))+1
 next["last"]=outcome
 if outcome=="shatter":
  next["frenzy"]=0.
  return next
 if not fast:next["rainbow_lock"]=maxi(0,int(job.get("rainbow_lock",0))-1)
 var increase:=2 if outcome=="crit" else (1 if outcome=="steady" else 0)
 var limit:=IRON_MAX if family(job)=="iron" else SWORD_EVOLUTION_MAX
 next["hits"]=mini(limit,int(job["hits"])+increase)
 return next

func strike(farm: Node) -> bool:
 return not strike_result(farm).is_empty()

# Returns the committed hit for presentation, even if its physical draft was destroyed.
# An empty result means no hit. No new save fields or claimable receipt are created.
func strike_result(farm: Node) -> Dictionary:
 var job:=draft(farm)
 var chart:=odds(job)
 if chart.is_empty():return {}
 var old_rng_state:=rng.state
 var outcome:=choose_outcome(chart,rng.randi_range(1,1000))
 var next:=preview(job,outcome)
 if next["last"] in ["steady","crit"] and int(next["strikes"])>=3 and not is_frenzy(job) and int(next["rainbow_lock"])==0:
  if rng.randi_range(1,100)<=FRENZY_CHANCE:
   next["frenzy"]=rng.randf_range(FRENZY_MIN_SECONDS,FRENZY_SECONDS)
   next["frenzy_total"]=next["frenzy"]
   next["rainbow_lock"]=FRENZY_COOLDOWN
 var data:=state(farm)
 var old_discovery: Dictionary=data["discovered"].duplicate()
 var broke: bool=next["last"]=="shatter"
 # Persist the loss in the strike transaction itself; quitting during debris cannot undo it.
 data["draft"]={} if broke else next
 var evolved:=not broke and visual_milestone(next)>visual_milestone(job)
 var first_forge:bool=not broke and family(job) in INDEPENDENT and not data.discovered.has(family(job))
 if evolved or first_forge:_discover(farm,next)
  # Every attempt is durable; a crash cannot replay a rolled result.
 if not farm.save_game():
  rng.state=old_rng_state
  data["draft"]=job
  data["discovered"]=old_discovery
  return {}
 return next

func can_treat(job: Dictionary,mode: String) -> bool:
 if job.is_empty() or _is_destroyed(job):return false
 var phase:=str(job.get("phase","forge"))
 return (mode=="heat" and phase in ["cold","finishing"]) or (mode=="normalize" and phase=="heated") or (mode=="quench" and phase=="final_heated")

# End-of-forge is a checkpoint; banking is an indivisible ownership/XP transaction.
# A power loss between quench and banking leaves a finished draft that can be banked on return.
func store_finished(farm: Node) -> bool:
 return Armory.keep(farm,draft(farm))

func scrap_draft(farm: Node) -> bool:
 var job:=draft(farm)
 if job.is_empty() or _is_destroyed(job) or finished(job):return false
 if job.has("uid") and not Armory.can_settle_reserved(farm,str(job.uid)):return false
 var coins:int=farm.coins
 if coins>COIN_LIMIT-4:return false
 state(farm)["draft"]={}
 farm.coins=coins+4
 if not farm.save_game():
  farm.coins=coins
  state(farm)["draft"]=job
  return false
 farm.changed.emit()
 return true

const LEVEL_ODDS := [
 [0,200,750,50,0],[3,175,700,120,5],[6,150,650,180,20],[9,125,600,235,40],
 [12,100,550,280,70],[15,85,500,315,100],[18,70,450,330,150],
 [21,55,400,345,200],[24,40,350,360,250],[27,30,300,370,300],[29,20,280,350,350]
]
static func level_odds(level: int) -> Dictionary:
 var value:=clampi(level,0,29)
 for i in range(1,LEVEL_ODDS.size()):
  var lo:Array=LEVEL_ODDS[i-1]
  var hi:Array=LEVEL_ODDS[i]
  if value>int(hi[0]):continue
  var t:=inverse_lerp(float(lo[0]),float(hi[0]),float(value))
  var great:=roundi(lerpf(float(lo[1]),float(hi[1]),t))
  var success:=roundi(lerpf(float(lo[2]),float(hi[2]),t))
  var broken:=roundi(lerpf(float(lo[4]),float(hi[4]),t))
  return {"crit":great,"steady":success,"chip":1000-great-success-broken,"shatter":broken}
 return {"crit":20,"steady":280,"chip":350,"shatter":350}

func _commit_phase(farm: Node,phase: String) -> bool:
 var old:=draft(farm)
 var next:=old.duplicate()
 next.phase=phase
 next.frenzy=0.
 state(farm).draft=next
 if not farm.save_game():
  state(farm).draft=old
  return false
 farm.changed.emit()
 return true

func complete_treatment(farm: Node,mode: String) -> bool:
 var job:=draft(farm)
 if not can_treat(job,mode):return false
 if mode=="normalize":return _commit_phase(farm,"forge")
 if mode=="quench":return _commit_phase(farm,"finished")
 return _commit_phase(farm,"heated" if job.phase=="cold" else "final_heated")

func request_finish(farm: Node) -> bool:
 var job:=draft(farm)
 if job.is_empty() or _is_destroyed(job) or job.get("phase","")!="forge":return false
 return _commit_phase(farm,"finished" if family(job) in INDEPENDENT else "finishing")

# Material opportunity values mirror the current crop/product base prices; no new purchase costs.
const MATERIAL_ESTIMATE := {
 "carrot_rapier":9,"ember_pepper_blade":23,"pumpkin_blade":18,"milk_tea_blade":45,
 "egg_blade":10,"wool_blade":22,"milk_blade":18,"world_tree_blade":3,"streamfish_blade":24
}
