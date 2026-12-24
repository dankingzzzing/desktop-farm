extends RefCounted
## Physical travel-band policy. All published road widths come from the
## existing layout; a decoration is checked by its footprint, not its origin.
const Layout=preload("res://scripts/ranch_layout.gd")
const EDGE_BUFFER:=.08

static func public_sections()->Array:
 var result:Array=[]
 for section in Layout.road_sections():
  if float(section[1])>=1.0:result.append(section)
 for line in Layout.OUTPOST_PATHS:result.append([line,1.1])
 return result

static func edge_distance(p:Vector2)->float:
 var d:=INF
 for road in public_sections():
  var line:Array=road[0]
  for i in line.size()-1:
   d=minf(d,p.distance_to(Geometry2D.get_closest_point_to_segment(p,line[i],line[i+1]))-float(road[1])*.5)
 return d

static func _segment_rect(a:Vector2,b:Vector2,rect:Rect2)->bool:
 if rect.has_point(a) or rect.has_point(b):return true
 var corners:=[rect.position,Vector2(rect.end.x,rect.position.y),rect.end,Vector2(rect.position.x,rect.end.y)]
 for i in 4:
  if Geometry2D.segment_intersects_segment(a,b,corners[i],corners[(i+1)%4])!=null:return true
 return false

static func intersects(rect:Rect2,margin:float=EDGE_BUFFER,private_lanes:bool=false)->bool:
 var roads:=Layout.road_sections() if private_lanes else public_sections()
 for road in roads:
  var line:Array=road[0]
  var half:=float(road[1])*.5+margin
  # Conservative expanded rectangle test includes the object's far edge;
  # caps and corners remain clear even at junctions and diagonal turns.
  var expanded:=rect.grow(half)
  for i in line.size()-1:
   if _segment_rect(line[i],line[i+1],expanded):return true
 return false
