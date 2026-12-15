extends RefCounted

const Layout=preload("res://scripts/ranch_layout.gd")
const Stream=preload("res://scripts/valley_stream.gd")
const Land=preload("res://scripts/compact_land.gd")
static var grids: Dictionary={}
var actor: Node3D
var world: Node3D
var path:=PackedVector2Array()
var phase: String="home"
var remaining:=0.0
var retry:=0.0
var home:=Vector2.ZERO
var destination:=Vector2.ZERO
var trips:=0
var completed:=0
var travelled:=0.0
var dust: Node3D
var dust_time:=0.0
var work_elapsed:=0.0
var blocked:=0.
var work_pose: SkeletonModifier3D
var fishing: Node3D
var _stalled=0.
var _bad_stations: Array[Vector2]=[]

static func invalidate_layout(land: Node3D) -> void:
 for key in grids.keys():
  if String(key).begins_with("%d/"%land.get_instance_id()):grids.erase(key)

func setup(a: Node3D) -> void:
 actor=a;world=a.world;home=Vector2(actor.position.x,actor.position.z)
 retry=8.+actor.animal_id*.4
 var skeleton: Skeleton3D=actor.visual.find_child("*Skeleton*",true,false)
 work_pose=preload("res://scripts/companion_work_pose.gd").new();work_pose.actor=actor;work_pose.adventure=self;skeleton.add_child(work_pose)
 if actor.data["type"]=="cat":
  fishing=preload("res://scripts/cat_fishing.gd").new();actor.add_child(fishing);fishing.top_level=true;fishing.global_transform=Transform3D.IDENTITY;fishing.setup(actor,self)

func clear(p: Vector2) -> bool:
 if not world.vegetation_clear(p,actor.spacing.extent+.04):return false
 if not Land.contains(p) or Layout.pond_distance(p)<.24 or Stream.sample(p).x<.31:return false
 if world.meadow_normal(p.x,p.y).y<.70:return false
 if world.buildings.footprint("farmhouse").grow(.24).has_point(p):return false
 if world.buildings.footprint("warehouse").grow(.20).has_point(p):return false
 if not world.buildings.keep_clear(p,actor.radius+.08):return false
 if Rect2(5.40,-10.45,3.90,3.30).grow(.3).has_point(p):return false
 if p.distance_to(Layout.MILL)<1.1:return false
 for rectangle in world.structure_obstacles(actor.data["type"],actor.radius):
  if rectangle.has_point(p):return false
 for row in Farm.progress_data.get("decor",[]):
  if p.distance_to(Vector2(row["x"],row["z"]))<float(Farm.journey.DECOR[row["key"]]["radius"])+actor.radius+.10:return false
 for key in ["cattle","sheep","pigs","poultry","meadow","rabbits"]:
  if world.buildings.translated_rect(key,Layout.ZONES[key].rect).grow(.22).has_point(p):return false
 for obstacle in world.details.woodland.blockers:
  if p.distance_to(Vector2(obstacle.x,obstacle.y))<obstacle.z+.25:return false
 return true

func route(goal: Vector2) -> bool:
 var key: String="%d/%s"%[world.get_instance_id(),actor.data["type"]]
 if not grids.has(key):
  var path_grid:=AStarGrid2D.new();path_grid.region=Rect2i(-73,-80,126,119);path_grid.cell_size=Vector2(.35,.35);path_grid.diagonal_mode=AStarGrid2D.DIAGONAL_MODE_ONLY_IF_NO_OBSTACLES;path_grid.update()
  for z in range(path_grid.region.position.y,path_grid.region.end.y):
   for x in range(path_grid.region.position.x,path_grid.region.end.x):
    var id:=Vector2i(x,z)
    if not clear(Vector2(id)*.35):path_grid.set_point_solid(id)
  grids[key]=path_grid
 var grid: AStarGrid2D=grids[key]
 var from:=Vector2i(roundi(actor.position.x/.35),roundi(actor.position.z/.35))
 var to:=Vector2i(roundi(goal.x/.35),roundi(goal.y/.35))
 if not grid.is_in_boundsv(from) or not grid.is_in_boundsv(to) or grid.is_point_solid(to):return false
 if grid.is_point_solid(from):
  var found:=false
  for range_value in range(1,5):
   for y in range(-range_value,range_value+1):
    for x in range(-range_value,range_value+1):
     var candidate:=from+Vector2i(x,y)
     if grid.is_in_boundsv(candidate) and not grid.is_point_solid(candidate) and _line_clear(Vector2(actor.position.x,actor.position.z),Vector2(candidate)*.35):from=candidate;found=true;break
    if found:break
   if found:break
  if not found:return false
 var temporary: Array[Vector2i]=[]
 if blocked>1.:
  for wild in world.details.wildlife.animals:
   var centre:=Vector2(wild["node"].position.x,wild["node"].position.z);var span: float=world.details.wildlife.motion.envelope(wild)+actor.spacing.extent+.08
   for y in range(-4,5):
    for x in range(-4,5):
     var id:=Vector2i(roundi(centre.x/.35)+x,roundi(centre.y/.35)+y)
     if id==from or id==to or not grid.is_in_boundsv(id) or grid.is_point_solid(id):continue
     if (Vector2(id)*.35).distance_to(centre)<span:grid.set_point_solid(id);temporary.append(id)
 var new_route=grid.get_point_path(from,to)
 for id in temporary:grid.set_point_solid(id,false)
 if new_route.is_empty():return false
 if Vector2(new_route[-1]).distance_to(goal)>.01:
  if not _line_clear(new_route[-1],goal):return false
  new_route.append(goal)
 path=new_route
 if path[0].distance_to(Vector2(actor.position.x,actor.position.z))<.04:path.remove_at(0)
 return not path.is_empty()

func start(retarget: bool=false) -> bool:
 if not retarget:home=Vector2(actor.position.x,actor.position.z)
 if actor.data["type"]=="cat":
  var candidates: Array=[146,136,126,116,106,96]
  for index in range(88,178,3):
   if index not in candidates:candidates.append(index)
  for index in candidates:
   var q: Vector2=Stream.bank_point(index)
   if _bad_stations.any(func(p):return p.distance_to(q)<.8):continue
   if _fishing_station_clear(q) and clear(q) and route(q):
    destination=q;phase="outbound"
    if not retarget:trips+=1
    var water=Stream.bank_point(index,-.025);fishing.reset(Vector3(water.x,Stream.sample(water).y+.012,water.y));return true
 else:
  for q in [Vector2(-2.,-14.0),Vector2(-5.,-16.),Vector2(3.,-15.),Vector2(-9.,-15.)]:
   if clear(q) and route(q):destination=q;phase="outbound";trips+=1;return true
 return false

func _fishing_station_clear(p: Vector2) -> bool:
 # The fishing performance needs a clear apron, not a place hidden inside
 # reeds or behind a boulder. No scenery is moved during an animal's trip.
 return not world.fishing_exclusions.any(func(r):return r.has_point(p))

func tick(delta: float) -> bool:
 if fishing:fishing.tick(delta)
 if phase!="home":
  actor.mood.tick(delta,true);actor.mood.needs(delta,actor.data["hunger"],actor.data["thirst"])
 if dust:
  dust_time-=delta
  if dust_time<=0.:dust.queue_free();dust=null
 if phase=="home":
  retry=maxf(0.,retry-delta)
  if retry>0. or Farm.is_night() or Farm.weather=="rain" or int(actor.data.get("adventure_day",-1))==Farm.day:return false
  if minf(actor.data["hunger"],actor.data["thirst"])<50. or actor.state not in ["idle","walk"]:return false
  retry=12.
  _bad_stations.clear()
  if not start():return false
  actor._velocity=Vector3.ZERO;actor.state="adventure_walk";actor.rest_visual.tick(.5)
  Farm.message.emit(actor.data["name"]+("出发去溪边捕鱼啦" if actor.data["type"]=="cat" else "出发去森林寻宝啦"))
 if phase=="working":
  work_elapsed+=delta
  actor.state="fishing" if actor.data["type"]=="cat" else "digging"
  actor._play("Idle" if fishing else "Eat");remaining-=delta
  actor.visual.rotation.z=sin(remaining*3.4)*.025
  if remaining<=0.:
   if fishing and not fishing.caught:remaining=.1;return true
   Farm.adventure_reward(actor.animal_id);completed+=1;actor.mood.show_mood("happy");actor.visual.rotation.z=0.
   if route(home):phase="returning";actor.state="adventure_return"
   else:phase="waiting_return";remaining=2.
  return true
 if phase=="waiting_return":
  remaining-=delta;actor._play("Idle")
  if remaining<=0.:
   if route(home):phase="returning";actor.state="adventure_return"
   else:remaining=3.
  return true
 if path.is_empty():
  actor._play("Idle")
  if phase=="returning":
   phase="home";actor.state="idle";actor.state_time=2.;retry=60.;return false
  if Vector2(actor.position.x,actor.position.z).distance_to(destination)>.12:_blocked(delta);return true
  phase="working";remaining=9.6 if actor.data["type"]=="cat" else 6.;work_elapsed=0.
  if actor.data["type"]=="cat":
   var water:=Vector2(fishing.water_point.x,fishing.water_point.z)
   actor._facing=atan2(water.x-actor.position.x,water.y-actor.position.z);actor.visual.rotation.y=actor._facing
  else:_dig_marks()
  return true
 var p:=Vector2(actor.position.x,actor.position.z);var q:=path[0]
 if p.distance_to(q)<.055:path.remove_at(0);return true
 var step:=p.move_toward(q,delta*.64)
 var next:=Vector3(step.x,world.animal_floor_height(actor.data["type"],step.x,step.y)+.025,step.y)
 var desired_yaw:=atan2(step.x-p.x,step.y-p.y)
 if not actor.spacing.allows(next,desired_yaw):_blocked(delta);return true
 for wild in world.details.wildlife.animals:
  var other: Node3D=wild["node"]
  if step.distance_to(Vector2(other.position.x,other.position.z))<world.details.wildlife.motion.envelope(wild)+actor.spacing.extent+.04:_blocked(delta);return true
 var yaw:=atan2(step.x-p.x,step.y-p.y)
 actor._facing=rotate_toward(actor._facing,yaw,delta*2.2);actor.visual.rotation.y=actor._facing
 blocked=0.;_stalled=0.;travelled+=p.distance_to(step);actor.position=next;actor._play("Walk")
 return true

func _dig_marks() -> void:
 dust=Node3D.new();dust.name="TemporaryPawDig";world.add_child(dust);dust_time=30.
 var color: Material=world.material("FreshPawEarth",Color("9a7955"))
 for i in 6:
  var pebble:=MeshInstance3D.new();var shape:=SphereMesh.new();shape.radius=.035+i*.003;shape.height=.040;shape.radial_segments=8;shape.rings=4;pebble.mesh=shape;pebble.material_override=color;dust.add_child(pebble)
  var p:=Vector2(actor.position.x,actor.position.z)+Vector2.from_angle(i*2.399)*(.23+i*.025);pebble.position=world.ground_position(p)+Vector3(0,.012,0)

func _line_clear(a: Vector2,b: Vector2) -> bool:
 var count:=maxi(1,ceili(a.distance_to(b)/.12))
 for i in range(1,count+1):
  if not clear(a.lerp(b,float(i)/count)):return false
 return true

func _blocked(delta: float) -> void:
 actor._play("Idle");blocked+=delta;_stalled+=delta
 if fishing and phase=="outbound" and _stalled>8.:
  _bad_stations.append(destination);_stalled=0.
  if start(true):return
  if route(home):phase="returning"
  else:phase="waiting_return";remaining=2.
  return
 if blocked>2.:
  route(home if phase=="returning" else destination)
  blocked=1.1

func request_trip() -> bool:
 if phase!="home":Farm.message.emit("正在出游，可以看看它走到哪里了");return true
 if Farm.paused:Farm.message.emit("继续牧场后，小伙伴才能出发");retry=0.;return false
 if Farm.is_night() or Farm.weather=="rain":Farm.message.emit("等白天、雨停后再出门吧");return false
 if int(actor.data.get("adventure_day",-1))==Farm.day:Farm.message.emit("今天已经带回一份收获，明天再出发");return false
 if minf(float(actor.data["hunger"]),float(actor.data["thirst"]))<50.:Farm.message.emit("先添食和清水，让它吃饱喝足再出发");return false
 retry=0.;actor.state="idle"
 _bad_stations.clear()
 if not start():Farm.message.emit("路上有朋友挡住了，稍后会重新找路");return false
 actor.state="adventure_walk";actor.rest_visual.tick(.5);Farm.message.emit(actor.data["name"]+"出发啦，跟着它看看吧");return true
