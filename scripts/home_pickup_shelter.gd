extends Node3D
## A compact two-post repair canopy for the single freight actor. The east
## side stays completely open toward the shared field promenade.
## No replica vehicle or new economy action: the existing parked pickup is
## the live garage interaction, and the bay empties on its real delivery.
const Layout:=preload("res://scripts/ranch_layout.gd")
const RoadClearance:=preload("res://scripts/road_clearance.gd")
const Craft:=preload("res://scripts/mesh_craft.gd")
const ROOF_LOCAL:=Rect2(-2.10,-2.32,3.45,4.64)
const POST_HALF:=Vector2(.14,.14)
const BOARD_SHIFT_Z:=.92 # park-side posts clear the widened garden-to-field walk
const POSTS:=[Vector2(-1.95,-1.92+BOARD_SHIFT_Z),Vector2(-1.95,.90+BOARD_SHIFT_Z)]
const BOARD_LOCAL:=Rect2(-2.09,-1.92+BOARD_SHIFT_Z,.23,2.82)
const EAVE_CLEARANCE:=2.55
const OAK:=Color("8d694b")
const DARK:=Color("624933")
const STONE:=Color("b6ac96")
const STEEL:=Color("465954")
const ROOF:=Color("58716b")
var installed:=false
var withheld:=""
var _post_rects:Array[Rect2]=[]
var _land:Node3D
var _guides:MeshInstance3D
var marked_tier:=-1
var marked_wheels:Array[Rect2]=[]

func build(world:Node3D)->void:
 name="PickupRepairCanopy"
 _land=world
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
 # Adapt the footings individually to surveyed ground. The roof remains
 # above the highest actual truck plus clearance in every selected tier.
 var grade:=position.y
 for i in 5:
  for j in 5:
   var point:=roof.position+roof.size*Vector2(i,j)/4.
   grade=maxf(grade,world.walk_height_at(point.x,point.y))
 var roof_y:=EAVE_CLEARANCE+grade-position.y
 const WEST:=-2.10
 const EAST:=1.35
 var span:=EAST-WEST
 var rise:=-.30
 var axis:=Vector3(span,rise,0).normalized()
 var base:=Basis(axis,Vector3.BACK.cross(axis),Vector3.BACK)
 for p:Vector2 in POSTS:
  var world_p:=Layout.PICKUP+p
  var y:float=world.height_at(world_p.x,world_p.y)-position.y
  c.box(Vector3(p.x,y+.075,p.y),Vector3(.27,.15,.27),"StonePlinth",STONE)
  c.box(Vector3(p.x,(roof_y+.33+y+.13)*.5,p.y),Vector3(.174,roof_y+.33-y-.13,.174),"ChestnutPost",OAK)
  c.box(Vector3(p.x,roof_y+.27,p.y),Vector3(.24,.16,.26),"IronHead",STEEL)
  c.rod(Vector3(p.x,roof_y-.42,p.y),Vector3(-.93,roof_y+.17,p.y),.071,"ShortKnee",DARK,.067,8)
  c.rod(Vector3(p.x,roof_y+.29,p.y),Vector3(1.18,roof_y+.04,p.y),.091,"Cantilever",DARK,.076,8)
 # A timber canopy with teal standing seams and a visible oak soffit.
 # Compact building, unchanged real vehicle scale.
 var run:=Vector3(span,rise,0)
 for i in 12:
  var z:=ROOF_LOCAL.position.y+(i+.5)*ROOF_LOCAL.size.y/12.
  var top:=Vector3((WEST+EAST)*.5,roof_y+.24,z)
  var panel:=BoxMesh.new()
  panel.size=Vector3(run.length(),.067,ROOF_LOCAL.size.y/12.-.003)
  c.add(panel,Transform3D(base,top),"CanopyTile%d"%(i%3),ROOF.lightened(.025*float(i%3)))
  if i<11:
   var z_edge:=z+ROOF_LOCAL.size.y/24.
   c.rod(Vector3(WEST,roof_y+.415,z_edge),Vector3(EAST,roof_y+.115,z_edge),.018,"StandingSeams",STEEL,.018,6)
 for i in 12:
  var x:float=lerpf(WEST,EAST,(i+.5)/12.)
  var top:=Vector3(x,roof_y+.24+(x-(WEST+EAST)*.5)*rise/span-.084,0.)
  var board:=BoxMesh.new()
  board.size=Vector3(run.length()/12.-.004,.038,ROOF_LOCAL.size.y-.14)
  c.add(board,Transform3D(base,top),"SoffitBoard%d"%(i%3),OAK.lightened(.034*float(i%3)))
 for z:float in [ROOF_LOCAL.position.y-.022,ROOF_LOCAL.end.y+.022]:
  var fascia:=BoxMesh.new();fascia.size=Vector3(run.length()+.045,.16,.066)
  c.add(fascia,Transform3D(base,Vector3((WEST+EAST)*.5,roof_y+.19,z)),"TimberEndFascia",DARK)
 for x:float in [WEST,EAST]:
  var h:=roof_y+.24+(x-(WEST+EAST)*.5)*rise/span
  c.box(Vector3(x,h-.018,0.),Vector3(.082,.092,ROOF_LOCAL.size.y+.05),"EaveBoard",DARK)
 for x:float in [-1.95,1.23]:
  var h:=roof_y+.15+(x-(WEST+EAST)*.5)*rise/span
  c.box(Vector3(x,h,0.),Vector3(.092,.11,4.44),"RoofCarrier",OAK)
 # East gutter falls into a high return along the back eave; the only
 # downpipe is tight against the west post, away from feet and wheels.
 var gutter:=Color("a9835f")
 var down:=Vector3(POSTS[0].x-.06,roof_y-.04,POSTS[0].y)
 var point:=Layout.PICKUP+Vector2(down.x,down.z)
 var bottom:float=world.height_at(point.x,point.y)-position.y+.11
 c.rod(Vector3(EAST+.028,roof_y+.04,ROOF_LOCAL.end.y),Vector3(EAST+.028,roof_y+.01,ROOF_LOCAL.position.y),.043,"LowEaveGutter",gutter,.043,10)
 c.rod(Vector3(EAST+.028,roof_y+.01,ROOF_LOCAL.position.y),Vector3(down.x,roof_y-.025,ROOF_LOCAL.position.y),.034,"RearGutterReturn",gutter,.034,10)
 c.rod(Vector3(down.x,roof_y-.025,ROOF_LOCAL.position.y),down,.034,"RearGutterReturn",gutter,.034,10)
 c.rod(down,Vector3(down.x,bottom,down.z),.034,"CopperDownpipe",gutter,.034,10)
 c.rod(Vector3(down.x,bottom,down.z),Vector3(down.x-.055,bottom,down.z),.036,"CopperSpout",gutter,.036,10)
 for h:float in [.45,1.34,2.20]:
  c.rod(Vector3(down.x,h+bottom,down.z),Vector3(down.x+.04,h+bottom,down.z),.043,"PipeCollar",STEEL,.043,8)
 # Toolboard on the wall side of the canopy, never an extra vehicle.
 for y:float in [1.03,1.54]:c.box(Vector3(-1.95,y,-.51+BOARD_SHIFT_Z),Vector3(.087,.081,2.82),"ToolBoardRail",DARK)
 c.box(Vector3(-1.95,1.28,-.60+BOARD_SHIFT_Z),Vector3(.077,.60,1.36),"ToolBoard",OAK)
 for z:float in [-1.26,.06]:
  c.box(Vector3(-1.90,1.28,z+BOARD_SHIFT_Z),Vector3(.028,.62,.054),"ToolFrame",DARK)
 for y:float in [.995,1.565]:
  c.box(Vector3(-1.90,y,-.60+BOARD_SHIFT_Z),Vector3(.028,.054,1.40),"ToolFrame",DARK)
 for i in 6:
  c.rod(Vector3(-1.90,1.42,-1.18+i*.21+BOARD_SHIFT_Z),Vector3(-1.873,1.42,-1.18+i*.21+BOARD_SHIFT_Z),.017,"ToolHook",Color("b39158"),.014,6)
 for i in 4:
  var z:float=-1.10+i*.29+BOARD_SHIFT_Z
  c.rod(Vector3(-1.89,1.49,z),Vector3(-1.89,1.15,z),.022,"ToolHandle",DARK,.018,8)
  c.box(Vector3(-1.87,1.19,z),Vector3(.046,.12,.098),"ToolHead",STEEL)
 rects.append(Rect2(Layout.PICKUP+BOARD_LOCAL.position,BOARD_LOCAL.size))
 withheld=_blocked(world,roof,rects)
 if not withheld.is_empty():return
 _post_rects=rects
 c.mount(self)
 for rect in _post_rects:
  world.buildings.reserve_fixed(rect)
  world.dressing_clearance.append(rect)
 installed=true
 # Only the actual live actor supplies the parking profile. Its selection
 # changing (never unlocking alone) regenerates the thin ground guides.
 world.pickup_model.parking_profile_changed.connect(refresh_parking_guides)
 refresh_parking_guides()

func refresh_parking_guides()->void:
 if not installed:return
 var actor:Node3D=_land.pickup_model
 marked_tier=actor.displayed_tier()
 marked_wheels.assign(actor.parking_wheel_rects())
 if is_instance_valid(_guides):
  remove_child(_guides);_guides.queue_free()
  _guides=null
 if marked_wheels.is_empty():return
 var st:=SurfaceTool.new();st.begin(Mesh.PRIMITIVE_TRIANGLES)
 # A wheel-size U shaped inlay has no curb and no collider. It remains
 # visible when a delivery has left the real bay, which is intentionally empty.
 const INLAY:=.027
 for rect:Rect2 in marked_wheels:
  var lo:=rect.position;var hi:=rect.end
  _stripe(st,Rect2(lo-Vector2(INLAY,INLAY),Vector2(INLAY,rect.size.y+INLAY)))
  _stripe(st,Rect2(Vector2(hi.x,lo.y-INLAY),Vector2(INLAY,rect.size.y+INLAY)))
  _stripe(st,Rect2(lo-Vector2(0,INLAY),Vector2(rect.size.x,INLAY)))
 st.generate_normals()
 _guides=MeshInstance3D.new();_guides.name="ParkingWheelGuides";_guides.mesh=st.commit()
 var mat:=StandardMaterial3D.new()
 mat.albedo_color=Color("c5b28e");mat.roughness=.96;mat.cull_mode=BaseMaterial3D.CULL_DISABLED
 _guides.material_override=mat;_guides.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
 add_child(_guides)

func _stripe(st:SurfaceTool,rect:Rect2)->void:
 var points:Array[Vector2]=[rect.position,Vector2(rect.end.x,rect.position.y),rect.end,Vector2(rect.position.x,rect.end.y)]
 var vertices:=PackedVector3Array()
 for point:Vector2 in points:
  var at:=Layout.PICKUP+point.rotated(-Layout.PICKUP_YAW)
  var grounded:Vector3=_land.walk_position(at)+Vector3.UP*.012
  vertices.append(to_local(grounded))
 for i in [0,2,1,0,3,2]:st.add_vertex(vertices[i])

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
