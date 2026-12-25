extends Node3D
## A single repair canopy for the actual freight bay. The western edge is
## open toward the public street, so no second row of posts blocks that lane.
## No replica vehicle or new economy action: the existing parked pickup is
## the live garage interaction, and the bay empties on its real delivery.
const Layout:=preload("res://scripts/ranch_layout.gd")
const RoadClearance:=preload("res://scripts/road_clearance.gd")
const Craft:=preload("res://scripts/mesh_craft.gd")
const ROOF_LOCAL:=Rect2(-1.62,-2.56,3.83,5.22)
const POST_HALF:=Vector2(.14,.14)
const POSTS:=[Vector2(1.93,-2.15),Vector2(1.93,.86)]
const EAVE_CLEARANCE:=2.55
const OAK:=Color("8d694b")
const DARK:=Color("624933")
const STONE:=Color("b6ac96")
const STEEL:=Color("465954")
const ROOF:=Color("58716b")
var installed:=false
var withheld:=""
var _post_rects:Array[Rect2]=[]

func build(world:Node3D)->void:
 name="PickupRepairCanopy"
 if not world.pickup_uses_street:
  withheld="existing alternate pickup bay retained"
  return
 var roof:=Rect2(Layout.PICKUP+ROOF_LOCAL.position,ROOF_LOCAL.size)
 var rects:Array[Rect2]=[]
 for post:Vector2 in POSTS:
  rects.append(Rect2(Layout.PICKUP+post-POST_HALF,POST_HALF*2.))
 withheld=_blocked(world,roof,rects)
 if not withheld.is_empty():return
 position=world.ground_position(Layout.PICKUP)
 var c:=Craft.new()
 # Verify roof height against the actual parked terrain, then adjust the
 # feet of the two posts independently; support never floats on a hill.
 var grade:=position.y
 for i in 5:
  for j in 5:
   var point:=roof.position+roof.size*Vector2(i,j)/4.
   grade=maxf(grade,world.height_at(point.x,point.y))
 var roof_y:=EAVE_CLEARANCE+grade-position.y
 for p:Vector2 in POSTS:
  var world_p:=Layout.PICKUP+p
  var y:float=world.height_at(world_p.x,world_p.y)-position.y
  c.box(Vector3(p.x,y+.075,p.y),Vector3(.27,.15,.27),"StonePlinth",STONE)
  c.box(Vector3(p.x,(roof_y+.37+y+.13)*.5,p.y),Vector3(.174,roof_y+.37-y-.13,.174),"ChestnutPost",OAK)
  c.box(Vector3(p.x,roof_y+.21,p.y),Vector3(.20,.16,.26),"IronHead",STEEL)
  c.rod(Vector3(p.x,roof_y-.02,p.y),Vector3(.96,roof_y+.23,p.y),.071,"ShortKnee",DARK,.067,8)
  c.rod(Vector3(p.x,roof_y+.31,p.y),Vector3(-1.47,roof_y+.035,p.y),.084,"Cantilever",DARK,.072,8)
 # Low, sloping timber canopy with regularly spaced standing seams. The
 # underside sits above the tallest (2.02m) existing vehicle.
 const WEST:=-1.62
 const EAST:=2.21
 var run:=Vector3(EAST-WEST,.37,0)
 var axis:=run.normalized()
 var base:=Basis(axis,Vector3.BACK.cross(axis),Vector3.BACK)
 for i in 13:
  var z:=ROOF_LOCAL.position.y+(i+.5)*ROOF_LOCAL.size.y/13.
  var top:=Vector3((WEST+EAST)*.5,roof_y+.235,z)
  var panel:=BoxMesh.new()
  panel.size=Vector3(run.length(),.067,ROOF_LOCAL.size.y/13.-.003)
  c.add(panel,Transform3D(base,top),"CanopyTile%d"%(i%3),ROOF.lightened(.03*float(i%3)))
  if i<12:
   var z_edge:=z+ROOF_LOCAL.size.y/26.
   c.rod(Vector3(WEST,roof_y+.09,z_edge),Vector3(EAST,roof_y+.46,z_edge),.018,"StandingSeams",STEEL,.018,6)
 for x:float in [WEST,EAST]:
  var h:=roof_y+.235+(x-(WEST+EAST)*.5)*.37/(EAST-WEST)
  c.box(Vector3(x,h-.018,.05),Vector3(.082,.092,ROOF_LOCAL.size.y+.05),"EaveBoard",DARK)
 for x:float in [-1.50,1.93]:
  var h:=roof_y+.15+(x-(WEST+EAST)*.5)*.37/(EAST-WEST)
  c.box(Vector3(x,h,.05),Vector3(.092,.11,5.05),"RoofCarrier",OAK)
 # A tool board remains high on the east cantilever rather than on the
 # carriageway. The fixtures are ornamental; the vehicle is the garage UI.
 for y:float in [1.03,1.54]:c.box(Vector3(1.93,y,-.645),Vector3(.087,.081,3.01),"ToolBoardRail",DARK)
 c.box(Vector3(1.93,1.28,-.72),Vector3(.077,.60,1.40),"ToolBoard",OAK)
 for i in 4:
  var z:float=-1.2+i*.30
  c.rod(Vector3(1.87,1.49,z),Vector3(1.87,1.15,z),.022,"ToolHandle",DARK,.018,8)
  c.box(Vector3(1.84,1.19,z),Vector3(.046,.12,.098),"ToolHead",STEEL)
 # Tool board itself sits between the posts, on the east side. Include its
 # actual thin footprint in the walking and placement contract.
 rects.append(Rect2(Layout.PICKUP+Vector2(1.78,-2.15),Vector2(.23,3.01)))
 # It must pass the same swept-vehicle and property checks, not hide a new
 # obstacle behind the pretty silhouette.
 withheld=_blocked(world,roof,rects)
 if not withheld.is_empty():return
 _post_rects=rects
 c.mount(self)
 for rect in _post_rects:
  world.buildings.reserve_fixed(rect)
  world.dressing_clearance.append(rect)
 installed=true

func solid_rects()->Array[Rect2]:
 return _post_rects.duplicate() if installed and is_visible_in_tree() else []

func _blocked(world:Node3D,roof:Rect2,rects:Array[Rect2])->String:
 if Farm.yard.overlaps(roof):return "player paving retained"
 for d:Dictionary in Farm.progress_data.get("decor",[]):
  var radius:float=Farm.journey.DECOR.get(d.get("key",""),{}).get("radius",.4)
  if roof.grow(radius+.08).has_point(Vector2(d.x,d.z)):return "player furnishing retained"
 for id:String in world.buildings.sites:
  for part:Rect2 in world.buildings.sites[id].parts:
   if world.buildings.translated_rect(id,part).intersects(roof):return "existing building retained"
 for rect in rects:
  if RoadClearance.intersects(rect):return "public travel lane retained"
  for prop:Rect2 in world.buildings._obstacles:
   if rect.intersects(prop):return "existing site obstruction retained"
  # Conservative envelope of largest actual delivery truck plus 0.24m
  # clearance. Check the current path and turning orientation, not just its
  # centre line or a single parking pose.
  for i in 97:
   var pose:Vector3=world.pickup_street_pose(i/96.)
   var points:=PackedVector2Array()
   for x:float in [-1.155,1.155]:
    for z:float in [-2.155,2.155]:
     points.append(Vector2(x,z).rotated(-pose.z)+Vector2(pose.x,pose.y))
   var hull:=Rect2(points[0],Vector2.ZERO)
   for point in points:hull=hull.expand(point)
   if rect.intersects(hull):return "vehicle turning clearance retained"
 return ""
