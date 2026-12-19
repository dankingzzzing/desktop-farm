extends RefCounted

# All prices are paid in farm coins. Tiles retain their value when resurfaced.
const TILE := .75
const Plans=preload("res://scripts/yard_plans.gd")
const MAX_ROADS := 384
const MAX_DECOR := 48
const PAVING := {
 "stone":{"name":"溪石小径","price":2,"color":Color("d4c4a3")},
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
 "wisteria":{"name":"藤紫","cloth":Color("9064ac"),"flower":Color("f1b8dc"),"visits":7}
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
var farm: Node
var cells: Dictionary={}
var road_revision:=0
var check_space: Callable
var nursery:=preload("res://scripts/flower_house.gd").new()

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
 d.yard={"finishes":finishes,"roads":_serialize(roads),"last_visit":_count(saved.get("last_visit"),farm.day),
  "visits":_count(saved.get("visits"),1000000)}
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

func build_plan(key: String,anchor: Vector2i,turn: int) -> Dictionary:
 if not Plans.DESIGNS.has(key):return {"error":"没有这张图纸"}
 var plot:=Plans.layout(self,key,anchor,turn)
 var problem:=Plans.reason(self,plot)
 if problem!="":return {"error":problem}
 var before: Dictionary={}
 for at in plot.paths:before[at]=""
 return _save_landscape(plot.paths,{"before":before,"cost":plot.cost},plot.items)

func _save_landscape(patch: Dictionary,order: Dictionary,items: Array) -> Dictionary:
 var updated:=cells.duplicate()
 for at in order.before:
  if patch[at]=="":updated.erase(at)
  else:updated[at]=patch[at]
 var previous: Array=state().roads
 var d: Dictionary=farm.progress_data
 var first_id: int=d.next_decor
 var count: int=d.decor.size()
 for item in items:
  item.id=d.next_decor
  d.next_decor+=1
  d.decor.append(item)
 state().roads=_serialize(updated)
 farm.coins-=order.cost
 if not farm.save_game():
  state().roads=previous
  d.decor.resize(count)
  d.next_decor=first_id
  farm.coins+=order.cost
  return {"error":"存档失败，路面、摆件和金币已还原"}
 cells=updated
 road_revision+=1
 farm.changed.emit()
 return order

func finish(site: String) -> Dictionary:
 return state().finishes.get(site,{"tier":0,"color":"sage"})

func color_reason(color: String) -> String:
 if not PALETTES.has(color):return "请选择配色"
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

func review() -> Dictionary:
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
 var variety: Dictionary={}
 for item in farm.progress_data.decor:variety[item.key]=true
 var upgrades:=0
 for item in state().finishes.values():upgrades+=int(item.tier)
 var rank:=0
 for i in RANKS.size():
  var goal: Dictionary=RANKS[i]
  if largest>=goal.path and variety.size()>=goal.variety and upgrades>=goal.finish:rank=i
 return {"rank":rank,"path":largest,"variety":variety.size(),"finish":upgrades}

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
