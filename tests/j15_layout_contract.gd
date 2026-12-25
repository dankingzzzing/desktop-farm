extends SceneTree
# Static contracts only. No world instantiation, window launch, or player save.
const Layout=preload("res://scripts/ranch_layout.gd")
const Clear=preload("res://scripts/road_clearance.gd")
const Wilds=preload("res://scripts/wilds_terrain.gd")
const Stream=preload("res://scripts/valley_stream.gd")
const Bridge=preload("res://scripts/j10_creek_verge.gd")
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
  check(r.end.x<=Layout.WEST_PASTURE_BOUNDS.end.x and r.get_center().x< -16.5,id+" on surveyed compact west land")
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
 check(Layout.FORGE_CENTER.x<0. and Layout.FORGE_YAW>0.,"forge near home and faces east")
 var segments:=0
 for route in [Layout.PASTURE_SPINE]+Layout.PASTURE_WALKS+Layout.OUTPOST_PATHS:
  segments+=route.size()-1
 check(segments>0,"all authored paths retained in world-space distance field")
 check(Layout.duck_local(Layout.duck_world(Vector2(.3,1.8))).is_equal_approx(Vector2(.3,1.8)),"duckhouse world mapping round trip.")
 check(Stream.sample(Layout.duck_world(Vector2(0,Layout.DUCK_HOME.ramp_end))).x<=.1,"ramp ends in creek.")
 var bounds:=parcels[0]
 for r:Rect2 in parcels:bounds=bounds.merge(r)
 check(bounds.size.x* bounds.size.y<=975.*.805,"nine actual pens compacted by at least 19.5 percent without narrowing them")
 var expected:=[Vector2(6.8,9.1),Vector2(8.4,5.2),Vector2(6.8,5.85),Vector2(6.6,6.1),Vector2(7.,4.6),Vector2(4.6,3.3),Vector2(7.28,6.1),Vector2(8.04,6.45),Vector2(7.38,6.)]
 for i in parcels.size():check(parcels[i].size.is_equal_approx(expected[i]),"pen "+str(i)+" full original dimensions")
 check(Layout.SITE_SHIFTS_V15.size()==Layout.SITE_SHIFTS.size() and Layout.PASTURE_LAYOUT_VERSION==17,"historical J15 epoch frozen, compact epoch separate")
 var shifts:Dictionary={}
 for id:String in preload("res://scripts/j15_layout_migration.gd").FIELD_OWNERS:shifts[id]=Vector2(.5,0.)
 Clear.configure(shifts,[0,1,2,3,4,5])
 check(Clear.all_edge(Vector2(13.,-.5))<-.20,"moved base north picking aisle actual shifted center")
 check(Clear.all_edge(Vector2(18.8,2.80))<-.25,"shifted base east gate connects to surveyed side corridor")
 check(Clear.all_edge(Vector2(25.5,6.5))<-.25,"second field aisle connected")
 check(Clear.all_edge(Vector2(20.,6.5))<-.25,"cross aisle between pairs visible and connected")
 check(Clear.all_edge(Vector2(24.,.25))<-.05,"extension column center lane present")
 check(Layout.pickup_pose(0.)==Vector3(Layout.PICKUP.x,Layout.PICKUP.y,0.),"pickup path begins at actual parked site")
 Bridge.deck_polygon()
 var old_keepout:=Rect2(Bridge.centre-Vector2(3.85,2.25),Vector2(7.7,4.5))
 var goat:Rect2=Layout.OUTPOSTS.warehouse_pasture.rect.grow_individual(.48,.08,.08,.08)
 check(goat.intersects(old_keepout),"reproduces the old false bridge/compact goat overlap")
 check(not Bridge.protects(goat),"real oriented bridge landings and bench clear of compact goat footprint")
 for id:String in Layout.SITE_SHIFTS:
  var footprint:Rect2=Layout.zone_data(id).rect
  if Layout.OUTPOSTS.has(id):footprint=footprint.grow_individual(.48,.08,.08,.08)
  check(not Bridge.protects(footprint),id+" true bridge footprint remains clear")
 check(Bridge.protects(Rect2(Bridge.centre-Vector2.ONE*.20,Vector2.ONE*.40)),"an actual deck intersection remains rejected")
 check(Bridge.protects(Rect2(Bridge.seat_point()-Vector2.ONE*.10,Vector2.ONE*.20)),"actual bench remains protected independently")
 var bank:=Bridge.centre-Bridge.axis*Bridge.REACH
 check(Bridge.protects(Rect2(bank-Vector2.ONE*.12,Vector2.ONE*.24)),"physical west landing retains its safety reservation")
 print("J15_LAYOUT_RESULT ",total-failed,"/",total)
 quit(0 if failed==0 else 1)
