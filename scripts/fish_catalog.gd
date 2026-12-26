extends RefCounted

const WATERS:={"creek":"溪流","pond":"池塘","lake":"湖泊"}
const ZONES:={"shore":"岸草","open":"水心","deep":"深槽"}
const PROFILES:={
 "dart":{"name":"急摆","tempo":1.36,"swing":.91,"run":.79,"drag":.83,"directions":[1,3,1,0]},
 "run":{"name":"长冲","tempo":.83,"swing":1.1,"run":1.28,"drag":.96,"directions":[1,3,0,3]},
 "dive":{"name":"下潜","tempo":.66,"swing":1.22,"run":.95,"drag":1.19,"directions":[2,2,1,3]},
 "roll":{"name":"翻浪","tempo":1.07,"swing":1.12,"run":1.06,"drag":1.08,"directions":[0,1,2,3]}
}

# Existing IDs also identify records in older saves.
const SPECIES:={
 "minnow":{"name":"银线小鲦","waters":["creek","pond"],"zones":["shore","open"],"method":"float","baits":["dough","worm"],"weight":48.,"length":Vector2(7,16),"kg":.065,"coins":11,"stars":1,"force":.71,"fight":"dart","model":"tetra","tint":Color("94a89e"),"shape":Vector2(.70,.81)},
 "crucian":{"name":"金腹鲫","waters":["pond","lake"],"zones":["shore","open"],"method":"float","baits":["dough","worm"],"weight":33.,"length":Vector2(16,33),"kg":.69,"coins":19,"stars":2,"force":.91,"fight":"dart","model":"goldfish","tint":Color("d39d56"),"shape":Vector2(1.02,.82)},
 "dace":{"name":"青背溪鲮","waters":["creek","lake"],"zones":["open","shore"],"method":"float","baits":["dough","worm"],"weight":38.,"length":Vector2(13,29),"kg":.46,"coins":17,"stars":2,"force":1.04,"fight":"run","model":"tetra","tint":Color("658d82"),"shape":Vector2(.71,.74)},
 "moon":{"name":"月纹鲫","waters":["creek","pond"],"zones":["shore","deep"],"method":"float","baits":["lunar","fruit"],"condition":"dusk","weight":11.,"length":Vector2(21,41),"kg":1.24,"coins":36,"stars":3,"force":1.17,"fight":"dart","model":"goldfish","tint":Color("9f8ac7"),"shape":Vector2(.93,.88)},
 "perch":{"name":"芦丛鳊","waters":["pond"],"zones":["shore"],"method":"float","baits":["dough","fruit"],"weight":23.,"length":Vector2(18,36),"kg":.81,"coins":24,"stars":2,"force":1.02,"fight":"roll","model":"piranha","tint":Color("b8a273"),"shape":Vector2(.73,.98)},
 "carp":{"name":"雨溪鲤","waters":["creek","lake"],"zones":["open","deep"],"method":"bottom","baits":["fruit","mash"],"condition":"creek_rain","weight":16.,"length":Vector2(30,57),"kg":3.95,"coins":43,"stars":3,"force":1.49,"fight":"run","model":"koi","tint":Color("bf774d"),"shape":Vector2(.92,.80)},
 "trout":{"name":"银瀑鳟","waters":["lake"],"zones":["open","deep"],"method":"lure","baits":["clear","spinner","focus"],"weight":15.,"length":Vector2(32,61),"kg":4.1,"coins":65,"stars":3,"force":1.67,"fight":"run","model":"tetra","tint":Color("a0bac5"),"shape":Vector2(.74,.73)},
 "king":{"name":"夜潮鲤","waters":["lake"],"zones":["deep"],"method":"bottom","baits":["lure","lunar","mash"],"condition":"dusk","weight":5.,"length":Vector2(43,82),"kg":10.8,"coins":137,"stars":4,"force":2.13,"fight":"dive","model":"koi","tint":Color("655a90"),"shape":Vector2(1.04,.91)},
 "loach":{"name":"栗背石鳅","waters":["creek","pond"],"zones":["deep","shore"],"method":"bottom","baits":["worm","mash"],"weight":21.,"length":Vector2(10,26),"kg":.20,"coins":23,"stars":2,"force":.99,"fight":"dive","model":"catfish","tint":Color("806447"),"shape":Vector2(.78,.64)},
 "shiner":{"name":"红鳍灯鱼","waters":["creek","pond"],"zones":["shore"],"method":"float","baits":["dough","fruit"],"weight":16.,"length":Vector2(8,20),"kg":.13,"coins":18,"stars":2,"force":.85,"fight":"dart","model":"tetra","tint":Color("d89269"),"shape":Vector2(.69,1.09)},
 "chub":{"name":"铜脊马口","waters":["creek"],"zones":["open"],"method":"lure","baits":["spinner","worm"],"weight":19.,"length":Vector2(17,35),"kg":.72,"coins":33,"stars":2,"force":1.25,"fight":"run","model":"tetra","tint":Color("ab804f"),"shape":Vector2(.78,.90)},
 "pike":{"name":"柳叶梭","waters":["lake"],"zones":["open","deep"],"method":"lure","baits":["spinner","lure"],"weight":12.,"length":Vector2(38,78),"kg":6.4,"coins":88,"stars":4,"force":1.91,"fight":"run","model":"tetra","tint":Color("8c9c4e"),"shape":Vector2(.52,.63)},
 "catfish":{"name":"铁甲鲇","waters":["lake"],"zones":["deep"],"method":"bottom","baits":["worm","mash"],"weight":13.,"length":Vector2(31,86),"kg":12.5,"coins":98,"stars":4,"force":1.96,"fight":"dive","model":"catfish","tint":Color("485d76"),"shape":Vector2(1.16,.91)},
 "bass":{"name":"碎石鲈","waters":["pond","lake"],"zones":["open"],"method":"lure","baits":["spinner","clear"],"weight":15.,"length":Vector2(24,49),"kg":2.75,"coins":54,"stars":3,"force":1.51,"fight":"roll","model":"flowerhorn","tint":Color("7d9181"),"shape":Vector2(.83,.84)},
 "betta":{"name":"霞尾斗鱼","waters":["pond"],"zones":["shore"],"method":"float","baits":["fruit","lunar"],"condition":"dusk","weight":8.,"length":Vector2(9,22),"kg":.20,"coins":48,"stars":3,"force":1.17,"fight":"dart","model":"betta","tint":Color("9363a3"),"shape":Vector2(.80,1.01)},
 "ember":{"name":"赤鳍岩鲳","waters":["lake"],"zones":["open","deep"],"method":"lure","baits":["spinner","lure","lunar"],"condition":"dusk","weight":5.,"length":Vector2(30,64),"kg":6.1,"coins":118,"stars":4,"force":2.01,"fight":"roll","model":"piranha","tint":Color("b86355"),"shape":Vector2(.90,1.07)},
 "jade":{"name":"翠羽马口","waters":["creek"],"zones":["open"],"method":"lure","baits":["spinner"],"hunt":"清晨 06:00–09:00","weight":0.,"length":Vector2(24,44),"kg":1.32,"coins":83,"stars":4,"force":1.64,"fight":"dart","model":"tetra","tint":Color("43b88b"),"shape":Vector2(.77,.86)},
 "sunset":{"name":"晚霞锦鲫","waters":["pond"],"zones":["shore"],"method":"float","baits":["fruit"],"hunt":"黄昏 17:00–20:30 或雨天","weight":0.,"length":Vector2(19,39),"kg":1.47,"coins":91,"stars":4,"force":1.58,"fight":"roll","model":"goldfish","tint":Color("e37660"),"shape":Vector2(.98,.94)},
 "aurora":{"name":"极光斗鱼","waters":["lake"],"zones":["open"],"method":"lure","baits":["clear"],"hunt":"夜间 20:30–06:00","weight":0.,"length":Vector2(17,31),"kg":.61,"coins":119,"stars":4,"force":1.87,"fight":"run","model":"betta","tint":Color("569ada"),"shape":Vector2(.87,.94)}
}

# Precision and a timed twitch are required. These fish never enter the random draw.
static func pursuit(water: String,zone: String,method: String,bait: String,minute: float,rain: bool) -> String:
 var id: String={"creek":"jade","pond":"sunset","lake":"aurora"}.get(water,"")
 if id=="":return ""
 var spec: Dictionary=SPECIES[id]
 if zone not in spec.zones or method!=spec.method or bait not in spec.baits:return ""
 match id:
  "jade":return id if minute>=360. and minute<540. else ""
  "sunset":return id if rain or (minute>=1020. and minute<1230.) else ""
  "aurora":return id if minute>=1230. or minute<360. else ""
 return ""

static func weights(water: String,zone: String,method: String,bait: String,night: bool,raining: bool) -> Dictionary:
 var result: Dictionary={}
 for key in SPECIES:
  var spec: Dictionary=SPECIES[key]
  if water not in spec["waters"] or spec.has("hunt"):continue
  match spec.get("condition",""):
   "dusk":
    if not (night or raining):continue
   "creek_rain":
    if water=="creek" and not (raining or bait in spec["baits"]):continue
  var preferred: bool=zone in spec["zones"]
  var fed: bool=bait in spec["baits"]
  # Rare fish stay tied to their habitat and technique, even with expensive bait.
  if int(spec["stars"])>=4 and (not preferred or method!=spec["method"]):continue
  var weight: float=spec["weight"]
  weight*=1. if preferred else .24
  weight*=1. if method==spec["method"] else .34
  weight*=2.8 if fed else .54 if int(spec["stars"])>=4 else 1.
  result[key]=weight
 return result

static func draw_species(rng: RandomNumberGenerator,table: Dictionary) -> String:
 var total:=0.
 for weight in table.values():total+=float(weight)
 var roll:=rng.randf()*total
 for key in table:
  roll-=float(table[key])
  if roll<=0.:return key
 return String(table.keys().back()) if not table.is_empty() else ""

static func size_ratio(key: String,length_cm: float) -> float:
 var span: Vector2=SPECIES[key]["length"]
 return clampf(inverse_lerp(span.x,span.y,length_cm),0.,1.)

static func quality(key: String,length_cm: float) -> int:
 return mini(5,int(SPECIES[key]["stars"])+int(size_ratio(key,length_cm)>.79))

static func mass(key: String,length_cm: float) -> float:
 var spec: Dictionary=SPECIES[key]
 return float(spec["kg"])*pow(length_cm/float(spec["length"].y),3.)

static func base_value(key: String,length_cm: float) -> float:
 return float(SPECIES[key]["coins"])*lerpf(.74,1.50,size_ratio(key,length_cm))

static func habitat(key: String) -> String:
 var spec: Dictionary=SPECIES[key]
 var names:=PackedStringArray()
 for water in spec["waters"]:names.append(WATERS[water])
 var places:=PackedStringArray()
 for zone in spec["zones"]:places.append(ZONES[zone])
 if spec.has("hunt"):return "%s · %s · %s"%[names[0],places[0],spec.hunt]
 var time:=String({"dusk":" · 夜晚或雨中","creek_rain":" · 溪流需下雨或果蜜/发酵饵"}.get(spec.get("condition",""),""))
 return "%s · %s%s"%["、".join(names),"、".join(places),time]

static func art(key: String) -> Texture2D:
 var tile:=AtlasTexture.new()
 var index:=SPECIES.keys().find(key)
 if SPECIES[key].has("hunt"):
  index=["jade","sunset","aurora"].find(key)
  tile.atlas=load("res://assets/fishing/rare_portraits.png")
 else:tile.atlas=load("res://assets/fishing/fish_portraits.png")
 tile.region=Rect2((index%4)*256,(index/4)*144,256,144)
 tile.filter_clip=true
 return tile
