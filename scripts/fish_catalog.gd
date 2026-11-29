extends RefCounted

const Gear=preload("res://scripts/fishing_progress.gd")

const SPECIES := {
 "minnow":{"name":"银线小鲦","waters":["creek","pond"],"habitat":"溪流、池塘 · 全天","detail":"银色侧线闪一下，就钻进水草里。","mesh":"river_minnow","length":Vector2(7.,16.),"strength":.76},
 "crucian":{"name":"金腹鲫","waters":["pond","lake"],"habitat":"池塘、湖泊 · 白天与黄昏","detail":"喜欢缓水，圆鼓鼓的肚皮泛着金色。","mesh":"river_crucian","length":Vector2(16.,33.),"strength":.92},
 "dace":{"name":"青背溪鲮","waters":["creek","lake"],"habitat":"溪流、湖泊 · 全天","detail":"细长的尾柄适合在急流里逆水而上。","mesh":"river_dace","length":Vector2(13.,29.),"strength":1.07},
 "moon":{"name":"月纹鲫","waters":["creek","pond"],"habitat":"池塘、溪流 · 夜晚或下雨","detail":"细雨与月光下，鳞片边缘透出淡淡紫色。","mesh":"river_crucian","color":Color("a78bb9"),"length":Vector2(21.,41.),"strength":1.22},
 "perch":{"name":"芦丛鳊","waters":["pond"],"habitat":"池塘 · 谷香团或果蜜饵","detail":"沿浅岸找谷物碎屑，受惊时会往芦苇丛里跑。","mesh":"river_crucian","color":Color("c2a66b"),"length":Vector2(18.,36.),"strength":1.13},
 "carp":{"name":"雨溪鲤","waters":["creek","lake"],"habitat":"湖泊全天 · 溪流在雨天或用果蜜饵","detail":"雨后急流里的大鱼，入钩后连续冲刺。","mesh":"river_dace","color":Color("c78a55"),"length":Vector2(30.,57.),"strength":1.55},
 "trout":{"name":"银瀑鳟","waters":["lake"],"habitat":"湖泊限定 · 净沫饵、河光浓缩丸或湖星诱鱼剂可提高机率","detail":"银鳞贴着深水闪动，经常突然跑线。","mesh":"river_minnow","color":Color("92b0bf"),"length":Vector2(32.,61.),"strength":1.74},
 "king":{"name":"夜潮鲤","waters":["lake"],"habitat":"湖泊限定 · 夜晚或下雨 · 湖星诱鱼剂或星露浮漂剂","detail":"游在深湖边缘，体型越大越考验放线时机。","mesh":"river_crucian","color":Color("6b6590"),"length":Vector2(43.,76.),"strength":2.05}
}

static func draw_species(rng: RandomNumberGenerator,habitat: String,night: bool,raining: bool,bait: String="none",level: int=1) -> String:
 var weights: Dictionary
 match habitat:
  "lake":
   weights={"crucian":7. if night else 25.,"dace":29.,"carp":18.,"trout":6.}
   if bait in ["lure","clear","focus"]:weights["trout"]=23.
   if (night or raining) and bait in ["lure","lunar"]:weights["king"]=10.
  "creek":
   weights={"minnow":44.,"dace":47.}
   if night or raining:weights["moon"]=24.
   if bait=="fruit" or (raining and level>=2):weights["carp"]=22.
  _:
   weights={"minnow":48.,"crucian":6. if night else 48.}
   if night or raining:weights["moon"]=24.
   if bait in ["dough","fruit"]:weights["perch"]=29.
 var total:=0.
 for weight in weights.values():total+=float(weight)
 var roll:=rng.randf()*total
 for key in weights:
  roll-=float(weights[key])
  if roll<=0.:return key
 return weights.keys().back()

static func record(key: String, length_cm: float, point: Vector3) -> Dictionary:
 if not SPECIES.has(key):
  return {}
 var records: Dictionary=Farm.progress_data.get("fish_records",{}) if Farm.progress_data.get("fish_records",{}) is Dictionary else {}
 var row: Dictionary=records.get(key,{}) if records.get(key,{}) is Dictionary else {}
 var count:=maxi(0,int(row.get("count",0)))+1
 var best:=maxf(float(row.get("best",0.)),length_cm)
 records[key]={"count":count,"best":best}
 Farm.progress_data["fish_records"]=records
 var stars:=mini(5,quality(key,length_cm)+int(load("res://scripts/lab_workbench.gd").take_fishing_luck()))
 var xp:=Gear.award(stars,size_ratio(key,length_cm))
 records[key]["stars"]=maxi(stars,int(row.get("stars",1)))
 Farm.lots.add("fish",1,{"stars":stars})
 var item: Dictionary={"product":"fish","source":"fishing","position":point,"amount":1,"stars":stars}
 Farm.journey.harvest(item)
 Farm.harvested.emit(item)
 Farm.changed.emit()
 Farm.save_game()
 return {"key":key,"length":length_cm,"first":count==1,"best":best,"stars":stars,"xp":xp}

static func size_ratio(key: String,length_cm: float) -> float:
 var span: Vector2=SPECIES[key]["length"]
 return clampf(inverse_lerp(span.x,span.y,length_cm),0.,1.)

static func quality(key: String,length_cm: float) -> int:
 var base: int={"minnow":1,"dace":2,"crucian":2,"moon":3,"perch":2,"carp":3,"trout":4,"king":4}.get(key,1)
 return mini(5,base+int(size_ratio(key,length_cm)>.77))

static func art(key: String) -> Texture2D:
 var tile:=AtlasTexture.new()
 tile.atlas=load("res://assets/ui/creek_fish.svg")
 tile.region=Rect2(SPECIES.keys().find(key)*128,0,128,82)
 tile.filter_clip=true
 return tile
