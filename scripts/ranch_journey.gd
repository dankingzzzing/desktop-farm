extends RefCounted

const Nursery=preload("res://scripts/flower_house.gd")

const THRESHOLDS:=[0,45,120,240,420,680]
const DECOR:={
 "flowers":{"name":"一簇野花","asset":"woodland_flowers","price":18,"level":1,"scale":.65,"radius":.45},
 "porch_trough":{"name":"矮木花槽","asset":"porch_flower_trough_cc0","price":34,"level":1,"scale":1.,"radius":.62},
 "crate":{"name":"收获木箱","asset":"farm_crate","price":28,"level":2,"scale":.75,"radius":.52},
 "bench":{"name":"午后长椅","asset":"bench","price":65,"level":3,"scale":.85,"radius":1.0},
 "cart":{"name":"向日葵小推车","asset":"garden_cart","price":90,"level":4,"scale":.80,"radius":1.25},
 "barrel":{"name":"橡木小桶","asset":"ranch_barrel","price":35,"level":2,"scale":.70,"radius":.48},
 "fern":{"name":"溪边蕨丛","asset":"woodland_fern","price":12,"level":1,"scale":.83,"radius":.32},
 "lamp":{"name":"暖光庭灯","asset":"night_lantern","price":32,"level":1,"scale":1.35,"radius":.26},
 "mushrooms":{"name":"蘑菇家族","asset":"forest_mushrooms","price":22,"level":2,"scale":1.1,"radius":.34},
 "wood":{"name":"冬日柴堆","asset":"firewood_stack","price":34,"level":2,"scale":.78,"radius":.57},
 "watch":{"name":"守田稻草人","asset":"farm_scarecrow","price":56,"level":3,"scale":.82,"radius":.55},
 "tree":{"name":"红果苹果树","asset":"orchard_apple_tree","price":126,"level":4,"scale":.78,"radius":1.10},
 "herbs":{"name":"香草小盆","asset":"kitchen_herbs","price":20,"level":1,"scale":1.1,"radius":.49},
 "garland":{"name":"蔷薇花车","price":85,"level":1,"blooms":4,"radius":.82},
 "fountain":{"name":"鸢尾喷泉","price":185,"level":1,"blooms":14,"radius":.94},
 "glasshouse":{"name":"育苗花房","price":Nursery.COSTS[0],"level":1,"radius":1.36}
}
var farm: Node

func setup(owner_farm: Node) -> void:
 farm=owner_farm
 var d: Dictionary=farm.progress_data
 for key in {"xp":0,"harvests":0,"cared_harvests":0,"orders":[],"pets":{},"bond_gifts":{},"decor":[],"next_decor":1,"completed":0,"board_day":0}:
  if not d.has(key):d[key]={"xp":0,"harvests":0,"cared_harvests":0,"orders":[],"pets":{},"bond_gifts":{},"decor":[],"next_decor":1,"completed":0,"board_day":0}[key]
 refresh_board()

func level() -> int:
 var value =1
 for i in THRESHOLDS.size():
  if int(farm.progress_data.get("xp",0))>=THRESHOLDS[i]:value=i+1
 return value

func next_xp() -> int:return THRESHOLDS[mini(level(),THRESHOLDS.size()-1)]

func award(amount: int,notify: bool=true) -> String:
 if amount<=0:return ""
 var before =level();farm.progress_data["xp"]=int(farm.progress_data["xp"])+amount
 if level()>before:
  var names: Array[String]=[]
  for key in DECOR:
   if DECOR[key]["level"]>before and DECOR[key]["level"]<=level() and not DECOR[key].has("blooms"):names.append(DECOR[key]["name"])
  farm.seeds+=2*(level()-before)
  var text: String="牧场 Lv.%d · 种子 +%d%s"%[level(),2*(level()-before)," · 解锁"+"、".join(names) if not names.is_empty() else ""]
  if notify:farm.message.emit(text)
  return text
 return ""

func harvest(item: Dictionary,well_cared: bool=true,notify: bool=true) -> String:
 var amount =int(item["amount"])
 item["xp"]=(8+amount*2) if item["source"]=="plot" else amount*5
 var level_note:=award(int(item["xp"]),notify)
 if item["source"]=="plot":
  farm.progress_data["harvests"]=int(farm.progress_data["harvests"])+1
  # Every fifth clean harvest guarantees a little seed surprise. This counter
  # persists, so reloading cannot reroll or duplicate the reward.
  if well_cared:farm.progress_data["cared_harvests"]=int(farm.progress_data["cared_harvests"])+1
  if well_cared and int(farm.progress_data["cared_harvests"])%5==0:
   farm.seeds+=2
   var bonus:="细心照料的小惊喜 · 找到 2 颗饱满种子"
   if notify:farm.message.emit(bonus)
   else:level_note+=(" · " if level_note!="" else "")+bonus
 return level_note

func pet_reward(a: Dictionary) -> void:
 var key: String="%d/%d"%[farm.day,int(a["id"])]
 var pets: Dictionary=farm.progress_data["pets"];var count =int(pets.get(key,0))
 if count<3:pets[key]=count+1;award(3)
 for milestone in [20,50,80]:
  var gift_key: String="%d/%d"%[int(a["id"]),milestone]
  if int(a["bond"])>=milestone and not farm.progress_data["bond_gifts"].has(gift_key):
   farm.progress_data["bond_gifts"][gift_key]=true;farm.seeds+=2;award(10)
   farm.message.emit("%s的亲密纪念 · %d · 种子 +2"%[a["name"],milestone])
 # A bounded history; old milestones remain permanent, daily pet caps do not.
 for old in pets.keys():
  if int(String(old).get_slice("/",0))<farm.day-2:pets.erase(old)

func refresh_board() -> void:
 var d: Dictionary=farm.progress_data
 if int(d.get("board_day",0))==farm.day and d["orders"].size()==3:return
 var rows: Array=d["orders"]
 while rows.size()<3:rows.append({})
 for i in 3:
  if rows[i].is_empty() or rows[i].get("status","")=="done":rows[i]=_order(i)
 d["board_day"]=farm.day

func _order(slot: int) -> Dictionary:
 var pools: Array=[["carrot","wheat","cabbage"],["milk","egg","duck_egg"],["pumpkin","corn","tomato","strawberry","wool"]]
 var pool: Array=pools[slot]
 var key: String=pool[posmod(farm.day-1+int(farm.market_seed)%3+slot,pool.size())]
 var amount =3 if slot==0 else (1 if slot==1 or key=="wool" else 4)
 var minimum=3 if slot==1 and level()>=2 else 1
 var feature="special" if slot==2 and level()>=3 else ""
 if feature!="":key=["pumpkin","corn","tomato","strawberry"][posmod(farm.day,4)];amount=2
 return {"minimum_stars":minimum,"feature":feature,"id":"%d/%d"%[farm.day,slot],"name":["邻居的菜篮","主厨的三星委托" if minimum==3 else "早餐的小期待","异色与巨果收藏" if feature!="" else "周末小集市"][slot],"cargo":{key:amount},"status":"open","premium":100 if feature!="" else 55 if minimum==3 else 25+slot*5,"xp":14+slot*6}

func order_value(order: Dictionary) -> int:
 var total =0
 for key in order["cargo"]:
  var n=int(order["cargo"][key]);var rows=farm.lots.preview_readonly(key,n,int(order.get("minimum_stars",1)),order.get("feature",""))
  total+=farm.lots.value(key,rows) if not rows.is_empty() else n*farm.unit_price(key)*int(order.get("minimum_stars",1))*0.5+n*farm.unit_price(key)*.5
 return ceili(total*(1.+float(order["premium"])/100.))

# The planner counts only stock that could actually go on this truck.
func crop_request(index: int) -> Dictionary:
 var orders: Array=farm.progress_data.orders
 if index<0 or index>=orders.size():return {}
 var order: Dictionary=orders[index]
 if order.status!="open":return {}
 var feature: String=order.get("feature","")
 var stars:=int(order.get("minimum_stars",1))
 for key in order.cargo:
  if not farm.CROP_DATA.has(key) or farm.crop_lock_reason(key)!="":continue
  var available:=int(farm.inventory.get(key,0))
  if stars>1 or feature!="":available=farm.lots.eligible(key,stars,feature)
  var missing:=int(order.cargo[key])-available
  if missing<=0:continue
  var mode:=2 if feature in ["special","giant"] else (1 if feature=="rare" or stars>1 else 0)
  if mode==2 and farm.cultivation.seed_mode(key,mode)!=2:mode=1
  var quality: String={"special":"异色或巨果","giant":"巨果","rare":"异色"}.get(feature,"")
  if stars>1:quality+=" %d 星以上"%stars
  return {"key":key,"amount":missing,"mode":mode,"quality":quality,"name":order.name}
 return {}

func can_deliver(index: int) -> bool:
 var rows: Array=farm.progress_data["orders"]
 if index<0 or index>=rows.size() or rows[index]["status"]!="open" or not farm.delivery.is_empty():return false
 if farm.pickup.cargo_units(rows[index]["cargo"])>farm.pickup.capacity():return false
 for key in rows[index]["cargo"]:
  if farm.lots.eligible_readonly(key,int(rows[index].get("minimum_stars",1)),rows[index].get("feature",""))<int(rows[index]["cargo"][key]):return false
 return true

func deliver(index: int) -> bool:
 if not can_deliver(index):return false
 var order: Dictionary=farm.progress_data["orders"][index];var value =order_value(order)
 var shipment: Dictionary=farm.pickup.manifest(value,order["cargo"],{"order_id":order["id"],"order_xp":order["xp"]})
 if shipment.is_empty():
  farm.message.emit("这一单的货款不足以支付油费，请换小车。")
  return false
 # Reserve the exact requested goods before signals or saving. General sales
 # and orders share one truck and cannot sell the same stock twice.
 var before_order:=order.duplicate(true)
 var counts: Dictionary=farm.inventory.duplicate(true)
 var lots: Dictionary=farm.inventory_lots.duplicate(true)
 for key in order["cargo"]:farm.lots.take(key,int(order["cargo"][key]),int(order.get("minimum_stars",1)),order.get("feature",""))
 order["status"]="shipping";order["locked_value"]=shipment["value"]
 farm.delivery=shipment
 if not farm.save_game():
  farm.progress_data["orders"][index]=before_order
  farm.inventory=counts
  farm.inventory_lots=lots
  farm.delivery.clear()
  farm.message.emit("运单未保存，货物仍可再次装车。")
  return false
 farm.changed.emit()
 farm.message.emit("订单装车 · %s · 净到账 %d 金币 / +%d 经验"%[order["name"],shipment["value"],order["xp"]])
 return true

func delivered(payload: Dictionary) -> String:
 if not payload.has("order_id"):return ""
 for order in farm.progress_data["orders"]:
  if order["id"]==payload["order_id"] and order["status"]=="shipping":
   order["status"]="done"
   farm.progress_data["completed"]=int(farm.progress_data["completed"])+1
   return award(int(payload["order_xp"]),false)
 return ""

func placement_reason(key: String,p: Vector2,ignore_id: int=-1) -> String:
 if not DECOR.has(key) or not farm.yard.check_space.is_valid():return "请选择装饰"
 var spec: Dictionary=DECOR[key]
 var rows: Array=farm.progress_data.decor
 if ignore_id<0:
  if key=="glasshouse" and not farm.yard.nursery.parcel().is_empty():return "已有花房，可以免费挪动"
  if int(spec.get("blooms",0))>farm.yard.nursery.total():return "在花房累计收获 %d 束花后解锁"%spec.blooms
  if rows.size()>=farm.yard.MAX_DECOR:return "最多摆放 %d 件装饰"%farm.yard.MAX_DECOR
  if level()<spec.level:return "牧场 Lv.%d 解锁"%spec.level
  if farm.coins<spec.price:return "还差 %d 金币"%(spec.price-farm.coins)
 for row in rows:
  if int(row.id)==ignore_id:continue
  if p.distance_to(Vector2(row.x,row.z))<spec.radius+DECOR[row.key].radius+.08:return "和其他装饰太近"
 return farm.yard.check_space.call(p,spec.radius,false)

func place(key: String,p: Vector2,yaw: float=0.,move_id: int=-1) -> bool:
 if not is_finite(yaw) or placement_reason(key,p,move_id)!="":return false
 var d: Dictionary=farm.progress_data
 var rows: Array=d.decor
 var id: int=d.next_decor if move_id<0 else move_id
 var fresh: Dictionary={"id":id,"key":key,"x":p.x,"z":p.y,"yaw":yaw}
 var index: int=rows.size()
 var prev: Dictionary={}
 if move_id>=0:
  index=rows.find_custom(func(row):return row.id==move_id and row.key==key)
  if index<0:return false
  prev=rows[index]
  rows[index]=fresh
 else:
  farm.coins-=DECOR[key].price
  rows.append(fresh)
  d.next_decor=id+1
 if not farm.save_game():
  if move_id>=0:rows[index]=prev
  else:
   rows.pop_back()
   d.next_decor=id
   farm.coins+=DECOR[key].price
  farm.message.emit("布置未保存，已保留原样和金币")
  return false
 farm.changed.emit()
 return true

func remove_decor(id: int) -> bool:
 var rows: Array=farm.progress_data["decor"]
 for i in rows.size():
  if int(rows[i]["id"])==id:
   if rows[i].key=="glasshouse" and farm.yard.nursery.state().flower!="":
    farm.message.emit("收花后才能收起花房，培育时可以免费挪动")
    return false
   var row: Dictionary=rows.pop_at(i)
   var price: int=DECOR[row.key].price
   farm.coins+=price
   if not farm.save_game():
    rows.insert(i,row)
    farm.coins-=price
    farm.message.emit("收起未保存，装饰仍在原位")
    return false
   farm.changed.emit()
   farm.message.emit("已收起装饰 · 退回 %d 金币"%price)
   return true
 return false
