extends RefCounted

const SAVE_KEY := "pickup"
const FLEET := [
 {"name":"载货单车","cost":0,"capacity":8,"time":14.,"fuel":0,"load_rate":8,"warehouse":0,"detail":"零油费 · 适合小批订单"},
 {"name":"箱斗三轮车","cost":74,"capacity":14,"time":10.8,"fuel":1,"load_rate":9,"warehouse":0,"detail":"省油好装 · 适合混装农货"},
 {"name":"溪谷皮卡","cost":178,"capacity":22,"time":8.6,"fuel":2,"load_rate":12,"warehouse":1,"detail":"当日快送 · 可加装动力和货架"},
 {"name":"长箱货车","cost":490,"capacity":52,"time":12.5,"fuel":4,"load_rate":17,"warehouse":2,"detail":"大宗运力 · 小单时油费较高"}
]
const FUEL_PRICE:=3
const DEFAULT := "sage"
const PAINTS := {
 "sage":{"name":"苔原绿","body":"6e9b85","roof":"eee0b9","cost":0},
 "berry":{"name":"莓果红","body":"aa5f52","roof":"f2d9b7","cost":38},
 "wheat":{"name":"麦穗黄","body":"c6a062","roof":"efe3bd","cost":46},
 "harbor":{"name":"港湾蓝","body":"536f89","roof":"d7e0e5","cost":58},
}
const PARTS := {
 "engine":{"name":"动力","stages":[
  {"name":"保养发动机","cost":85,"warehouse":1},
  {"name":"换装强化动力","cost":160,"warehouse":2},
 ]},
 "rack":{"name":"车斗","stages":[
  {"name":"加装侧护栏","cost":95,"warehouse":1},
  {"name":"换装扩容货架","cost":175,"warehouse":2},
 ]},
}

var farm: Node

func setup(owner: Node,fresh: bool=false) -> void:
 farm=owner
 var raw: Variant=farm.progress_data.get(SAVE_KEY)
 var source: Dictionary=raw if raw is Dictionary else {}
 var legacy:=bool(source.get("owned",not fresh and source.is_empty()))
 var unlocked:=_tier(source.get("unlocked",2 if legacy else 0),3)
 var active:=mini(unlocked,_tier(source.get("active",unlocked),3))
 var unlocks: Array[String]=[DEFAULT]
 if source.get("paints") is Array:
  for id in source["paints"]:
   if id is String and PAINTS.has(id) and id not in unlocks:unlocks.append(id)
 var selected: String=str(source.get("paint",DEFAULT))
 farm.progress_data[SAVE_KEY]={"unlocked":unlocked,"active":active,"paints":unlocks,"paint":selected if selected in unlocks else DEFAULT,
  "engine":_tier(source.get("engine")) if unlocked>=2 else 0,"rack":_tier(source.get("rack")) if unlocked>=2 else 0}

func _tier(value: Variant,last: int=2) -> int:
 return int(clampf(float(value),0.,last)) if (value is float or value is int) and is_finite(float(value)) else 0

func data() -> Dictionary:
 return farm.progress_data[SAVE_KEY]

func owned() -> bool:
 return int(data()["unlocked"])>=2

func selected() -> int:
 return int(data()["active"])

func vehicle() -> Dictionary:
 return FLEET[selected()]

func capacity() -> int:
 var extra: int=[0,8,18][data()["rack"]] if selected()==2 else 0
 return int(vehicle()["capacity"])+extra

func seconds() -> float:
 return travel_seconds(data())

static func travel_seconds(settings: Dictionary) -> float:
 var tier:=clampi(int(settings.get("active",0)),0,FLEET.size()-1)
 var upgrade:=clampi(int(settings.get("engine",0)),0,2) if tier==2 else 0
 return float(FLEET[tier].time)-upgrade*1.35

func duration(shipment: Dictionary) -> float:
 var recorded: Variant=shipment.get("duration",9.)
 return clampf(float(recorded),3.,20.) if (recorded is int or recorded is float) and is_finite(float(recorded)) else 9.

func appearance() -> Dictionary:
 return PAINTS[data()["paint"]]

func fuel_units(units: int,tier: int=-1) -> int:
 var spec: Dictionary=FLEET[selected() if tier<0 else tier]
 var base:=int(spec["fuel"])
 if base==0 or units<1:return 0
 return base+floori(float(units-1)/float(spec["load_rate"]))

func net(gross: int,units: int) -> int:
 return maxi(0,gross-fuel_units(units)*FUEL_PRICE)

func cargo_units(cargo: Dictionary) -> int:
 var units:=0
 for count in cargo.values():units+=maxi(0,int(count))
 return units

func manifest(value: int,cargo: Dictionary,details: Dictionary={}) -> Dictionary:
 var units:=cargo_units(cargo)+int(details.get("live_transfer",false))
 var fuel:=fuel_units(units)
 var payment:=net(value,units)
 if units>capacity() or units<1 or payment<=0:return {}
 var travel:=seconds()
 var report: Dictionary={"value":payment,"gross":value,"fuel_units":fuel,"fuel_cost":fuel*FUEL_PRICE,
  "vehicle":selected(),"seconds":travel,"duration":travel,"cargo":cargo.duplicate(),"quote_day":farm.day}
 report.merge(details)
 return report

func preview_bulk() -> Dictionary:
 var available:=capacity()
 var remaining:=available
 var total:=0
 var cargo: Dictionary={}
 for key in farm.PRODUCTS:
  if remaining<=0:break
  var count:=mini(remaining,int(farm.inventory.get(key,0)))
  if count<=0:continue
  var batches: Array=farm.lots.preview(key,count)
  if batches.is_empty():continue
  cargo[key]=count
  total+=int(farm.lots.value(key,batches))
  remaining-=count
 var units:=available-remaining
 var gross: int=farm.warehouse_quote(total)
 return {"units":units,"gross":gross,"value":net(gross,units),"fuel_cost":fuel_units(units)*FUEL_PRICE,"cargo":cargo}

func next_vehicle() -> Dictionary:
 var tier:=int(data()["unlocked"])+1
 return FLEET[tier] if tier<FLEET.size() else {}

func purchase_reason() -> String:
 var entry:=next_vehicle()
 if entry.is_empty():return "车队已全部解锁。"
 if farm.construction.level("warehouse")<int(entry["warehouse"]):
  return "先把仓库建至 Lv.%d。"%entry["warehouse"]
 return _spend_reason(int(entry["cost"]))

func part_reason(key: String) -> String:
 if not PARTS.has(key):return "找不到这个部件。"
 if selected()!=2:return "切换至皮卡后可安装这组部件。"
 var index: int=data()[key]
 var stages: Array=PARTS[key]["stages"]
 if index>=stages.size():return "已改装到最高级。"
 var part: Dictionary=stages[index]
 if farm.construction.level("warehouse")<int(part["warehouse"]):return "先升级到装卸仓库。"
 return _spend_reason(part["cost"])

func paint_reason(id: String) -> String:
 if not PAINTS.has(id):return "找不到这款涂装。"
 if data()["paint"]==id:return "当前涂装。"
 return _spend_reason(0 if id in data()["paints"] else PAINTS[id]["cost"])

func _spend_reason(cost: int) -> String:
 if not farm.delivery.is_empty():return "等运货车回来再操作。"
 if farm.paused:return "恢复农场时间后可操作。"
 if farm.coins<cost:return "还差 %d 金币。" % (cost-farm.coins)
 return ""

func purchase() -> bool:
 var reason:=purchase_reason()
 if not reason.is_empty():return _deny(reason)
 var next:=data().duplicate(true)
 var entry:=next_vehicle()
 next["unlocked"]=int(next["unlocked"])+1
 next["active"]=next["unlocked"]
 return _commit(next,entry["cost"],"%s已停进农场。"%entry["name"])

func select_vehicle(tier: int) -> bool:
 if tier<0 or tier>int(data()["unlocked"]) or tier==selected():return false
 var reason:=_spend_reason(0)
 if not reason.is_empty():return _deny(reason)
 var next:=data().duplicate(true)
 next["active"]=tier
 return _commit(next,0,"本趟使用%s。"%FLEET[tier]["name"])

func upgrade(key: String) -> bool:
 var reason:=part_reason(key)
 if not reason.is_empty():return _deny(reason)
 var next:=data().duplicate(true)
 var part: Dictionary=PARTS[key]["stages"][next[key]]
 next[key]+=1
 return _commit(next,part["cost"],"%s已安装。"%part["name"])

func paint(id: String) -> bool:
 var reason:=paint_reason(id)
 if not reason.is_empty():return _deny(reason)
 var next:=data().duplicate(true)
 var cost:=0
 if id not in next["paints"]:
  next["paints"].append(id)
  cost=PAINTS[id]["cost"]
 next["paint"]=id
 return _commit(next,cost,"涂装已换成%s。"%PAINTS[id]["name"])

func _deny(reason: String) -> bool:
 farm.message.emit(reason)
 return false

func _commit(next: Dictionary,cost: int,copy: String) -> bool:
 var before:=data()
 farm.progress_data[SAVE_KEY]=next
 farm.coins-=cost
 if not farm.save_game():
  farm.progress_data[SAVE_KEY]=before
  farm.coins+=cost
  return _deny("车库更改未保存，金币已退回。")
 farm.changed.emit()
 farm.message.emit(copy)
 return true
