extends RefCounted

# A new stroke owns its own clearance cache. Pick low-cost routes on a sparse
# grid so passing a distant landmark never requires testing the whole map.
const DIRECTIONS:=[Vector2i.RIGHT,Vector2i.DOWN,Vector2i.LEFT,Vector2i.UP]
const MAX_SEARCH:=420
var checks: Dictionary={}
var start: Vector2i
var error:=""
var smart:=false

func begin(at: Vector2i,automatic: bool) -> void:
 start=at
 smart=automatic
 error=""
 checks.clear()

func _clear(yard: RefCounted,at: Vector2i) -> bool:
 if not checks.has(at):checks[at]=yard.road_error(at)
 return checks[at]==""

func _distance(a: Vector2i,b: Vector2i) -> int:
 return absi(a.x-b.x)+absi(a.y-b.y)

func connect_to(yard: RefCounted,goal: Vector2i,material: String) -> Dictionary:
 error=""
 if not _clear(yard,start) or not _clear(yard,goal):
  error=checks[start] if checks[start]!="" else checks[goal]
  return {goal:material}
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
   var path: Dictionary={here:material}
   while here!=start:
    here=previous[here]
    path[here]=material
   return path
  visited[here]=true
  for dir in DIRECTIONS:
   var next: Vector2i=here+dir
   if visited.has(next) or not _clear(yard,next):continue
   var weight:=8 if yard.cells.get(next,"")==material else 10
   var cost: int=costs[here]+weight
   if cost>=int(costs.get(next,2147483647)):continue
   previous[next]=here
   costs[next]=cost
   # Prefer the cell nearer the cursor on equal A* scores.
   var left:=_distance(next,goal)
   frontier[next]=(cost+left*8)*1024+left
 error="未找到通路，请换个落点或分段铺设"
 return {goal:material}
