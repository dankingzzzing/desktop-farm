extends SceneTree
# Full dependency load contract, separate from the pure lightweight geometry audit. Timeout remains unverified.
const Layout=preload("res://scripts/ranch_layout.gd")
const Clear=preload("res://scripts/road_clearance.gd")
const Wilds=preload("res://scripts/wilds_terrain.gd")
const Stream=preload("res://scripts/valley_stream.gd")
const Kitchen=preload("res://scripts/garden_kitchen.gd")
const World=preload("res://scripts/world_builder.gd")
const Main=preload("res://scripts/main.gd")
var total:=0
var failed:=0
func check(ok:bool,label:String)->void:
 total+=1
 if not ok:
  failed+=1
  push_error(label)
 print("J15 ",ok," ",label)
func _initialize()->void:call_deferred("run")
func run()->void:
 var parcels:Array[Rect2]=[]
 for id:String in Layout.SITE_SHIFTS:
  var d:Dictionary=Layout.zone_data(id)
  var r:Rect2=d.rect
  check(r.end.x< -17.0,id+" on actual west side")
  for old:Rect2 in parcels:check(not r.intersects(old),id+" does not overlap a previous parcel")
  parcels.append(r)
  var contained:=true
  var dry:=true
  for iz in 9:
   for ix in 9:
    var p:=r.position+r.size*Vector2(ix/8.,iz/8.)
    contained=contained and Wilds.contains(p)
    dry=dry and Stream.sample(p).x>=.34 and not Wilds.in_lake_margin(p,.60)
  check(contained,id+" land corners and interior")
  check(dry,id+" dry and off lake")
  for feature in ["feed","water"]:
   check(r.has_point(d[feature]),id+" "+feature+" in its own area")
  if id!="meadow":
   var gate:=Vector2(Layout.gate_x(id,r),d.gate_z)
   check(Clear.edge_distance(gate)<=.10,id+" main gate connected")
 for i in Layout.MAX_PLOTS:check(Layout.plot_center(i).x>=8.75,"right-bank field %d"%i)
 check(Kitchen.world_rect(Kitchen.DECK).size.is_equal_approx(Vector2(5.,3.6)),"kitchen footprint.")
 check(Layout.FORGE_CENTER.x<0. and Layout.FORGE_YAW>0.,"forge near home and faces east")
 var segments:=0
 for route in [Layout.PASTURE_SPINE]+Layout.PASTURE_WALKS+Layout.OUTPOST_PATHS:
  segments+=route.size()-1
 check(segments<=32,"shader path capacity")
 check(Layout.duck_local(Layout.duck_world(Vector2(.3,1.8))).is_equal_approx(Vector2(.3,1.8)),"duckhouse world mapping round trip.")
 check(Stream.sample(Layout.duck_world(Vector2(0,Layout.DUCK_HOME.ramp_end))).x<=.1,"ramp ends in creek.")
 check(World!=null and Main!=null,"main scripts load")
 print("J15_LAYOUT_RESULT ",total-failed,"/",total)
 quit(0 if failed==0 else 1)
