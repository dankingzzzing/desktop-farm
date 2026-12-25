extends RefCounted
## The road contract is shared by drawing, surface/footfalls, decoration and
## placement. Field roads are derived from the actual F9 offsets; their
## private bands are never confused with the 4.2m vehicle circuit.
const Layout=preload("res://scripts/ranch_layout.gd")
const EDGE_BUFFER:=.08
const FieldRoutes=preload("res://scripts/farm_field_routes.gd")
static var _public:Array=[]
static var _field:Array=[]
static var _rectangles:Array[Rect2]=[]
static var _configured:=false

static func _shift(id:String,offsets:Dictionary)->Vector2:
 return offsets.get(id,Vector2.ZERO)

static func field_sections(offsets:Dictionary={},built_sections:Array=[0,1])->Array:
 var routes:Array=FieldRoutes.sections(Layout,offsets,built_sections)
 var d:=_shift("farm",offsets)
 var home:=Rect2(Layout.FARM_RECT.position+d,Layout.FARM_RECT.size)
 var west:=Vector2(home.position.x,Layout.FARM_GATE_Z+d.y)
 var east:=Vector2(home.end.x,Layout.FIELD_LINK_Z+d.y)
 # Do not author a new highway across another owned parcel when a user moves
 # a field far away: keep its local lane and let the player pave the approach.
 var garden:=Vector2(Layout.GARDEN_ROAD[0].x,west.y)
 if absf(garden.x-west.x)<2.35 and west.y>=Layout.GARDEN_ROAD[1].y and west.y<=Layout.GARDEN_ROAD[0].y:
  routes.append([[garden,west],1.10])
 var pair_centres:Array[Vector2]=[]
 var previous:=home
 for pair in 2:
  var north:int=2+pair*2
  var south:int=north+1
  var a:Dictionary=Layout.FIELD_SECTIONS[north];var b:Dictionary=Layout.FIELD_SECTIONS[south]
  var da:=_shift(a.gate,offsets);var db:=_shift(b.gate,offsets)
  var n:=Rect2(a.rect.position+da,a.rect.size);var s:=Rect2(b.rect.position+db,b.rect.size)
  var gn:=Vector2(n.position.x,float(a.gate_z)+da.y)
  var gs:=Vector2(s.position.x,float(b.gate_z)+db.y)
  # Entrance corridors may join only aligned, adjacent parcels. Internal
  # routes always survive independently when one of these has been moved.
  var gap:=n.position.x-previous.end.x
  if absf(da.x-db.x)<.05 and absf(da.y-db.y)<.05 and gap>=.72 and gap<=2.2 and n.position.y<previous.end.y and s.end.y>previous.position.y:
   var mid:float=(n.position.x+previous.end.x)*.5
   var width:=minf(1.05,maxf(.60,gap-.24))
   var middle:=Vector2(mid,(n.end.y+s.position.y)*.5)
   routes.append([[Vector2(mid,gn.y),Vector2(mid,gs.y)],width])
   routes.append([[Vector2(mid,gn.y),gn],Layout.FIELD_LANE_WIDTH])
   routes.append([[Vector2(mid,gs.y),gs],Layout.FIELD_LANE_WIDTH])
   if pair==0 and absf(east.y-middle.y)<1.0:routes.append([[east,Vector2(mid,east.y),middle],Layout.FIELD_LANE_WIDTH])
   elif pair==1 and not pair_centres.is_empty():
    var from:Vector2=pair_centres[-1]
    # Full-width cross aisle lies in the clear band between the previous
    # pair's north and south fences, never through their crop beds.
    if absf(from.y-middle.y)<.18:
     routes.append([[from,middle],.90])
   pair_centres.append(middle)
  previous=n.merge(s)
 return routes

static func configure(offsets:Dictionary={},built_sections:Array=[0,1],pickup:bool=true,freight:bool=true)->void:
 _public=Layout.road_sections(true,pickup)
 _rectangles=Layout.road_rectangles(pickup)
 if freight:
  var service=load("res://scripts/farm_service_roads.gd")
  _public.append_array(service.route_sections())
 _field=field_sections(offsets,built_sections)
 _configured=true

static func public_sections()->Array:
 if not _configured:configure()
 return _public

static func all_sections()->Array:
 if not _configured:configure()
 return _public+_field

static func edge_for(p:Vector2,roads:Array)->float:
 var d:=INF
 for road in roads:
  var line:Array=road[0]
  var half:float=float(road[1])*.5
  for i in line.size()-1:
   d=minf(d,p.distance_to(Geometry2D.get_closest_point_to_segment(p,line[i],line[i+1]))-half)
 return d

static func _rect_edge(p:Vector2)->float:
 var d:=INF
 for r:Rect2 in _rectangles:
  var q:Vector2=(p-r.get_center()).abs()-r.size*.5
  d=minf(d,Vector2(maxf(q.x,0.),maxf(q.y,0.)).length()+minf(maxf(q.x,q.y),0.))
 return d

static func edge_distance(p:Vector2)->float:
 var roads:=public_sections()
 return minf(edge_for(p,roads),_rect_edge(p))
static func all_edge(p:Vector2)->float:
 var roads:=all_sections()
 return minf(edge_for(p,roads),_rect_edge(p))

static func _segment_rect(a:Vector2,b:Vector2,rect:Rect2)->bool:
 if rect.has_point(a) or rect.has_point(b):return true
 var corners:=[rect.position,Vector2(rect.end.x,rect.position.y),rect.end,Vector2(rect.position.x,rect.end.y)]
 for i in 4:
  if Geometry2D.segment_intersects_segment(a,b,corners[i],corners[(i+1)%4])!=null:return true
 return false

static func intersects(rect:Rect2,margin:float=EDGE_BUFFER,private_lanes:bool=false)->bool:
 var roads:=all_sections() if private_lanes else public_sections()
 for area:Rect2 in _rectangles:
  if rect.intersects(area.grow(margin)):return true
 for road in roads:
  var line:Array=road[0]
  var half:=float(road[1])*.5+margin
  var expanded:=rect.grow(half)
  for i in line.size()-1:
   if _segment_rect(line[i],line[i+1],expanded):return true
 return false
