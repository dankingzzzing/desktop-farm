extends RefCounted

# Spatial configuration only. Production, care, movement rules and saves stay separate.
const HOUSE := Vector2(2.8,-9.70)
const HOUSE_SCALE := 1.05
const MILL := Vector2(-25.5,-17.4)
const WAREHOUSE := Vector2(12.0,-10.25)
const PICKUP := Vector2(2.6,9.55)
const FORGE_CENTER := Vector2(12.25,13.16)
const FORGE_PAD := Vector2(2.20,2.40)
const FORGE_TRAIL := [
 Vector2(7.95,7.96),Vector2(7.97,8.65),Vector2(7.98,9.36),
 Vector2(7.99,10.05),Vector2(8.07,10.75),Vector2(8.22,11.45),
 Vector2(8.51,12.10),Vector2(8.96,12.65),Vector2(9.55,13.01),Vector2(10.05,FORGE_CENTER.y)
]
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
const ROAD_WIDTH := 1.60
const CROSS_ROAD_WIDTH := 1.08
const REAR_LANE_WIDTH := 1.05
const GARDEN_ROAD_WIDTH := .82
const FIELD_LANE_WIDTH := .52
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
const DUCK_HOME := {"position":Vector2(-12.2,-1.6),"width":3.38,"depth":2.0625,"entry":3.068,"floor":.12,"ramp_end":1.85}
const PET_HOMES := {
 "cat":{"position":Vector2(-3.78,-9.60),"width":1.90,"depth":1.80,"entry":1.45},
 "dog":{"position":Vector2(-.65,-9.60),"width":2.10,"depth":1.85,"entry":1.65}
}
const SHELTERS := {
 "rabbits":{"position":Vector2(12.5,-17.2),"width":5.8,"depth":2.6,"clearance":1.4,"floor":.078,"blocked":[Rect2(-2.9,-.10,5.8,.20),Rect2(-2.9,0,.14,2.6),Rect2(2.76,0,.14,2.6)]},
 "cattle":{"position":Vector2(-5.75,1.7),"width":5.40,"depth":4.60,"clearance":1.72,"blocked":[Rect2(-2.70,-.11,5.40,.24),Rect2(-2.67,0,.18,4.59),Rect2(2.49,0,.18,4.59),Rect2(-.52,.16,1.04,.62)]},
 "sheep":{"position":Vector2(-6.6,-5.1),"width":4.40,"depth":3.00,"clearance":1.96,"blocked":[Rect2(-2.20,-.10,4.40,.20),Rect2(-2.20,0,.19,3.00),Rect2(2.01,0,.19,3.00)]},
 "pigs":{"position":Vector2(4.9,-5.65),"width":4.20,"depth":3.40,"clearance":1.32,"entry":3.30,"blocked":[Rect2(-2.1,-.13,4.2,.26),Rect2(-2.1,0,.15,3.4),Rect2(1.95,0,.15,3.4),Rect2(-2.1,3.28,.45,.24),Rect2(1.65,3.28,.45,.24)]},
 "poultry":{"position":Vector2(5.3,1.7),"width":3.445,"depth":2.625,"pad_width":3.80,"clearance":1.03,"entry":1.95,"floor":.34,"ramp":1.1875,"blocked":[Rect2(-1.7225,-.0875,3.445,.175),Rect2(-1.7225,0,.143,2.625),Rect2(1.5795,0,.143,2.625),Rect2(-1.7225,2.4625,.7475,.325),Rect2(.975,2.4625,.7475,.325),Rect2(-1.56,.125,3.12,.60)]},
 "meadow":{"position":Vector2(-8.9,-9.3),"width":3.60,"depth":2.60,"clearance":2.20,"floor":.09,"blocked":[Rect2(-1.8,-.06,3.6,.12),Rect2(-1.8,0,.12,2.6),Rect2(1.68,0,.12,2.6)]}
}
const REST_SLOTS := {
 "rabbits":[Vector2(-1.9,.75),Vector2(0,.75),Vector2(1.9,.75),Vector2(-1.9,1.85),Vector2(0,1.85),Vector2(1.9,1.85)],
 "cattle":[Vector2(1.80,1.15),Vector2(-1.35,1.15),Vector2(1.80,2.50),Vector2(-1.35,2.50),Vector2(1.80,3.85),Vector2(-1.35,3.85)],
 "sheep":[Vector2(-1.35,.80),Vector2(0,.80),Vector2(1.35,.80),Vector2(-1.35,2.15),Vector2(0,2.15),Vector2(1.35,2.15)],
 "pigs":[Vector2(-1.30,.82),Vector2(0,.82),Vector2(1.30,.82),Vector2(-1.30,2.32),Vector2(0,2.32),Vector2(1.30,2.32)]
}
const MAIN_ROAD := [Vector2(-.5,11.6),Vector2(-.5,7.8),Vector2(-.5,3.7),Vector2(-.5,.9),Vector2(-.5,-3.4),Vector2(-.5,-6.35)]
const HOUSE_APPROACH := [Vector2(-.5,-6.35),Vector2(2.8,-6.35),Vector2(2.8,-7.16)]
const REAR_LANE := [Vector2(2.8,-6.35),Vector2(7.95,-6.35)]
const CROSS_ROAD := [Vector2(-9.3,.9),Vector2(-5.3,.9),Vector2(-.5,.9),Vector2(4.3,.9),Vector2(7.95,.9)]
const GARDEN_ROAD := [Vector2(7.95,7.9),Vector2(7.95,-6.35)]
const FARM_RECT := Rect2(8.75,-3.45,7.45,11.0)
const FARM_GATE_Z := -.70
const FARM_FENCE_HEIGHT := .57
const FARM_LANES := [
 [Vector2(7.95,-.70),Vector2(10.0,-.70),Vector2(12.4,-.70),Vector2(15.85,-.70)],
 [Vector2(8.95,1.97),Vector2(11.2,1.97),Vector2(13.6,1.97),Vector2(15.85,1.97)],
 [Vector2(8.95,4.62),Vector2(11.2,4.62),Vector2(13.6,4.62),Vector2(15.85,4.62)],
 [Vector2(11.2,-3.1),Vector2(11.2,7.10)],
 [Vector2(13.6,-3.1),Vector2(13.6,7.10)]
]

static func plot_center(index: int) -> Vector2:
 const OFFSET:=[Vector2(-.03,.02),Vector2(.04,-.025),Vector2(-.04,.03),Vector2(.025,-.03),Vector2(-.04,.025),Vector2(.035,-.02),Vector2(-.025,.03),Vector2(.04,-.035),Vector2(-.03,.015),Vector2(.025,.03),Vector2(-.035,-.02),Vector2(.02,.02)]
 return Vector2(10.0+(index%3)*2.4,-2.0+floorf(index/3.0)*2.65)

static func plot_scale(index: int) -> Vector2:
 return Vector2(.94,.90)

static func plot_yaw(index: int) -> float:return 0.0

static func plot_offset(index: int,point: Vector2) -> Vector2:
 # Matches a 3D Y rotation: the 2D x/z frame has the opposite angular sign.
 return (point*plot_scale(index)).rotated(-plot_yaw(index))

static func road_sections() -> Array:
 var sections := [[MAIN_ROAD,ROAD_WIDTH],[HOUSE_APPROACH,REAR_LANE_WIDTH],[REAR_LANE,REAR_LANE_WIDTH],[CROSS_ROAD,CROSS_ROAD_WIDTH],[GARDEN_ROAD,GARDEN_ROAD_WIDTH]]
 for lane in FARM_LANES:sections.append([lane,FIELD_LANE_WIDTH])
 return sections
const ZONES := {
 "rabbits":{"name":"兔子繁育小院","rect":Rect2(9.,-17.2,7.,4.6),"fence_height":.53,"gate_width":1.4,"gate_z":-14.0,"facility_scale":.42,"feed":Vector2(10.,-13.2),"water":Vector2(15.2,-13.2),"spawn":[Vector2(11.,-13.6),Vector2(13.5,-13.7),Vector2(11.5,-14.2),Vector2(14.2,-14.2)]},
 "cattle":{"name":"奶牛区","rect":Rect2(-8.4,1.7,6.8,9.1),"fence_height":.74,"gate_width":2.80,"gate_z":3.50,"facility_scale":.80,"feed":Vector2(-6.9,10.15),"water":Vector2(-3.3,10.15),"spawn":[Vector2(-5.4,7.15),Vector2(-3.6,7.15),Vector2(-7.0,7.15),Vector2(-5.4,9.2),Vector2(-3.6,9.2),Vector2(-7.0,9.2)]},
 "sheep":{"name":"绵羊区","rect":Rect2(-10.0,-5.1,8.4,5.2),"fence_height":.64,"gate_width":2.10,"gate_z":-2.60,"facility_scale":.62,"feed":Vector2(-9.2,-1.2),"water":Vector2(-2.2,-1.2),"spawn":[Vector2(-4.7,-1.25),Vector2(-8.4,-1.8),Vector2(-6.5,-1.4),Vector2(-3.2,-2.0)]},
 "pigs":{"name":"小猪区","rect":Rect2(.6,-5.65,6.8,5.85),"fence_height":.46,"gate_width":1.95,"gate_z":-2.55,"facility_scale":.60,"feed":Vector2(2.7,-.43),"water":Vector2(5.6,-.40),"spawn":[Vector2(4.15,-1.25),Vector2(2.1,-3.3),Vector2(3.0,-2.8),Vector2(5.8,-2.8)]},
 "poultry":{"name":"小鸡院子","rect":Rect2(.6,1.7,6.6,6.1),"fence_height":.53,"gate_width":1.25,"gate_z":3.00,"facility_scale":.48,"feed":Vector2(1.15,6.0),"water":Vector2(6.65,6.0),"spawn":[Vector2(2.5,3.1),Vector2(4.7,5.6),Vector2(6.15,4.9),Vector2(3.4,6.0),Vector2(3.8,4.6)]},
 "companions":{"name":"门前伴宠区","rect":Rect2(-4.95,-10.5,6.35,5.4),"fence_height":0.0,"gate_width":0.0,"facility_scale":.36,"feed":Vector2(-4.2,-7.25),"water":Vector2(.35,-7.25),"spawn":[Vector2(-1.55,-7.05),Vector2(-.20,-7.10),Vector2(-1.55,-5.90),Vector2(-.20,-5.90)]},
 "pond":{"name":"鸭子池塘","rect":Rect2(-15.45,-2.0,6.5,10.0),"fence_height":0.0,"gate_width":0.0,"facility_scale":1.0,"feed":Vector2(-8.95,4.3),"water":Vector2(-11.0,4.6),"spawn":[Vector2(-10.8,3.65),Vector2(-11.2,4.65),Vector2(-10.0,5.45)]},
 "meadow":{"name":"外围草地","rect":Rect2(-11.2,-9.0,4.6,3.3),"fence_height":0.0,"gate_width":0.0,"facility_scale":.50,"feed":Vector2(-10.6,-6.05),"water":Vector2(-7.3,-6.05),"spawn":[Vector2(-9.5,-7.8),Vector2(-7.6,-7.0),Vector2(-8.7,-6.7)]}
}
const TYPE_ZONE := {"cow":"cattle","sheep":"sheep","alpaca":"meadow","goata":"wildlife","pig":"pigs","chicken":"poultry","chick":"poultry","duck":"pond","rabbit":"rabbits","cat":"companions","dog":"companions"}
const CLEARANCE := {"cow":1.34,"sheep":.91,"pig":.86,"alpaca":.90,"goata":.84,"chicken":.45,"chick":.28,"duck":.50,"rabbit":.46,"cat":.52,"dog":.76}

static func zone_for(type: String) -> String:return TYPE_ZONE.get(type,"companions")
static func animal_scale(type: String) -> float:
 return PIG_SCALE if type=="pig" else (LARGE_ANIMAL_SCALE if type in ["cow","sheep"] else ANIMAL_SCALE)

static func movement_rect(type: String,radius: float) -> Rect2:
 var rectangle: Rect2 = ZONES[zone_for(type)]["rect"]
 return rectangle.grow(-maxf(radius+.08,float(CLEARANCE.get(type,radius))*animal_scale(type)))

static func clamp_point(point: Vector2,rectangle: Rect2) -> Vector2:
 return Vector2(clampf(point.x,rectangle.position.x,rectangle.end.x),clampf(point.y,rectangle.position.y,rectangle.end.y))

static func facilities() -> Array[Dictionary]:
 var result: Array[Dictionary] = []
 for zone in ZONES:
  for role in ["feed","water"]:
   if zone=="pond" and role=="water":continue # Ducks drink directly from their pond.
   var scale_value: float = ZONES[zone]["facility_scale"]
   var model: String = "trough_"+role
   var yaw := PI*.5
   var model_scale := scale_value
   var half := (Vector2(.76,1.16) if role=="feed" else Vector2(.47,1.12))*scale_value
   if zone in ["cattle","meadow","mountain"]:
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
   result.append({"zone":zone,"role":role,"position":ZONES[zone][role],"scale":scale_value,"model":model,"model_scale":model_scale,"yaw":yaw,"half":half})
 return result
