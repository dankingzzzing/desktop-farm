extends RefCounted

const Catalog=preload("res://scripts/fish_catalog.gd")
const Creel=preload("res://scripts/fishing_creel.gd")
const Gear=preload("res://scripts/fishing_progress.gd")
const CHUM_TYPES:=["dough","fruit","worm","mash"]
const CHUM_DURATION:=90
const PATCH_KEY:="fishing_chum"

static func period() -> String:
 if Farm.is_night():return "夜间"
 if Farm.minute<540.:return "清晨"
 if Farm.minute>=1020.:return "黄昏"
 return "白天"

static func activity(zone: String) -> float:
 var rate:=1.
 match period():
  "清晨","黄昏":rate=1.28 if zone!="deep" else 1.04
  "夜间":rate=1.20 if zone=="deep" else .90
  _:rate=1.08 if zone=="open" else .94
 if Farm.weather=="rain":rate*=1.18 if zone=="shore" else 1.10
 return rate

static func clock() -> int:
 return Farm.day*1440+floori(Farm.minute)

static func patch() -> Dictionary:
 var data: Variant=Farm.progress_data.get(PATCH_KEY)
 if not data is Dictionary or data.get("bait","") not in CHUM_TYPES:return {}
 if not data.get("id") is String or typeof(data.get("until")) not in [TYPE_INT,TYPE_FLOAT]:return {}
 var remaining:=int(data.until)-clock()
 return data if remaining>0 and remaining<=CHUM_DURATION else {}

static func chum_at(point: Dictionary) -> String:
 var data:=patch()
 return data.bait if not data.is_empty() and point.id==data.id else ""

static func scatter(point: Dictionary,bait: String,method: String) -> bool:
 if Farm.paused or bait not in CHUM_TYPES or not patch().is_empty() or Creel.available(point)<1:return false
 # The patch and its cost must reach disk in the same save.
 var old: Variant=Farm.progress_data.get(PATCH_KEY)
 Farm.progress_data[PATCH_KEY]={"id":point.id,"bait":bait,"until":clock()+CHUM_DURATION}
 if Gear.use_bait(bait,method):return true
 if old==null:Farm.progress_data.erase(PATCH_KEY)
 else:Farm.progress_data[PATCH_KEY]=old
 return false

static func school(points: Array[Dictionary]) -> Dictionary:
 var best: Dictionary={}
 var score:=-INF
 var slot:=floori(Farm.minute/120.)
 for point in points:
  var stock:=Creel.available(point)
  if stock<=0:continue
  if chum_at(point)!="":return point
  # The same time and stock always produce the same school, even after reload.
  var seed_text:="%s/%d/%d/%d"%[point.id,Farm.market_seed,Farm.day,slot]
  var value:=posmod(hash(seed_text),1000)*.001+activity(point.zone)*1.7+stock*.16
  if value>score:
   best=point
   score=value
 return best

static func adjust(table: Dictionary,point: Dictionary,precision: float,in_school: bool) -> void:
 var food:=chum_at(point)
 var peak:=period() in ["清晨","黄昏"]
 for key in table:
  var spec: Dictionary=Catalog.SPECIES[key]
  var weight:=1.
  if peak and spec.method=="lure":weight*=1.48
  if Farm.is_night() and spec.method=="bottom":weight*=1.38
  if Farm.weather=="rain" and key in ["carp","loach","catfish","trout"]:weight*=1.50
  if point.zone in spec.zones:
   weight*=activity(point.zone)
   if in_school and food in spec.baits:weight*=1.+1.35*precision
  table[key]*=weight

static func royal_spot(point: Dictionary) -> bool:
 return point.kind=="lake" and point.zone=="deep"

static func royal_hint(point: Dictionary,method: String) -> String:
 if not royal_spot(point):return ""
 if Creel.king_today():return "鱼王今日已登记 · 明日再挑战"
 if not Farm.is_night() and Farm.weather!="rain":return "夜潮鲤王 · 夜间或雨天再来"
 if method!="bottom":return "夜潮鲤王 · 改用沉底钓法"
 if chum_at(point)!="mash":
  if not patch().is_empty():return "等当前窝料散尽，再用发酵谷糟打窝"
  return "夜潮鲤王 · 用发酵谷糟打窝"
 return "鱼王就绪 · 瞄准金带，反向带竿两次"

static func royal_ready(point: Dictionary,method: String) -> bool:
 return royal_spot(point) and method=="bottom" and not Creel.king_today() and (Farm.is_night() or Farm.weather=="rain") and chum_at(point)=="mash"
