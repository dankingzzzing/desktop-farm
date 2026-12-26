extends RefCounted

# All prices are paid in farm coins. Tiles retain their value when resurfaced.
const TILE := .75
const Plans=preload("res://scripts/yard_plans.gd")
const MAX_ROADS := 384
const MAX_DECOR := 48
const PAVING := {
 "stone":{"name":"错缝石板","price":2,"color":Color("bca782"),"note":"大块暖色石板，适合庭院与门廊。原「溪石小径」兼容旧档与图纸。"},
 "bluestone":{"name":"劈面青石","price":5,"color":Color("83979b"),"note":"薄层宽条石板，沿道路对齐。适合仓库或正式入口。"},
 "cobble":{"name":"鹅卵石路","price":3,"color":Color("ada18c"),"note":"圆砾半埋进砂床，适合花圃小径和路肩。"},
 "timber":{"name":"杉木栈道","price":4,"color":Color("c48b57")},
 "brick":{"name":"陶砖花路","price":6,"color":Color("cc775a")}
}
const FINISHES := {
 "house":["窗台花房","星灯门廊"],
 "fields":["花藤田门","丰收灯廊"],
 "coop":["雏菊檐廊","蛋壳风铃"],
 "warehouse":["集市雨篷","灯火货栈"],
 "barns":["牧草花架","萤火牧铃"],
 "kitchen":["香草遮阳篷","暖夜小馆"],
 "mill":["风车花台","风向灯塔"]
}
const PALETTES := {
 "sage":{"name":"青苔","cloth":Color("478c7b"),"flower":Color("ffb653")},
 "rose":{"name":"莓果","cloth":Color("c15858"),"flower":Color("ffc6bd")},
 "dusk":{"name":"暮蓝","cloth":Color("576ea7"),"flower":Color("ede0ff")},
 "honey":{"name":"蜜糖","cloth":Color("d08934"),"flower":Color("fff1a7"),"visits":3},
 "wisteria":{"name":"藤紫","cloth":Color("9064ac"),"flower":Color("f1b8dc"),"visits":7},
 "willow":{"name":"新柳","cloth":Color("889c45"),"flower":Color("fff4bc")},
 "teal":{"name":"湖蓝","cloth":Color("328ba0"),"flower":Color("f8a296")},
 "clay":{"name":"陶红","cloth":Color("b84e32"),"flower":Color("ffdc76")},
 "midnight":{"name":"星夜","cloth":Color("383c76"),"flower":Color("c2eaff")}
}
# A garden must exist around a single focal point. Distant decorations
# cannot satisfy a different garden's checklist.
const THEMES:={
 "willow":{"name":"提灯花径","center":"lamp","needs":{"flowers":1,"fern":1},"road":"stone","count":5},
 "teal":{"name":"湖畔茶座","center":"bench","needs":{"lamp":2,"herbs":1},"road":"timber","count":6},
 "clay":{"name":"丰收小集","center":"cart","needs":{"crate":2,"barrel":1,"watch":1},"road":"brick","count":6},
 "midnight":{"name":"星夜喷泉","center":"fountain","needs":{"garland":2,"lamp":4},"road":"brick","count":12}
}
const PRICES := [110,285]
const RANKS := [
 {"name":"林间小院","path":0,"variety":0,"finish":0},
 {"name":"迎客花园","path":5,"variety":2,"finish":0},
 {"name":"溪边集市","path":12,"variety":4,"finish":2},
 {"name":"花灯庄园","path":22,"variety":6,"finish":6},
 {"name":"四季胜景","path":36,"variety":8,"finish":14}
]
const GUESTS := [
 ["晨练的邻居","carrot"],["野餐的画家","tomato"],["面包师傅","wheat"],
 ["采风的学生","cabbage"],["路过的花匠","corn"],["果酱店主","strawberry"]
]
const FIREFLY_PRICE := 120
var farm: Node
var cells: Dictionary={}
var road_revision:=0
var _rated_revision:=-1
var _largest:=0
var check_space: Callable
var nursery:=preload("res://scripts/flower_house.gd").new()
var courtyard:=preload("res://scripts/j18_courtyard.gd").new()

func _number(v: Variant) -> bool:
 return (v is float or v is int) and is_finite(float(v))

func _count(v: Variant,limit: int) -> int:
 return int(clampf(float(v),0.,float(limit))) if _number(v) else 0

func setup(owner: Node) -> void:
 farm=owner
 var d: Dictionary=farm.progress_data
 var raw: Variant=d.get("yard")
 var saved: Dictionary=raw if raw is Dictionary else {}
 var finishes: Dictionary={}
 if saved.get("finishes") is Dictionary:
  for site in FINISHES:
   var entry: Variant=saved.finishes.get(site)
   if entry is Dictionary:
    var tier:=_count(entry.get("tier"),2)
    var color: String=str(entry.get("color",""))
    if tier>0:finishes[site]={"tier":tier,"color":color if PALETTES.has(color) else "sage"}
 var roads: Dictionary={}
 if saved.get("roads") is Array:
  for row in saved.roads:
   if not row is Array or row.size()!=3 or not _number(row[0]) or not _number(row[1]):continue
   if absf(row[0])>100 or absf(row[1])>100 or not PAVING.has(row[2]):continue
   roads[Vector2i(int(row[0]),int(row[1]))]=row[2]
   if roads.size()>=MAX_ROADS:break
 var colors: Array=[]
 if saved.get("colors") is Array:
  for key in THEMES:
   if key in saved.colors:colors.append(key)
 d.yard={"colors":colors,"plans":Plans.load_slots(self,saved.get("plans")),"finishes":finishes,"roads":_serialize(roads),"last_visit":_count(saved.get("last_visit"),farm.day),
  "visits":_count(saved.get("visits"),1000000)}
 # Cosmetic ownership is separate from historical finish level, coatings, and rewards.
 var had_skin: bool=typeof(saved.get("firefly_owned"))==TYPE_BOOL and saved.firefly_owned
 d.yard["firefly_owned"]=had_skin
 d.yard["house_skin"]="firefly" if had_skin and saved.get("house_skin")=="firefly" else "base"
 cells=roads
 road_revision+=1
 # Repair unknown or incomplete legacy placements before navigation reads them.
 var valid: Array=[]
 var ids: Dictionary={}
 var has_house:=false
 var next:=maxi(1,_count(d.get("next_decor"),100000000))
 for row in d.get("decor",[]):
  if not row is Dictionary or not farm.journey.DECOR.has(row.get("key")):continue
  if not _number(row.get("x")) or not _number(row.get("z")) or absf(row.x)>100 or absf(row.z)>100:continue
  if row.key=="glasshouse":
   if has_house:continue
   has_house=true
  var id:=_count(row.get("id"),100000000)
  if id==0 or ids.has(id):id=next
  ids[id]=true
  next=maxi(next,id+1)
  valid.append({"id":id,"key":row.key,"x":row.x,"z":row.z,"yaw":float(row.yaw) if _number(row.get("yaw")) else 0.})
  if valid.size()>=MAX_DECOR:break
 d.decor=valid
 d.next_decor=next
 nursery.setup(farm,saved.get("nursery"))
 courtyard.setup(farm,saved.get("courtyard_v1"))

func state() -> Dictionary:
 return farm.progress_data.yard

static func cell(p: Vector2) -> Vector2i:
 return Vector2i((p/TILE).round())

static func center(at: Vector2i) -> Vector2:
 return Vector2(at)*TILE

static func _serialize(map: Dictionary) -> Array:
 var rows: Array=[]
 for at in map:rows.append([at.x,at.y,map[at]])
 return rows

func overlaps(area: Rect2) -> bool:
 if cells.is_empty():return false
 var first:=cell(area.position)
 var last:=cell(area.end)
 for z in range(first.y,last.y+1):
  for x in range(first.x,last.x+1):
   if cells.has(Vector2i(x,z)):return true
 return false

func _price(key: String) -> int:
 return 0 if key.is_empty() else PAVING[key].price

func road_error(at: Vector2i) -> String:
 if cells.has(at):return ""
 if not check_space.is_valid():return "农场尚未就绪"
 return check_space.call(center(at),TILE*.5,true)

# A drag produces one patch. Before and after values also form its inverse.
func quote(patch: Dictionary,preview_cache: Dictionary={}) -> Dictionary:
 var before: Dictionary={}
 var cost:=0
 var count:=cells.size()
 for at in patch:
  var kind: String=patch[at]
  if not at is Vector2i or (kind!="" and not PAVING.has(kind)):return {"error":"未知路面"}
  var old: String=cells.get(at,"")
  if old==kind:continue
  if old.is_empty():
   if not preview_cache.has(at):preview_cache[at]=road_error(at)
   var problem: String=preview_cache[at]
   if problem!="":return {"error":problem}
   count+=1
  elif kind.is_empty():count-=1
  cost+=_price(kind)-_price(old)
  before[at]=old
 if count>MAX_ROADS:return {"error":"道路最多 %d 格"%MAX_ROADS}
 if cost>farm.coins:return {"error":"还差 %d 金币"%(cost-farm.coins)}
 return {"cost":cost,"before":before}

func pave(patch: Dictionary) -> Dictionary:
 # Never trust an editor preview on commit, even if the cursor hasn't moved.
 var order:=quote(patch,{})
 if order.has("error") or order.before.is_empty():return order
 return _save_landscape(patch,order,[])

func save_plan(key: String,start: Vector2i,end: Vector2i) -> String:
 if key not in Plans.SLOTS:return "请选择图纸位置"
 var sketch:=Plans.capture(self,start,end)
 if sketch.has("error"):return sketch.error
 if not Plans._valid(self,sketch):return "选中区域内有重叠，请调整后重试"
 return _change_plan(key,sketch)

func delete_plan(key: String) -> String:
 if key not in Plans.SLOTS or not state().plans.has(key):return "没有这张图纸"
 return _change_plan(key,{})

func _change_plan(key: String,sketch: Dictionary) -> String:
 var old: Dictionary=state().plans
 var next:=old.duplicate()
 if sketch.is_empty():next.erase(key)
 else:next[key]=sketch
 state().plans=next
 if not farm.save_game():
  state().plans=old
  return "图纸保存失败，原图纸已保留"
 return ""

func build_plan(key: String,anchor: Vector2i,turn: int) -> Dictionary:
 var plot:=Plans.layout(self,key,anchor,turn)
 var problem:=Plans.reason(self,plot)
 if problem!="":return {"error":problem}
 var before: Dictionary={}
 for at in plot.paths:before[at]=""
 return _save_landscape(plot.paths,{"before":before,"cost":plot.cost},plot.items)

func _save_landscape(patch: Dictionary,order: Dictionary,items: Array) -> Dictionary:
 var d: Dictionary=farm.progress_data
 var rows: Array=d.decor.duplicate()
 var next: int=d.next_decor
 for item in items:
  item.id=next
  next+=1
  rows.append(item)
 return _save_edit(patch,order,rows,next)

# Replay a paid edit only when the affected state still matches. The clock
# stops in the studio, but flowers, visits and upgrades can still spend coins.
func replay(edit: Dictionary,forward: bool) -> Dictionary:
 var source: Dictionary=edit.before if forward else edit.after
 var target: Dictionary=edit.after if forward else edit.before
 var d: Dictionary=farm.progress_data
 for at in source:
  if cells.get(at,"")!=source[at]:return {"error":"路面已改变，请重新规划"}
 var order:=quote(target)
 if order.has("error"):return order
 var rows: Array=d.decor
 if edit.has("old_rows"):
  var expected: Array=edit.old_rows if forward else edit.new_rows
  if rows!=expected:return {"error":"摆设已改变，请重新规划"}
  rows=edit.new_rows if forward else edit.old_rows
  for row in expected:
   if row not in rows:
    if row.key=="glasshouse" and nursery.state().flower!="" and not rows.any(func(r):return r.id==row.id):
     return {"error":"请先收花，培育中的花房不能收起"}
    order.cost-=farm.journey.DECOR[row.key].price
  for row in rows:
   if row in expected:continue
   var move: bool=expected.any(func(r):return r.id==row.id)
   var problem: String=farm.journey.placement_reason(row.key,Vector2(row.x,row.z),row.id if move else -1)
   if not problem.is_empty():return {"error":problem}
   order.cost+=farm.journey.DECOR[row.key].price
  if order.cost>farm.coins:return {"error":"还差 %d 金币"%(order.cost-farm.coins)}
  rows=rows.duplicate(true)
 return _save_edit(target,order,rows,d.next_decor)

func _save_edit(patch: Dictionary,order: Dictionary,rows: Array,next: int) -> Dictionary:
 var updated:=cells.duplicate()
 for at in order.before:
  if patch[at]=="":updated.erase(at)
  else:updated[at]=patch[at]
 var previous: Array=state().roads
 var d: Dictionary=farm.progress_data
 var first_id: int=d.next_decor
 var old_rows: Array=d.decor
 d.decor=rows
 d.next_decor=next
 state().roads=_serialize(updated)
 farm.coins-=order.cost
 if not farm.save_game():
  state().roads=previous
  d.decor=old_rows
  d.next_decor=first_id
  farm.coins+=order.cost
  return {"error":"存档失败，路面、摆件和金币已还原"}
 cells=updated
 if not order.before.is_empty():road_revision+=1
 farm.changed.emit()
 return order

func owns_house_skin() -> bool:
 return state().get("firefly_owned",false)==true

func house_skin() -> String:
 return "firefly" if owns_house_skin() and state().get("house_skin")=="firefly" else "base"

func house_skin_reason(id: String) -> String:
 if id not in ["base","firefly"]:return "没有这套农舍外观"
 if id=="base":return ""
 if not farm.construction.built("house"):return "先建成一级杉木小屋"
 if not owns_house_skin() and farm.coins<FIREFLY_PRICE:return "还差 %d 农场金币"%(FIREFLY_PRICE-farm.coins)
 return ""

func equip_house_skin(id: String) -> String:
 var error:=house_skin_reason(id)
 if not error.is_empty():return error
 var old_id:=house_skin()
 if id==old_id:return ""
 var was_owned:=owns_house_skin()
 var price:=FIREFLY_PRICE if id=="firefly" and not was_owned else 0
 var balance: int=farm.coins
 var data:=state()
 data.firefly_owned=was_owned or id=="firefly"
 data.house_skin=id
 farm.coins-=price
 if not farm.save_game():
  data.firefly_owned=was_owned
  data.house_skin=old_id
  farm.coins=balance
  return "没有保存成功，外观和金币均未改变"
 farm.changed.emit()
 return ""

func finish(site: String) -> Dictionary:
 return state().finishes.get(site,{"tier":0,"color":"sage"})

func color_reason(color: String) -> String:
 if not PALETTES.has(color):return "请选择配色"
 if THEMES.has(color) and color not in state().colors:return "在迎客页完成「%s」主题布置，领取%s配色。"%[THEMES[color].name,PALETTES[color].name]
 var left: int=int(PALETTES[color].get("visits",0))-state().visits
 return "再迎客 %d 次解锁%s配色，现在可以试装。"%[left,PALETTES[color].name] if left>0 else ""

func finish_reason(site: String) -> String:
 if not FINISHES.has(site):return "请选择工地"
 var tier: int=finish(site).tier
 if tier>=2:return "已完成两次精修"
 if farm.construction.level(site)<tier+2:return "先在开荒手账建成"+farm.construction.stage_name(site,tier+2)
 if farm.construction.active_job().get("id")==site:return "请等待工地完工"
 if farm.coins<PRICES[tier]:return "还差 %d 金币"%(PRICES[tier]-farm.coins)
 return ""

func renovate(site: String,color: String,repaint: bool=false) -> String:
 if not PALETTES.has(color) or not FINISHES.has(site):return "请选择配色和工地"
 var lock:=color_reason(color)
 if lock!="":return lock
 var prev:=finish(site)
 var tier: int=prev.tier
 var cost:=0
 if repaint:
  if tier==0:return "尚未精修"
  if color==prev.color:return "已使用该配色"
 else:
  var reason:=finish_reason(site)
  if reason!="":return reason
  cost=PRICES[tier]
 state().finishes[site]={"tier":tier+int(not repaint),"color":color}
 farm.coins-=cost
 if not farm.save_game():
  if tier==0:state().finishes.erase(site)
  else:state().finishes[site]=prev
  farm.coins+=cost
  return "存档失败，已保留原样和金币"
 farm.changed.emit()
 return ""

func _connected_length() -> int:
 if _rated_revision==road_revision:return _largest
 # Only the largest four-connected group counts. Isolated tiles cannot pad a rating.
 var seen: Dictionary={}
 var largest:=0
 for start in cells:
  if seen.has(start):continue
  var todo: Array=[start]
  seen[start]=true
  var count:=0
  while not todo.is_empty():
   var current: Vector2i=todo.pop_back()
   count+=1
   for dir in [Vector2i.LEFT,Vector2i.RIGHT,Vector2i.UP,Vector2i.DOWN]:
    var next: Vector2i=current+dir
    if cells.has(next) and not seen.has(next):
     seen[next]=true
     todo.append(next)
  largest=maxi(largest,count)
 _rated_revision=road_revision
 _largest=largest
 return largest

func review() -> Dictionary:
 var largest:=_connected_length()
 var variety: Dictionary={}
 for item in farm.progress_data.decor:variety[item.key]=true
 var upgrades:=0
 for item in state().finishes.values():upgrades+=int(item.tier)
 var rank:=0
 for i in RANKS.size():
  var goal: Dictionary=RANKS[i]
  if largest>=goal.path and variety.size()>=goal.variety and upgrades>=goal.finish:rank=i
 return {"rank":rank,"path":largest,"variety":variety.size(),"finish":upgrades}

func theme_progress(color: String) -> Dictionary:
 var spec: Dictionary=THEMES[color]
 var best:={"point":Vector2.INF,"items":{},"road":0,"score":0,"ready":false}
 var rows: Array=farm.progress_data.decor
 for center_row in rows:
  if center_row.key!=spec.center:continue
  var point:=Vector2(center_row.x,center_row.z)
  var items: Dictionary={}
  var score:=1
  var ready:=true
  for row in rows:
   if not spec.needs.has(row.key) or point.distance_squared_to(Vector2(row.x,row.z))>20.25:continue
   items[row.key]=int(items.get(row.key,0))+1
  for key in spec.needs:
   score+=mini(items.get(key,0),spec.needs[key])
   if items.get(key,0)<spec.needs[key]:ready=false
  var roads:=0
  for at in cells:
   if cells[at]==spec.road and point.distance_squared_to(center(at))<=20.25:roads+=1
  score+=mini(roads,spec.count)
  if score>best.score:best={"point":point,"items":items,"road":roads,"score":score,"ready":ready and roads>=spec.count}
  if best.ready:break
 return best

func claim_color(color: String) -> String:
 if not THEMES.has(color):return "请选择庭院主题"
 if color in state().colors:return "已拥有这份染料"
 if not theme_progress(color).ready:return "请先完成同一处庭院的布置"
 state().colors.append(color)
 if not farm.save_game():
  state().colors.erase(color)
  return "配色未保存，请重试"
 farm.changed.emit()
 return ""

func visitor() -> Dictionary:
 var rank: int=review().rank
 var guest: Array=GUESTS[(maxi(farm.day,1)-1)%GUESTS.size()]
 var key: String=guest[1]
 var amount:=maxi(1,rank)
 var lots: Array=farm.lots.preview_readonly(key,amount,1,"",false,true)
 var base: int=farm.unit_price(key)*amount if lots.is_empty() else farm.lots.value(key,lots)
 return {"name":guest[0],"key":key,"item":farm.PRODUCTS[key].name,"amount":amount,
  "coins":ceili(base*1.25)+rank*12,"materials":rank,"ready":not lots.is_empty(),
  "done":int(state().last_visit)>=farm.day,"open":rank>0}

func host() -> String:
 var v:=visitor()
 if not v.open:return "先把庭院布置成迎客花园"
 if v.done:return "今天已经接待过客人了"
 if not v.ready:return "还没备齐"+v.item
 var materials: Dictionary=farm.construction.data().materials
 for key in materials:
  if materials[key]+v.materials>9999:return "建材已满，请先使用一些"
 var inventory: Dictionary=farm.inventory.duplicate(true)
 var lots: Dictionary=farm.inventory_lots.duplicate(true)
 var last: int=state().last_visit
 if farm.lots.take(v.key,v.amount,1,"",false,true).is_empty():return "库存不足"
 for key in materials:materials[key]+=v.materials
 farm.coins+=v.coins
 state().last_visit=farm.day
 state().visits+=1
 if not farm.save_game():
  state().visits-=1
  state().last_visit=last
  farm.coins-=v.coins
  farm.inventory=inventory
  farm.inventory_lots=lots
  for key in materials:materials[key]-=v.materials
  return "接待未保存，货物已退回"
 farm.changed.emit()
 return ""
