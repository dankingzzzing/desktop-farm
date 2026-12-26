extends RefCounted

# Spatial configuration only. Production, care, movement rules and saves stay separate.
# Paving scale is the Yard tile size (.75m). Genuine gates, crossings and
# working lanes remain physical exceptions, not a third cosmetic road grade.
const ROAD_TILE := .75
const MAIN_STREET_WIDTH := ROAD_TILE*3.
const FOOTPATH_WIDTH := ROAD_TILE*2.
const HOUSE := Vector2(2.8,-9.70)
const HOUSE_SCALE := 1.05
const MILL := Vector2(-25.5,-17.4)
const WAREHOUSE := Vector2(12.0,-10.25)
# The compact garage shares one surfaced lane with the real freight trajectory.
const PUBLIC_STREET_START:=Vector2(7.875,9.05)
const PUBLIC_STREET_END:=Vector2(7.875,14.0)
const PUBLIC_STREET_WIDTH:=FOOTPATH_WIDTH
const LEGACY_PICKUP:=Vector2(2.6,9.90)
const PICKUP:=Vector2(5.25,12.35)
const PICKUP_YAW:=0.
const PICKUP_HALF:=Vector2(1.23,2.13)
const PICKUP_EXIT_MOUTH:=Vector2(7.10,18.70)
const PICKUP_TRAVEL_WIDTH:=3.20
const PICKUP_BAY_MARK:=Vector4(PICKUP.x,PICKUP.y,PICKUP_HALF.x,PICKUP_HALF.y)
const COURTYARD_LAMPS := [Vector2(-2.32,10.75),Vector2(6.78,6.12),Vector2(1.10,8.13)]
const FORGE_CENTER := Vector2(-10.65,-8.30)
const FORGE_YAW := PI*.5
const FORGE_DECK := Rect2(-3.30,-1.94,6.60,5.42)
const FORGE_RAMP_HALF := 1.40
const FORGE_RAMP_END := 4.28
# The workshop faces east toward the farmhouse. Local +z is world +x.
const FORGE_FLOOR_BOUNDS := Rect2(FORGE_CENTER.x+FORGE_DECK.position.y,FORGE_CENTER.y-FORGE_DECK.end.x,
 FORGE_RAMP_END-FORGE_DECK.position.y,FORGE_DECK.size.x)
# Keep the original smithy gallery frame, freight circuit and outdoor pickup intact.
# The authored
# gallery is turned 180 degrees about its doorway, shortened only in plan;
# racks, owned exhibits, inspection reach and ceiling height remain full size.
const GALLERY_FRAME := Transform3D(Basis(Vector3(-.63,0,0),Vector3.UP,Vector3(0,0,-.82)),Vector3(-3.16*(1.-.63),0,.90*(1.+.82)))
const FORGE_GALLERY_DECK := Rect2(-3.16-.63*4.80,.90-.82*(3.70-.90),.63*4.80,.82*6.12)
static func gallery_rect(authored:Rect2)->Rect2:
 var corner:=GALLERY_FRAME*Vector3(authored.end.x,0,authored.end.y)
 return Rect2(Vector2(corner.x,corner.z),authored.size*Vector2(.63,.82))
const FORGE_GALLERY_BOUNDS := Rect2(FORGE_CENTER.x+FORGE_GALLERY_DECK.position.y,FORGE_CENTER.y-FORGE_GALLERY_DECK.end.x,FORGE_GALLERY_DECK.size.y,FORGE_GALLERY_DECK.size.x)
const FORGE_PAD_CENTER := FORGE_CENTER+Vector2(FORGE_DECK.position.y+FORGE_DECK.size.y*.5,0.)
const FORGE_PAD := Vector2(FORGE_DECK.size.y,FORGE_DECK.size.x)*.5+Vector2(.20,.16)
const FORGE_APRON_CENTER := FORGE_CENTER+Vector2(FORGE_RAMP_END+.15,0.)
const FORGE_APRON_HALF := Vector2(1.02,1.52)
const FORGE_PATH_WIDTH := FOOTPATH_WIDTH
const FORGE_TRAIL := [Vector2(-5.25,-3.0),Vector2(-6.25,-3.0),Vector2(-6.25,-6.65),Vector2(FORGE_CENTER.x+FORGE_RAMP_END,FORGE_CENTER.y),Vector2(FORGE_CENTER.x+FORGE_DECK.end.y,FORGE_CENTER.y)]
const MILL_SCALE := .78
const VIEW_TARGET := Vector3(.4,2.2,.60)
const VIEW_SIZE := 22.4
const VIEW_YAW := 0.0
const VIEW_PITCH := 43.0
const VIEW_FOV := 42.0
const ANIMAL_SCALE := .70
const LARGE_ANIMAL_SCALE := .59
const PIG_SCALE := .50
const MAX_RESIDENTS := 32
const HABITAT_CAPACITY := {"cattle":6,"sheep":6,"pigs":6,"poultry":8,"rabbits":6,"pond":8,"companions":4,"meadow":2}
const OUTPOSTS := {
 "warehouse_pasture":{"name":"仓后牧场","animal":"milk_goat","rect":Rect2(-29.05,-11.8,7.28,6.10),"gate_z":-8.35,
  "shelter":Vector2(-25.05,-11.53),"feed":Vector2(-22.79,-7.22),"water":Vector2(-27.91,-6.77),"spawn":[Vector2(-25.81,-6.89),Vector2(-24.42,-6.95)],
  "color":"a0ad72","location":"溪西牧场，沿公共牧道抵达。"},
 "south_pasture":{"name":"南原牧场","animal":"cow","rect":Rect2(-38.9,-12.7,8.04,6.45),"gate_z":-9.52,
  "shelter":Vector2(-34.49,-12.33),"feed":Vector2(-32.13,-8.5),"water":Vector2(-37.59,-7.46),"spawn":[Vector2(-36.06,-8.15),Vector2(-34.18,-7.68)],
  "color":"c7a36c","location":"溪西牧场，沿公共牧道抵达。"},
 "east_pasture":{"name":"东坡牧场","animal":"sheep","rect":Rect2(-20.35,11.1,7.38,6.00),"gate_z":14.52,
  "shelter":Vector2(-16.11,11.38),"feed":Vector2(-14.04,15.82),"water":Vector2(-19.3,15.8),"spawn":[Vector2(-17.26,15.81),Vector2(-15.75,15.82)],
  "color":"92aead","location":"溪西牧场，沿公共牧道抵达。"}
}
const OUTPOST_CAPACITY := 2
const OUTPOST_GATE_WIDTH := 1.85
const OUTPOST_FENCE_HEIGHT := .72
# Primary pedestrian spine joins actual east-facing gates to the west bank.
# The last .34 m east and .70 m west follow the stone bridge axis (116).
# The goat gate branches on land, not from a stack of perpendicular square caps.
const PASTURE_SPINE := [Vector2(-20.42,-7.62),Vector2(-21.00,-7.22),Vector2(-21.26,-6.83),
 Vector2(-21.46,-6.16),Vector2(-21.72,-5.61),Vector2(-22.12,-5.19),Vector2(-22.65,-4.98),Vector2(-23.12,-4.90),Vector2(-29.95,-4.90),
 Vector2(-29.95,14.95),Vector2(-29.05,14.95)]
const HOME_PASTURE_LINK := [Vector2(-5.25,-3.0),Vector2(-5.25,-1.05),
 Vector2(-13.9,-1.05),Vector2(-13.9,-6.35),Vector2(-14.36,-9.72),Vector2(-14.75,-10.03),
 Vector2(-15.48,-10.10),Vector2(-16.22,-10.29),Vector2(-16.44,-10.374),Vector2(-16.72,-10.18)]
const PASTURE_WALKS := [
 [Vector2(-29.95,-2.25),Vector2(-29.05,-2.25)],
 [Vector2(-29.95,7.40),Vector2(-29.05,7.40)],
 [Vector2(-29.95,-2.80),Vector2(-30.85,-2.80)],
 [Vector2(-29.95,8.50),Vector2(-30.85,8.50)],
 [Vector2(-29.95,3.35),Vector2(-22.2,3.35),Vector2(-22.2,.25),Vector2(-18.30,.25)],
 [Vector2(-29.95,5.18),Vector2(-31.05,5.18)],
 [Vector2(-29.95,12.50),Vector2(-31.50,12.50)]
]
const OUTPOST_PATHS := [
 [Vector2(-21.00,-7.22),Vector2(-21.18,-7.65),Vector2(-21.43,-8.06),Vector2(-21.77,-8.35)],
 [Vector2(-29.95,-4.90),Vector2(-29.95,-9.52),Vector2(-30.86,-9.52)],
 [Vector2(-29.95,10.95),Vector2(-21.2,10.95),Vector2(-21.2,14.52),Vector2(-20.35,14.52)]
]
const COMPOST := Vector2(-32.65,12.50)
const EGG_CABINET := Vector2(-24.,1.82)
const FEED_COUNTER := Vector2(-32.13,5.18)
const WEST_PASTURE_BOUNDS := Rect2(-40.6,-14.2,28.0,32.6)
const ROAD_WIDTH := MAIN_STREET_WIDTH
const CROSS_ROAD_WIDTH := MAIN_STREET_WIDTH
const REAR_LANE_WIDTH := FOOTPATH_WIDTH
const GARDEN_ROAD_WIDTH := FOOTPATH_WIDTH
const FIELD_LANE_WIDTH := preload("res://scripts/farm_field_routes.gd").WIDTH
# A continuous foot connection across the retired building site. The pickup
# remains on its dedicated street and the former apron becomes walkable meadow.
const RECLAIMED_PATH_WIDTH:=FOOTPATH_WIDTH
const COURT_PATH_WIDTH:=FOOTPATH_WIDTH
const COURT_PATH:= [Vector2(5.70,7.38),Vector2(7.875,7.38)]
const COURT_KITCHEN_PATH:= [Vector2(-3.00,5.15),Vector2(-.75,5.15)]
# A single usable garden verge replaces the pointed sliver beside the old
# diagonal. The two-stone row sits on the owner's paving grid; the fillet
# joins the three-stone street without adding a second route around the corner.
const RECLAIMED_PATH:=[Vector2(-.75,8.625),Vector2(-.693,8.912),Vector2(-.530,9.155),Vector2(-.287,9.318),Vector2(0.,9.375),Vector2(7.875,9.375)]
const POND_CENTRE := Vector2(-12.2,4.1)
const POND_RADII := Vector2(3.25,3.40)
const POND_SWIM_RADII := Vector2(2.65,2.80)
const POND_FIELD_BOUNDS := Rect2(-17.2,-.70,9.60,9.60)
const POND_OUTLINE := [Vector2(0,-3.50),Vector2(1.40,-3.12),Vector2(2.65,-2.15),Vector2(3.10,-1.05),Vector2(2.30,.18),Vector2(2.85,1.55),Vector2(2.40,2.65),Vector2(1.15,3.34),Vector2(-.20,3.62),Vector2(-1.60,3.05),Vector2(-2.10,1.65),Vector2(-3.22,.85),Vector2(-3.08,-.55),Vector2(-3.50,-1.55),Vector2(-2.35,-2.95),Vector2(-.80,-3.16)]
static var _pond_pixels:=PackedByteArray()
static var _pond_width:=0

static func pond_distance(point: Vector2) -> float:
 if not POND_FIELD_BOUNDS.has_point(point):return 2.5
 if _pond_pixels.is_empty():
  var texture: Texture2D=load("res://assets/terrain/pond_distance.png")
  var image:=texture.get_image();image.convert(Image.FORMAT_R8)
  _pond_width=image.get_width();_pond_pixels=image.get_data()
 var uv: Vector2=(point-POND_FIELD_BOUNDS.position)/POND_FIELD_BOUNDS.size*_pond_width-Vector2(.5,.5)
 var x:=clampi(floori(uv.x),0,_pond_width-2);var y:=clampi(floori(uv.y),0,_pond_width-2)
 var a:=lerpf(_pond_pixels[y*_pond_width+x],_pond_pixels[y*_pond_width+x+1],clampf(uv.x-x,0,1))
 var b:=lerpf(_pond_pixels[(y+1)*_pond_width+x],_pond_pixels[(y+1)*_pond_width+x+1],clampf(uv.x-x,0,1))
 return (lerpf(a,b,clampf(uv.y-y,0,1))/255.0-.5)*5.0

static func pond_outline() -> PackedVector2Array:
 var points:=PackedVector2Array()
 for i in POND_OUTLINE.size():
  var a: Vector2=POND_OUTLINE[posmod(i-1,POND_OUTLINE.size())]
  var b: Vector2=POND_OUTLINE[i]
  var c: Vector2=POND_OUTLINE[(i+1)%POND_OUTLINE.size()]
  var d: Vector2=POND_OUTLINE[(i+2)%POND_OUTLINE.size()]
  for j in 12:
   var t:=j/12.0
   points.append(POND_CENTRE+.5*((2*b)+(-a+c)*t+(2*a-5*b+4*c-d)*t*t+(-a+3*b-3*c+d)*t*t*t))
 return points

const POND_WATER_Y := -.17
const DUCK_FLOAT_Y := POND_WATER_Y-.17*ANIMAL_SCALE
const DUCK_HOME := {"position":Vector2(-22.10,-2.25),"width":3.38,"depth":2.0625,"entry":3.068,"floor":.12,"ramp_end":4.45}
const DUCK_YAW:=PI*.5
static func duck_world(local:Vector2)->Vector2:return Vector2(DUCK_HOME.position)+Vector2(local.y,-local.x)
static func duck_local(p:Vector2)->Vector2:
 var q:=p-Vector2(DUCK_HOME.position)
 return Vector2(-q.y,q.x)
static func duck_rect(local:Rect2)->Rect2:
 var q:=duck_world(local.get_center())
 var half:=Vector2(local.size.y,local.size.x)*.5
 return Rect2(q-half,half*2.)
const PET_HOMES := {
 "cat":{"position":Vector2(-3.78,-9.60),"width":1.90,"depth":1.80,"entry":1.45},
 "dog":{"position":Vector2(-.65,-9.60),"width":2.10,"depth":1.85,"entry":1.65}
}
const SHELTERS := {
 "rabbits":{"position":Vector2(-25.55,11.75),"width":5.8,"depth":2.6,"clearance":1.4,"floor":.078,"blocked":[Rect2(-2.9,-.10,5.8,.20),Rect2(-2.9,0,.14,2.6),Rect2(2.76,0,.14,2.6)]},
 "cattle":{"position":Vector2(-35,-4.6),"width":5.40,"depth":4.60,"clearance":1.72,"blocked":[Rect2(-2.70,-.11,5.40,.24),Rect2(-2.67,0,.18,4.59),Rect2(2.49,0,.18,4.59),Rect2(-.52,.16,1.04,.62)]},
 "sheep":{"position":Vector2(-35.85,6),"width":4.40,"depth":3.00,"clearance":1.96,"blocked":[Rect2(-2.20,-.10,4.40,.20),Rect2(-2.20,0,.19,3.00),Rect2(2.01,0,.19,3.00)]},
 "pigs":{"position":Vector2(-24.75,4.3),"width":4.20,"depth":3.40,"clearance":1.32,"entry":3.30,"blocked":[Rect2(-2.1,-.13,4.2,.26),Rect2(-2.1,0,.15,3.4),Rect2(1.95,0,.15,3.4),Rect2(-2.1,3.28,.45,.24),Rect2(1.65,3.28,.45,.24)]},
 "poultry":{"position":Vector2(-24.35,-3.55),"width":3.445,"depth":2.625,"pad_width":3.80,"clearance":1.03,"entry":1.95,"floor":.34,"ramp":1.1875,"blocked":[Rect2(-1.7225,-.0875,3.445,.175),Rect2(-1.7225,0,.143,2.625),Rect2(1.5795,0,.143,2.625),Rect2(-1.7225,2.4625,.7475,.325),Rect2(.975,2.4625,.7475,.325),Rect2(-1.56,.125,3.12,.60)]},
 "meadow":{"position":Vector2(-19.3,2.7),"width":3.60,"depth":2.60,"clearance":2.20,"floor":.09,"blocked":[Rect2(-1.8,-.06,3.6,.12),Rect2(-1.8,0,.12,2.6),Rect2(1.68,0,.12,2.6)]}
}
const REST_SLOTS := {
 "rabbits":[Vector2(-1.9,.75),Vector2(0,.75),Vector2(1.9,.75),Vector2(-1.9,1.85),Vector2(0,1.85),Vector2(1.9,1.85)],
 "cattle":[Vector2(1.80,1.15),Vector2(-1.35,1.15),Vector2(1.80,2.50),Vector2(-1.35,2.50),Vector2(1.80,3.85),Vector2(-1.35,3.85)],
 "sheep":[Vector2(-1.35,.80),Vector2(0,.80),Vector2(1.35,.80),Vector2(-1.35,2.15),Vector2(0,2.15),Vector2(1.35,2.15)],
 "pigs":[Vector2(-1.30,.82),Vector2(0,.82),Vector2(1.30,.82),Vector2(-1.30,2.32),Vector2(0,2.32),Vector2(1.30,2.32)]
}
const MAIN_ROAD := [Vector2(-.75,8.625),Vector2(-.75,1.40),Vector2(-.68,1.00),Vector2(-.50,.60),Vector2(.18,-.08)]
const HOUSE_APPROACH := [Vector2(2.80,-7.16),Vector2(2.80,-5.55)]
const REAR_LANE := [Vector2(5.65,-2.625),Vector2(7.875,-2.625)]
const CROSS_ROAD := [Vector2(-5.25,-3.0),Vector2(-3.375,-3.0),Vector2(-1.05,-3.0)]
const GARDEN_ROAD := [Vector2(7.875,7.9),Vector2(7.875,-6.375)]
const FARM_RECT := Rect2(9.70,-3.30,8.60,12.85)
const FARM_GATE_Z := -.50
const FARM_WORK_SIGN := Vector2(9.24,-1.85)
const FARM_STORAGE_TANK := Vector2(18.05,-4.12)
const FARM_SLUICE_NORTH := Vector2(18.03,-1.23)
const FARM_SLUICE_SOUTH := Vector2(18.03,5.77)
const FARM_FENCE_HEIGHT := .57
const PLOTS_PER_FIELD := 6
const STARTING_PLOTS := 12
const FIELD_GATE_WIDTH := 1.80
const FIELD_LINK_Z := 2.80
const FIELD_LAND := Rect2(7.637321,-4.980499,26.362679,23.430499)
const FIELD_SECTIONS := [
 {"name":"菜园北区"},
 {"name":"菜园南区"},
 {"name":"扩建田","gate":"field_extension","rect":Rect2(20.70,-3.30,8.60,5.45),"gate_z":-.50,"fixture":Vector2(20.48,-1.78)},
 {"name":"育种试验田","gate":"field_breeding","rect":Rect2(20.70,3.55,8.60,6.00),"gate_z":6.50,"fixture":Vector2(20.48,4.85)},
 {"name":"露水田","gate":"field_dew","rect":Rect2(9.70,10.95,8.60,5.35),"gate_z":13.50,"fixture":Vector2(9.48,12.20),"affinity":"water"},
 {"name":"向阳田","gate":"field_sun","rect":Rect2(20.70,10.95,8.60,5.35),"gate_z":13.50,"fixture":Vector2(20.48,12.20),"affinity":"fire"}
]
const MAX_PLOTS := 36
## Historical J14 strip authoring. Retained only for old review fixtures;
## current drawing, footfalls and build clearance use RoadContract.field_sections.
const FIELD_PATHS := [
 Rect2(15.76,1.62,1.60,.70),
 Rect2(16.62,-1.22,.74,6.49),
 Rect2(16.99,-1.24,8.04,.60),
 Rect2(16.99,4.68,8.04,.60),
 Rect2(17.20,1.64,8.79,.66),
 Rect2(25.41,-1.22,.68,6.49),
 Rect2(25.87,-1.24,7.87,.60),
 Rect2(25.87,4.68,7.87,.60)
]
## Immutable lane-Z hydraulic authoring anchors. Actual walking lanes are
## derived from the plot positions and field transforms in FieldRoutes.
const FARM_LANES := [
 [Vector2(7.95,-.70),Vector2(10.0,-.70),Vector2(12.4,-.70),Vector2(15.85,-.70)],
 [Vector2(8.95,1.97),Vector2(11.2,1.97),Vector2(13.6,1.97),Vector2(15.85,1.97)],
 [Vector2(8.95,4.62),Vector2(11.2,4.62),Vector2(13.6,4.62),Vector2(15.85,4.62)],
 [Vector2(11.2,-3.1),Vector2(11.2,7.10)],
 [Vector2(13.6,-3.1),Vector2(13.6,7.10)]
]

# Six stable production IDs per section. Transposing parcels never remaps crops or graphs.
const FIELD_COLUMNS:=[0,0,1,1,0,1]
const FIELD_ROWS:=[0,1,0,1,2,2]
const ROW_Z:=[-2.0,1.0,4.6,8.4,12.0,15.0]

static func field_rect(section:int)->Rect2:
 if section==0:return Rect2(9.70,-3.30,8.60,5.45)
 if section==1:return Rect2(9.70,3.55,8.60,6.00)
 return FIELD_SECTIONS[section].rect

static func plot_center(index: int) -> Vector2:
 var section:=field_for_plot(index)
 var local_row:=floori(float(posmod(index,PLOTS_PER_FIELD))/3.0)
 return Vector2(11.+11.*float(FIELD_COLUMNS[section])+3.*float(index%3),float(ROW_Z[int(FIELD_ROWS[section])*2+local_row]))

static func field_for_plot(index: int) -> int:
 return floori(float(index)/PLOTS_PER_FIELD)

static func field_building(section: int) -> String:
 return "farm" if section<field_for_plot(STARTING_PLOTS) else FIELD_SECTIONS[section].gate

# Gate ownership and F9/save ownership are deliberately separate: both starter
# fields still move together, but each opens its own physical enclosure.
static func field_gate(section:int)->String:
 if section==0:return "farm"
 if section==1:return "field_link"
 return FIELD_SECTIONS[section].gate

static func field_gate_point(section:int)->Vector2:
 var first:=section*PLOTS_PER_FIELD
 return Vector2(field_rect(section).position.x,(plot_center(first).y+plot_center(first+3).y)*.5)

static func field_plots(section: int) -> Array[int]:
 var plots: Array[int]=[]
 if section<0 or section>=FIELD_SECTIONS.size():return plots
 for i in range(section*PLOTS_PER_FIELD,(section+1)*PLOTS_PER_FIELD):plots.append(i)
 return plots

static func plot_scale(_index: int) -> Vector2:
 return Vector2(.94,.90)

static func plot_yaw(_index: int) -> float:return 0.0

static func plot_offset(index: int,point: Vector2) -> Vector2:
 # Matches a 3D Y rotation: the 2D x/z frame has the opposite angular sign.
 return (point*plot_scale(index)).rotated(-plot_yaw(index))

# One cubic for the actual truck pose, road surface and placement checks.
static func pickup_pose(travel:float)->Vector3:
 var a:=PICKUP;var d:=PICKUP_EXIT_MOUTH
 var b:=PICKUP+Vector2(0,3.20);var c:=d-Vector2(0,1.60)
 var t:=clampf(travel,0.,1.);var u:=1.-t
 var p:=u*u*u*a+3.*u*u*t*b+3.*u*t*t*c+t*t*t*d
 var slope:=u*u*(b-a)+2.*u*t*(c-b)+t*t*(d-c)
 return Vector3(p.x,p.y,atan2(slope.x,slope.y))

static func pickup_route()->Array[Vector2]:
 var route:Array[Vector2]=[]
 for i in 33:
  var p:=pickup_pose(i/32.)
  route.append(Vector2(p.x,p.y))
 return route

static func pickup_lane()->Array[Vector2]:
 var route:Array[Vector2]=[PICKUP-Vector2(0,1.20)]
 route.append_array(pickup_route())
 route.append(PICKUP_EXIT_MOUTH+Vector2(0,1.95))
 return route

static func road_rectangles(include_pickup:bool=true)->Array[Rect2]:
 var result:Array[Rect2]=[Rect2(FORGE_APRON_CENTER-FORGE_APRON_HALF,FORGE_APRON_HALF*2.)]
 if include_pickup:result.append(Rect2(PICKUP-PICKUP_HALF,PICKUP_HALF*2.))
 return result

static func road_sections(include_forge: bool=true,include_pickup:bool=true) -> Array:
 # Private lanes are produced by FieldRoutes from the actual field transform.
 var sections := [[MAIN_ROAD,ROAD_WIDTH],[HOUSE_APPROACH,REAR_LANE_WIDTH],[REAR_LANE,REAR_LANE_WIDTH],[CROSS_ROAD,CROSS_ROAD_WIDTH],[GARDEN_ROAD,GARDEN_ROAD_WIDTH]]
 if include_forge:
  sections.append([FORGE_TRAIL,FORGE_PATH_WIDTH])
  sections.append([RECLAIMED_PATH,RECLAIMED_PATH_WIDTH])
 sections.append([HOME_PASTURE_LINK,FOOTPATH_WIDTH])
 sections.append([PASTURE_SPINE,FOOTPATH_WIDTH])
 for walk in PASTURE_WALKS+OUTPOST_PATHS:sections.append([walk,FOOTPATH_WIDTH])
 sections.append([COURT_PATH,COURT_PATH_WIDTH])
 sections.append([COURT_KITCHEN_PATH,FOOTPATH_WIDTH])
 # All paths, footsteps and foliage share this curved circuit; no diagonal shortcut lawns.
 sections.append([preload("res://scripts/j19_homestead_plan.gd").ring_points(),FOOTPATH_WIDTH])
 sections.append([[MAIN_ROAD[-1],Vector2(.785,-.685)],FOOTPATH_WIDTH])
 sections.append([[CROSS_ROAD[-1],Vector2(-.05,-2.70)],FOOTPATH_WIDTH])
 sections.append([[Vector2(2.80,-5.55),Vector2(2.80,2.80)],FOOTPATH_WIDTH])
 sections.append([[GARDEN_ROAD[0],PUBLIC_STREET_START],FOOTPATH_WIDTH])
 sections.append([[PUBLIC_STREET_START,PUBLIC_STREET_END],PUBLIC_STREET_WIDTH])
 if include_pickup:sections.append([pickup_lane(),PICKUP_TRAVEL_WIDTH])
 return sections
const ZONES := {
 "rabbits":{"name":"兔子繁育小院","rect":Rect2(-29.05,11.75,7.,4.6),"fence_height":.53,"gate_width":1.4,"gate_z":14.95,"facility_scale":.42,"feed":Vector2(-28.05,15.75),"water":Vector2(-22.85,15.75),"spawn":[Vector2(-27.05,15.35),Vector2(-24.55,15.25),Vector2(-26.55,14.75),Vector2(-23.85,14.75)]},
 "cattle":{"name":"奶牛区","rect":Rect2(-37.65,-4.6,6.8,9.1),"fence_height":.74,"gate_width":2.80,"gate_z":-2.8,"facility_scale":.80,"feed":Vector2(-36.15,3.85),"water":Vector2(-32.55,3.85),"spawn":[Vector2(-34.65,0.85),Vector2(-32.85,0.85),Vector2(-36.25,0.85),Vector2(-34.65,2.9),Vector2(-32.85,2.9),Vector2(-36.25,2.9)]},
 "sheep":{"name":"绵羊区","rect":Rect2(-39.25,6,8.4,5.2),"fence_height":.64,"gate_width":2.10,"gate_z":8.5,"facility_scale":.62,"feed":Vector2(-38.45,9.9),"water":Vector2(-31.45,9.9),"spawn":[Vector2(-33.95,9.85),Vector2(-37.65,9.3),Vector2(-35.75,9.7),Vector2(-32.45,9.1)]},
 "pigs":{"name":"小猪区","rect":Rect2(-29.05,4.3,6.8,5.85),"fence_height":.46,"gate_width":1.95,"gate_z":7.4,"facility_scale":.60,"feed":Vector2(-26.95,9.52),"water":Vector2(-24.05,9.55),"spawn":[Vector2(-25.5,8.7),Vector2(-27.55,6.65),Vector2(-26.65,7.15),Vector2(-23.85,7.15)]},
 "poultry":{"name":"小鸡院子","rect":Rect2(-29.05,-3.55,6.6,6.1),"fence_height":.53,"gate_width":1.25,"gate_z":-2.25,"facility_scale":.48,"feed":Vector2(-28.5,0.75),"water":Vector2(-23,0.75),"spawn":[Vector2(-27.15,-2.15),Vector2(-24.95,0.35),Vector2(-23.5,-0.35),Vector2(-26.25,0.75),Vector2(-25.85,-0.65)]},
 "companions":{"name":"门前伴宠区","rect":Rect2(-4.95,-10.5,6.35,5.4),"fence_height":0.0,"gate_width":0.0,"facility_scale":.36,"feed":Vector2(-4.2,-7.25),"water":Vector2(.35,-7.25),"spawn":[Vector2(-1.55,-7.05),Vector2(-.20,-7.10),Vector2(-1.55,-5.90),Vector2(-.20,-5.90)]},
 "pond":{"name":"鸭子池塘","rect":Rect2(-15.45,-2.0,6.5,10.0),"fence_height":0.0,"gate_width":0.0,"facility_scale":1.0,"feed":Vector2(-17.50,.25),"water":Vector2(-11.0,4.6),"spawn":[Vector2(-17.62,-3.8),Vector2(-17.53,-2.8),Vector2(-17.32,-2.1)]},
 "meadow":{"name":"外围草地","rect":Rect2(-21.6,3,4.6,3.3),"fence_height":0.0,"gate_width":0.0,"facility_scale":.50,"feed":Vector2(-21,5.95),"water":Vector2(-17.7,5.95),"spawn":[Vector2(-19.9,4.2),Vector2(-18,5),Vector2(-19.1,5.3)]}
}
const TYPE_ZONE := {"cow":"cattle","sheep":"sheep","milk_goat":"sheep","alpaca":"meadow","goata":"wildlife","pig":"pigs","chicken":"poultry","chick":"poultry","duck":"pond","rabbit":"rabbits","cat":"companions","dog":"companions"}
const CLEARANCE := {"cow":1.34,"sheep":.91,"milk_goat":.84,"pig":.86,"alpaca":.90,"goata":.84,"chicken":.45,"chick":.28,"duck":.50,"rabbit":.46,"cat":.52,"dog":.76}

const PASTURE_LAYOUT_VERSION:=17
const SITE_SHIFTS_V15 := {
 "cattle":Vector2(-30.3,-7.3),
 "sheep":Vector2(-30.15,10.2),
 "pigs":Vector2(-30.4,7.85),
 "poultry":Vector2(-30.4,-7.9),
 "rabbits":Vector2(-33.8,27.4),
 "meadow":Vector2(-17.3,-3.1),
 "warehouse_pasture":Vector2(-56.7,-1.65),
 "south_pasture":Vector2(-67.5,-24.2),
 "east_pasture":Vector2(-62.12,23.74)
}
const SITE_SHIFTS := {
 "cattle":Vector2(-29.25,-6.3),
 "sheep":Vector2(-29.25,11.1),
 "pigs":Vector2(-29.65,9.95),
 "poultry":Vector2(-29.65,-5.25),
 "rabbits":Vector2(-38.05,28.95),
 "meadow":Vector2(-10.4,12),
 "warehouse_pasture":Vector2(-47.45,-0.15),
 "south_pasture":Vector2(-58.6,-22.8),
 "east_pasture":Vector2(-47.47,22.44)
}
# Legacy authored anchors remain reproducible for save migrations and fixed local details.
static func site_shift(id:String)->Vector2:return SITE_SHIFTS.get(id,Vector2.ZERO)
static func in_west_pasture(p:Vector2)->bool:return WEST_PASTURE_BOUNDS.has_point(p)
static func gate_east(id:String)->bool:return id in ["cattle","sheep","warehouse_pasture","south_pasture"]
static func gate_x(id:String,rect:Rect2)->float:return rect.end.x if gate_east(id) else rect.position.x

static func zone_for(type: String) -> String:return type if OUTPOSTS.has(type) else TYPE_ZONE.get(type,"companions")
static func zone_data(zone: String) -> Dictionary:return OUTPOSTS.get(zone,ZONES.get(zone,{}))

static func outpost_service(id: String) -> Vector2:
 var spec: Dictionary=OUTPOSTS[id]
 var rect: Rect2=spec.rect
 return Vector2(gate_x(id,rect)+(-.62 if gate_east(id) else .62),float(spec.gate_z)-1.45)

static func outpost_shelter(id: String) -> Rect2:
 var anchor: Vector2=OUTPOSTS[id].shelter
 return Rect2(anchor-Vector2(1.80,0.),Vector2(3.60,2.60))

static func outpost_reserved(point: Vector2) -> bool:
 if not WEST_PASTURE_BOUNDS.grow(1.2).has_point(point):return false
 for service:Vector2 in [COMPOST,EGG_CABINET,FEED_COUNTER]:
  if service.distance_to(point)<1.3:return true
 for id:String in SITE_SHIFTS:
  var zone:Dictionary=zone_data(id)
  if Rect2(zone.rect).grow(.85).has_point(point):return true
 for site in OUTPOSTS.values():
  if Rect2(site.rect).grow(.55).has_point(point):return true
 for path in OUTPOST_PATHS+PASTURE_WALKS+[PASTURE_SPINE]:
  for i in path.size()-1:
   if point.distance_squared_to(Geometry2D.get_closest_point_to_segment(point,path[i],path[i+1]))<.86:return true
 return false

static func animal_scale(type: String) -> float:
 return PIG_SCALE if type=="pig" else (LARGE_ANIMAL_SCALE if type in ["cow","sheep"] else ANIMAL_SCALE)

static func movement_rect(type: String,radius: float) -> Rect2:
 var rectangle: Rect2 = zone_data(zone_for(type))["rect"]
 var species: String=OUTPOSTS[type].animal if OUTPOSTS.has(type) else type
 return rectangle.grow(-maxf(radius+.08,float(CLEARANCE.get(species,radius))*animal_scale(species)))

static func clamp_point(point: Vector2,rectangle: Rect2) -> Vector2:
 return Vector2(clampf(point.x,rectangle.position.x,rectangle.end.x),clampf(point.y,rectangle.position.y,rectangle.end.y))

static func facilities() -> Array[Dictionary]:
 var result: Array[Dictionary] = []
 for zone in ZONES.keys()+OUTPOSTS.keys():
  var habitat:=zone_data(zone)
  for role in ["feed","water"]:
   if zone=="pond" and role=="water":continue # Ducks drink directly from their pond.
   var scale_value: float = habitat.get("facility_scale",.51)
   var model: String = "trough_"+role
   var yaw := PI*.5
   var model_scale := scale_value
   var half := (Vector2(.76,1.16) if role=="feed" else Vector2(.47,1.12))*scale_value
   if zone in ["cattle","meadow","mountain"] or OUTPOSTS.has(zone):
    yaw=0.0
    half=(Vector2(1.16,.76) if role=="feed" else Vector2(1.12,.47))*scale_value
   if zone=="poultry" or zone=="pond":
    model = "pond_feeder" if zone=="pond" else ("feeder_poultry" if role=="feed" else "drinker_poultry")
    model_scale = 1.0
    yaw = 0.0
    half = Vector2(.41,.41) if zone=="pond" else Vector2(.35,.35)
   elif zone=="pigs" and role=="feed":
    model = "trough_pig_feed"
    model_scale = 1.0
    yaw = PI*.5
    half = Vector2(.77,.35)
   elif zone=="pigs" and role=="water":
    yaw = 0.0
    half = Vector2(1.12,.47)*scale_value
   elif zone in ["companions","rabbits"]:
    model = "bowl_"+role
    model_scale = 1.0
    yaw = 0.0
    half = Vector2(.245,.245)
   result.append({"zone":zone,"role":role,"position":habitat[role],"scale":scale_value,"model":model,"model_scale":model_scale,"yaw":yaw,"half":half})
 return result
