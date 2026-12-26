extends RefCounted

const PERIOD := 3
const BULK_ID := "kitchen-batch"
const FEAST_ID := "kitchen-feast"
const LEVELS := [
 {"name":"普通委托","min_qty":1,"max_qty":3,"stars":1,"bonus":20,"xp":12},
 {"name":"精品委托","min_qty":2,"max_qty":5,"stars":3,"bonus":30,"xp":24},
 {"name":"大师委托","min_qty":3,"max_qty":5,"stars":4,"bonus":50,"xp":40},
]
const CUSTOMERS := ["溪谷食堂 · 阿禾","林间茶馆 · 小岚","市集主厨 · 阿栗"]
var data: Dictionary={}

func sync_and_save(farm: Node) -> bool:
 var cycle:=int(farm.day/PERIOD)*PERIOD
 if cycle<PERIOD or cycle<=int(data.get("cycle",0)):return false
 var previous:=data.duplicate(true)
 if not sync(farm):return false
 if farm.save_game():return true
 data=previous
 return false

func sync(farm: Node) -> bool:
 var cycle:=int(farm.day/PERIOD)*PERIOD
 if cycle<PERIOD or cycle<=int(data.get("cycle",0)):return false
 var orders: Dictionary=data.get("orders",{})
 for mail_order in orders.values():
  if not is_serving_order(mail_order.get("id","")) and mail_order.state in ["unread","pending","accepted"]:mail_order.state="expired"
 var rng:=RandomNumberGenerator.new()
 rng.seed=hash([farm.market_seed,cycle])
 var tier:=mini(2,int(farm.kitchen.known_count(farm)/8))
 var options: Dictionary={}
 while tier>=0:
  var limits: Dictionary=LEVELS[tier]
  for recipe in farm.kitchen.RECIPES:
   if not farm.recipe_book.has(recipe):continue
   for quantity in range(limits.max_qty,limits.min_qty-1,-1):
    if _can_prepare(farm,recipe,quantity,limits.stars):
     options[recipe]=quantity
     break
  if not options.is_empty():break
  tier-=1
 if options.is_empty():
  # New farms wait for a known, feasible recipe at the next regular cycle.
  data={"cycle":cycle,"next_day":cycle+PERIOD,"last_recipe":data.get("last_recipe",""),"orders":orders}
  return true
 var pool:=options.keys()
 var previous: String=data.get("last_recipe","")
 if pool.size()>1:pool.erase(previous)
 var key: String=pool[rng.randi_range(0,pool.size()-1)]
 var rule: Dictionary=LEVELS[tier]
 var maximum: int=options[key]
 var id:="dish-%d"%cycle
 orders[id]={"id":id,"mail_id":id,"recipe":key,"tier":tier,"quantity":rng.randi_range(rule.min_qty,maximum),"stars":rule.stars,"bonus":rule.bonus,"xp":rule.xp,"issued":cycle,"deadline":cycle+PERIOD,"state":"unread"}
 data={"cycle":cycle,"next_day":cycle+PERIOD,"last_recipe":key,"orders":orders}
 return true

func _can_prepare(farm: Node,key: String,quantity: int,stars: int) -> bool:
 var ingredients: Dictionary=farm.kitchen.RECIPES[key].ingredients
 var shopping_cost:=0
 var units:=0
 var star_total:=0
 for ingredient in ingredients:
  var required:=int(ingredients[ingredient])*quantity
  units+=required
  if stars==1:
   var missing:=maxi(0,required-int(farm.inventory.get(ingredient,0)))
   if missing>0:shopping_cost+=farm.market.ask(ingredient)*missing
  else:
   # Mirror the kitchen's premium-material policy and rounded average.
   var batches: Array=farm.lots.preview(ingredient,required,1,"",true)
   if batches.is_empty():return false
   for batch in batches:star_total+=int(batch.qty)*int(batch.stars)
 if stars==1:return shopping_cost<=int(farm.coins)
 return roundi(float(star_total)/units)>=stars

func order(id: String) -> Dictionary:
 return data.get("orders",{}).get(id,{})

func is_serving_order(id: String) -> bool:
 return id in [BULK_ID,FEAST_ID]

func restore_open_orders(farm: Node) -> void:
 # Keep finished and in-transit orders, and any order that can still be delivered.
 for row in data.get("orders",{}).values():
  if not row is Dictionary or row.get("state","") not in ["unread","pending","accepted"]:continue
  var key:String=row.get("recipe","")
  if farm.kitchen.RECIPES.has(key) or not farm.PRODUCTS.has(key):continue
  if farm.lots.eligible(key,int(row.stars))>=int(row.quantity):continue
  row.recipe="noodle_flake_soup"

func open_bulk(farm: Node) -> bool:
 if farm.construction.level("kitchen")<2 or farm.paused:return false
 var feast: bool=farm.construction.level("kitchen")>=3
 var id:=FEAST_ID if feast else BULK_ID
 if not order(id).is_empty():return true
 var previous:=data.duplicate(true)
 if not data.has("orders"):data["orders"]={}
 data["orders"][id]={"id":id,"mail_id":id,"recipe":"noodle_flake_soup","tier":1 if feast else 0,
  "quantity":4 if feast else 2,"stars":3 if feast else 1,"bonus":55 if feast else 35,"xp":35 if feast else 20,
  "issued":farm.day,"deadline":farm.day+3,"state":"pending"}
 if not farm.save_game():
  data=previous
  farm.message.emit("委托没有存好，可以再次检查出餐台。")
  return false
 farm.changed.emit()
 return true

func unread() -> int:
 return data.get("orders",{}).values().filter(func(row):return row.state=="unread").size()

func minutes_left(farm: Node,row: Dictionary) -> int:
 if is_serving_order(row.get("id","")):return 1440
 return maxi(0,ceili((int(row.deadline)-farm.day)*1440.-farm.minute))

func time_left_text(farm: Node,row: Dictionary) -> String:
 if is_serving_order(row.get("id","")):return "备齐即可装车"
 var left:=minutes_left(farm,row)
 return "%d 天 %d 小时 %d 分钟"%[int(left/1440.0),int(left%1440/60.0),left%60]

func read_mail(farm: Node,id: String) -> bool:
 var row:=order(id)
 if row.get("state")!="unread" or minutes_left(farm,row)<=0:return false
 return _save_state(farm,row,"pending")

func accept(farm: Node,id: String) -> bool:
 var row:=order(id)
 if row.get("state") not in ["unread","pending"] or minutes_left(farm,row)<=0:return false
 if not _save_state(farm,row,"accepted"):return false
 farm.changed.emit()
 return true

func _save_state(farm: Node,row: Dictionary,state: String) -> bool:
 var previous: String=row.state
 row.state=state
 if farm.save_game():return true
 row.state=previous
 farm.message.emit("存档失败，料理委托状态未更新")
 return false

func submit(farm: Node,id: String) -> bool:
 var row:=order(id)
 if row.get("state")!="accepted" or minutes_left(farm,row)<=0 or not farm.delivery.is_empty():return false
 var inventory: Dictionary=farm.inventory.duplicate(true)
 var lots: Dictionary=farm.inventory_lots.duplicate(true)
 var previous:=row.duplicate(true)
 var batches: Array=farm.lots.take(row.recipe,row.quantity,row.stars,"",false,true)
 if batches.is_empty():
  farm.inventory=inventory
  farm.inventory_lots=lots
  return false
 var base: int=farm.lots.value(row.recipe,batches)
 var value:=roundi(base*(100+int(row.bonus))/100.)
 var shipment: Dictionary=farm.pickup.manifest(value,{row.recipe:row.quantity},{"dish_order_id":id})
 if shipment.is_empty():
  farm.inventory=inventory
  farm.inventory_lots=lots
  farm.message.emit("当前车型不适合这笔订单。可以到车库换车。")
  return false
 row.state="shipping"
 row.batches=batches
 row.locked_quantity=int(row.quantity)
 row.locked_value=shipment["value"]
 row.settled=false
 farm.delivery=shipment
 if not farm.save_game():
  farm.inventory=inventory
  farm.inventory_lots=lots
  data.orders[id]=previous
  farm.delivery.clear()
  farm.message.emit("存档失败，菜品仍在仓库，可以重试提交")
  return false
 farm.changed.emit()
 farm.message.emit("料理委托已装车 · 锁定净货款 %d 金币"%shipment["value"])
 return true

func settle(_farm: Node,payload: Dictionary) -> bool:
 var row:=order(payload.get("dish_order_id",""))
 if row.get("state")!="shipping" or row.get("settled",false):return false
 row.state="done"
 row.settled=true

 return true

func progress(farm: Node) -> String:
 for row in data.get("orders",{}).values():
  if row.state!="accepted":continue
  var timing:=time_left_text(farm,row)
  if not is_serving_order(row.id):timing="剩余 "+timing
  return "料理委托 · %s ×%d · %d 星以上 %d/%d · %s"%[farm.PRODUCTS[row.recipe].name,row.quantity,row.stars,farm.lots.eligible(row.recipe,row.stars),row.quantity,timing]
 return ""
