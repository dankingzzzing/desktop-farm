extends SceneTree

const Layout=preload("res://scripts/ranch_layout.gd")
const Roads=preload("res://scripts/road_clearance.gd")
const FieldRoutes=preload("res://scripts/farm_field_routes.gd")
const FieldRaster=preload("res://scripts/farm_road_field.gd")
const Yard=preload("res://scripts/farm_yard.gd")
const Remove=preload("res://scripts/j18_cobble_migration.gd")
const Court=preload("res://scripts/j19_homestead_plan.gd")
var total:=0
var failed:=0

func _initialize()->void:
 call_deferred("run")

func check(ok:bool,msg:String)->void:
 total+=1
 if not ok:
  failed+=1;push_error(msg)

func cells()->Array:
 var rows:Array=[]
 for z in range(16,22):
  for x in range(-4,0):
   rows.append([x,z,"cobble"])
 return rows

func migration()->void:
 var patch:=cells()
 var other:Array=[[8,3,"cobble"],[-1,15,"brick"],[9,3,"stone"]]
 var input:Dictionary={"yard":{"roads":patch+other,"colors":["willow"]},"coins":1234}
 var refund:=Remove.retire(input)
 check(refund==24*int(Yard.PAVING.cobble.price),"normal demolition value")
 check(input.yard.roads==other and input.yard.colors==["willow"],"only exact old area removed")
 check(Remove.retire(input)==0 and input[Remove.KEY]=="retired","receipt prevents duplicate refund")
 # A later user may freely re-pave the same spot, even with all 24 tiles.
 input.yard.roads.append_array(cells())
 check(Remove.retire(input)==0 and input.yard.roads.size()==27,"new owner paving at same spot preserved")
 for scenario in [0,1,2,3,4]:
  var changed:=cells()
  if scenario==0:changed[4][2]="brick"
  if scenario==1:changed.pop_back()
  if scenario==2:changed.append(changed[0].duplicate())
  if scenario==3:changed.append([-5,16,"cobble"])
  if scenario==4:changed.clear()
  var state:Dictionary={"yard":{"roads":changed.duplicate(true)}}
  check(Remove.retire(state)==0 and state.yard.roads==changed,"changed, incomplete, duplicate, extended and absent patches are untouched: "+str(scenario))
  state.yard.roads=cells()
  check(Remove.retire(state)==0 and state.yard.roads.size()==24,"no later accidental removal: "+str(scenario))
 var fresh:Dictionary={"yard":{"roads":cells()}}
 Remove.mark_new(fresh)
 check(Remove.retire(fresh)==0 and fresh.yard.roads.size()==24,"new farm never inherits old demolition")
 # Atomic persistence: retrying the untouched original snapshot must produce
 # the same result, but reloading the edited snapshot must never refund again.
 var original:Dictionary={"yard":{"roads":cells()}}
 var attempt:=original.duplicate(true)
 var retry:=original.duplicate(true)
 check(Remove.retire(attempt)==72 and Remove.retire(retry)==72 and attempt==retry,"same input yields same transaction when prior save did not commit")

func tile_edge(x:float)->bool:
 return absf((x/Yard.TILE-.5)-roundf(x/Yard.TILE-.5))<.0001

func tile_cross_section(mid:float,width:float,n:int)->void:
 check(is_equal_approx(width,Yard.TILE*n),"exact %s tiles"%n)
 var low:=mid-width*.5;var high:=mid+width*.5
 check(tile_edge(low) and tile_edge(high),"road edges coincide with owner paving grid: %s..%s"%[low,high])
 var first:=roundi((low+Yard.TILE*.5)/Yard.TILE)
 var last:=roundi((high-Yard.TILE*.5)/Yard.TILE)
 check(last-first+1==n and is_equal_approx(float(first)*Yard.TILE-Yard.TILE*.5,low),"one edit brush has exactly the intended tile centres")

func raster_edge(data:Dictionary,p:Vector2)->float:
 var img:Image=data.image
 var b:Vector4=data.bounds
 var xy:Vector2=(p-Vector2(b.x,b.y))/Vector2(b.z,b.w)*Vector2(img.get_size())-Vector2.ONE*.5
 if xy.x<0. or xy.y<0. or xy.x>img.get_width()-1 or xy.y>img.get_height()-1:return .5
 var x:=clampi(floori(xy.x),0,img.get_width()-2)
 var y:=clampi(floori(xy.y),0,img.get_height()-2)
 return lerpf(lerpf(img.get_pixel(x,y).r,img.get_pixel(x+1,y).r,xy.x-x),lerpf(img.get_pixel(x,y+1).r,img.get_pixel(x+1,y+1).r,xy.x-x),xy.y-y)-.5

func run()->void:
 migration()
 check(Layout.ROAD_TILE==Yard.TILE,"runtime uses the paid paving scale")
 tile_cross_section(Layout.MAIN_ROAD[0].x,Layout.ROAD_WIDTH,3)
 tile_cross_section(Layout.CROSS_ROAD[0].y,Layout.CROSS_ROAD_WIDTH,3)
 tile_cross_section(Layout.REAR_LANE[0].y,Layout.REAR_LANE_WIDTH,2)
 tile_cross_section(Layout.GARDEN_ROAD[0].x,Layout.GARDEN_ROAD_WIDTH,2)
 tile_cross_section(Layout.PUBLIC_STREET_START.x,Layout.PUBLIC_STREET_WIDTH,2)
 var sections:=Layout.road_sections(true,true)
 for road in sections:
  check(float(road[1]) in [Layout.MAIN_STREET_WIDTH,Layout.FOOTPATH_WIDTH,Layout.PICKUP_TRAVEL_WIDTH],"every authored public route follows one of two paving classes or actual truck lane")
 check(is_equal_approx(Layout.PICKUP_TRAVEL_WIDTH,3.2),"real logistic clearance retained")
 var raster:=FieldRaster.raster(sections,Layout.road_rectangles(true))
 for spec in [[Vector2(Layout.MAIN_ROAD[0].x,3.7),Vector2.RIGHT,2.25],
  [Vector2(-4.0,Layout.CROSS_ROAD[0].y),Vector2.DOWN,2.25],
  [Vector2(6.75,Layout.REAR_LANE[0].y),Vector2.DOWN,1.5],
  [Court.CENTER+Vector2(1,1).normalized()*Court.RADIUS,Vector2(1,1).normalized(),1.5],
  [Vector2(Layout.GARDEN_ROAD[0].x,3.95),Vector2.RIGHT,1.5],
  [Vector2(Layout.PUBLIC_STREET_START.x,11.7),Vector2.RIGHT,1.5]]:
  var visible:=0.;var logical:=0.
  var limit:=ceili((float(spec[2])*.5+.18)*100.)
  for i in range(-limit,limit+1):
   var p:Vector2=spec[0]+spec[1]*float(i)*.01
   if raster_edge(raster,p)<0.:visible+=.01
   if Roads.edge_for(p,sections)<0.:logical+=.01
  print("J18 road transect ",spec[0]," geometry=",logical," raster=",visible," intended=",spec[2])
  check(absf(visible-spec[2])<.11 and absf(logical-spec[2])<.035,"measured width from both shipping surface and clearance")
 # Pure transects above exclude junctions. Here the real ring connections
 # are sampled instead of incorrectly demanding fixed-width intersections.
 var west:Vector2=Court.CENTER-Vector2(Court.RADIUS,0.)
 var east:Vector2=Court.CENTER+Vector2(Court.RADIUS,0.)
 var north:Vector2=Court.CENTER-Vector2(0.,Court.RADIUS)
 for origin in [Vector2(-.75,.75),Vector2(7.875,.75),Layout.HOUSE_APPROACH[-1],Layout.PUBLIC_STREET_START]:
  check(Roads.edge_for(origin,sections)<-.65 and raster_edge(raster,origin)<-.44,"continuous visible and logical union at real joins")
 for link:Array in [[Layout.CROSS_ROAD[-1],west],[east,Layout.REAR_LANE[0]],[Layout.REAR_LANE[0],Layout.REAR_LANE[-1]],[Layout.HOUSE_APPROACH[-1],north]]:
  var a:Vector2=link[0];var b:Vector2=link[1]
  var count:=maxi(1,ceili(a.distance_to(b)/.05))
  var continuous:=true
  for i in count+1:
   var p:=a.lerp(b,float(i)/count)
   continuous=continuous and Roads.edge_for(p,sections)<-.65 and raster_edge(raster,p)<-.44
  check(continuous,"actual circle-to-straight connection continuous, with its original full-clear walking band "+str(a)+" -> "+str(b))

 for shift:Vector2 in [Vector2.ZERO,Vector2(.5,0)]:
  var offsets:Dictionary={}
  for id in ["farm","field_extension","field_breeding","field_dew","field_sun"]:offsets[id]=shift
  var work:=FieldRoutes.sections(Layout,offsets,[0,1,2,3,4,5])
  var full:=Roads.field_sections(offsets,[0,1,2,3,4,5])
  check(full.size()>work.size()+6,"all gates remain connected after the real saved F9 shift")
  for section in full.slice(work.size()):
   check(is_equal_approx(float(section[1]),FieldRoutes.LINK_WIDTH),"all exterior field connectors use the same maintenance width")
 check(is_equal_approx(FieldRoutes.WIDTH,.80) and is_equal_approx(FieldRoutes.PIPE_CROSSING_WIDTH,1.24),"narrow working lanes preserve the original hidden pipe crown clearance")
 print("J18_ROAD_TILES ",total-failed,"/",total)
 quit(1 if failed else 0)
