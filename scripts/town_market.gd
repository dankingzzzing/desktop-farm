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
   # Keep every recorded price even if its factor was missing. Goods not
   # yet quoted on a past day leave a gap, not a reconstructed market tick.
   if not record["prices"].has(key):
    if int(record["day"])!=farm.day:continue
    var quote=_quote(key,int(record["day"]),float(previous_factors.get(key,1.)),int(previous_prices.get(key,0)),record.get("event",{}))
    record["prices"][key]=quote["price"];record["factors"][key]=quote["factor"]
   if not record["factors"].has(key):record["factors"][key]=float(record["prices"][key])/maxf(1.,float(farm.PRODUCTS[key]["price"]))
   if not record["volumes"].has(key):record["volumes"][key]=40+posmod(key.hash()+int(record["day"])*19,50)
  previous_prices=record["prices"];previous_factors=record["factors"]
 # Older papers may contain only a lead or an abbreviated table. A newer
 # edition of the event deck is not evidence about an earlier publication.
 for issue in farm.market_data["issues"]:
  if not issue.has("stories"):
   issue["stories"]=issue["event"].get("stories",[issue["event"]]).duplicate(true)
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

func _has_quote(key: String,prices: Dictionary) -> bool:
 if not prices.has(key):return false
 # A recipe's sale floor depends on actual ingredient quotes. A historical
 # row predating an ingredient cannot be evaluated with today's base price.
 for ingredient in farm.kitchen.RECIPES.get(key,{}).get("ingredients",{}):
  if not prices.has(ingredient):return false
 return true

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

# The price is the actual sale quote. The event coefficient is a demand
# input, NOT the observed percentage change. A meal can have both a direct
# order and ingredient news; report each headline only once.
func _headline_context(event: Dictionary,key: String) -> Dictionary:
 var ingredients: Dictionary=farm.kitchen.RECIPES.get(key,{}).get("ingredients",{})
 var headlines: Array[String]=[]
 var food_news: Array[String]=[]
 var main_tag:=""
 var strongest:=-1.
 for story in event.get("stories",[event]):
  if not story is Dictionary:continue
  var title:=str(story.get("title",""))
  if title.is_empty():continue
  var effects: Dictionary=story.get("effects",{})
  if effects.has(key):
   var strength:=absf(float(effects[key]))
   if strength>strongest:
    headlines.push_front(title)
    main_tag=str(story.get("tag",""))
    strongest=strength
   else:headlines.append(title)
  else:
   for ingredient in ingredients:
    if effects.has(ingredient):
     food_news.append(title+"（食材）")
     break
 if headlines.is_empty() and not food_news.is_empty():main_tag="食材行情"
 headlines.append_array(food_news)
 return {"event":headlines[0] if not headlines.is_empty() else "","events":headlines,
  "tag":main_tag,"effect":float(event.get("effects",{}).get(key,0.))}

func history(key: String,count: int=21) -> Array:
 var rows: Array=[]
 var days: Array=farm.market_data["days"]
 for d in days.slice(maxi(0,days.size()-count)):
  if int(d["day"])<1 or not _has_quote(key,d["prices"]):continue
  var row:=_headline_context(d.get("event",{}),key)
  row.merge({"day":d["day"],"price":_sale_quote(key,d["prices"]),"volume":d["volumes"].get(key,0)})
  rows.append(row)
 return rows

# Freeze the actual quote and preceding deliveries at press time. Keep this
# separate from the four printed commodity groups: a story may concern wool
# or a prepared meal whose sale price also depends on its ingredients.
func _story_quotes(stories: Array,date: int,prices: Dictionary,previous: Dictionary) -> Dictionary:
 var quotes:={}
 for story in stories:
  for key in story.get("effects",{}):
   if quotes.has(key) or not farm.PRODUCTS.has(key):continue
   var entry:={"price":_sale_quote(key,prices)}
   if _has_quote(key,previous):entry["previous"]=_sale_quote(key,previous)
   var sold:=0
   var bought:=0
   for d in range(maxi(1,date-3),date):
    sold+=int(farm.market_data["sold"].get(str(d),{}).get(key,0))
    bought+=int(farm.market_data["bought"].get(str(d),{}).get(key,0))
   if sold>0:entry["sold"]=sold
   if bought>0:entry["bought"]=bought
   quotes[key]=entry
 return quotes

func _printed_quote(issue: Dictionary,key: String) -> Dictionary:
 if issue.get("story_quotes") is Dictionary:
  var archived: Variant=issue["story_quotes"].get(key)
  if archived is Dictionary:return archived
 # For old editions use only the printed table. Never reconstruct a missing
 # amount from today's recipe, from the base price, or from a percentage.
 var result:={}
 for row in issue.get("table",[]):
  if row.get("key")==key and row.has("price"):
   result["price"]=int(row["price"])
   break
 return result

# Prefer the kitchen dish named by the report, then the recipe that uses
# the most goods in the same order. Keep real quantities in the kitchen data.
func _cook_note(key: String,story: Dictionary) -> String:
 var effects: Dictionary=story["effects"]
 var best:=""
 var score:=0
 for meal in farm.kitchen.RECIPES:
  var ingredients: Dictionary=farm.kitchen.RECIPES[meal]["ingredients"]
  if not ingredients.has(key):continue
  var fit:=effects.size() if effects.has(meal) else 0
  for item in ingredients:
   if effects.has(item):fit+=1
  if fit>score:
   score=fit
   best=meal
 if best.is_empty():return ""
 var n:=int(farm.kitchen.RECIPES[best]["ingredients"][key])
 return "若打算做%s，先留出 %d 份%s。"%[farm.PRODUCTS[best]["name"],n,farm.PRODUCTS[key]["name"]]

func _farm_note(key: String,entry: Dictionary,story: Dictionary,date: int) -> String:
 var name:=str(farm.PRODUCTS[key]["name"])
 var notes: Array[String]=[]
 var sold:=int(entry.get("sold",0))
 var bought:=int(entry.get("bought",0))
 if sold>0:notes.append("送达 %d 份"%sold)
 if bought>0:notes.append("买入 %d 份"%bought)
 var prefix:="" if notes.is_empty() else "刊前 %d 天，农场的%s%s。"%[mini(3,date-1),name,"、".join(notes)]
 if story.get("basketball",false):
  return prefix+"本期有友谊赛。爱打篮球的成年母鸡可在动物详情查看转会费，出车另计油费。"
 if key=="honey":return prefix+"去蜂箱看看封盖的蜜，满箱后要先取蜜才会继续积攒。"
 if key=="wool":return prefix+"去牧场看看绵羊和羊驼，装车前先核对这一趟的净货款。"
 if key=="fish":return prefix+"看一眼仓库里的溪鱼，给厨房留出做香煎溪鱼的两条。"
 if key=="truffle":return prefix+"先翻翻厨房的松露煎蛋卷配方，再决定留几份给晚餐。"
 if farm.kitchen.RECIPES.has(key):return prefix+"翻开厨房的%s配方，对照食材和成品的收购价。"%name
 if float(story["effects"][key])<0.:return prefix+"若厨房正缺%s，先看买入价；报上刊的是收购价。"%name
 var recipe:=_cook_note(key,story)
 return prefix+(recipe if not recipe.is_empty() else "先核对%s的库存和委托，再看装车后的净货款。"%name)

# A paper can outlive the 60-day graph (for instance after a calendar jump).
# An old recipe missing an ingredient price isn't a chart point, either.
func has_chart_point(key: String,date: int) -> bool:
 if not farm.PRODUCTS.has(key) or date<1 or date<=int(farm.day)-60:return false
 for record in farm.market_data["days"]:
  if int(record.day)==date:return _has_quote(key,record.prices)
 return false

# Match only published daily chapters from the same pair. Never open the
# generator to read the next, not-yet-published chapter, even on older saves.
func story_partner(issue: Dictionary,story: Dictionary) -> Dictionary:
 var tag:=str(story.get("tag",""))
 if tag.is_empty():return {}
 var follow:=tag.ends_with("·回访")
 var base:=tag.trim_suffix("·回访")
 var wanted:=base if follow else base+"·回访"
 var date:=int(issue.day)
 var nearest:={}
 var distance:=2147483647
 for edition in farm.market_data.get("issues",[]):
  if edition.kind!="daily":continue
  var offset:=(date-int(edition.day)) if follow else (int(edition.day)-date)
  if offset<=0 or offset>=distance:continue
  var articles: Array=edition.get("stories",[])
  for n in articles.size():
   var other:=str(articles[n].get("tag",""))
   if other!=tag and other!=wanted:continue
   # A repeat of this chapter is a barrier if an intervening issue is gone.
   distance=offset
   nearest={"id":edition.id,"day":edition.day,"index":n,"title":articles[n].title,"previous":follow} if other==wanted else {}
   break
 return nearest

func story_brief(issue: Dictionary,story: Dictionary) -> Dictionary:
 var brief:={"key":"","cause":"","impact":"","action":"","quotes":[]}
 if str(story.get("tag","")).begins_with("明日采购预告"):
  brief["cause"]="采购预告"
  brief["action"]="这则预告没有计入本期报价，实际收购价以当日市集为准。"
  return brief
 var effects: Dictionary=story.get("effects",{})
 var keys: Array=[]
 for item in effects:
  if farm.PRODUCTS.has(item) and not is_zero_approx(float(effects[item])):keys.append(item)
 if keys.is_empty():
  brief["cause"]="街坊见闻"
  brief["action"]="这则消息不影响收购价。"
  return brief
 keys.sort_custom(func(a,b):return absf(float(effects[a]))>absf(float(effects[b])))
 var key: String=keys[0]
 brief["key"]=key
 var name:=str(farm.PRODUCTS[key]["name"])
 var cause:=name+("需求增加" if effects[key]>0 else "供货宽松")
 var related:=false
 var opposite:=false
 for other in issue.get("stories",[]):
  if other.get("title")==story.get("title"):continue
  var also:=float(other.get("effects",{}).get(key,0.))
  if is_zero_approx(also):continue
  related=true
  if also*effects[key]<0:opposite=true
 if related:cause+=(" · 另有反向消息" if opposite else " · 同期消息叠加")
 brief["cause"]=cause
 var figures: Array[String]=[]
 for item in keys:
  var entry:=_printed_quote(issue,item)
  var bid:={"key":item}
  for field in ["price","previous"]:
   if entry.has(field):bid[field]=int(entry[field])
  brief.quotes.append(bid)
  if item==key:brief["action"]=_farm_note(key,entry,story,int(issue["day"]))
  if not entry.has("price"):continue
  var prior:="%d→"%int(entry.previous) if entry.has("previous") else ""
  figures.append("%s %s%d"%[farm.PRODUCTS[item]["name"],prior,int(entry.price)])
 brief["impact"]=" · ".join(figures)
 return brief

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
 var previous: Dictionary={}
 var days: Array=farm.market_data["days"]
 if day_value>1 and days.size()>=2 and int(days[-2]["day"])==day_value-1:
  previous=days[-2]["prices"]
 var table:=[]
 for group in Catalog.GROUPS.slice(0,4):
  for key in group["keys"]:
   var bid:=_sale_quote(key,record["prices"])
   var row:={"key":key,"price":bid,"change":0.}
   if _has_quote(key,previous):
    var prior:=_sale_quote(key,previous)
    row["change"]=(float(bid)-prior)/maxf(1.,prior)*100.
   else:row["no_previous"]=true
   table.append(row)
 table.sort_custom(func(a,b):return absf(a.change)>absf(b.change))
 var receipts:=0
 var first_day:=maxi(1,day_value-7)
 # All three editions are printed at opening, before today's truck arrives.
 for d in range(first_day,day_value):receipts+=int(farm.market_data["revenue"].get(str(d),0))
 var retrospective:=[]
 for day_record in farm.market_data["days"]:
  if first_day<=int(day_record["day"]) and int(day_record["day"])<day_value:
   retrospective.append({"day":day_record["day"],"title":day_record["event"]["title"]})
 var event: Dictionary=record["event"]
 var stories: Array=event.get("stories",[event])
 farm.market_data["issues"].append({
  "id":id,"kind":kind,"day":day_value,"minute":0,"event":event.duplicate(true),
  "stories":stories.duplicate(true),"story_quotes":_story_quotes(stories,day_value,record["prices"],previous),
  "retrospective":retrospective,"table":table,"classified_table":true,
  "weather":farm.weather,"revenue":receipts,"completed":int(farm.progress_data.get("completed",0))})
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
 var month:=3+floori((day_value+13)/28.)
 var year:=1+floori(month/12.)
 var prefix:="溪谷历 · " if year==1 else "溪谷历 · 第%d年 "%year
 return prefix+"%d月%d日"%[posmod(month,12)+1,posmod(day_value+13,28)+1]
