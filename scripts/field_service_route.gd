extends RefCounted
## Physical service route and planner chalk have one centerline. No hydraulic
## state or paid-cell changes: these are the coordinates of the real pipe.
const Grid=preload("res://scripts/farm_pipe_grid.gd")
const Pump=preload("res://scripts/field_pump_art.gd")

static func describe(world:Node3D,section:int)->Dictionary:
 var shift:=Grid._shift(world,section)
 var source:=Grid._xz(section,Grid.SOURCE)
 var station:=Grid.pump_position(section)
 var seat:=Grid._ground(world,station,shift)
 var gate:=seat+Pump.OUT+Vector3.FORWARD*.20
 var entry:=gate+Vector3.BACK*.20
 var exit:=gate+Vector3.FORWARD*.20
 var exit_xz:=station+Vector2(Pump.OUT.x,Pump.OUT.z-.40)
 var pivots:Array[Vector2]=[exit_xz,Vector2(exit_xz.x,source.y),source]
 var buried:Array[Vector3]=[]
 for i in range(pivots.size()-1):
  var steps:=maxi(1,ceili(pivots[i].distance_to(pivots[i+1])/.20))
  for step in steps:
   var p:=pivots[i].lerp(pivots[i+1],float(step)/steps)
   _append(buried,Grid._ground(world,p,shift,-.21))
 _append(buried,Grid._ground(world,source,shift,-.21))
 var route:Array[Vector3]=[exit]
 route.append_array(buried)
 _append(route,Grid.rail(world,section,Grid.SOURCE))
 var marks:Array[Vector3]=[]
 # Project actual endpoints onto the terrain for an editor-only plan view.
 # Y is reconstructed from the same world height and displacement as the grid.
 for wp:Vector3 in route:
  var local:=world.to_local(wp)-shift
  _append(marks,Grid._ground(world,Vector2(local.x,local.z),shift,.123))
 return {"seat":seat,"gate":gate,"entry":entry,"exit":exit,
  "buried":buried,"route":route,"marks":marks}

static func _append(points:Array[Vector3],point:Vector3)->void:
 if points.is_empty() or points[-1].distance_squared_to(point)>.000001:points.append(point)
