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

# External access is derived from actual translated parcels. A moved field
# retains local working lanes but must not create a new invisible highway
# through another owner's enclosure.
static func _connect(routes:Array,points:Array,width:float,rects:Dictionary,doors:Array=[])->void:
 for id:String in rects:
  if id in doors:continue
  var area:Rect2=rects[id].grow(width*.5+.05)
  for i in points.size()-1:
   if _segment_rect(points[i],points[i+1],area):return
 routes.append([points,width])

static func field_sections(offsets:Dictionary={},built_sections:Array=[0,1])->Array:
 var routes:Array=FieldRoutes.sections(Layout,offsets,built_sections)
 var d:=_shift("farm",offsets)
 var home:=Rect2(Layout.FARM_RECT.position+d,Layout.FARM_RECT.size)
 var rects:Dictionary={"farm":home}
 for section in range(2,Layout.FIELD_SECTIONS.size()):
  var spec:Dictionary=Layout.FIELD_SECTIONS[section]
  rects[spec.gate]=Rect2(spec.rect.position+_shift(spec.gate,offsets),spec.rect.size)
 var west:=Vector2(home.position.x,Layout.FARM_GATE_Z+d.y)
 var east:=Vector2(home.end.x,Layout.FIELD_LINK_Z+d.y)
 var garden:=Vector2(Layout.GARDEN_ROAD[0].x,west.y)
 if absf(garden.x-west.x)<3.10 and west.x>garden.x and west.y>=Layout.GARDEN_ROAD[1].y and west.y<=Layout.GARDEN_ROAD[0].y:
  _connect(routes,[garden,west],Layout.FOOTPATH_WIDTH,rects,["farm"])
 # The south-west enclosure uses the existing public footroad, not a second
 # narrow track alongside the new pickup lane.
 var bottom:Rect2=rects["field_dew"]
 var south_gate_z:float=Layout.FIELD_SECTIONS[4].gate_z+_shift("field_dew",offsets).y
 var bottom_gate:=Vector2(bottom.position.x,south_gate_z)
 var street:=Vector2(Layout.PUBLIC_STREET_START.x,south_gate_z)
 if bottom_gate.x>street.x and bottom_gate.x-street.x<3.35 and south_gate_z>=Layout.PUBLIC_STREET_START.y and south_gate_z<=Layout.PUBLIC_STREET_END.y:
  _connect(routes,[street,bottom_gate],Layout.FOOTPATH_WIDTH,rects,["field_dew"])
 # All east-facing home connections enter the same clear 2.4m north/south
 # spine. Locked fields still have an approach to their real purchase gate.
 # If a player relocates a parcel, keep only safe aligned connections.
 var centre:=east.x+1.20
 var mid:=Vector2(centre,east.y)
 var linked:=false
 for section in [2,3,5]:
  var spec:Dictionary=Layout.FIELD_SECTIONS[section]
  var id:String=spec.gate
  var r:Rect2=rects[id]
  var offset:=_shift(id,offsets)
  if absf(offset.x-d.x)>.08 or absf(offset.y-d.y)>.08:continue
  if section==5 and not _shift("field_dew",offsets).is_equal_approx(d):continue
  var gate:=Vector2(r.position.x,float(spec.gate_z)+offset.y)
  if absf((gate.x-centre)-1.20)>.10:continue
  var join:=Vector2(centre,gate.y)
  _connect(routes,[mid,join],Layout.FOOTPATH_WIDTH,rects)
  _connect(routes,[join,gate],Layout.FOOTPATH_WIDTH,rects,[id])
  linked=true
 if linked:
  _connect(routes,[east,mid],Layout.FOOTPATH_WIDTH,rects,["farm"])
 # The bottom cross aisle links the public path, both fenced blocks and the
 # real nursery service edge. Never drag the fixed utility trail after F9.
 if 4 in built_sections and 5 in built_sections and absf(d.x)<=.55 and absf(d.y)<=.08 and _shift("field_dew",offsets).is_equal_approx(d) and _shift("field_sun",offsets).is_equal_approx(d):
  var south:=Vector2(centre,bottom.end.y+.92)
  var corner:=Vector2(30.62,south.y)
  _connect(routes,[Vector2(centre,13.50+d.y),south,corner,Vector2(corner.x,-1.40)],1.15,rects)
 return routes

static func configure(offsets:Dictionary={},built_sections:Array=[0,1],pickup:bool=true,_freight:bool=true)->void:
 # J17 has one canonical pickup path. The physical pavement may be withheld
 # for player paving, but the chosen actual truck trajectory still merits
 # placement clearance. A legacy pickup site never gains a phantom lane.
 _public=Layout.road_sections(true,pickup)
 _rectangles=Layout.road_rectangles(pickup)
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
