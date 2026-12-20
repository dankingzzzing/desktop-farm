extends RefCounted

# A basket can span several sources. Publish effects only after the whole
# delivery is saved, so a failed write cannot leave phantom rewards or FX.
var farm: Node
var entries: Array[Dictionary]=[]
var sources: Array[Dictionary]=[]
var count:=0
var notes: Array[String]=[]

func _init(owner: Node) -> void:
 farm=owner

func _remember(source: Dictionary) -> void:
 sources.append({"target":source,"previous":source.duplicate(true)})

func _add(item: Dictionary,meta: Dictionary,cared: bool=true) -> void:
 entries.append({"item":item,"meta":meta,"cared":cared})
 count+=int(item.amount)

static func animal_yield(owner: Node,a: Dictionary) -> Dictionary:
 if a.type in ["pig","rabbit","cat","dog"] or int(a.ready)<=0 or owner.is_baby(a):return {}
 if a.has("yield_ready"):return a.yield_ready
 return owner.cultivation.animal_result(a)

static func animal_count(a: Dictionary,meta: Dictionary) -> int:
 if meta.is_empty():return 0
 return int(a.ready) if a.type in ["chicken","duck"] else int(meta.amount)

func animal(a: Dictionary) -> void:
 var meta:=animal_yield(farm,a)
 var n:=animal_count(a,meta)
 if n==0:return
 _remember(a)
 a.erase("yield_ready")
 a.ready=0
 a.progress=0.
 a.egg_clock=0.
 if a.type in ["sheep","alpaca"]:
  a.shorn_at=farm.day*1440.0+farm.minute
  a.fleece_age=0.
 _add({"product":farm.CATALOG[a.type].product,"amount":n,"source":"animal","id":a.id,"stars":meta.stars},meta)

func nest(species: String) -> void:
 var n:=0
 for a in farm.animals:
  if a.type!=species or farm.is_baby(a) or int(a.ready)<=0:continue
  _remember(a)
  n+=int(a.ready)
  a.ready=0
  a.progress=0.
  a.egg_clock=0.
  a.erase("yield_ready")
 if n>0:
  var product: String="duck_egg" if species=="duck" else "egg"
  _add({"product":product,"amount":n,"source":"nest","type":species},{"stars":2})

func hive(index: int) -> void:
 var data: Dictionary=farm.apiary_data.get(str(index),{})
 var n:=int(data.get("ready",0))
 if n<=0:return
 _remember(data)
 data.ready=0
 data.harvests=int(data.harvests)+n
 _add({"source":"apiary","id":index,"product":"honey","amount":n,"xp":n*3},{"stars":2})

func plot(index: int) -> void:
 if index<0 or index>=farm.plots.size() or not farm.construction.plot_open(index):return
 var p: Dictionary=farm.plots[index]
 if p.crop=="" or float(p.progress)<1.:return
 _remember(p)
 var cared: bool=p.watered and not p.get("pests",false) and not p.get("weeds",false)
 var meta: Dictionary=farm.cultivation.result(p)
 _add({"product":p.crop,"amount":meta.amount,"source":"plot","id":index,"stars":meta.stars,
  "variant":meta.variant,"giant":meta.giant},meta,cared)
 p.crop=""
 p.progress=0.
 p.watered=false
 p.moisture=0.
 p.reserve=farm.cultivation.RESERVE_EMPTY
 p.weeds=false
 p.pests=false
 p.weed_mask=0
 p.pest_mask=0
 p.care_clock=0.

func commit(task: bool=true) -> int:
 if count==0:return 0
 var before: Dictionary={}
 for key in ["inventory","inventory_lots","tasks","harvest_records","discovered_crops"]:
  before[key]=farm.get(key).duplicate(true)
 var progress: Dictionary=farm.progress_data
 var stats: Dictionary={"xp":progress.xp,"harvests":progress.harvests,"cared_harvests":progress.cared_harvests,
  "fields":progress.fields.duplicate(true)}
 var seeds: int=farm.seeds
 var coins: int=farm.coins
 farm.lots.reconcile()
 for entry in entries:
  var item: Dictionary=entry.item
  farm.lots.add_reconciled(item.product,item.amount,entry.meta)
  if item.source=="plot":
   farm.harvest_records[item.product]=int(farm.harvest_records.get(item.product,0))+item.amount
   farm.discovered_crops[item.product]=true
   farm.fields.record_harvest(item.product,int(item.stars))
  var reward: String=farm.journey.award(item.xp,false) if item.source=="apiary" else farm.journey.harvest(item,entry.cared,false)
  if reward!="":notes.append(reward)
 if task:
  farm.tasks.harvest=true
  var reward: String=farm._task_reward(false)
  if reward!="":notes.append(reward)
 if not farm.save_game():
  for source in sources:
   source.target.clear()
   source.target.merge(source.previous)
  for key in before:farm.set(key,before[key])
  for key in stats:progress[key]=stats[key]
  farm.seeds=seeds
  farm.coins=coins
  farm.message.emit("收获未保存，产出仍在原处，稍后可以再收。")
  return 0
 for entry in entries:
  var item: Dictionary=entry.item
  if item.source=="plot":farm.farm_action.emit("pluck",item.id)
  farm.harvested.emit(item)
 for note in notes:farm.message.emit(note)
 return count
