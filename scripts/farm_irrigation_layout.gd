extends RefCounted
## Surveyed centerlines in the same authoring space as RanchLayout. Physical
## tubes follow the soil; buried lane crossings retain a continuous route.
const Layout := preload("res://scripts/ranch_layout.gd")
const FieldRoutes := preload("res://scripts/farm_field_routes.gd")
const PIPE_LIFT := .060
const SPOUT_LIFT := .160
const ROW_OFFSET := .640
const CROSSING_DEPTH := .185
const SAMPLE_SPAN := .15

static func draw(world:Node3D,section:int,valve:Vector2,lane_z:float,open_beds:PackedInt32Array) -> Dictionary:
 var anchor:Vector3=world.ground_position(valve)
 var junctions:Array[float]=[]
 var rows:Array[PackedInt32Array]=[]
 for row in 2:
  var next:=PackedInt32Array()
  for index:int in open_beds:
   if floori(posmod(index,Layout.PLOTS_PER_FIELD)/3.0)==row:next.append(index)
  next.sort()
  rows.append(next)
  if not next.is_empty():
   var center:=Layout.plot_center(next[0])
   junctions.append(center.y+(ROW_OFFSET if row==0 else -ROW_OFFSET))
 if junctions.is_empty():return {}
 # Usually the old water berth is north of both junctions. North expansion
 # fields use their previous south berth to stay clear of the reservoir.
 var step:=1. if valve.y<junctions[0] else -1.
 var ends:Array[float]=[valve.y-.31*step,valve.y]
 ends.append_array(junctions)
 if step>0:ends.sort()
 else:ends.sort_custom(func(a:float,b:float)->bool:return a>b)
 var pivots:Array[Vector2]=[]
 for z:float in ends:pivots.append(Vector2(valve.x,z))
 var trunk:=_sample(world,anchor,pivots,[lane_z],false)
 # Keep only the source, service valve and tee shoulders at accessible
 # level. The middle of each main span is installed below natural grade.
 for i in trunk.size():
  var wp:=anchor+trunk[i]
  var nearest:float=minf(absf(wp.z-ends[0]),absf(wp.z-valve.y))
  for j:float in junctions:nearest=minf(nearest,absf(wp.z-j))
  trunk[i].y-=.205*smoothstep(.10,.47,nearest)
 var valve_index:=_find(trunk,Vector2(valve.x-anchor.x,valve.y-anchor.z))
 var branches:Array[PackedVector3Array]=[]
 var nozzles:Array[PackedVector3Array]=[]
 var bed_columns:Dictionary={}
 # All six working fields now share the same pedestrian picking lanes.
 var crossings:=FieldRoutes.column_crossings(Layout,section)
 for row in 2:
  var indices:=rows[row]
  if indices.is_empty():
   branches.append(PackedVector3Array())
   nozzles.append(PackedVector3Array())
   continue
  var z:=Layout.plot_center(indices[0]).y+(ROW_OFFSET if row==0 else -ROW_OFFSET)
  var row_pivots:Array[Vector2]=[Vector2(valve.x,z)]
  var mouths:=PackedVector3Array()
  for i in range(indices.size()-1,-1,-1):
   var index:=indices[i]
   var center:=Layout.plot_center(index)
   var xz:=Vector2(center.x,z)
   row_pivots.append(xz)
   bed_columns[index]=Vector2i(row,mouths.size())
   mouths.append(_point(world,anchor,xz,0.)+Vector3.UP*SPOUT_LIFT)
  row_pivots.append(row_pivots[-1]+Vector2.LEFT*.12)
  var branch:=_sample(world,anchor,row_pivots,crossings,true)
  # Use bit-identical geometry at the tee, including the covered soil profile.
  var tee:=_find(trunk,Vector2(valve.x-anchor.x,z-anchor.z))
  if tee>=0:branch[0]=trunk[tee]
  branches.append(branch)
  nozzles.append(mouths)
 return {"anchor":anchor,"trunk":trunk,"valve_index":valve_index,"branches":branches,"nozzles":nozzles,"columns":bed_columns}

static func _find(points:PackedVector3Array,xz:Vector2) -> int:
 for i in points.size():
  if Vector2(points[i].x,points[i].z).is_equal_approx(xz):return i
 return -1

static func _sample(world:Node3D,anchor:Vector3,pivots:Array[Vector2],crossings:Array[float],along_x:bool) -> PackedVector3Array:
 var points:=PackedVector3Array()
 for i in pivots.size()-1:
  var a:=pivots[i]
  var b:=pivots[i+1]
  var divisions:=maxi(1,ceili(a.distance_to(b)/SAMPLE_SPAN))
  for j in divisions:
   var p:=a.lerp(b,float(j)/float(divisions))
   points.append(_point(world,anchor,p,_bury(p.x if along_x else p.y,crossings)))
 var last:=pivots[-1]
 points.append(_point(world,anchor,last,_bury(last.x if along_x else last.y,crossings)))
 return points

static func _point(world:Node3D,anchor:Vector3,p:Vector2,depth:float) -> Vector3:
 var h:float=world.height_at(p.x,p.y)
 return Vector3(p.x,h+PIPE_LIFT-depth,p.y)-anchor

static func _bury(coordinate:float,crossings:Array[float]) -> float:
 var depth:=0.
 for road:float in crossings:
  depth=maxf(depth,CROSSING_DEPTH*(1.-smoothstep(FieldRoutes.PIPE_CROSSING_WIDTH*.5,FieldRoutes.PIPE_CROSSING_WIDTH*.5+.24,absf(coordinate-road))))
 return depth
