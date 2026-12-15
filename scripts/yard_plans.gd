extends RefCounted

# Rectangular stamps use grid units. An authored layout always expands into
# ordinary individual items and tiles, with the same prices and prerequisites.
const DESIGNS:={
 "walk":{"name":"迎客花径","detail":"溪石、野花与蕨丛。第一次接待邻居所需的路和摆件都在这里。",
  "pattern":["SSSSS"],"items":[["flowers",-1,-1.25],["fern",1,1.25]]},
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

static func layout(yard: RefCounted,key: String,anchor: Vector2i,turn: int) -> Dictionary:
 var spec: Dictionary=DESIGNS[key]
 var angle:=posmod(turn,4)*PI*.5
 var paths: Dictionary={}
 var items: Array=[]
 var total:=0
 var pivot:=Vector2(spec.pattern[0].length()-1,spec.pattern.size()-1)*.5
 for z in spec.pattern.size():
  for x in spec.pattern[z].length():
   var letter: String=spec.pattern[z][x]
   if letter==".":continue
   var cell:=anchor+Vector2i((Vector2(x,z)-pivot).rotated(-angle).round())
   paths[cell]=MATERIALS[letter]
   total+=yard.PAVING[paths[cell]].price
 for row in spec.items:
  var pos: Vector2=yard.center(anchor)+Vector2(row[1],row[2]).rotated(-angle)*yard.TILE
  items.append({"key":row[0],"x":pos.x,"z":pos.y,"yaw":angle})
  total+=yard.farm.journey.DECOR[row[0]].price
 return {"paths":paths,"items":items,"cost":total}

static func requirements(yard: RefCounted,plot: Dictionary) -> String:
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
