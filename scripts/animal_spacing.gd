extends RefCounted

# Body hulls come from the original Idle/Walk/Rest skins, normalised by height.
# Pathfinding keeps its existing wall radius; this guard covers the visible body.
static var _source:Dictionary={}
var actor:Node3D
var standing:=PackedVector2Array()
var resting:=PackedVector2Array()
var extent:=0.0
var standing_box:=Rect2()
var resting_box:=Rect2()
var _bypass:=Vector3.ZERO
var _bypass_time:=0.0
var bypass_count:=0
var _yield_time:=0.0
var _peer_count: int=-1
var _peers: Array[Node3D]=[]
var _padded: Dictionary={}
var _hull:=PackedVector2Array()
var _hull_point:=Vector2.INF
var _hull_yaw:=INF
var _hull_rest:=false

func neighbours() -> Array[Node3D]:
 var count: int=actor.get_parent().get_child_count()
 if count!=_peer_count or not _peers.all(func(n):return is_instance_valid(n)):
  _peers.clear();_peer_count=count
  var zone: String=actor.world.animal_zone(actor.habitat_key)
  for n in actor.get_parent().get_children():
   if n!=actor and n.get("spacing") and actor.world.animal_zone(n.habitat_key)==zone:_peers.append(n)
 return _peers

func reset_neighbours() -> void:
 _peer_count=-1
 _peers.clear()

func setup(animal:Node3D) -> void:
 actor=animal
 if _source.is_empty():_source=JSON.parse_string(FileAccess.get_file_as_string("res://assets/animals/spacing_profiles.json"))
 var profile:Dictionary=_source[Farm.animal_model(actor.data["type"])]
 for row in profile["standing"]:standing.append(Vector2(row[0],row[1])*actor.height)
 for row in profile["resting"]:resting.append(Vector2(row[0],row[1])*actor.height)
 if standing[0].is_equal_approx(standing[-1]):standing.resize(standing.size()-1)
 if resting[0].is_equal_approx(resting[-1]):resting.resize(resting.size()-1)
 var expanded: Array[PackedVector2Array]=Geometry2D.offset_polygon(standing,.018,Geometry2D.JOIN_MITER)
 if not expanded.is_empty():standing=expanded[0]
 expanded=Geometry2D.offset_polygon(resting,.018,Geometry2D.JOIN_MITER)
 if not expanded.is_empty():resting=expanded[0]
 standing_box=Rect2(standing[0],Vector2.ZERO)
 resting_box=Rect2(resting[0],Vector2.ZERO)
 for point in standing:standing_box=standing_box.expand(point)
 for point in resting:resting_box=resting_box.expand(point)
 for point in standing:extent=maxf(extent,point.length())
 for point in resting:extent=maxf(extent,point.length())

func polygon(point:Vector3,yaw:float) -> PackedVector2Array:
 var at:=Vector2(point.x,point.z);var rest: bool=actor.state in ["rain_rest","sleep"]
 if at!=_hull_point or yaw!=_hull_yaw or rest!=_hull_rest:
  _hull_point=at;_hull_yaw=yaw;_hull_rest=rest
  _hull=Transform2D(-yaw,at)*(resting if rest else standing)
 return _hull

static func point_gap(point: Vector2,hull: PackedVector2Array) -> float:
 var minimum:=INF
 for i in hull.size():
  var closest:=Geometry2D.get_closest_point_to_segment(point,hull[i],hull[(i+1)%hull.size()])
  minimum=minf(minimum,point.distance_squared_to(closest))
 return sqrt(minimum)*(-1. if Geometry2D.is_point_in_polygon(point,hull) else 1.)

func _player_clear(point: Vector3,yaw: float) -> bool:
 var player: Node3D=actor.world.get_parent().get("field_control")
 if not is_instance_valid(player) or not player.active or actor.field_handled or absf(point.y-player.position.y)>1.15:return true
 var centre:=Vector2(player.position.x,player.position.z)
 var broad: float=extent+player.RADIUS+.055
 if centre.distance_squared_to(Vector2(point.x,point.z))>broad*broad:return true
 var after:=point_gap(centre,polygon(point,yaw))
 if after>=player.RADIUS+.018:return true
 var before:=point_gap(centre,polygon(actor.position,actor.visual.rotation.y))
 return after>before+.0001

static func gap(a:Node3D,p:Vector3,yaw:float,b:Node3D) -> float:
 var root_gap:float=Vector2(p.x,p.z).distance_to(Vector2(b.position.x,b.position.z))-a.spacing.extent-b.spacing.extent
 if root_gap>.30:return root_gap
 var first:PackedVector2Array=a.spacing.polygon(p,yaw)
 var second:PackedVector2Array=b.spacing.polygon(b.position,b.visual.rotation.y)
 var separation:float=-INF
 for hull in [first,second]:
  for i in hull.size():
   var edge:Vector2=hull[(i+1)%hull.size()]-hull[i]
   if edge.length_squared()<.0000001:continue
   var axis:=Vector2(-edge.y,edge.x).normalized()
   var lo_a:float=INF;var hi_a:float=-INF;var lo_b:float=INF;var hi_b:float=-INF
   for vertex in first:
    var projection:float=vertex.dot(axis);lo_a=minf(lo_a,projection);hi_a=maxf(hi_a,projection)
   for vertex in second:
    var projection:float=vertex.dot(axis);lo_b=minf(lo_b,projection);hi_b=maxf(hi_b,projection)
   separation=maxf(separation,maxf(lo_b-hi_a,lo_a-hi_b))
   if separation>.30:return separation
 return separation

func clear(point:Vector3,yaw:float,margin:float=.035) -> bool:
 if not _player_clear(point,yaw):return false
 var rest: bool=actor.state in ["rain_rest","sleep"]
 var key:=Vector2i(1 if rest else 0,roundi(margin*10000.))
 if not _padded.has(key):
  var source: PackedVector2Array=resting if rest else standing
  var expanded=Geometry2D.offset_polygon(source,maxf(.0,margin),Geometry2D.JOIN_MITER)
  _padded[key]=expanded[0] if not expanded.is_empty() else source
 var at:=Vector2(point.x,point.z)
 var hull: PackedVector2Array=Transform2D(-yaw,at)*_padded[key]
 for other in neighbours():
  if at.distance_squared_to(Vector2(other.position.x,other.position.z))>pow(extent+other.spacing.extent+margin,2):continue
  # Convex offset and clipping execute in the engine. Keep SAT for the rare
  # recovery case that must compare the depth of a pre-existing overlap.
  if not Geometry2D.intersect_polygons(hull,other.spacing.polygon(other.position,other.visual.rotation.y)).is_empty():return false
 return true

func rest_allowed(point:Vector3,yaw:float) -> bool:
 if not _player_clear(point,yaw):return false
 var hull:=Transform2D(-yaw,Vector2(point.x,point.z))*resting
 for other in neighbours():
  if point.distance_squared_to(other.position)>pow(extent+other.spacing.extent,2):continue
  if not Geometry2D.intersect_polygons(hull,other.spacing.polygon(other.position,other.visual.rotation.y)).is_empty():return false
 return true

func allows(point:Vector3,yaw:float) -> bool:
 if not _player_clear(point,yaw):return false
 if actor.data["type"]=="duck" and actor.world.details and actor.world.details.turtles:
  for turtle in actor.world.details.turtles.animals:
   if turtle["node"].position.y+.42<point.y-.04:continue
   if Vector2(point.x,point.z).distance_to(turtle["p"])<extent+.35:return false
 for other in neighbours():
  if Vector2(point.x,point.z).distance_to(Vector2(other.position.x,other.position.z))>extent+other.spacing.extent:continue
  var their_hull:PackedVector2Array=other.spacing.polygon(other.position,other.visual.rotation.y)
  if Geometry2D.intersect_polygons(polygon(point,yaw),their_hull).is_empty():continue
  # A pre-existing overlap may leave, but may never deepen or push its neighbour.
  var after:float=gap(actor,point,yaw,other)
  if after<gap(actor,actor.position,actor.visual.rotation.y,other)-.00001:return false
 return true

func ellipse() -> Vector4:
 var box:Rect2=resting_box if actor.state in ["rain_rest","sleep"] else standing_box
 var center:=box.get_center().rotated(-actor.visual.rotation.y)+Vector2(actor.position.x,actor.position.z)
 return Vector4(center.x,center.y,box.size.x*.5,box.size.y*.5)

func route_obstacles(goal: Vector3,start_override: Vector3=Vector3(INF,0,INF)) -> Array[Rect2]:
 var result: Array[Rect2]=[]
 var start:=Vector2(actor.position.x,actor.position.z)
 if start_override.is_finite():start=Vector2(start_override.x,start_override.z)
 var end:=Vector2(goal.x,goal.z)
 for other in neighbours():
  var hull: PackedVector2Array=other.spacing.polygon(other.position,other.visual.rotation.y)
  var box:=Rect2(hull[0],Vector2.ZERO)
  for p in hull:box=box.expand(p)
  box=box.grow(minf(standing_box.size.x,standing_box.size.y)*.5+.055)
  if box.has_point(start) or box.has_point(end):continue
  result.append(box)
 return result

func recovery_point(goal: Vector3) -> Vector3:
 var best:=Vector3(INF,0,INF);var merit:=INF
 for distance in [.28,.52,.85,1.15]:
  for i in 12:
   var offset: Vector2=Vector2.from_angle(i*TAU/12.)*float(distance)
   var point: Vector3=actor.position+Vector3(offset.x,0,offset.y)
   if not actor.pasture.grow(-.025).has_point(Vector2(point.x,point.z)):continue
   if not actor.world.animal_segment_clear(actor.habitat_key,Vector2(actor.position.x,actor.position.z),Vector2(point.x,point.z),actor.radius):continue
   if not clear(point,actor.visual.rotation.y,.025):continue
   var possible:=true
   for j in range(1,7):
    if not allows(actor.position.lerp(point,j/6.),actor.visual.rotation.y):possible=false;break
   if not possible:continue
   var cost: float=point.distance_to(goal)+float(distance)*.45
   if cost<merit:merit=cost;best=point
 return best

func ask_passage(goal: Vector3) -> void:
 # A calm neighbour steps out of a care route instead of becoming a permanent
 # obstacle. Simultaneous care walkers use stable ID priority to avoid both
 # repeatedly changing their minds. Sleep, eating and player reactions keep
 # their own states.
 var from:=Vector2(actor.position.x,actor.position.z)
 var end:=Vector2(goal.x,goal.z)
 for other in neighbours():
  if other._pet_time>0 or other._home_defer>0:continue
  if other.state not in ["idle","walk","feed_walk","water_walk","rain_walk","sleep_walk"]:continue
  if other.state in ["feed_walk","water_walk","rain_walk","sleep_walk"] and other.animal_id<actor.animal_id:continue
  var p:=Vector2(other.position.x,other.position.z)
  var nearest:=Geometry2D.get_closest_point_to_segment(p,from,end)
  if p.distance_to(from)>actor.spacing.extent+other.spacing.extent+.75 or p.distance_to(nearest)>.80:continue
  var away: Vector2=(p-from).normalized()
  if away.length_squared()<.1:away=Vector2.RIGHT
  var best: Vector3=Vector3(INF,0,INF);var score: float=-INF
  for step in [1.15,1.75]:
   for turn in [0.,.8,-.8,1.55,-1.55,2.4,-2.4,PI]:
    var point: Vector2=p+away.rotated(turn)*step
    if not other.pasture.grow(-.06).has_point(point):continue
    if not actor.world.animal_point_clear(other.habitat_key,point,other.radius):continue
    var candidate: Vector3=actor.world.ground_position(point)
    if not other.spacing.clear(candidate,other.visual.rotation.y,.045):continue
    var distance: float=point.distance_to(Geometry2D.get_closest_point_to_segment(point,from,end))
    var merit: float=distance+.2*point.distance_to(from)-.12*step
    if merit>score:score=merit;best=candidate
  if not best.is_finite():continue
  var was_going_home: bool=other.state in ["rain_walk","sleep_walk"]
  other._set_target(best);other.state="walk";other.state_time=15.
  if was_going_home:other._home_defer=4.
  other._care_defer=6.;other._wait_time=.15;other._play("Idle")

static func support(oval:Vector4,axis:Vector2,yaw:float) -> float:
 var local:=axis.rotated(yaw)
 return Vector2(local.x*oval.z,local.y*oval.w).length()

func steer(desired:Vector3,step_seconds:float=.016) -> Vector3:
 _bypass_time=maxf(0.,_bypass_time-step_seconds)
 _yield_time=maxf(0.,_yield_time-step_seconds)
 if _bypass_time>0.:desired=_bypass
 var result:=desired
 for other in neighbours():
  if actor.position.distance_squared_to(other.position)>pow(extent+other.spacing.extent+.45,2):continue
  # Cheap directional support handles steering; the native polygon test above
  # independently guards the actual next body and turn.
  var a:=ellipse();var b:Vector4=other.spacing.ellipse()
  var delta:=Vector2(a.x-b.x,a.y-b.y);var axis:=delta.normalized()
  var distance:float=delta.length()-support(a,axis,actor.visual.rotation.y)-support(b,axis,other.visual.rotation.y)
  if distance>=.45:continue
  var away:=Vector3(delta.x,0,delta.y)
  if away.length_squared()<.0001:away=Vector3.RIGHT
  away=away.normalized()
  var strength:=clampf((.45-distance)/.45,0.,1.)
  var priority: float=.45 if actor.animal_id<other.animal_id else 1.15
  result+=away*strength*1.6*priority
  # Both keep their right rather than exchanging the same side repeatedly.
  if desired.dot(away)<.35:result+=Vector3(desired.z,0,-desired.x)*strength*.70*priority
 return result

func passage_velocity(velocity:Vector3,goal:Vector3,delta:float) -> Vector3:
 if _bypass_time>.05:
  var committed: Vector3=actor.position+_bypass*maxf(.2,velocity.length())*maxf(.25,delta)
  if allows(committed,actor.visual.rotation.y) and actor.world.animal_segment_clear(actor.habitat_key,Vector2(actor.position.x,actor.position.z),Vector2(committed.x,committed.z),actor.radius):return _bypass*maxf(.2,velocity.length())
  return Vector3(INF,0,INF)
 var direction:=velocity.normalized()
 if direction.length_squared()<.1:direction=(goal-actor.position).normalized()
 var speed:float=maxf(.18,velocity.length())
 var best:=Vector3(INF,0,INF);var score:float=-INF
 var towards:Vector3=(goal-actor.position).normalized();towards.y=0
 for turn in [.62,-.62,1.20,-1.20,1.75,-1.75,2.4,-2.4,PI]:
  var step:Vector3=direction.rotated(Vector3.UP,float(turn))*speed
  var next:Vector3=actor.position+step*delta
  var ahead:Vector3=actor.position+step*maxf(delta,.38)
  if not actor.pasture.grow(-.015).has_point(Vector2(ahead.x,ahead.z)):continue
  if not actor.world.animal_segment_clear(actor.habitat_key,Vector2(actor.position.x,actor.position.z),Vector2(ahead.x,ahead.z),actor.radius):continue
  if not allows(next,actor.visual.rotation.y) or not allows(ahead,actor.visual.rotation.y):continue
  var value:float=step.normalized().dot(towards)+.08*(1.0 if turn>0. else .0)
  if _bypass_time>0.:value+=.24*step.normalized().dot(_bypass)
  if value>score:score=value;best=step
 if best.is_finite():
  _bypass=best.normalized();_bypass_time=1.20;bypass_count+=1
 return best

