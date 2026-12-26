extends RefCounted

# A new stroke owns its own clearance cache. Pick low-cost routes on a sparse
# grid so passing a distant landmark never requires testing the whole map.
const DIRECTIONS:=[Vector2i.RIGHT,Vector2i.DOWN,Vector2i.LEFT,Vector2i.UP]
const MAX_SEARCH:=420
var checks: Dictionary={}
var width:=1
var start: Vector2i
var error:=""
var smart:=false

# Even-sized brushes use the pointed cell as their northwest corner. This
# fixed anchor makes a return stroke or reversing a drag perfectly reversible.
static func stamp(out: Dictionary,at: Vector2i,material: String,span: int) -> void:
 var n:=clampi(span,1,3)
 var first: int=-floori(float(n-1)*.5)
 for z in range(first,first+n):
  for x in range(first,first+n):out[at+Vector2i(x,z)]=material

func begin(at: Vector2i,automatic: bool,span: int=1) -> void:
 width=clampi(span,1,3)
 start=at
 smart=automatic
 error=""
 checks.clear()

func _block(yard: RefCounted,at: Vector2i) -> String:
 var first: int=-floori(float(width-1)*.5)
 for z in range(first,first+width):
  for x in range(first,first+width):
   var cell:=at+Vector2i(x,z)
   if not checks.has(cell):checks[cell]=yard.road_error(cell)
   if checks[cell]!="":return checks[cell]
 return ""

func _distance(a: Vector2i,b: Vector2i) -> int:
 return absi(a.x-b.x)+absi(a.y-b.y)

func connect_to(yard: RefCounted,goal: Vector2i,material: String) -> Dictionary:
 error=""
 error=_block(yard,start)
 if error=="":error=_block(yard,goal)
 if error!="":
  var blocked: Dictionary={}
  stamp(blocked,goal,material,width)
  return blocked
 var frontier: Dictionary={start:0}
 var costs: Dictionary={start:0}
 var previous: Dictionary={}
 var visited: Dictionary={}
 while not frontier.is_empty() and visited.size()<MAX_SEARCH:
  var here: Vector2i
  var best:=2147483647
  for p in frontier:
   if frontier[p]<best:
    best=frontier[p]
    here=p
  frontier.erase(here)
  if here==goal:
   var path: Dictionary={}
   stamp(path,here,material,width)
   while here!=start:
    here=previous[here]
    stamp(path,here,material,width)
   return path
  visited[here]=true
  for dir in DIRECTIONS:
   var next: Vector2i=here+dir
   if visited.has(next) or _block(yard,next)!="":continue
   var weight:=8 if yard.cells.get(next,"")==material else 10
   # A short bend penalty keeps long lanes straight and avoids repeated
   # doglegs around a reused strip. Never bypass brush clearance.
   var bend:=0
   if previous.has(here) and here-Vector2i(previous[here])!=dir:bend=2*width
   var cost: int=costs[here]+weight+bend
   if cost>=int(costs.get(next,2147483647)):continue
   previous[next]=here
   costs[next]=cost
   # Prefer the cell nearer the cursor on equal A* scores.
   var left:=_distance(next,goal)
   frontier[next]=(cost+left*8)*1024+left
 error="未找到通路，请换个落点或分段铺设"
 var unreachable: Dictionary={}
 stamp(unreachable,goal,material,width)
 return unreachable
