extends SceneTree
## Geometry-only checks: verify the exact same shipping CPU/raster field,
## consistent path materials, straight ends and distinct intentional curves.
const Profile=preload("res://scripts/farm_road_profile.gd")
const Layout=preload("res://scripts/ranch_layout.gd")
const Roads=preload("res://scripts/road_clearance.gd")
const Raster=preload("res://scripts/farm_road_field.gd")
const Court=preload("res://scripts/j19_homestead_plan.gd")
const Fields=preload("res://scripts/farm_field_routes.gd")
var total:=0
var failed:=0
func _initialize()->void:call_deferred("run")
func check(ok:bool,label:String)->void:
 total+=1
 if not ok:failed+=1;push_error(label)
func pixel(d:Dictionary,p:Vector2)->float:
 var img:Image=d.image;var b:Vector4=d.bounds;var size:=Vector2(img.get_size())
 var pos:Vector2=(p-Vector2(b.x,b.y))/Vector2(b.z,b.w)*size-Vector2.ONE*.5
 if pos.x<0. or pos.y<0. or pos.x>=size.x-1. or pos.y>=size.y-1.:return .5
 var x:=floori(pos.x);var z:=floori(pos.y)
 return lerpf(lerpf(img.get_pixel(x,z).r,img.get_pixel(x+1,z).r,pos.x-x),lerpf(img.get_pixel(x,z+1).r,img.get_pixel(x+1,z+1).r,pos.x-x),pos.y-z)-.5
func run()->void:
 for w:float in [Layout.ROAD_WIDTH,Layout.REAR_LANE_WIDTH,Fields.LINK_WIDTH]:
  var half:=w*.5;var a:=Vector2.ZERO;var b:=Vector2(4.,0.)
  var route:Array=[[[a,b],w]];var raster:=Raster.raster(route)
  for p:Vector2 in [Vector2(half*.83+4.,half*.80),Vector2(-half*.82,-half*.72),Vector2(2.,half),Vector2(2.,-half),Vector2(4.+half,0.),Vector2(4.+half+.1,0.)]:
   var expected:=Profile.edge(p,a,b,half)
   var logical:=Roads.edge_for(p,route)
   check(absf(expected-logical)<.00001 and absf(clampf(expected,-.5,.5)-pixel(raster,p))<.08,"CPU/raster exactly share bevelled lane profile "+str([w,p]))
  check(Profile.edge(Vector2(4.+half*.80,half*.80),a,b,half)<0.,"ordinary end has a squared shoulder rather than round blob")
  check(Profile.edge(Vector2(4.+half,.0),a,b,half)<.00001 and Profile.edge(Vector2(4.+half+.1,.0),a,b,half)>0.,"road tip follows same width contract")
  check(Profile.edge(Vector2(4.+half+.02,half+.02),a,b,half)>0.,"no sharp extruding stone spur outside envelope")
 var public:=Layout.road_sections(true,true)
 for row in public:
  check(row[1] in [Layout.MAIN_STREET_WIDTH,Layout.FOOTPATH_WIDTH,Layout.PICKUP_TRAVEL_WIDTH],"all normal roads use shared two/three units; real vehicle exception")
 for i in 6:
  for p:Vector2 in Court.outline(i):check(Roads.edge_for(p,public)>.045,"genuine garden petal not clipped by paved junction")
 var ring:=Court.ring_points()
 for i in ring.size()-1:
  var axis:Vector2=ring[i]-Court.CENTER
  var outward:=axis.normalized()
  check(not Profile.square(ring[i+1]-ring[i],Layout.FOOTPATH_WIDTH*.5),"true ring retains a curved shoulder")
  check(absf(Roads.edge_for(ring[i]+outward*.75,[[ring,Layout.FOOTPATH_WIDTH]]))<.016,"uniform ring width")
 for delta:Vector2 in [Vector2.ZERO,Vector2(.5,0.)]:
  var offsets:Dictionary={}
  for id in ["farm","field_extension","field_breeding","field_dew","field_sun"]:offsets[id]=delta
  var fields:=Roads.field_sections(offsets,[0,1,2,3,4,5]);var inner:=Fields.sections(Layout,offsets,[0,1,2,3,4,5])
  check(fields.size()>inner.size()+6,"preserve all six gate connections")
  for path in fields.slice(inner.size()):
   check(is_equal_approx(path[1],Fields.LINK_WIDTH),"same dedicated width throughout field connectors")
 var shader:=FileAccess.get_file_as_string("res://shaders/meadow_common.gdshaderinc")
 check(shader.count("vec3 unified_road_surface(")==1 and shader.count("vec3 unified_earth_surface(")==1 and shader.contains("const float tile_size=.75"),"one stone material for the courtyard and one natural earth material for all working roads")
 var stone:Rect2=Court.STONE_COURT
 for coordinate:float in [stone.position.x,stone.position.y,stone.end.x,stone.end.y]:
  check(is_equal_approx(fposmod(coordinate/Layout.ROAD_TILE,1.),.5),"threshold aligned with a stone joint")
 # All real ring centres and the full outer shoulder remain paved, while
 # every productive lane and the loading street stay outside this zone.
 for i in ring.size()-1:
  var outside:Vector2=ring[i]+(ring[i]-Court.CENTER).normalized()*Layout.FOOTPATH_WIDTH*.5
  check(stone.has_point(outside),"complete courtyard ring and verge within stone finish")
 for point:Vector2 in [Court.MAIL_STANCE,Layout.HOUSE_APPROACH[0],Court.CENTER]:
  check(stone.has_point(point),"house threshold and flower garden are intentionally stone")
 for point:Vector2 in [Vector2(7.875,-2.625),Vector2(7.875,5.),Layout.PICKUP,Vector2(-29.95,-3.),Vector2(-22.2,.25),Vector2(-25.5,-14.),Layout.COURT_KITCHEN_PATH[0]]:
  check(not stone.has_point(point),"farm, pasture, kitchen, garage and forest stay natural earth")
 check(shader.contains("uniform vec4 home_court_limits") and shader.contains("float stone_zone=home_court_mask(p.xz)") and shader.contains("ground=unified_earth_surface(p.xz,distance,ground,px)"),"shipping shader selects by the authored courtyard threshold, never changing road SDF")
 check(not shader.contains("garden_lane_tint(") and not shader.contains("vec3 crossroads(") and not shader.contains("vec3 gravel=mix"),"old multi-colour shader paths no longer exist")
 print("J21 ROAD PROFILE ",total-failed,"/",total)
 quit(int(failed>0))
