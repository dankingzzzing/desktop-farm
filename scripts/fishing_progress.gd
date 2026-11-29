extends RefCounted

const RODS := {
 "reed":{"name":"芦苇竿","cost":0,"level":1,"window":.0,"drag":0.},
 "willow":{"name":"柳木轮竿","cost":140,"level":2,"window":.025,"drag":.35},
 "river":{"name":"溪谷远投竿","cost":350,"level":3,"window":.049,"drag":.66}
}
const BAITS := {
 "none":{"name":"普通饵","effect":"基础垂钓，无需消耗"},
 "dough":{"name":"谷香团","effect":"缩短等口，增加草岸鱼机会","materials":{"wheat":1,"corn":1},"amount":3},
 "fruit":{"name":"果蜜饵","effect":"溪流吸引雨溪鲤，池塘吸引芦丛鳊","materials":{"strawberry":1,"honey":1},"amount":3,"cost":28},
 "clear":{"name":"净沫饵","effect":"吸引深潭鱼，减缓跑线","cost":60},
 "lunar":{"name":"星露浮漂剂","effect":"夜雨时更容易遇到稀有鱼"},
 "lure":{"name":"湖星诱鱼剂","effect":"缩短等待，湖上更容易钓到高星鱼"},
 "focus":{"name":"河光浓缩丸","effect":"扩宽绿色带，抑制鱼线磨损"}
}
const LEVELS:=[0,28,85,175,300]

static func data() -> Dictionary:
 var value: Variant=Farm.progress_data.get("fishing_gear",{})
 if not value is Dictionary:value={}
 if not value.get("rods",{}) is Dictionary:value["rods"]={}
 if not value.get("bait",{}) is Dictionary:value["bait"]={}
 if not value.has("rods"):value["rods"]={}
 if not value.has("bait"):value["bait"]={}
 value["rods"]["reed"]=true
 if not value["rods"].get(value.get("rod","reed"),false):value["rod"]="reed"
 if not value.has("rod"):value["rod"]="reed"
 if not BAITS.has(value.get("selected","none")):value["selected"]="none"
 if not value.has("selected"):value["selected"]="none"
 if not value.has("xp"):value["xp"]=0
 Farm.progress_data["fishing_gear"]=value
 return value

static func level() -> int:
 var xp:=int(data()["xp"])
 var result:=1
 for index in range(1,LEVELS.size()):
  if xp>=LEVELS[index]:result=index+1
 return result

static func rod() -> Dictionary:
 return RODS[data()["rod"]]

static func use_bait() -> String:
 var gear:=data()
 var key: String=gear["selected"]
 if key=="none" or int(gear["bait"].get(key,0))<=0:return "none"
 gear["bait"][key]=int(gear["bait"][key])-1
 Farm.save_game()
 return key

static func award(stars: int,size_ratio: float) -> int:
 var value:=data()
 var xp:=6+stars*3+roundi(size_ratio*4.)
 value["xp"]=int(value["xp"])+xp
 return xp

static func add_bait(key: String,amount: int) -> void:
 var value:=data()
 value["bait"][key]=int(value["bait"].get(key,0))+amount

static func equip_rod(key: String) -> bool:
 if not RODS.has(key) or Farm.paused:return false
 var gear:=data()
 var spec: Dictionary=RODS[key]
 if not gear["rods"].get(key,false):
  if level()<int(spec["level"]) or Farm.coins<int(spec["cost"]):return false
  Farm.coins-=int(spec["cost"])
  gear["rods"][key]=true
 gear["rod"]=key
 _commit()
 return true

static func select_bait(key: String) -> bool:
 if not BAITS.has(key) or Farm.paused:return false
 if key!="none" and int(data()["bait"].get(key,0))<1:return false
 data()["selected"]=key
 _commit()
 return true

static func buy_bait(key: String) -> bool:
 if not BAITS.has(key) or not BAITS[key].has("cost") or Farm.paused:return false
 var price: int=BAITS[key]["cost"]
 if Farm.coins<price:return false
 Farm.coins-=price
 add_bait(key,3)
 _commit()
 return true

static func cook_bait(key: String) -> bool:
 if not BAITS.has(key) or not BAITS[key].has("materials") or Farm.paused:return false
 var spec: Dictionary=BAITS[key]
 for ingredient in spec["materials"]:
  if Farm.lots.eligible(ingredient)<int(spec["materials"][ingredient]):return false
 for ingredient in spec["materials"]:
  Farm.lots.take(ingredient,int(spec["materials"][ingredient]))
 add_bait(key,spec["amount"])
 _commit()
 return true

static func _commit() -> void:
 Farm.changed.emit()
 Farm.save_game()
