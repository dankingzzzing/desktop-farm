extends RefCounted

enum Stage { LETTER, PREPARE, SHIPPING, REPLY, BRIDGE, RUINS, STUDY, PIE, FORGE, CORE, EPILOGUE }

const CHAPTER_TITLES := ["四百年没吃饭","旧桥拦车","古印下的封印","一份安全的晚饭","月心的封印","仍有晚饭"]
const SAVE_KEY := "moon_story"
const DELIVERY_ID := "moon_first_dinner"
const SAFE_DELIVERY_ID := "moon_safe_dinner"
const DAILY_ID := "moon_daily_dinner"
const RECIPE := "tomato_eggs"
const SAFE_MEAL := "moon_pie"
const DAILY_MEALS := ["tomato_eggs","pumpkin_soup","wheat_bread"]
const REWARD := 80
const DAILY_REWARD := 100
const SAMPLE_COST := {"carrot":1,"wheat":1}
const SAMPLE_ACTIONS := ["grind","filter","route"]
const ROUTES := {
 "bridge":{"stage":Stage.BRIDGE,"next":Stage.RUINS,"reward":100},
 "ruins":{"stage":Stage.RUINS,"next":Stage.STUDY,"reward":0},
 "escort":{"stage":Stage.PIE,"next":Stage.FORGE,"reward":160},
 "forge":{"stage":Stage.FORGE,"next":Stage.CORE,"reward":0},
 "core":{"stage":Stage.CORE,"next":Stage.EPILOGUE,"reward":320},
}

func setup(farm: Node) -> void:
 var saved: Variant = farm.progress_data.get(SAVE_KEY)
 var data: Dictionary = saved if saved is Dictionary else {}
 var phase := _number(data,"stage",Stage.LETTER)
 if phase < Stage.LETTER or phase > Stage.EPILOGUE:phase = Stage.LETTER
 if phase == Stage.SHIPPING and farm.delivery.get("moon_order_id") != DELIVERY_ID:
  phase = Stage.PREPARE
 farm.progress_data[SAVE_KEY] = {
  "stage":phase,
  "supplies_claimed":bool(data.get("supplies_claimed",false)),
  "water_route_open":bool(data.get("water_route_open",false)),
  "sample_step":clampi(_number(data,"sample_step",0),0,SAMPLE_ACTIONS.size()),
  "daily_dispatched":_number(data,"daily_dispatched",-1),
  "daily_paid":_number(data,"daily_paid",-1)
 }

func _number(data: Dictionary,key: String,default_value: int) -> int:
 var value: Variant = data.get(key)
 return int(value) if (value is int or value is float) and is_finite(float(value)) else default_value

func _state(farm: Node) -> Dictionary:
 return farm.progress_data.get(SAVE_KEY,{})

func stage(farm: Node) -> int:
 return int(_state(farm).get("stage",Stage.LETTER))

func chapter(farm: Node) -> int:
 match stage(farm):
  Stage.BRIDGE:return 2
  Stage.RUINS,Stage.STUDY:return 3
  Stage.PIE:return 4
  Stage.FORGE,Stage.CORE:return 5
  Stage.EPILOGUE:return 6
 return 1

func current_recipe(farm: Node) -> String:
 match stage(farm):
  Stage.PIE:return SAFE_MEAL
  Stage.EPILOGUE:return DAILY_MEALS[posmod(farm.day-1,DAILY_MEALS.size())]
 return RECIPE

func ingredients(farm: Node) -> Dictionary:
 return farm.kitchen.RECIPES[current_recipe(farm)]["ingredients"]

func meal_ready(farm: Node) -> bool:
 return int(farm.inventory.get(current_recipe(farm),0)) > 0

func _has_goods(farm: Node,items: Dictionary) -> bool:
 for key in items:
  if int(farm.inventory.get(key,0)) < int(items[key]):return false
 return true

func _fill_goods(farm: Node,items: Dictionary) -> void:
 for key in items:
  farm.lots.add(key,maxi(0,int(items[key])-int(farm.inventory.get(key,0))))

func cooking_meal(farm: Node) -> bool:
 return farm.kitchen_data.get("recipe","") == current_recipe(farm)

func needs_meal(farm: Node) -> bool:
 var phase := stage(farm)
 return phase == Stage.PREPARE or (phase == Stage.PIE and water_route_open(farm) and farm.delivery.get("moon_order_id") != SAFE_DELIVERY_ID) or (phase == Stage.EPILOGUE and not sent_today(farm))

func can_cook(farm: Node) -> bool:
 return needs_meal(farm) and not farm.paused and farm.kitchen_data.is_empty() and not meal_ready(farm) and _has_goods(farm,ingredients(farm))

func can_claim_supplies(farm: Node) -> bool:
 return stage(farm) == Stage.PREPARE and not bool(_state(farm).get("supplies_claimed",false)) and not cooking_meal(farm) and not meal_ready(farm) and not _has_goods(farm,ingredients(farm))

func is_shipment(payload: Dictionary) -> bool:
 return payload.get("moon_order_id","") in [DELIVERY_ID,DAILY_ID,SAFE_DELIVERY_ID]

func sent_today(farm: Node) -> bool:
 return int(_state(farm).get("daily_dispatched",-1)) >= farm.day

func paid_today(farm: Node) -> bool:
 return int(_state(farm).get("daily_paid",-1)) == farm.day

func can_dispatch(farm: Node) -> bool:
 var phase := stage(farm)
 var has_order := phase == Stage.PREPARE or (phase == Stage.PIE and water_route_open(farm)) or (phase == Stage.EPILOGUE and not sent_today(farm))
 return has_order and not farm.paused and farm.delivery.is_empty() and meal_ready(farm)

func _save_state(farm: Node,next: Dictionary) -> bool:
 var previous := _state(farm)
 farm.progress_data[SAVE_KEY] = next
 if farm.save_game():return true
 farm.progress_data[SAVE_KEY] = previous
 return false

func _set_stage(farm: Node,phase: int) -> bool:
 var next := _state(farm).duplicate()
 next["stage"] = phase
 return _save_state(farm,next)

func accept(farm: Node) -> bool:
 if stage(farm) != Stage.LETTER:return false
 if not _set_stage(farm,Stage.PREPARE):
  farm.message.emit("存档失败，可以再接一次月亮的订单。")
  return false
 farm.changed.emit()
 farm.message.emit("接下月亮的第一单 · 一份番茄炒蛋")
 return true

func claim_supplies(farm: Node) -> bool:
 if not can_claim_supplies(farm):return false
 var previous_inventory: Dictionary = farm.inventory.duplicate(true)
 var previous_lots: Dictionary = farm.inventory_lots.duplicate(true)
 _fill_goods(farm,ingredients(farm))
 var next := _state(farm).duplicate()
 next["supplies_claimed"] = true
 if not _save_state(farm,next):
  farm.inventory = previous_inventory
  farm.inventory_lots = previous_lots
  farm.message.emit("存档失败，可以重新领取备料。")
  return false
 farm.changed.emit()
 farm.message.emit("邻居的备料已入仓 · 可以去做番茄炒蛋了")
 return true

func dispatch(farm: Node) -> bool:
 if not can_dispatch(farm):return false
 var previous_inventory: Dictionary = farm.inventory.duplicate(true)
 var previous_lots: Dictionary = farm.inventory_lots.duplicate(true)
 var recipe := current_recipe(farm)
 if farm.lots.take(recipe,1,1,"",false,true).is_empty():return false
 var daily := stage(farm) == Stage.EPILOGUE
 var safe := stage(farm) == Stage.PIE
 var order_id := SAFE_DELIVERY_ID if safe else (DAILY_ID if daily else DELIVERY_ID)
 var value := int(ROUTES["escort"]["reward"]) if safe else (DAILY_REWARD if daily else REWARD)
 var next := _state(farm).duplicate()
 if daily:next["daily_dispatched"] = farm.day
 elif not safe:next["stage"] = Stage.SHIPPING
 farm.delivery = farm.pickup.manifest(value,{recipe:1},{"moon_order_id":order_id})
 if farm.delivery.is_empty():
  farm.inventory=previous_inventory
  farm.inventory_lots=previous_lots
  farm.message.emit("这趟油费超过货款，换小车即可送出。")
  return false
 if not _save_state(farm,next):
  farm.inventory = previous_inventory
  farm.inventory_lots = previous_lots
  farm.delivery.clear()
  farm.message.emit("存档失败，做好的菜还在仓库。")
  return false
 farm.changed.emit()
 farm.message.emit("月亮的晚饭装车了" if daily or safe else "第一份晚饭装车了 · 等月亮的回信")
 return true

func settle(farm: Node,payload: Dictionary) -> void:
 var next := _state(farm).duplicate()
 var phase := stage(farm)
 var payment := 0
 if payload.get("moon_order_id") == DELIVERY_ID and phase == Stage.SHIPPING:
  next["stage"] = Stage.REPLY
  payment = REWARD
 elif payload.get("moon_order_id") == SAFE_DELIVERY_ID and phase == Stage.PIE and water_route_open(farm):
  next["stage"] = Stage.FORGE
  payment = int(ROUTES["escort"]["reward"])
 elif payload.get("moon_order_id") == DAILY_ID and phase == Stage.EPILOGUE:
  var quoted_day := _number(payload,"quote_day",-1)
  if quoted_day >= 1 and quoted_day == int(next.get("daily_dispatched",-1)) and quoted_day > int(next.get("daily_paid",-1)):
   next["daily_paid"] = quoted_day
   payment = DAILY_REWARD
 var previous_coins: int = farm.coins
 farm.delivery.clear()
 farm.coins += payment
 if not _save_state(farm,next):
  farm.coins = previous_coins
  farm.delivery = payload
  farm.delivery["seconds"] = 1.0
  return
 farm.changed.emit()
 if payment > 0:
  farm.delivery_completed.emit(payment)
  farm.message.emit("月亮的回信到了 · 去信箱看看" if payment == REWARD else "月亮吃上晚饭了 · +%d 金币"%payment)

func read_reply(farm: Node) -> bool:
 if stage(farm) >= Stage.BRIDGE:return true
 if stage(farm) != Stage.REPLY:return false
 if not _set_stage(farm,Stage.BRIDGE):
  farm.message.emit("存档失败，回信还留在信箱里。")
  return false
 farm.changed.emit()
 return true

func destination(farm: Node) -> String:
 for route in ROUTES:
  if int(ROUTES[route]["stage"]) == stage(farm):return route
 return ""

func water_route_open(farm: Node) -> bool:
 return bool(_state(farm).get("water_route_open",false))

func can_story_travel(farm: Node, route: String) -> bool:
 return not farm.paused and farm.delivery.is_empty() and _story_route_available(farm,route)

func _story_route_available(farm: Node, route: String) -> bool:
 return route in ["bridge","ruins","escort"] and route == destination(farm) and (route != "escort" or not water_route_open(farm))

func finish_story_expedition(farm: Node, route: String) -> bool:
 if not _story_route_available(farm,route):return false
 if route != "escort":return finish_route(farm,route)
 var next := _state(farm).duplicate()
 next["water_route_open"] = true
 if not _save_state(farm,next):return false
 farm.changed.emit()
 return true

func can_travel(farm: Node,route: String) -> bool:
 return route not in ["","forge"] and route == destination(farm) and not farm.paused and farm.delivery.is_empty() and (route != "escort" or meal_ready(farm))

func finish_route(farm: Node,route: String,provision: String="",element: String="",casts: int=0) -> bool:
 if route.is_empty() or route != destination(farm):return false
 if casts<0 or (casts>0 and (route not in farm.elements.COMBAT_ROUTES or casts>farm.elements.charges(element))):return false
 var spec: Dictionary = ROUTES[route]
 var previous_inventory: Dictionary = farm.inventory.duplicate(true)
 var previous_lots: Dictionary = farm.inventory_lots.duplicate(true)
 var previous_coins: int = farm.coins
 if provision!="" and (provision not in ["pumpkin_soup","pan_fish"] or int(farm.inventory.get(provision,0))<=0):return false
 if route == "escort" and farm.lots.take(SAFE_MEAL,1,1,"",false,true).is_empty():return false
 if provision!="":farm.lots.take(provision,1,1,"",false,true)
 if casts>0:farm.lots.take(farm.elements.TYPES[element].crop,casts,1,"",false,true)
 if route == "ruins":_fill_goods(farm,SAMPLE_COST)
 farm.coins+=int(spec["reward"])
 if not _set_stage(farm,spec["next"]):
  farm.inventory = previous_inventory
  farm.inventory_lots = previous_lots
  farm.coins = previous_coins
  return false
 farm.changed.emit()
 return true

func sample_step(farm: Node) -> int:
 return int(_state(farm).get("sample_step",0))

func sample_operation(farm: Node,action: String) -> String:
 if stage(farm) != Stage.STUDY:return "守护者已收下这份检测记录。"
 var step := sample_step(farm)
 if step >= SAMPLE_ACTIONS.size() or action != SAMPLE_ACTIONS[step]:
  return "按检测步骤操作。先研磨，再过滤，最后确认能量流向。"
 if farm.paused:return "牧场暂停中。关闭实验台后按空格继续。"
 if not _has_goods(farm,SAMPLE_COST):return "还需要一份胡萝卜和一份小麦。"
 var next := _state(farm).duplicate()
 next["sample_step"] = step + 1
 if action != "route":
  if not _save_state(farm,next):return "存档失败，可以重试这一步。"
  farm.changed.emit()
  return "样品已研磨，检测到两条能量支路。" if action == "grind" else "过滤完成，银亮的支路通往月亮。"
 var previous_inventory: Dictionary = farm.inventory.duplicate(true)
 var previous_lots: Dictionary = farm.inventory_lots.duplicate(true)
 for key in SAMPLE_COST:farm.lots.take(key,SAMPLE_COST[key])
 _fill_goods(farm,farm.kitchen.RECIPES[SAFE_MEAL]["ingredients"])
 next["stage"] = Stage.PIE
 if not _save_state(farm,next):
  farm.inventory = previous_inventory
  farm.inventory_lots = previous_lots
  return "存档失败，试验食材已退回。"
 farm.changed.emit()
 return "分流成功。首趟月牙蜜派的原料已经放进仓库。"

func shortcut_text(farm: Node) -> String:
 match stage(farm):
  Stage.LETTER:return "月亮来信 · 未读"
  Stage.PREPARE:return "月亮订单 · 待装车" if meal_ready(farm) else "月亮订单 · 备餐"
  Stage.SHIPPING:return "月亮订单 · 送餐中"
  Stage.REPLY:return "月亮回信 · 未读"
  Stage.BRIDGE:return "月亮饿了 · 去旧桥"
  Stage.RUINS:return "月亮饿了 · 查遗迹"
  Stage.STUDY:return "月亮饿了 · 检测样本"
  Stage.PIE:return "月亮饿了 · 安全送餐"
  Stage.FORGE:return "月亮饿了 · 铸剑"
  Stage.CORE:return "月亮饿了 · 月心"
  Stage.EPILOGUE:return "月亮的晚餐"
 return ""

func journal_entry(farm: Node,index: int) -> Dictionary:
 var phase:=stage(farm)
 match index:
  0:
   var prepared: bool=phase>=Stage.SHIPPING or (phase==Stage.PREPARE and meal_ready(farm))
   return {
    "steps":[
     ["到农场入口的信箱读月亮来信，接下第一单。",phase>=Stage.PREPARE],
     [_cooking_goal(farm,RECIPE),prepared],
     ["把番茄炒蛋交给皮卡，等送餐抵达。",phase>=Stage.REPLY],
     ["阅读月亮的回信，抬头看月亮。",phase>=Stage.BRIDGE]
    ],
    "reward":"送达后获得 %d 金币。读完回信后开放旧桥。"%REWARD,
    "note":"接单后缺少食材时，可在信箱领取一次备料。"
   }
  1:
   return {
    "steps":[["调查检查站的扣货单和防御日志，再从传送门撤离。",phase>=Stage.RUINS]],
    "reward":"%d 金币、古印，开放封印遗迹。"%int(ROUTES.bridge.reward)
   }
  2:
   var sample_done:=phase>=Stage.PIE
   var supplies: bool=sample_done or (phase==Stage.STUDY and _has_goods(farm,SAMPLE_COST))
   var step:=sample_step(farm)
   return {
    "steps":[
     ["在封印遗迹读完三块石碑，与守护者交谈。",phase>=Stage.STUDY],
     ["带%s到实验台，选择「月亮样本」。"%_ingredient_text(farm,SAMPLE_COST),supplies],
     ["依次研磨、过滤样本。",sample_done or (phase==Stage.STUDY and step>=2)],
     ["根据检测结果，将能量接入通往月亮的银亮支路。",sample_done]
    ],
    "reward":"调查遗迹后取得守护者样本并补齐检测食材。分流试验后补齐首趟月牙蜜派原料，开放安全送餐。",
    "note":"样本检测 %d / %d 步"%[SAMPLE_ACTIONS.size() if sample_done else step,SAMPLE_ACTIONS.size()] if phase>=Stage.STUDY else ""
   }
  3:
   var prepared: bool=phase>=Stage.FORGE or (phase==Stage.PIE and meal_ready(farm))
   return {
    "steps":[
     ["恢复溪谷水车和运输节点，从传送门撤离。",water_route_open(farm) or phase>=Stage.FORGE],
     [_cooking_goal(farm,SAFE_MEAL),prepared or farm.delivery.get("moon_order_id")==SAFE_DELIVERY_ID],
     ["在信箱将蜜派装车，送给月亮。",phase>=Stage.FORGE]
    ],
    "reward":"%d 金币，开放铸剑工坊的封印委托。"%int(ROUTES.escort.reward)
   }
  4:
   var done:=phase>=Stage.EPILOGUE
   return {
    "steps":[
     ["在农田南侧的工坊用守护者的封印坯落锤至少 %d 次，达到 B 级或更高后交付。"%farm.smithy.MIN_HITS,phase>=Stage.CORE],
     ["进入月心，稳定供餐回路并切断三处紫色连接。",done],
     ["击退饕影，靠近它完成封印。",done]
    ],
    "reward":"封印剑收入工坊图鉴。封印饕影后获得 %d 金币，开放每日晚饭委托。"%int(ROUTES.core.reward)
   }
  5:
   var meals:=PackedStringArray()
   for key in DAILY_MEALS:meals.append(farm.PRODUCTS[key].name)
   var steps: Array=[["到信箱查看当天的菜单，备好一份晚饭。轮换菜品为%s。"%"、".join(meals),false]]
   if phase==Stage.EPILOGUE:
    var order: String=farm.PRODUCTS[current_recipe(farm)].name
    steps=[["备一份今日晚饭 · "+order,meal_ready(farm) or sent_today(farm)]]
   steps.append(["交给皮卡并等待送达。每个游戏日可完成一单。",phase==Stage.EPILOGUE and paid_today(farm)])
   return {"steps":steps,"reward":"每份晚饭送达后获得 %d 金币。"%DAILY_REWARD}
 return {}

func _cooking_goal(farm: Node,key: String) -> String:
 return "做一份%s，所需食材为%s。"%[farm.PRODUCTS[key].name,_ingredient_text(farm,farm.kitchen.RECIPES[key].ingredients)]

func _ingredient_text(farm: Node,cargo: Dictionary) -> String:
 var names:=PackedStringArray()
 for key in cargo:names.append("%s ×%d"%[farm.PRODUCTS[key].name,cargo[key]])
 return "、".join(names)
