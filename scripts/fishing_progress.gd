extends RefCounted

const RODS := {
 "reed":{"name":"芦苇竿","cost":0,"level":1,"reach":5.0,"window":.008,"drag":.04,"length":1.27,"flex":1.02,"cane":"c79d56","grip":"624633","metal":"857964","favours":"float","reel":0,"detail":"轻便手竿 · 适合岸草和水心"},
 "willow":{"name":"柳木轮竿","cost":95,"level":2,"reach":5.9,"window":.030,"drag":.33,"length":1.49,"flex":.91,"cane":"b38556","grip":"74523b","metal":"c6b98e","favours":"float","reel":1,"detail":"控线从容 · 浮钓的安全带更宽"},
 "river":{"name":"溪谷远投竿","cost":245,"level":3,"reach":8.0,"window":.041,"drag":.55,"length":1.84,"flex":.86,"cane":"346762","grip":"364946","metal":"bbd2b6","favours":"bottom","reel":1,"detail":"加长竿身 · 可够到更远的湖面"},
 "ripple":{"name":"羽梢浮漂竿","cost":220,"level":3,"reach":5.6,"window":.056,"drag":.26,"length":1.57,"flex":1.25,"cane":"b7807a","grip":"6c4348","metal":"e1c4a0","favours":"float","reel":1,"detail":"柔梢易读 · 浮钓提竿时机更宽容"},
 "deep":{"name":"黑松沉底竿","cost":395,"level":4,"reach":7.4,"window":.040,"drag":.83,"length":1.69,"flex":.75,"cane":"34414f","grip":"403637","metal":"ad9168","favours":"bottom","reel":2,"detail":"耐磨泄力 · 专门应对深槽里的重鱼"},
 "spinner_rod":{"name":"流银拟饵竿","cost":460,"level":5,"reach":7.3,"window":.058,"drag":.58,"length":1.63,"flex":.98,"cane":"7082a5","grip":"323953","metal":"c3c8e1","favours":"lure","reel":2,"detail":"快调竿梢 · 拟饵挑动后更快等到鱼口"}
}
const METHODS:={
 "float":{"name":"浮钓","detail":"看浮漂上提或下沉。轻拨一次可缩短等待。","wait":.90,"window":.018,"hook":2.45,"size":.0},
 "bottom":{"name":"沉底","detail":"等饵落底，容易遇到大鱼。鱼讯出现在竿尖。","wait":1.19,"window":.008,"hook":2.65,"size":.19},
 "lure":{"name":"拟饵","detail":"入水后按 Q 挑动拟饵，可反复操作，间隔约 1 秒。","wait":1.12,"window":.005,"hook":2.25,"size":.10}
}
const BAITS := {
 "none":{"name":"基础饵","effect":"浮钓用面屑，沉底用碎谷，拟饵用练习亮片","wait":1.},
 "dough":{"name":"谷香团","effect":"银线小鲦、金腹鲫和芦丛鳊偏爱","wait":.77,"methods":["float","bottom"],"materials":{"wheat":1,"corn":1},"amount":4},
 "fruit":{"name":"果蜜饵","effect":"引来雨溪鲤、霞尾斗鱼和红鳍灯鱼","wait":.87,"methods":["float","bottom"],"materials":{"strawberry":1,"honey":1},"amount":4,"cost":26},
 "worm":{"name":"赤土蚯蚓","effect":"石鳅与铁甲鲇喜欢这类活饵","wait":.88,"methods":["float","bottom"],"cost":15},
 "mash":{"name":"发酵谷糟","effect":"快速沉底，常能引出较大的鲤鱼和鲇鱼","wait":.81,"methods":["bottom"],"materials":{"corn":2,"wheat":1},"amount":5},
 "spinner":{"name":"铜叶亮片","effect":"柳叶梭、铜脊马口和碎石鲈偏爱 · 可反复使用","wait":.86,"methods":["lure"],"cost":74,"reusable":true},
 "clear":{"name":"净沫饵","effect":"吸引银瀑鳟和碎石鲈，降低鱼线磨损","wait":.87,"cost":44},
 "lunar":{"name":"星露浮漂剂","effect":"月纹鲫、夜潮鲤、霞尾斗鱼和赤鳍岩鲳偏爱","wait":.89},
 "lure":{"name":"湖星诱鱼剂","effect":"等口更快，适合追踪深湖的稀有鱼","wait":.65},
 "focus":{"name":"河光浓缩丸","effect":"扩宽安全带，降低鱼线磨损","wait":.90}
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
 if not RODS.has(value.get("rod","reed")) or not value["rods"].get(value.get("rod","reed"),false):value["rod"]="reed"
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

static func compatible(key: String,method: String) -> bool:
 var methods: Array=BAITS.get(key,BAITS["none"]).get("methods",[])
 return methods.is_empty() or method in methods

static func bait_label(key: String) -> String:
 var spec: Dictionary=BAITS[key]
 var name: String=spec["name"]
 if key=="none":return name
 if spec.get("reusable",false):return name+" · 可复用"
 return "%s ×%d"%[name,maxi(0,int(data()["bait"].get(key,0)))]

static func use_bait(key: String,method: String) -> bool:
 if not BAITS.has(key) or not compatible(key,method):return false
 if key=="none":return true
 var gear:=data()
 var count:=int(gear["bait"].get(key,0))
 if count<1:return false
 if BAITS[key].get("reusable",false):return true
 gear["bait"][key]=count-1
 if Farm.save_game():return true
 gear["bait"][key]=count
 return false

static func award(stars: int,size_ratio: float,kept: bool=true) -> int:
 var value:=data()
 var xp:=6+stars*3+roundi(size_ratio*4.) if kept else 2+stars
 value["xp"]=int(value["xp"])+xp
 return xp

static func add_bait(key: String,amount: int) -> void:
 var value:=data()
 value["bait"][key]=int(value["bait"].get(key,0))+amount

static func equip_rod(key: String) -> bool:
 if not RODS.has(key) or Farm.paused:return false
 var gear:=data()
 var spec: Dictionary=RODS[key]
 var previous: String=gear["rod"]
 var balance: int=Farm.coins
 var owned:=bool(gear["rods"].get(key,false))
 if not owned:
  if level()<int(spec["level"]) or Farm.coins<int(spec["cost"]):return false
  Farm.coins-=int(spec["cost"])
  gear["rods"][key]=true
 gear["rod"]=key
 if _commit():return true
 gear["rod"]=previous
 if not owned:gear["rods"].erase(key)
 Farm.coins=balance
 return false

static func select_bait(key: String) -> bool:
 if not BAITS.has(key) or Farm.paused:return false
 if key!="none" and int(data()["bait"].get(key,0))<1:return false
 var gear:=data()
 var previous: String=gear["selected"]
 gear["selected"]=key
 if _commit():return true
 gear["selected"]=previous
 return false

static func buy_bait(key: String) -> bool:
 if not BAITS.has(key) or not BAITS[key].has("cost") or Farm.paused:return false
 var price: int=BAITS[key]["cost"]
 if Farm.coins<price:return false
 var reusable:=bool(BAITS[key].get("reusable",false))
 var count:=int(data()["bait"].get(key,0))
 if reusable and count>0:return false
 Farm.coins-=price
 add_bait(key,1 if reusable else 3)
 if _commit():return true
 data()["bait"][key]=count
 Farm.coins+=price
 return false

static func cook_bait(key: String) -> bool:
 if not BAITS.has(key) or not BAITS[key].has("materials") or Farm.paused:return false
 var spec: Dictionary=BAITS[key]
 for ingredient in spec["materials"]:
  if Farm.lots.eligible(ingredient)<int(spec["materials"][ingredient]):return false
 var stock: Dictionary=Farm.inventory.duplicate(true)
 var lots: Dictionary=Farm.inventory_lots.duplicate(true)
 var count:=int(data()["bait"].get(key,0))
 for ingredient in spec["materials"]:
  Farm.lots.take(ingredient,int(spec["materials"][ingredient]))
 add_bait(key,spec["amount"])
 if _commit():return true
 data()["bait"][key]=count
 Farm.inventory=stock
 Farm.inventory_lots=lots
 return false

static func _commit() -> bool:
 if not Farm.save_game():return false
 Farm.changed.emit()
 return true
