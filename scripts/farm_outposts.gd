extends RefCounted

const Layout=preload("res://scripts/ranch_layout.gd")
const Fields=preload("res://scripts/farm_fields.gd")
const SAVE_KEY:="outposts"
const REQUIREMENTS:={
 "warehouse_pasture":{"coins":280,"cargo":{"wheat":6},"field":Fields.EXTENSION,"chapter":0,"condition":"开垦扩建田"},
 "south_pasture":{"coins":420,"cargo":{"wool":3},"field":-1,"chapter":2,"condition":"完成溪谷复兴第 2 章"},
 "east_pasture":{"coins":560,"cargo":{"wind_bell":3},"field":Fields.DEW,"chapter":0,"condition":"开垦露水田"}
}
var farm: Node

func setup(owner: Node) -> void:
 farm=owner
 var saved: Variant=farm.progress_data.get(SAVE_KEY,{})
 var developed:={}
 if saved is Dictionary:
  for id in Layout.OUTPOSTS:
   if saved.get(id,false)==true:developed[id]=true
 farm.progress_data[SAVE_KEY]=developed
 for animal in farm.animals:
  if animal.has("outpost") and habitat(animal)==animal.type:animal.erase("outpost")

func is_developed(id: String) -> bool:
 return Layout.OUTPOSTS.has(id) and farm.progress_data.get(SAVE_KEY,{}).get(id,false)==true

func developed_count() -> int:
 return farm.progress_data.get(SAVE_KEY,{}).size()

func habitat(animal: Dictionary) -> String:
 var id: Variant=animal.get("outpost","")
 if id is String and is_developed(id) and Layout.OUTPOSTS[id].animal==animal.type:return id
 return animal.type

func residents(id: String) -> Array:
 return farm.animals.filter(func(animal):return habitat(animal)==id)

func meets_story(id: String) -> bool:
 var rule: Dictionary=REQUIREMENTS[id]
 return (int(rule.field)<0 or farm.fields.is_open(rule.field)) and farm.campaign.chapter()>=int(rule.chapter)

func can_develop(id: String) -> bool:
 if not REQUIREMENTS.has(id) or is_developed(id) or farm.paused or not meets_story(id):return false
 var rule: Dictionary=REQUIREMENTS[id]
 if farm.coins<int(rule.coins):return false
 for key in rule.cargo:
  if int(farm.inventory.get(key,0))<int(rule.cargo[key]):return false
 return true

func develop(id: String) -> bool:
 if not can_develop(id):return false
 var rule: Dictionary=REQUIREMENTS[id]
 var coins: int=farm.coins
 var stock: Dictionary=farm.inventory.duplicate(true)
 var lots: Dictionary=farm.inventory_lots.duplicate(true)
 for key in rule.cargo:farm.lots.take(key,int(rule.cargo[key]),1,"",false,true)
 farm.coins-=int(rule.coins)
 farm.progress_data[SAVE_KEY][id]=true
 if not farm.save_game():
  farm.progress_data[SAVE_KEY].erase(id)
  farm.coins=coins;farm.inventory=stock;farm.inventory_lots=lots
  farm.message.emit("牧场整备未保存，请重试。")
  return false
 farm.changed.emit()
 farm.message.emit("%s已整备，可以迁入%s。"%[Layout.OUTPOSTS[id].name,farm.CATALOG[Layout.OUTPOSTS[id].animal].name])
 return true

func can_move(animal: Dictionary,id: String) -> bool:
 if farm.paused or animal.is_empty():return false
 if id=="":
  return habitat(animal)!=animal.type and farm.habitat_count(animal.type)<farm.habitat_capacity(animal.type)
 return is_developed(id) and Layout.OUTPOSTS[id].animal==animal.type and habitat(animal)!=id and residents(id).size()<Layout.OUTPOST_CAPACITY

func move(animal_id: int,id: String) -> bool:
 var animal: Dictionary=farm.get_animal(animal_id)
 if not can_move(animal,id):return false
 var previous: String=animal.get("outpost","")
 if id=="":animal.erase("outpost")
 else:animal["outpost"]=id
 if not farm.save_game():
  if previous=="":animal.erase("outpost")
  else:animal["outpost"]=previous
  farm.message.emit("迁入安排未保存，请重试。")
  return false
 farm.changed.emit()
 farm.message.emit("%s已迁往%s。"%[animal.name,"主牧场" if id=="" else Layout.OUTPOSTS[id].name])
 return true
