extends RefCounted
const Layout=preload("res://scripts/ranch_layout.gd")
const Stream=preload("res://scripts/valley_stream.gd")
const Land=preload("res://scripts/compact_land.gd")
const Slipway=preload("res://scripts/j19_duck_slipway.gd")
const BOUNDS=Rect2(-25.6,-26.0,17.6,35.0)
var world: Node3D
var grids: Dictionary={}
func setup(land: Node3D):world=land
func swimming(p: Vector2,radius: float=.24) -> bool:
 if Slipway.contains(Layout.duck_local(p)):return false
 return minf(Layout.pond_distance(p),minf(Stream.sample(p).x,Stream.inlet_distance(p)))<-radius-.08
func on_land(p: Vector2) -> bool:
 if Rect2(-1.8,-.10,3.6,Layout.DUCK_HOME.ramp_end+.45).has_point(Layout.duck_local(p)):return false
 return minf(Layout.pond_distance(p),minf(Stream.sample(p).x,Stream.inlet_distance(p)))>.08
func surface_height(p: Vector2) -> float:return Layout.POND_WATER_Y if Layout.pond_distance(p)<.01 else Stream.sample(p).y
func allowed(p: Vector2,radius: float) -> bool:
 if not BOUNDS.has_point(p) or (not Land.contains(p) and not Layout.in_west_pasture(p)):return false
 if not world.buildings.keep_clear(p,radius):return false
 for rect in world.aquatic_obstacles:
  if rect.grow(radius+.10).has_point(p):return false
 for stone in world.basking_stones:
  if ((p-stone["centre"])/(stone["radii"]+Vector2.ONE*(radius+.07))).length()<1.:return false
 var home=Layout.DUCK_HOME;var q:=Layout.duck_local(p)
 if Rect2(-home.width*.5,0,home.width,home.depth).has_point(q):
  return absf(q.x)<home.width*.5-radius-.06 and q.y>radius+.06
 if Slipway.contains(q):return absf(q.x)<=Slipway.half_width(q.y)-radius*.55
 for zone in ["cattle","sheep","pigs","poultry","companions","meadow","rabbits"]:
  if world.buildings.translated_rect(zone,Layout.ZONES[zone].rect).grow(radius+.06).has_point(p):return false
 var d=minf(Layout.pond_distance(p),minf(Stream.sample(p).x,Stream.inlet_distance(p)))
 return d<.90
func _grid(radius: float) -> AStarGrid2D:
 var key=ceili(radius/.05)
 if grids.has(key):return grids[key]
 var grid=AStarGrid2D.new();grid.region=Rect2i(-92,-94,65,128);grid.cell_size=Vector2(.28,.28);grid.diagonal_mode=AStarGrid2D.DIAGONAL_MODE_ONLY_IF_NO_OBSTACLES;grid.update()
 for y in range(grid.region.position.y,grid.region.end.y):
  for x in range(grid.region.position.x,grid.region.end.x):
   if not world.animal_point_clear("duck",Vector2(x,y)*.28,radius):grid.set_point_solid(Vector2i(x,y))
 grids[key]=grid;return grid
func _cell(p: Vector2,grid: AStarGrid2D,radius: float) -> Vector2i:
 var origin=Vector2i(roundi(p.x/.28),roundi(p.y/.28))
 for ring in range(0,8):
  for y in range(-ring,ring+1):
   for x in range(-ring,ring+1):
    var id=origin+Vector2i(x,y)
    if grid.is_in_boundsv(id) and not grid.is_point_solid(id) and world.animal_segment_clear("duck",p,Vector2(id)*.28,radius):return id
 return Vector2i(9999,9999)
func route(start: Vector2,goal: Vector2,radius: float) -> Array[Vector3]:
 var result: Array[Vector3]=[]
 if world.animal_segment_clear("duck",start,goal,radius):result.append(world.ground_position(goal));return result
 var grid=_grid(radius);var a=_cell(start,grid,radius);var b=_cell(goal,grid,radius)
 if not grid.is_in_boundsv(a) or not grid.is_in_boundsv(b):result.append(world.ground_position(start));return result
 var points=grid.get_point_path(a,b)
 if points.is_empty():result.append(world.ground_position(start));return result
 var from=start;var index=0
 while index<points.size():
  var last=index
  var upper=points.size()-1;var stride=1;var probe=index+1
  while probe<points.size():
   if not world.animal_segment_clear("duck",from,points[probe],radius):upper=probe-1;break
   last=probe
   if probe==points.size()-1:upper=last;break
   stride*=2;probe=mini(index+stride,points.size()-1)
  var lower=last+1
  while lower<=upper:
   var middle: int=(lower+upper)>>1
   if world.animal_segment_clear("duck",from,points[middle],radius):last=middle;lower=middle+1
   else:upper=middle-1
  result.append(world.ground_position(points[last]));from=points[last];index=last+1
 if world.animal_segment_clear("duck",from,goal,radius):result.append(world.ground_position(goal))
 return result
func nearest(p: Vector2,radius: float) -> Vector2:
 var grid=_grid(radius);var origin=Vector2i(roundi(p.x/.28),roundi(p.y/.28))
 for ring in range(0,45):
  for y in range(-ring,ring+1):
   for x in range(-ring,ring+1):
    if ring>0 and absi(x)!=ring and absi(y)!=ring:continue
    var id=origin+Vector2i(x,y)
    if grid.is_in_boundsv(id) and not grid.is_point_solid(id):return Vector2(id)*.28
 return Layout.POND_CENTRE
func roam(radius: float,rng: RandomNumberGenerator) -> Vector3:
 var land_goal=rng.randf()<.40
 for attempt in 55:
  var p: Vector2
  if world.background_land.visible and rng.randf()<.34:
   var rows: Array=Stream.data()["samples"];var i=rng.randi_range(10,rows.size()-20);var row: Dictionary=rows[i];var next: Dictionary=rows[i+1];var tangent=Vector2(next["x"]-row["x"],next["z"]-row["z"]).normalized()
   p=Vector2(row["x"],row["z"])+Vector2(tangent.y,-tangent.x)*(float(row["width"])+rng.randf_range(.18,.65))*(1. if rng.randf()>.5 else -1.) if land_goal else Vector2(row["x"],row["z"])
  else:p=Layout.POND_CENTRE+Vector2.from_angle(rng.randf()*TAU)*(Layout.POND_RADII+Vector2.ONE*(.30 if land_goal else -.5))*sqrt(rng.randf())
  if world.animal_point_clear("duck",p,radius) and (not land_goal or on_land(p)):return world.ground_position(p)
 return world.ground_position(nearest(Layout.POND_CENTRE,radius))
