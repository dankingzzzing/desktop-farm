extends RefCounted

const Events=preload("res://scripts/market_events.gd")
const Catalog=preload("res://scripts/market_catalog.gd")
var farm: Node

func setup(owner_farm: Node) -> void:
 farm=owner_farm
 var defaults={"days":[],"issues":[],"sold":{},"bought":{},"revenue":{},"read":{},"last_day":-99}
 for key in defaults:
  if not farm.market_data.has(key):farm.market_data[key]=defaults[key]
 # Preserve already quoted prices when loading an older intraday save. There is
 # one immutable quotation per date from now on, including the migration day.
 var previous_prices={};var previous_factors={}
 for record in farm.market_data["days"]:
  if record.has("close"):record["prices"]=record["close"].duplicate(true);record.erase("close")
  if not record.has("factors"):record["factors"]={}
  if not record.has("volumes"):record["volumes"]={}
  for key in farm.PRODUCTS:
   if key=="hodgepodge" and int(record["day"])==farm.day:record["prices"][key]=1;record["factors"][key]=1.
   # New commodities receive seeded historical quotes, never a row of base prices.
   if not record["prices"].has(key) or (not record["factors"].has(key) and int(record["day"])!=farm.day):
    var quote=_quote(key,int(record["day"]),float(previous_factors.get(key,1.)),int(previous_prices.get(key,0)),record.get("event",{}))
    record["prices"][key]=quote["price"];record["factors"][key]=quote["factor"]
   if not record["factors"].has(key):record["factors"][key]=float(record["prices"][key])/maxf(1.,float(farm.PRODUCTS[key]["price"]))
   if not record["volumes"].has(key):record["volumes"][key]=40+posmod(key.hash()+int(record["day"])*19,50)
  previous_prices=record["prices"];previous_factors=record["factors"]
 for issue in farm.market_data["issues"]:
  if not issue.has("stories"):
   issue["stories"]=_legacy_stories(issue["event"],int(issue["day"]))
  if not issue.get("classified_table",false):
   var matching=farm.market_data["days"].filter(func(row):return int(row["day"])==int(issue["day"]))
   if not matching.is_empty():
    var quote: Dictionary=matching[0];var previous=farm.market_data["days"].filter(func(row):return int(row["day"])==int(issue["day"])-1)
    var keys=Catalog.group("vegetables")["keys"]+Catalog.group("meat")["keys"]+Catalog.group("dairy")["keys"]+Catalog.group("fruit")["keys"]
    for key in keys:
     if issue["table"].any(func(item):return item["key"]==key):continue
     var bid=int(quote["prices"][key]);var prior=int(previous[0]["prices"].get(key,bid)) if not previous.is_empty() else bid
     issue["table"].append({"key":key,"price":bid,"change":(float(bid)-prior)/maxf(1.,prior)*100.})
   issue["classified_table"]=true
 farm.market_data.erase("intraday")
 sync()

func _event(day_value: int) -> Dictionary:
 var event=Events.bundle(farm.market_seed,day_value)
 for meal in farm.kitchen.RECIPES:
  if event["effects"].has(meal):continue
  var pressure=0.;var cost=0.
  for ingredient in farm.kitchen.RECIPES[meal]["ingredients"]:
   var weight=float(farm.PRODUCTS[ingredient]["price"])*int(farm.kitchen.RECIPES[meal]["ingredients"][ingredient]);cost+=weight
   pressure+=float(event["effects"].get(ingredient,0.))*weight
  if cost>0. and absf(pressure/cost)>.035:event["effects"][meal]=pressure/cost*.55
 return event

func _legacy_stories(lead: Dictionary,day_value: int) -> Array:
 var stories=[lead.duplicate(true)]
 var supplemental=Events.bundle(farm.market_seed,day_value)["stories"]
 for item in supplemental:
  if item["title"]==lead["title"]:continue
  var report: Dictionary=item.duplicate(true);report["effects"]={};report["tag"]="明日采购预告 · "+report["tag"]
  report["body"]="以下为次日采购计划，尚未计入本期已锁定的报价。"+report["body"];stories.append(report)
  if stories.size()>=3:break
 return stories

func _quote(key: String,date: int,previous_factor: float,previous_price: int,event: Dictionary) -> Dictionary:
 var base=float(farm.PRODUCTS[key]["price"])
 if key=="hodgepodge":return {"price":1,"factor":1.}
 var rng=RandomNumberGenerator.new();rng.seed=farm.market_seed+date*15497+key.hash()*17
 var effect=float(event.get("effects",{}).get(key,0.))
 var pressure=0.;var demand=0.
 for lag in range(1,4):
  pressure+=minf(.10,int(farm.market_data["sold"].get(str(date-lag),{}).get(key,0))*.0015)/lag
  demand+=minf(.08,int(farm.market_data["bought"].get(str(date-lag),{}).get(key,0))*.001)/lag
 var seasonal=.035*sin(date*.23+float(posmod(key.hash(),31))*.21)
 var target=1.+seasonal+effect-pressure+demand
 var factor=clampf(previous_factor*.80+target*.20+rng.randf_range(-.017,.017),.65,1.60)
 var quote=maxi(1,roundi(base*factor))
 if previous_price>0:
  var limit=maxi(1,ceili(previous_price*(.035 if absf(effect)<.02 else .13)))
  if absf(effect)>=.12:
   limit=maxi(limit,2)
   quote=previous_price+(1 if effect>0 else -1)*maxi(2,roundi(previous_price*absf(effect)*.40))
  quote=clampi(quote,maxi(1,previous_price-limit),previous_price+limit)
  quote=clampi(quote,maxi(1,floori(base*.65)),maxi(2,ceili(base*1.60)))
  # Integer coins need a one-coin tick for cheap produce to visibly move each day.
  if quote==previous_price:
   var direction=1 if (effect>.015 or (absf(effect)<.015 and rng.randf()>.5)) else -1
   if quote<=ceili(base*.67):direction=1
   if quote>=floori(base*1.55):direction=-1
   quote=maxi(1,quote+direction)
 return {"price":quote,"factor":float(quote)/maxf(1.,base)}

func sync() -> void:
 var days: Array=farm.market_data["days"]
 var opening=days.is_empty()
 var first: int=int(days.back()["day"])+1 if not days.is_empty() else -13
 for d in range(maxi(first,farm.day-61),farm.day+1):_day(d)
 if int(farm.market_data["last_day"])!=farm.day:
  farm.market_data["last_day"]=farm.day
  _issue("daily",farm.day)
  if opening or farm.day==1 or posmod(farm.day-1,7)==0:_issue("weekly",farm.day)
  if posmod(farm.day,5)==0:_issue("extra",farm.day)

func _day(day_value: int) -> void:
 var days: Array=farm.market_data["days"];var previous: Dictionary=days.back()["factors"] if not days.is_empty() else {}
 var old: Dictionary=days.back()["prices"] if not days.is_empty() else {}
 var event=_event(day_value);var factors={};var prices={};var volumes={}
 for key in farm.PRODUCTS:
  var quote=_quote(key,day_value,float(previous.get(key,1.)),int(old.get(key,0)),event)
  factors[key]=quote["factor"];prices[key]=quote["price"];volumes[key]=25+posmod(day_value*19+key.hash(),66)
 days.append({"day":day_value,"factors":factors,"prices":prices,"volumes":volumes,"event":event})
 while days.size()>62:days.pop_front()

func price(key: String,on_day: int=-1) -> int:
 var target: int=farm.day if on_day<0 else on_day
 if farm.market_data["days"].is_empty() or int(farm.market_data["days"].back()["day"])<target:sync()
 for record in farm.market_data["days"]:
  if int(record["day"])==target:return _sale_quote(key,record["prices"])
 return _sale_quote(key,{})

func _sale_quote(key: String,prices: Dictionary) -> int:
 var quote := int(prices.get(key,farm.PRODUCTS.get(key,{"price":0})["price"]))
 if key=="hodgepodge":return 1
 if not farm.kitchen.RECIPES.has(key):return quote
 var cost := _ingredient_value(key,prices)
 return maxi(quote,ceili(cost*1.5))

func _ingredient_value(key: String,prices: Dictionary) -> int:
 var total := 0
 var ingredients: Dictionary=farm.kitchen.RECIPES[key]["ingredients"]
 for ingredient in ingredients:
  var bid := int(prices.get(ingredient,farm.PRODUCTS[ingredient]["price"]))
  total+=bid*int(ingredients[ingredient])
 return total

func cooking_preview(key: String,amount: int) -> Dictionary:
 var recipe: Dictionary=farm.kitchen.RECIPES[key]
 var original_value := 0
 for ingredient in recipe["ingredients"]:
  original_value+=price(ingredient)*int(recipe["ingredients"][ingredient])*amount
 var sale_value := price(key)*amount
 return {"ingredients":original_value,"sale":sale_value,"profit":sale_value-original_value,
  "seconds":float(recipe["seconds"])*sqrt(float(amount))*farm.campaign.cook_time()}

func ask(key: String) -> int:
 var bid=price(key)
 return maxi(bid+1,ceili(bid*1.12))

func history(key: String,count: int=21) -> Array:
 var rows=[]
 for d in farm.market_data["days"]:
  if int(d["day"])<1:continue
  rows.append({"day":d["day"],"price":_sale_quote(key,d["prices"]),"volume":d["volumes"].get(key,0)})
 return rows.slice(maxi(0,rows.size()-count))

func buy_goods(key: String,amount: int) -> bool:
 if not farm.PRODUCTS.has(key) or amount<1 or amount>999:return false
 var total=ask(key)*amount
 if farm.coins<total:farm.message.emit("金币还差 %d，可以少买一些"%(total-farm.coins));return false
 farm.coins-=total;farm.lots.add(key,amount)
 var date=str(farm.day);var entries: Dictionary=farm.market_data["bought"].get(date,{})
 entries[key]=int(entries.get(key,0))+amount;farm.market_data["bought"][date]=entries
 farm.changed.emit();farm.save_game();farm.message.emit("买入 %d 份%s · 支付 %d 金币"%[amount,farm.PRODUCTS[key]["name"],total]);return true

func sell_goods(key: String,amount: int) -> bool:
 if not farm.PRODUCTS.has(key) or amount<1 or amount>999:return false
 if not farm.delivery.is_empty():farm.message.emit("皮卡送货中，回来后再装下一车");return false
 if amount>farm.pickup.capacity():farm.message.emit("这辆皮卡每趟可载 %d 份，请减少出售数量。"%farm.pickup.capacity());return false
 if int(farm.inventory.get(key,0))<amount:farm.message.emit("仓库里的数量还不够");return false
 var counts: Dictionary=farm.inventory.duplicate(true)
 var goods: Dictionary=farm.inventory_lots.duplicate(true)
 var chosen=farm.lots.take(key,amount)
 if chosen.is_empty():return false
 var value: int=farm.lots.value(key,chosen)
 var shipment: Dictionary=farm.pickup.manifest(value,{key:amount},{"market_trade":true})
 if shipment.is_empty():
  farm.inventory=counts
  farm.inventory_lots=goods
  farm.message.emit("净货款不足。多装一些或换省油的车。")
  return false
 farm.delivery=shipment
 if not farm.save_game():
  farm.inventory=counts
  farm.inventory_lots=goods
  farm.delivery.clear()
  farm.message.emit("运单未保存，货物已放回仓库。")
  return false
 farm.changed.emit()
 farm.message.emit("已装车 %d 份%s · 油费 %d · 净到账 %d 金币"%[amount,farm.PRODUCTS[key]["name"],shipment["fuel_cost"],shipment["value"]])
 return true

func animal_quote(a: Dictionary) -> int:
 if a.is_empty() or a["type"]!="chicken" or farm.is_baby(a) or a.get("hobby","")!="basketball":return 0
 var event: Dictionary=farm.market_data["days"].back()["event"]
 return roundi(farm.CATALOG["chicken"]["price"]*(2.4 if bool(event.get("basketball",false)) or int(event.get("drawing",-1))==1 else .75))

func change(key: String) -> float:
 var previous=price(key,farm.day-1)
 return (float(price(key))-previous)/maxf(1.,previous)*100.

func record_sale(cargo: Dictionary,value: int) -> void:
 var date=str(farm.day);var volumes: Dictionary=farm.market_data["sold"].get(date,{})
 for key in cargo:volumes[key]=int(volumes.get(key,0))+int(cargo[key])
 farm.market_data["sold"][date]=volumes
 farm.market_data["revenue"][date]=int(farm.market_data["revenue"].get(date,0))+value

func _issue(kind: String,day_value: int) -> void:
 var id="%s/%d"%[kind,day_value]
 if farm.market_data["issues"].any(func(i):return i["id"]==id):return
 var record: Dictionary=farm.market_data["days"].back()
 var movers: Array=Catalog.group("vegetables")["keys"].duplicate()+Catalog.group("meat")["keys"]+Catalog.group("dairy")["keys"]+Catalog.group("fruit")["keys"];movers.sort_custom(func(a,b):return absf(change(a))>absf(change(b)))
 var table=[]
 for key in movers:table.append({"key":key,"price":price(key),"change":change(key)})
 var receipts=0
 var through=day_value-1 if kind=="weekly" else day_value
 for d in range(through-6,through+1):receipts+=int(farm.market_data["revenue"].get(str(d),0))
 var retrospective=[]
 for day_record in farm.market_data["days"]:
  if int(day_record["day"])>=day_value-7 and int(day_record["day"])<day_value:retrospective.append({"day":day_record["day"],"title":day_record["event"]["title"]})
 farm.market_data["issues"].append({"id":id,"kind":kind,"day":day_value,"minute":0,"event":record["event"].duplicate(true),"stories":record["event"].get("stories",_legacy_stories(record["event"],day_value)).duplicate(true),"retrospective":retrospective,"table":table,"weather":farm.weather,"revenue":receipts,"completed":int(farm.progress_data.get("completed",0))})
 while farm.market_data["issues"].size()>45:farm.market_data["issues"].pop_front()

func unread() -> int:
 var n=0
 for issue in farm.market_data.get("issues",[]):
  if not farm.market_data["read"].get(issue["id"],false):n+=1
 return n

func read_issue(id: String) -> void:
 if farm.market_data["read"].get(id,false):return
 farm.market_data["read"][id]=true;farm.changed.emit();farm.save_game()

func calendar(day_value: int) -> String:
 return "溪谷历 · %d月%d日"%[4+floori((day_value+13)/28.),posmod(day_value+13,28)+1]
