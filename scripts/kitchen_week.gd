extends RefCounted

const SAVE_KEY := "grove_supper"
const GOALS := [30,80,160,280,430,650]
const GIFTS := [2,3,4,5,6,8]

static func week(farm: Node) -> int:
 return floori((maxi(1,farm.day)-1)/7.0)

static func menu(farm: Node,period: int) -> Array:
 var keys: Array=farm.kitchen.RECIPES.keys()
 var dishes: Array=[]
 for i in 7:dishes.append(keys[(period*7+4+i*5)%keys.size()])
 return dishes

static func ledger(farm: Node) -> Dictionary:
 return farm.progress_data.get(SAVE_KEY,{})

static func current(farm: Node) -> Dictionary:
 var data:=ledger(farm)
 return data if int(data.get("week",-1))==week(farm) else {}

static func _roll(farm: Node) -> Dictionary:
 var data:=ledger(farm).duplicate(true)
 if int(data.get("week",-1))!=week(farm):
  data.week=week(farm)
  data.served=[]
  data.challenge=false
 return data

# Part of the same save as the dish. No points for ordinary repeated batches.
static func served(farm: Node,key: String,first: bool) -> void:
 if not farm.kitchen.RECIPES.has(key):return
 var data:=_roll(farm)
 var gain:=10 if first else 0
 if key in menu(farm,week(farm)).slice(0,6) and key not in data.served:
  data.served.append(key)
  gain+=15
 if not data.get("complete",false) and farm.kitchen.RECIPES.keys().all(func(id):return farm.recipe_book.has(id)):
  data.complete=true
  gain+=80
 if gain>0:
  data.points=int(data.get("points",0))+gain
  farm.progress_data[SAVE_KEY]=data

static func claim(farm: Node,challenge: bool=false,period: int=-1) -> bool:
 var before:=ledger(farm)
 var seeds:int=farm.seeds
 var data:=_roll(farm)
 var points:=int(data.get("points",0))
 if challenge:
  if period!=week(farm) or data.challenge:return false
  data.challenge=true
  data.points=points+35
 else:
  var step:=int(data.get("claimed",0))
  if step>=GOALS.size() or points<GOALS[step]:return false
  farm.seeds+=GIFTS[step]
  data.claimed=step+1
 var existed:bool=farm.progress_data.has(SAVE_KEY)
 farm.progress_data[SAVE_KEY]=data
 if not farm.save_game():
  farm.seeds=seeds
  if existed:farm.progress_data[SAVE_KEY]=before
  else:farm.progress_data.erase(SAVE_KEY)
  return false
 farm.changed.emit()
 return true
