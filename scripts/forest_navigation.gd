extends RefCounted

const Land=preload("res://scripts/compact_land.gd")
const Stream=preload("res://scripts/valley_stream.gd")
var world: Node3D
var actors: Array[Dictionary]=[]
var blockers: Array[Vector3]=[]
var grid:=AStarGrid2D.new()
var cells: Dictionary={}
var recoveries:=0
var abandoned:=0
var _profiles: Dictionary={}
var _connected: Dictionary={}
var _clearances:=PackedFloat32Array()

func setup(land: Node3D,obstacles: Array[Vector3],animals: Array[Dictionary]) -> void:
 world=land;blockers=obstacles;actors=animals
 for obstacle in blockers:
  var extent:=obstacle.z+1.1
  for y in range(floori((obstacle.y-extent)/2),floori((obstacle.y+extent)/2)+1):
   for x in range(floori((obstacle.x-extent)/2),floori((obstacle.x+extent)/2)+1):
    var key:=Vector2i(x,y)
    if not cells.has(key):cells[key]=[]
    cells[key].append(obstacle)
 grid.region=Rect2i(-101,-111,176,78);grid.cell_size=Vector2(.25,.25)
 grid.diagonal_mode=AStarGrid2D.DIAGONAL_MODE_ONLY_IF_NO_OBSTACLES
 grid.default_compute_heuristic=AStarGrid2D.HEURISTIC_OCTILE;grid.default_estimate_heuristic=AStarGrid2D.HEURISTIC_OCTILE
 grid.update()
 _clearances.resize(grid.region.size.x*grid.region.size.y)
 for y in range(grid.region.position.y,grid.region.end.y):
  for x in range(grid.region.position.x,grid.region.end.x):
   var id:=Vector2i(x,y)
   var clearance:=_static_clearance(Vector2(id)*.25)
   _clearances[_grid_index(id)]=clearance
   if clearance<.47 or not _placed_clear(Vector2(id)*.25,.47):grid.set_point_solid(id)

func _grid_index(id: Vector2i) -> int:
 var local:=id-grid.region.position
 return local.y*grid.region.size.x+local.x

func _rect_clearance(p: Vector2,rect: Rect2) -> float:
 var edge: Vector2=(p-rect.get_center()).abs()-rect.size*.5
 return maxf(edge.x,edge.y)

func _static_clearance(p: Vector2) -> float:
 if not Land.contains(p) or (p.y> -11.9 and p.x> -14.6) or Stream.sample(p).x<.50:return -1.
 var room:=minf(_rect_clearance(p,preload("res://scripts/ranch_layout.gd").ZONES["rabbits"]["rect"])-.2,
  _rect_clearance(p,Rect2(5.40,-10.45,3.90,3.30))-.08)
 room=minf(room,minf(_rect_clearance(p,Rect2(-11.4,-10.4,9.0,5.6))-.12,
  _rect_clearance(p,Rect2(.35,-11.9,4.90,5.6))-.16))
 for obstacle in cells.get(Vector2i(floori(p.x/2),floori(p.y/2)),[]):
  room=minf(room,p.distance_to(Vector2(obstacle.x,obstacle.y))-obstacle.z-.035)
 return room

func _placed_clear(p: Vector2,radius: float) -> bool:
 for placed in Farm.progress_data.get("decor",[]):
  if p.distance_to(Vector2(placed["x"],placed["z"]))<radius+float(Farm.journey.DECOR[placed["key"]]["radius"])+.08:return false
 return true

func cell(p: Vector2) -> Vector2i:return Vector2i(roundi(p.x*4),roundi(p.y*4))

func point_clear(p: Vector2,radius: float=.43) -> bool:
 for placed in Farm.progress_data.get("decor",[]):
  if p.distance_to(Vector2(placed["x"],placed["z"]))<radius+float(Farm.journey.DECOR[placed["key"]]["radius"])+.08:return false
 if preload("res://scripts/ranch_layout.gd").ZONES["rabbits"]["rect"].grow(radius+.2).has_point(p):return false
 if not Land.contains(p) or (p.y> -11.9 and p.x> -14.6):return false
 if Stream.sample(p).x<.50:return false
 if Rect2(5.40,-10.45,3.90,3.30).grow(radius+.08).has_point(p):return false
 var clearance:=radius
 for obstacle in cells.get(Vector2i(floori(p.x/2),floori(p.y/2)),[]):
  if p.distance_squared_to(Vector2(obstacle.x,obstacle.y))<pow(obstacle.z+clearance+.035,2):return false
 if Rect2(-11.4,-10.4,9.0,5.6).grow(radius+.12).has_point(p):return false
 if Rect2(.35,-11.9,4.90,5.6).grow(radius+.16).has_point(p):return false
 return true

func free_point(p: Vector2,a: Dictionary={},goal_facing: float=INF,search_limit: int=30) -> Vector2:
 var active_grid: AStarGrid2D=profile(a) if not a.is_empty() else grid
 var centre:=cell(p)
 for r in range(0,search_limit):
  for y in range(-r,r+1):
   for x in range(-r,r+1):
    if r>0 and absi(x)!=r and absi(y)!=r:continue
    var id:=centre+Vector2i(x,y)
    if not active_grid.is_in_boundsv(id) or active_grid.is_point_solid(id):continue
    var q:=Vector2(id)*.25
    if not a.is_empty() and not _connected[roundi(profile_radius(a)*10.)].has(id):continue
    if not a.is_empty() and not body_clear(a,q,float(a["facing"]) if is_inf(goal_facing) else goal_facing,true):continue
    return q
 return Vector2(-14,-14)

func base_envelope(a: Dictionary) -> float:return float(a["radius"])+float(a["half_length"])

func envelope(a: Dictionary) -> float:return base_envelope(a)+float(a.get("motion_margin",0.))

func profile_radius(a: Dictionary) -> float:return ceilf((base_envelope(a)+.035)*10.)/10.

func profile(a: Dictionary) -> AStarGrid2D:
 var radius:=profile_radius(a);var key:=roundi(radius*10.)
 if _profiles.has(key):return _profiles[key]
 var result:=AStarGrid2D.new();result.region=grid.region;result.cell_size=grid.cell_size
 result.diagonal_mode=grid.diagonal_mode;result.default_compute_heuristic=grid.default_compute_heuristic;result.default_estimate_heuristic=grid.default_estimate_heuristic;result.update()
 for y in range(result.region.position.y,result.region.end.y):
  for x in range(result.region.position.x,result.region.end.x):
   var id:=Vector2i(x,y)
   if _clearances[_grid_index(id)]<radius or not _placed_clear(Vector2(id)*.25,radius):result.set_point_solid(id)
 # Small clear pockets between shrubs are not valid spawn/goal locations unless
 # they connect to the stream. This also keeps a newly spawned goat out of traps.
 var seed:=Vector2i.ZERO;var nearest:=INF
 for y in range(result.region.position.y,result.region.end.y):
  for x in range(result.region.position.x,result.region.end.x):
   var id:=Vector2i(x,y)
   if result.is_point_solid(id):continue
   var distance: float=(Vector2(id)*.25).distance_squared_to(Vector2(-18.5,-15.))
   if distance<nearest:nearest=distance;seed=id
 var reachable: Dictionary={seed:true};var queue: Array[Vector2i]=[seed];var cursor:=0
 while cursor<queue.size():
  var id: Vector2i=queue[cursor];cursor+=1
  for step in [Vector2i.LEFT,Vector2i.RIGHT,Vector2i.UP,Vector2i.DOWN]:
   var next: Vector2i=id+step
   if not result.is_in_boundsv(next) or result.is_point_solid(next) or reachable.has(next):continue
   reachable[next]=true;queue.append(next)
 _profiles[key]=result;_connected[key]=reachable;return result

func segment(a: Dictionary,p: Vector2,facing: float) -> PackedVector2Array:
 var extent:=Vector2(sin(facing),cos(facing))*float(a["half_length"])
 return PackedVector2Array([p-extent,p+extent])

func pair_gap(a: Dictionary,p: Vector2,facing: float,b: Dictionary) -> float:
 return p.distance_to(Vector2(b["node"].position.x,b["node"].position.z))-envelope(a)-envelope(b)

func body_clear(a: Dictionary,p: Vector2,facing: float,dynamic: bool=true) -> bool:
 var radius: float=a["radius"]
 if not point_clear(p,radius):return false
 var ends:=segment(a,p,facing)
 # The head can reach over the bank while the body and hooves remain on dry land.
 for q in [p.lerp(ends[0],.76),p.lerp(ends[1],.76)]:
  var hoof: Vector2=p+(q-p).limit_length(float(a["height"])*.27)
  if not Land.contains(q) or Stream.sample(hoof).x<.12:return false
  if Rect2(-11.4,-10.4,9.0,5.6).grow(radius+.04).has_point(q) or Rect2(.35,-11.9,4.90,5.6).grow(radius+.06).has_point(q):return false
  for obstacle in cells.get(Vector2i(floori(q.x/2),floori(q.y/2)),[]):
   var closest:=Geometry2D.get_closest_point_to_segment(Vector2(obstacle.x,obstacle.y),ends[0],ends[1])
   if closest.distance_squared_to(Vector2(obstacle.x,obstacle.y))<pow(radius+obstacle.z+.025,2):return false
 if dynamic:
  var player: Node3D=world.get_parent().get("field_control")
  if is_instance_valid(player) and player.active and player.riding.node!=a["node"]:
   var at:=Vector2(player.position.x,player.position.z)
   var gap:=at.distance_to(Geometry2D.get_closest_point_to_segment(at,ends[0],ends[1]))
   if gap<radius+player.RADIUS+.025:
    var node: Node3D=a["node"]
    var old:=segment(a,Vector2(node.position.x,node.position.z),a["facing"])
    if gap<=at.distance_to(Geometry2D.get_closest_point_to_segment(at,old[0],old[1]))+.0001:return false
  var residents: Node=world.get_parent().get("residents")
  if residents:
   for pet in residents.get_children():
    if not pet.get("adventure") or pet.adventure.phase=="home":continue
    if p.distance_to(Vector2(pet.position.x,pet.position.z))<envelope(a)+pet.spacing.extent+.045:return false
  for other in actors:
   if other==a:continue
   if p.distance_squared_to(Vector2(other["node"].position.x,other["node"].position.z))>pow(envelope(a)+envelope(other)+.10,2):continue
   if pair_gap(a,p,facing,other)<.045:return false
 return true

func line_clear(a: Dictionary,p: Vector2,q: Vector2,dynamic: bool=false) -> bool:
 var facing:=atan2(q.x-p.x,q.y-p.y);var count:=maxi(1,ceili(p.distance_to(q)/.16))
 for j in range(count+1):
  var point:=p.lerp(q,j/float(count))
  if a.is_empty():
   if not point_clear(point,.47):return false
  elif not point_clear(point,profile_radius(a)) or not body_clear(a,point,facing,dynamic):return false
 return true

func route(a: Dictionary,goal: Vector2,mode: String,recovery: bool=false,goal_facing: float=INF) -> bool:
 var node: Node3D=a["node"];var origin:=Vector2(node.position.x,node.position.z)
 var active_grid:=profile(a)
 var start:=free_point(origin,a);var end:=free_point(goal,a,goal_facing)
 if origin.distance_to(end)<.18 and mode=="roam":return false
 if line_clear(a,origin,end,true):
  a["path"]=[end];a["goal"]=end;a["mode"]=mode;a["blocked"]=0.;a["wait"]=0.;a["goal_facing"]=goal_facing;a["progress"]=0.;a["best_distance"]=origin.distance_to(end)
  if not recovery:a["replans"]=0
  return true
 var temporary: Array[Vector2i]=[]
 var vicinity=Rect2(origin,Vector2.ZERO).expand(end).grow(3.)
 # Reserve a neighbour's entire body, including long horses, during replanning.
 for other in actors:
  if other==a:continue
  var p:=Vector2(other["node"].position.x,other["node"].position.z)
  if not vicinity.has_point(p):continue
  var span:=envelope(other)+base_envelope(a)+.10
  var center:=cell(p);var steps:=ceili(span*4)
  for y in range(-steps,steps+1):
   for x in range(-steps,steps+1):
    var id:=center+Vector2i(x,y)
    if id==cell(start) or not active_grid.is_in_boundsv(id) or active_grid.is_point_solid(id):continue
    if (Vector2(id)*.25).distance_to(p)>span-.06:continue
    active_grid.set_point_solid(id);temporary.append(id)
 var ids:=active_grid.get_id_path(cell(start),cell(end))
 for id in temporary:active_grid.set_point_solid(id,false)
 # A stationary neighbour can close a narrow lane completely. Keep the static
 # route in that case; movement still checks neighbours and requests a turnout.
 if ids.is_empty():ids=active_grid.get_id_path(cell(start),cell(end))
 if ids.is_empty():return false
 var path: Array[Vector2]=[];var at:=origin;var i:=1
 while i<ids.size():
  var farthest:=i
  # Probe longer visible spans geometrically, then refine the last span. The
  # former linear scan rechecked the same ray prefix dozens of times per route.
  var upper:=ids.size()-1;var stride:=1;var probe:=i+1
  while probe<ids.size():
   if not line_clear(a,at,Vector2(ids[probe])*.25,true):upper=probe-1;break
   farthest=probe
   if probe==ids.size()-1:upper=farthest;break
   stride*=2;probe=mini(i+stride,ids.size()-1)
  var lower:=farthest+1
  while lower<=upper:
   var middle: int=(lower+upper)>>1
   if line_clear(a,at,Vector2(ids[middle])*.25,true):farthest=middle;lower=middle+1
   else:upper=middle-1
  at=Vector2(ids[farthest])*.25;path.append(at);i=farthest+1
 if path.is_empty():return false
 a["path"]=path;a["goal"]=end;a["mode"]=mode;a["blocked"]=0.;a["wait"]=0.
 a["goal_facing"]=goal_facing
 a["progress"]=0.;a["best_distance"]=remaining_length(path,origin)
 if not recovery:a["replans"]=0
 return true

func remaining_length(path: Array,p: Vector2) -> float:
 var distance:=0.;var previous:=p
 for point in path:distance+=previous.distance_to(point);previous=point
 return distance

func move(a: Dictionary,delta: float) -> bool:
 var path: Array=a["path"]
 if path.is_empty():a["velocity"]=Vector2.ZERO;return true
 var node: Node3D=a["node"];var p:=Vector2(node.position.x,node.position.z)
 while not path.is_empty() and p.distance_to(path[0])<.17:path.pop_front()
 if path.is_empty():a["velocity"]=Vector2.ZERO;return true
 var target: Vector2=path[0];var offset:=target-p;var desired:=offset.normalized()
 var escaping:=not point_clear(p,profile_radius(a))
 var exit:=free_point(p,a) if escaping else p
 if escaping:desired=(exit-p).normalized()
 var nearest:=INF
 for other in actors:
  if other==a:continue
  var gap:=pair_gap(a,p,float(a["facing"]),other);nearest=minf(nearest,gap)
  # Follow the route around a neighbour. Adding a second lateral force here
  # steers a valid AStar detour off its corridor and can make both animals circle.
 var run: bool=a.get("canter",false) and p.distance_to(a["goal"])>2.3 and offset.length()>1.7 and nearest>.95
 if run:a["motion_margin"]=float(a["height"])*.24
 var speed: float=a["run_speed"] if run else a["walk_speed"]
 var desired_yaw:=atan2(desired.x,desired.y)
 a["backing"]=a["mode"]=="yield" and absf(angle_difference(float(a["facing"]),desired_yaw))>PI*.55
 if a["backing"]:desired_yaw=wrapf(desired_yaw+PI,-PI,PI);speed*=.60
 var yaw:=rotate_toward(float(a["facing"]),desired_yaw,delta*(2.3 if run else 3.2))
 var facing_error:=absf(angle_difference(float(a["facing"]),desired_yaw))
 # Turn first instead of driving forward into the wall while trying to turn.
 speed*=1.-smoothstep(.20,.65,facing_error)
 speed*=clampf(offset.length()/.5,.26,1.)
 var preferred:=desired.normalized()*speed
 var velocity: Vector2=a["velocity"];velocity=velocity.move_toward(preferred,delta*2.6)
 var next:=p+velocity*delta;var accepted:=false
 if (point_clear(next,profile_radius(a)) or (escaping and next.distance_to(exit)<p.distance_to(exit))) and body_clear(a,next,yaw):accepted=true
 else:
  # Try smaller, deliberate steps, then stand still. Never oscillate through walls.
  for turn in [.42,-.42,.85,-.85]:
   var test_yaw:=rotate_toward(float(a["facing"]),desired_yaw+turn,delta*3.2)
   var candidate:=p+Vector2(sin(test_yaw),cos(test_yaw))*minf(speed*.45*delta,.04)
   if (point_clear(candidate,profile_radius(a)) or (escaping and candidate.distance_to(exit)<p.distance_to(exit))) and body_clear(a,candidate,test_yaw):next=candidate;yaw=test_yaw;accepted=true;break
 if not accepted:
  next=p;velocity=Vector2.ZERO
  if body_clear(a,p,yaw):a["facing"]=yaw
 else:a["facing"]=yaw
 a["facing"]=wrapf(float(a["facing"]),-PI,PI)
 var distance:=p.distance_to(next)
 a["actual_speed"]=distance/maxf(delta,.00001);a["velocity"]=(next-p)/maxf(delta,.00001)
 node.position=world.walk_position(next)+Vector3(0,.008,0);a["visual"].rotation.y=a["facing"]
 a["running"]=run and a["actual_speed"]>.85
 a["blocked"]=float(a["blocked"])+delta if distance<delta*maxf(.008,speed*.035) and facing_error<.45 else 0.
 var remaining:=remaining_length(path,next)
 if remaining<float(a["best_distance"])-.07:a["best_distance"]=remaining;a["progress"]=0.
 else:a["progress"]=float(a["progress"])+delta
 return false

func recover(a: Dictionary) -> bool:
 if float(a["blocked"])<.70 and float(a["progress"])<2.6:return true
 if _park_idle_neighbour(a):a["blocked"]=0.;a["progress"]=0.;a["wait"]=.35;return true
 if a["mode"] not in ["yield","yield_wait"] and _three_point_turn(a):return true
 if a["mode"] not in ["yield","yield_wait"] and _give_way(a):return true
 recoveries+=1;a["replans"]=int(a["replans"])+1;a["velocity"]=Vector2.ZERO
 if int(a["replans"])<=2 and route(a,a["goal"],a["mode"],true,a.get("goal_facing",INF)):
  a["wait"] = .22+int(a["index"])%3*.09
  return true
 abandoned+=1;a["path"]=[];a["mode"]="idle";a["timer"]=2.8+int(a["index"])%4*.35
 a["blocked"]=0.;a["progress"]=0.;a["actual_speed"]=0.;return false

func _three_point_turn(a: Dictionary) -> bool:
 if a["path"].is_empty():return false
 var p:=Vector2(a["node"].position.x,a["node"].position.z)
 var direction: Vector2=a["path"][0]-p
 var desired:=atan2(direction.x,direction.y)
 if absf(angle_difference(float(a["facing"]),desired))<.65:return false
 # A body can stand near an irregular map edge but cannot rotate through it.
 # Replanning the same first turn never helps. Move forward/back with the
 # present facing to a clearing, then resume the reserved destination.
 for turn in [0.,.12,-.12,.24,-.24,.40,-.40,.80,1.20,1.55]:
  var heading: float=float(a["facing"])+turn
  var forward:=Vector2(sin(heading),cos(heading))
  var arc_clear:=true
  for i in range(1,9):
   if not body_clear(a,p,float(a["facing"])+turn*i/8.):arc_clear=false;break
  if not arc_clear:continue
  for distance in [.70,1.10,1.55,2.0,2.5]:
   for sign in [-1.,1.]:
    var candidate: Vector2=p+forward*distance*sign
    var safe:=true
    for j in 10:
     var q:=p.lerp(candidate,(j+1)/10.)
     if not point_clear(q,profile_radius(a)) or not body_clear(a,q,heading):safe=false;break
    if not safe:continue
    for i in 12:
     if not body_clear(a,candidate,i*TAU/12.):safe=false;break
    if not safe:continue
    var goal: Vector2=a["goal"];var mode: String=a["mode"];var facing: float=a.get("goal_facing",INF)
    # This segment was checked in world space above. Re-snapping its start to
    # the AStar grid would recreate the very first turn that is blocked.
    a["path"]=[candidate];a["goal"]=candidate;a["mode"]="yield";a["goal_facing"]=INF
    a["blocked"]=0.;a["progress"]=0.;a["best_distance"]=p.distance_to(candidate);a["replans"]=0
    a["yield_goal"]=goal;a["yield_mode"]=mode;a["yield_goal_facing"]=facing;a["canter"]=false;a["wait"]=.15
    return true
 return false

func _park_idle_neighbour(a: Dictionary) -> bool:
 if a["path"].is_empty():return false
 var p:=Vector2(a["node"].position.x,a["node"].position.z)
 var forward: Vector2=(a["path"][0]-p).normalized()
 for other in actors:
  if other==a or not other["path"].is_empty() or other["mode"]!="idle" or other["quiet"]:continue
  var q:=Vector2(other["node"].position.x,other["node"].position.z)
  if pair_gap(a,p,a["facing"],other)>.6 or (q-p).dot(forward)<-.2:continue
  var side:=Vector2(-forward.y,forward.x)
  for distance in [1.2,1.8,2.4]:
   for sign in [1.,-1.]:
    var candidate: Vector2=q+side*distance*sign+forward*.35
    if not point_clear(candidate,profile_radius(other)) or not body_clear(other,candidate,other["facing"]):continue
    if route(other,candidate,"yield"):
     other["yield_goal"]=other["home"];other["yield_mode"]="return";other["yield_goal_facing"]=INF;other["canter"]=false
     return true
 return false

func _give_way(a: Dictionary) -> bool:
 var p:=Vector2(a["node"].position.x,a["node"].position.z)
 for other in actors:
  if other==a or other["path"].is_empty():continue
  var priority:=int(a.get("water_priority",0))-int(a["index"])
  var other_priority:=int(other.get("water_priority",0))-int(other["index"])
  if other_priority<priority:continue
  if pair_gap(a,p,a["facing"],other)>.38:continue
  var q:=Vector2(other["node"].position.x,other["node"].position.z)
  var away: Vector2=(p-q).normalized();var side:=Vector2(-away.y,away.x)
  for back in [1.2,2.1,3.0]:
   for lateral in [1.3,-1.3,2.1,-2.1]:
    var candidate: Vector2=p+away*back+side*lateral
    if not point_clear(candidate,profile_radius(a)) or not body_clear(a,candidate,a["facing"]):continue
    var goal: Vector2=a["goal"];var mode: String=a["mode"];var goal_facing: float=a.get("goal_facing",INF)
    if route(a,candidate,"yield",true):
     a["yield_goal"]=goal;a["yield_mode"]=mode;a["yield_goal_facing"]=goal_facing;a["canter"]=false;a["wait"]=.15
     return true
 return false

func separate() -> void:
 # Resolve pre-existing penetrations too (e.g. a newly spawned neighbour).
 for i in actors.size():
  var a: Dictionary=actors[i];var p:=Vector2(a["node"].position.x,a["node"].position.z)
  for j in range(i):
   var b: Dictionary=actors[j];var q:=Vector2(b["node"].position.x,b["node"].position.z)
   if p.distance_squared_to(q)>pow(envelope(a)+envelope(b)+.10,2):continue
   var gap:=pair_gap(a,p,float(a["facing"]),b)
   if gap>=.040:continue
   var away: Vector2=(p-q).normalized()
   if away.length_squared()<.1:away=Vector2.RIGHT.rotated(i*2.399)
   var step:=minf(.09,(.045-gap)*.55)
   if not a.get("mounted",false) and body_clear(a,p+away*step,float(a["facing"]),false):
    p+=away*step;a["node"].position=world.walk_position(p)+Vector3(0,.008,0)
   if not b.get("mounted",false) and body_clear(b,q-away*step,float(b["facing"]),false):b["node"].position=world.walk_position(q-away*step)+Vector3(0,.008,0)
