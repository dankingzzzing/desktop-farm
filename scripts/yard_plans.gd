extends RefCounted

# Rectangular stamps use grid units. An authored layout always expands into
# ordinary individual items and tiles, with the same prices and prerequisites.
const DESIGNS:={
 "walk":{"name":"迎客花径","detail":"溪石、野花与蕨丛。第一次接待邻居所需的路和摆件都在这里。",
  "pattern":["SSSSS"],"items":[["flowers",-1,-1.25],["fern",1,1.25]]},
 "porch":{"name":"门廊花角","detail":"矮木花槽朝向小径，蕨叶错落，转角有一盏庭灯。只是摆设，不占用花房。",
  "pattern":["..S..","..S..","..SS.","..S..","..S.."],
  "items":[["porch_trough",-1.45,.38,PI*.5],["fern",-2.35,-1.65],["lamp",2.35,-1.10]]},
 "seat":{"name":"午后茶座","detail":"在木栈道旁摆一把长椅，两盏灯照亮回家的路。",
  "pattern":["..TTT..","SSSSSSS","..TTT.."],
  "items":[["bench",0,-3.25],["flowers",-2.25,-2.5],["herbs",2.25,-2.5],
   ["lamp",-2.5,1.6],["lamp",2.5,1.6],["fern",0,2.6]]},
 "square":{"name":"鸢尾广场","detail":"收获 14 束花后，在喷泉边布置环形花路和蔷薇花车。",
  "pattern":["..S..","..S..","BBSBB","B...B","B...B","B...B","BBSBB","..S..","..S.."],
  "items":[["fountain",0,0],["garland",-4,0],["garland",4,0],
   ["flowers",-3.5,-2.25],["flowers",3.5,-2.25],["herbs",-3.5,2.25],["herbs",3.5,2.25],
   ["lamp",-1.45,3.45],["lamp",1.45,3.45],["lamp",-1.45,-3.45],["lamp",1.45,-3.45]]}
}
const MATERIALS:={"S":"stone","T":"timber","B":"brick"}

const SLOTS:=["garden1","garden2","garden3","garden4"]
const SIDE:=15
const ROAD_LIMIT:=96
const PROP_LIMIT:=16

static func title(key: String) -> String:
 return DESIGNS[key].name if DESIGNS.has(key) else "庭院图纸 %d"%(SLOTS.find(key)+1)

# Slots store local offsets only. Never persist scene IDs, prices, or harvests.
static func capture(yard: RefCounted,start: Vector2i,end: Vector2i) -> Dictionary:
 var low:=start.min(end)
 var size: Vector2i=(end-start).abs()+Vector2i.ONE
 if size.x>SIDE or size.y>SIDE:return {"error":"最多圈选 %d × %d 格"%[SIDE,SIDE]}
 var area:=Rect2i(low,size)
 var pivot:=low+size/2
 var tiles: Array=[]
 var items: Array=[]
 for at in yard.cells:
  if area.has_point(at):
   var offset: Vector2i=at-pivot
   tiles.append([offset.x,offset.y,yard.cells[at]])
 for row in yard.farm.progress_data.decor:
  var pos:=Vector2(row.x,row.z)
  if row.key=="glasshouse" or not area.has_point(yard.cell(pos)):continue
  var offset: Vector2=(pos-yard.center(pivot))/yard.TILE
  items.append([row.key,offset.x,offset.y,row.yaw])
 if tiles.is_empty() and items.is_empty():return {"error":"框内没有可复制的小路或摆设"}
 if tiles.size()>ROAD_LIMIT or items.size()>PROP_LIMIT:return {"error":"最多 %d 格路、%d 件摆设，请缩小范围"%[ROAD_LIMIT,PROP_LIMIT]}
 return {"tiles":tiles,"items":items}

static func load_slots(yard: RefCounted,raw: Variant) -> Dictionary:
 var result: Dictionary={}
 if raw is Dictionary:
  for key in SLOTS:
   if _valid(yard,raw.get(key)):result[key]=raw[key]
 return result

# Each saved layout must be physically possible by itself. Live site checks
# are separate and run both during preview and at construction time.
static func _valid(yard: RefCounted,raw: Variant) -> bool:
 if not raw is Dictionary or not raw.get("tiles") is Array or not raw.get("items") is Array:return false
 if raw.tiles.is_empty() and raw.items.is_empty():return false
 if raw.tiles.size()>ROAD_LIMIT or raw.items.size()>PROP_LIMIT:return false
 var taken: Dictionary={}
 for tile in raw.tiles:
  if not tile is Array or tile.size()!=3 or not yard.PAVING.has(tile[2]):return false
  for i in 2:
   if not yard._number(tile[i]) or absf(tile[i])>7 or floorf(tile[i])!=tile[i]:return false
  var at:=Vector2i(int(tile[0]),int(tile[1]))
  if taken.has(at):return false
  taken[at]=true
 var decor: Dictionary=yard.farm.journey.DECOR
 var placed: Array[Vector3]=[]
 for row in raw.items:
  if not row is Array or row.size()!=4 or row[0]=="glasshouse" or not decor.has(row[0]):return false
  if not yard._number(row[1]) or not yard._number(row[2]) or not yard._number(row[3]):return false
  if absf(row[1])>7.501 or absf(row[2])>7.501 or absf(row[3])>1000:return false
  var p: Vector2=Vector2(row[1],row[2])*yard.TILE
  var radius: float=decor[row[0]].radius
  for other in placed:
   if p.distance_to(Vector2(other.x,other.y))<radius+other.z+.0799:return false
  for at in taken:
   var gap: Vector2=(p-yard.center(at)).abs()
   if maxf(gap.x,gap.y)<radius+yard.TILE*.5-.0001:return false
  placed.append(Vector3(p.x,p.y,radius))
 return true

static func layout(yard: RefCounted,key: String,anchor: Vector2i,turn: int) -> Dictionary:
 var angle:=posmod(turn,4)*PI*.5
 var paths: Dictionary={}
 var items: Array=[]
 var total:=0
 var spec: Dictionary=DESIGNS.get(key,yard.state().get("plans",{}).get(key,{}))
 if spec.is_empty():return {"paths":{},"items":[],"cost":0,"error":"没有这张图纸"}
 if spec.has("tiles"):
  for row in spec.tiles:
   paths[anchor+Vector2i(Vector2(row[0],row[1]).rotated(-angle).round())]=row[2]
 else:
  var pivot:=Vector2(spec.pattern[0].length()-1,spec.pattern.size()-1)*.5
  for z in spec.pattern.size():
   for x in spec.pattern[z].length():
    var letter: String=spec.pattern[z][x]
    if letter==".":continue
    var cell:=anchor+Vector2i((Vector2(x,z)-pivot).rotated(-angle).round())
    paths[cell]=MATERIALS[letter]
 for kind in paths.values():total+=yard.PAVING[kind].price
 for row in spec.items:
  var pos: Vector2=yard.center(anchor)+Vector2(row[1],row[2]).rotated(-angle)*yard.TILE
  var yaw: float=angle+(row[3] if row.size()>3 else 0.)
  items.append({"key":row[0],"x":pos.x,"z":pos.y,"yaw":wrapf(yaw,-PI,PI)})
  total+=yard.farm.journey.DECOR[row[0]].price
 return {"paths":paths,"items":items,"cost":total}

static func requirements(yard: RefCounted,plot: Dictionary) -> String:
 if plot.has("error"):return plot.error
 var farm: Node=yard.farm
 if farm.progress_data.decor.size()+plot.items.size()>yard.MAX_DECOR:return "空余摆件名额不足"
 if yard.cells.size()+plot.paths.size()>yard.MAX_ROADS:return "剩余道路格数不足"
 for row in plot.items:
  var spec: Dictionary=farm.journey.DECOR[row.key]
  if farm.journey.level()<spec.level:return "牧场 Lv.%d 解锁"%spec.level
  if int(spec.get("blooms",0))>yard.nursery.total():return "在花房累计收获 %d 束花后解锁"%spec.blooms
 if farm.coins<plot.cost:return "还差 %d 金币"%(plot.cost-farm.coins)
 return ""

static func reason(yard: RefCounted,plot: Dictionary) -> String:
 var requirement:=requirements(yard,plot)
 if requirement!="":return requirement
 for at in plot.paths:
  if yard.cells.has(at):return "图纸需要空地，请避开自铺道路"
 var road: Dictionary=yard.quote(plot.paths)
 if road.has("error"):return road.error
 for row in plot.items:
  var problem: String=yard.farm.journey.placement_reason(row.key,Vector2(row.x,row.z))
  if problem!="":return problem
 return ""
