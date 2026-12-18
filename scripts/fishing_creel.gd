extends RefCounted

const Catalog=preload("res://scripts/fish_catalog.gd")
const Gear=preload("res://scripts/fishing_progress.gd")

static func records() -> Dictionary:
 var data: Variant=Farm.progress_data.get("fish_records",{})
 return data if data is Dictionary else {}

static func record_for(key: String) -> Dictionary:
 var row: Variant=records().get(key,{})
 return row if row is Dictionary else {}

static func _taken_today() -> Dictionary:
 var state: Variant=Farm.progress_data.get("fishing_water",{})
 if not state is Dictionary or int(state.get("day",-1))!=Farm.day:return {}
 var taken: Variant=state.get("taken",{})
 return taken if taken is Dictionary else {}

static func available(point: Dictionary) -> int:
 var id: String=point["id"]
 var base: int={"creek":3,"pond":4,"lake":4}[point["kind"]]
 var daily_stock:=base+posmod(hash(id)+Farm.day*7+Farm.market_seed,3)
 return maxi(0,daily_stock-maxi(0,int(_taken_today().get(id,0))))

static func landed(key: String,length: float) -> Dictionary:
 # Honor the one-shot bonus from an old save without reopening the workbench.
 var legacy: Variant=Farm.progress_data.get("valley_lab")
 var luck: bool=legacy is Dictionary and legacy.get("fortune_armed",false)==true
 var stars:=mini(5,Catalog.quality(key,length)+int(luck))
 var row:=record_for(key)
 return {"species":key,"length":length,"stars":stars,"mass":Catalog.mass(key,length),"luck":luck,
  "first":int(row.get("count",0))==0,"best":length>float(row.get("best",0.))}

# A small conservation grant for variety, limited to one per farm day.
static func releases_today() -> Array:
 var state: Variant=Farm.progress_data.get("release_survey")
 if not state is Dictionary or state.get("day")!=Farm.day or not state.get("species") is Array:return []
 return state.species

static func survey_hint(key: String) -> String:
 var list:=releases_today()
 if list.size()>=2:return "今日护溪已完成"
 if key in list:return "这条鱼已登记，换一种放流"
 if list.is_empty():return "护溪 · 今日放流两种鱼，获木料和石料各 2"
 return "放流即可完成护溪 · 木料和石料各 2"

static func settle(catch_data: Dictionary,point: Dictionary,keep: bool,at: Vector3) -> bool:
 var key: String=catch_data["species"]
 var length: float=catch_data["length"]
 var stars: int=catch_data["stars"]
 var old_survey: Variant=Farm.progress_data.get("release_survey")
 var materials: Dictionary=Farm.construction.data().materials
 var old_wood: int=materials.wood
 var old_stone: int=materials.stone
 var survey_reward:=""
 if not keep:
  var list:=releases_today().duplicate()
  if list.size()<2 and key not in list:
   list.append(key)
   Farm.progress_data.release_survey={"day":Farm.day,"species":list}
   if list.size()==2:
    Farm.construction.operations.grant_materials(2,2)
    survey_reward="护溪完成 · 木料 +%d · 石料 +%d"%[materials.wood-old_wood,materials.stone-old_stone]
 var old_records:=records()
 var old_water: Variant=Farm.progress_data.get("fishing_water")
 var old_row:=record_for(key)
 var next_records:=old_records.duplicate()
 var count:=maxi(0,int(old_row.get("count",0)))+1
 var released:=clampi(int(old_row.get("released",0)),0,count-1)+int(not keep)
 next_records[key]={"count":count,"released":released,"best":maxf(length,float(old_row.get("best",0.))),
  "mass":maxf(float(catch_data["mass"]),float(old_row.get("mass",0.))),"stars":maxi(stars,int(old_row.get("stars",1)))}
 var gear:=Gear.data()
 var gear_xp: int=gear["xp"]
 var ranch_xp: int=Farm.progress_data.get("xp",0)
 var seeds: int=Farm.seeds
 var stock: Dictionary={}
 var lots: Dictionary={}
 var reward: String=""
 Farm.progress_data["fish_records"]=next_records
 var xp:=Gear.award(stars,Catalog.size_ratio(key,length),keep)
 if keep:
  var taken:=_taken_today().duplicate()
  var id: String=point["id"]
  taken[id]=int(taken.get(id,0))+1
  Farm.progress_data["fishing_water"]={"day":Farm.day,"taken":taken}
  stock=Farm.inventory.duplicate(true)
  lots=Farm.inventory_lots.duplicate(true)
  Farm.lots.add("fish",1,catch_data)
  reward=Farm.journey.award(5,false)
 var legacy: Variant=Farm.progress_data.get("valley_lab")
 var spent_luck: bool=bool(catch_data.get("luck",false)) and legacy is Dictionary and legacy.get("fortune_armed",false)==true
 if spent_luck:legacy["fortune_armed"]=false
 if not Farm.save_game():
  if old_survey==null:Farm.progress_data.erase("release_survey")
  else:Farm.progress_data.release_survey=old_survey
  materials.wood=old_wood
  materials.stone=old_stone
  Farm.progress_data["fish_records"]=old_records
  gear["xp"]=gear_xp
  if keep:
   if old_water==null:Farm.progress_data.erase("fishing_water")
   else:Farm.progress_data["fishing_water"]=old_water
   Farm.inventory=stock
   Farm.inventory_lots=lots
   Farm.progress_data["xp"]=ranch_xp
   Farm.seeds=seeds
  if spent_luck:legacy["fortune_armed"]=true
  return false
 catch_data["xp"]=xp
 catch_data["survey_reward"]=survey_reward
 if keep:
  if not reward.is_empty():Farm.message.emit(reward)
  Farm.harvested.emit({"product":"fish","species":key,"source":"fishing","position":at,"amount":1,"stars":stars,"xp":5})
 Farm.changed.emit()
 return true
