extends RefCounted
## The road contract is shared by drawing, surface/footfalls, decoration and
## placement. Field roads are derived from the actual F9 offsets; their
## private bands are never confused with the 4.2m vehicle circuit.
const Layout=preload("res://scripts/ranch_layout.gd")
const EDGE_BUFFER:=.08
const FieldRoutes=preload("res://scripts/farm_field_routes.gd")
const Profile=preload("res://scripts/farm_road_profile.gd")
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
 # Six geometric enclosures; the first two share only their saved F9 transform.
 var rects:Dictionary={}
 for section in Layout.FIELD_SECTIONS.size():
  var rect:=Layout.field_rect(section)
  rect.position+=_shift(Layout.field_building(section),offsets)
  rects[Layout.field_gate(section)]=rect
 # Each west parcel has a direct approach from the public footroad.
 for section in [0,1,4]:
  var id:=Layout.field_gate(section)
  var gate:=Layout.field_gate_point(section)+_shift(Layout.field_building(section),offsets)
  var start:Vector2=Layout.PUBLIC_STREET_START if section==4 else Layout.GARDEN_ROAD[0]
  var end:Vector2=Layout.PUBLIC_STREET_END if section==4 else Layout.GARDEN_ROAD[1]
  if gate.x>start.x and gate.x-start.x<3.35 and gate.y>=minf(start.y,end.y) and gate.y<=maxf(start.y,end.y):
   _connect(routes,[Vector2(start.x,gate.y),gate],FieldRoutes.LINK_WIDTH,rects,[id])
 # The east fields share one spine, accessible through the gap between starter courts.
 var first:Rect2=rects["farm"]
 var second:Rect2=rects["field_link"]
 var eastern_edge:=first.end.x+2.40
 for section in [2,3,5]:
  var near_rect:Rect2=rects[Layout.field_gate(section)]
  if absf(near_rect.position.x-eastern_edge)<=1.15:
   eastern_edge=minf(eastern_edge,near_rect.position.x)
 var centre:float=(first.end.x+eastern_edge)*.5
 var cross_z:float=(first.end.y+second.position.y)*.5
 var row_z:Array[float]=[cross_z]
 for section in [2,3,5]:
  var id:=Layout.field_gate(section)
  var offset:=_shift(Layout.field_building(section),offsets)
  if absf(offset.x-d.x)>1.10 or absf(offset.y-d.y)>.80:continue
  var gate:=Layout.field_gate_point(section)+offset
  if gate.x-centre<FieldRoutes.LINK_WIDTH*.5+.05 or gate.x-centre>2.40:continue
  row_z.append(gate.y)
  _connect(routes,[Vector2(centre,gate.y),gate],FieldRoutes.LINK_WIDTH,rects,[id])
 if row_z.size()>1:
  row_z.sort()
  for i in row_z.size()-1:
   _connect(routes,[Vector2(centre,row_z[i]),Vector2(centre,row_z[i+1])],FieldRoutes.LINK_WIDTH,rects)
  var garden_x:float=Layout.GARDEN_ROAD[0].x
  if first.position.x>garden_x and first.position.x-garden_x<3.35 and cross_z>=minf(Layout.GARDEN_ROAD[0].y,Layout.GARDEN_ROAD[1].y) and cross_z<=maxf(Layout.GARDEN_ROAD[0].y,Layout.GARDEN_ROAD[1].y):
   _connect(routes,[Vector2(garden_x,cross_z),Vector2(centre,cross_z)],FieldRoutes.LINK_WIDTH,rects)
 # Retain the real nursery service edge, never dragging it into an F9 parcel.
 if 4 in built_sections and 5 in built_sections and absf(d.x)<=.55 and absf(d.y)<=.08 and _shift("field_dew",offsets).is_equal_approx(d) and _shift("field_sun",offsets).is_equal_approx(d):
  var bottom:Rect2=rects["field_dew"]
  var south:=Vector2(centre,bottom.end.y+.92)
  var corner:=Vector2(30.62,south.y)
  _connect(routes,[Vector2(centre,13.50+d.y),south,corner,Vector2(corner.x,-1.40)],FieldRoutes.LINK_WIDTH,rects)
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
  if road.size()>2 and road[2]==true:
   var r:=FieldRoutes.aisle_rect(line,half*2.)
   var q:Vector2=(p-r.get_center()).abs()-r.size*.5
   d=minf(d,Vector2(maxf(q.x,0.),maxf(q.y,0.)).length()+minf(maxf(q.x,q.y),0.))
   continue
  for i in line.size()-1:
   d=minf(d,Profile.edge(p,line[i],line[i+1],half))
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
  if road.size()>2 and road[2]==true:
   if rect.intersects(FieldRoutes.aisle_rect(line,float(road[1])).grow(margin)):return true
   continue
  var half:=float(road[1])*.5+margin
  var expanded:=rect.grow(half)
  for i in line.size()-1:
   if _segment_rect(line[i],line[i+1],expanded):return true
 return false
