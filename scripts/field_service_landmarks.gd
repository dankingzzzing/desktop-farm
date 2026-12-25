extends Node3D
## Two small field-side architectural landmarks. Existing production remains
## on the real plots / irrigation / tool UI; these are shelter and storage
## scenery with honest collision and an open walking frontage, not new shops.
const Layout=preload("res://scripts/ranch_layout.gd")
const Road=preload("res://scripts/road_clearance.gd")
const Land=preload("res://scripts/compact_land.gd")
const Craft=preload("res://scripts/mesh_craft.gd")
const Trim=preload("res://scripts/homestead_trim.gd")
const WOOD:=Color("987750")
const DARK:=Color("66513e")
const WARM:=Color("ceae79")
const SLATE:=Color("557367")
const COPPER:=Color("b38b5f")
const STONE:=Color("aea594")
const LEAF:=Color("759269")
const IRON:=Color("647975")
const CLAY:=Color("b57b56")
const CANDIDATES:=[
 {"label":"FieldToolShelter","point":Vector2(32.40,-1.40),"half":Vector2(1.05,.94),"bay":Vector2(.78,.68),"nursery":false},
 {"label":"FieldShadeNursery","point":Vector2(32.50,13.20),"half":Vector2(1.15,1.18),"bay":Vector2(1.04,.86),"nursery":true}
]
const YAW:=-PI*.5 # local +Z/open face points west to the actual field
var world:Node3D
var installed:Array[Rect2]=[]
var obstacles:Array[Rect2]=[]
var rejected:Dictionary={}

func reserve_rects()->Array[Rect2]:
 return installed.duplicate()

func solid_rects()->Array[Rect2]:
 return obstacles.duplicate()

func _to_ground(p:Vector2,spec:Dictionary)->Vector2:
 return Vector2(spec.point)+p.rotated(-YAW)

func _footprint(local_rect:Rect2,spec:Dictionary)->Rect2:
 var center:=_to_ground(local_rect.get_center(),spec)
 return Rect2(center-Vector2(local_rect.size.y,local_rect.size.x)*.5,Vector2(local_rect.size.y,local_rect.size.x))

func _rejection(area:Rect2)->String:
 if Road.intersects(area,.12,true):return "road"
 if Farm.yard.overlaps(area):return "own paving"
 for item:Dictionary in Farm.progress_data.get("decor",[]):
  var def:Dictionary=Farm.journey.DECOR.get(item.get("key",""),{})
  var r:float=maxf(.12,float(def.get("radius",.4)))
  if area.grow(r+.12).has_point(Vector2(float(item.get("x",0)),float(item.get("z",0)))):return "own decor"
 var offsets:Variant=Farm.layout_migration_plan.get("offsets",{}) if Farm.layout_migration_pending else Farm.progress_data.get("building_offsets",{})
 var turns:Variant=Farm.progress_data.get("building_turns",{})
 for id:String in world.buildings.sites:
  var offset:Vector3=world.buildings._valid_saved_offset(offsets.get(id)) if offsets is Dictionary else Vector3.ZERO
  var q:int=int(turns.get(id,0))%4 if turns is Dictionary else 0
  var footprint:Rect2=world.buildings.proposed_rect(id,world.buildings.sites[id].footprint,Vector2(offset.x,offset.z),q)
  if footprint.grow(.24).intersects(area):return "own building "+id
 var low:=INF
 var high:=-INF
 for x in 3:
  for z in 3:
   var p:=area.position+area.size*Vector2(x*.5,z*.5)
   if not Land.contains(p):return "off terrain"
   var h:float=world.height_at(p.x,p.y)
   low=minf(low,h);high=maxf(high,h)
 if high-low>.40:return "uneven terrain"
 return ""

func setup(land:Node3D)->void:
 world=land
 name="FieldServiceLandmarks"
 set_meta("batchable",false)
 for spec:Dictionary in CANDIDATES:
  var point:Vector2=spec.point
  var half:Vector2=spec.half
  var area:=Rect2(point-half,half*2.)
  var reason:=_rejection(area)
  if not reason.is_empty():
   rejected[spec.label]=reason
   continue
  installed.append(area)
  world.dressing_clearance.append(area)
  _build(spec)

func _box(c:RefCounted,p:Vector3,s:Vector3,label:String,tint:Color)->void:
 c.box(p,s,label,tint)

func _build(spec:Dictionary)->void:
 var anchor:=Node3D.new()
 anchor.name=spec.label
 anchor.set_meta("batchable",false)
 add_child(anchor)
 anchor.position=world.ground_position(spec.point)
 anchor.rotation.y=YAW
 var c:=Craft.new()
 var bay:Vector2=spec.bay
 var nursery:bool=spec.nursery
 # Anchored wooden post feet adapt to the actual height under each post.
 # The front stays open with 1.4m or 1.9m between opposite structural posts.
 for x:float in [-bay.x,bay.x]:
  for z:float in [-bay.y,bay.y]:
   var p:=_to_ground(Vector2(x,z),spec)
   var base:float=world.height_at(p.x,p.y)-anchor.position.y
   var top:float=1.97 if nursery else 1.81 if z>0. else 2.02
   _box(c,Vector3(x,base+.055,z),Vector3(.19,.16,.19),"StoneFeet",STONE)
   _box(c,Vector3(x,(base+.10+top)*.5,z),Vector3(.12,top-base-.10,.12),"TimberPosts",WOOD)
   obstacles.append(_footprint(Rect2(x-.095,z-.095,.19,.19),spec))
   var dx:float=signf(x)*.34
   c.rod(Vector3(x,top-.40,z),Vector3(x-dx,top-.07,z),.039,"OakBraces",DARK,.035,6)
 for z:float in [-bay.y,bay.y]:
  var height:float=1.97 if nursery else 1.81 if z>0. else 2.02
  _box(c,Vector3(0,height,z),Vector3(bay.x*2.+.16,.12,.14),"CrossTies",WOOD)
 for side:float in [-1.,1.]:
  var x:=side*bay.x
  c.rod(Vector3(x,2.02 if not nursery else 1.99,-bay.y),Vector3(x,1.86 if not nursery else 1.99,bay.y),.052,"RoofSideBeams",DARK,.052,6)
 if nursery:_nursery(c,bay,spec)
 else:_tools(c,bay,spec)
 Trim._mount(anchor,c,"HandmadeServiceStructure")

func _tools(c:RefCounted,bay:Vector2,spec:Dictionary)->void:
 # Offset green roof planks, front fascia, a real wall rack for the tools.
 for i in 9:
  var x:float=-bay.x-.038+float(i)*(bay.x*2.+.076)/8.
  var a:=Vector3(x,2.10,-bay.y-.085)
  var b:=Vector3(x,1.89,bay.y+.085)
  var run:=b-a
  var roof:=BoxMesh.new()
  roof.size=Vector3(.193,.075,run.length())
  var zaxis:=run.normalized()
  c.add(roof,Transform3D(Basis(Vector3.RIGHT,zaxis.cross(Vector3.RIGHT),zaxis),(a+b)*.5),"TileRoof%d"%(i%3),SLATE.lightened(.038*float(i%3)))
 c.box(Vector3(0,1.865,bay.y+.088),Vector3(1.81,.115,.072),"EaveBoard",DARK)
 for i in 6:
  c.box(Vector3(-.60+i*.24,.98,-bay.y+.055),Vector3(.217,1.07,.078),"BackWall%d"%(i%2),WARM.darkened(.04*float(i%2)))
 for x:float in [-.57,.57]:
  c.box(Vector3(x,.42,-.35),Vector3(.12,.69,.11),"CounterFeet",DARK)
 c.box(Vector3(0,.80,-.35),Vector3(1.32,.12,.53),"Workbench",WOOD)
 c.box(Vector3(0,.39,-.35),Vector3(1.32,.07,.47),"Shelf",WARM)
 obstacles.append(_footprint(Rect2(-.72,-bay.y-.05,1.44,.68),spec))
 # Hanging gardening hand tools are stored scenery, not hidden inventory.
 c.box(Vector3(0,1.47,-bay.y+.101),Vector3(1.16,.09,.055),"HangerRail",DARK)
 for i in 3:
  var x:float=-.40+i*.41
  c.rod(Vector3(x,1.45,-bay.y+.18),Vector3(x,1.00,-bay.y+.18),.020,"ToolHandles",WOOD,.015,8)
  if i==0:
   c.egg(Vector3(x,.95,-bay.y+.18),Vector3(.14,.20,.036),"TrowelHeads",IRON,Basis.IDENTITY,8)
  elif i==1:
   c.box(Vector3(x,.97,-bay.y+.18),Vector3(.22,.045,.042),"RakeHead",IRON)
   for t in 4:c.rod(Vector3(x+(t-1.5)*.052,.97,-bay.y+.18),Vector3(x+(t-1.5)*.052,.88,-bay.y+.18),.009,"RakeTines",IRON,-1.,6)
  else:
   c.rod(Vector3(x,1.,-bay.y+.18),Vector3(x+.14,1.,-bay.y+.18),.020,"HoeHead",IRON,.012,6)
 for i in 2:
  var x:float=-.45+i*.91
  c.box(Vector3(x,.54,-.31),Vector3(.35,.23,.32),"EmptyCrates",WOOD)
  c.box(Vector3(x,.645,-.31),Vector3(.276,.026,.253),"CrateInset",DARK)

func _nursery(c:RefCounted,bay:Vector2,spec:Dictionary)->void:
 # A small slatted pergola, not a second flower house. Troughs hold ornamental
 # starter greenery (no button, harvest reward, sow timer or irrigation fake).
 for i in 9:
  var x:float=-bay.x+float(i)*bay.x*.25
  c.box(Vector3(x,2.045,0),Vector3(.085,.115,bay.y*2.+.15),"PergolaRafters",WOOD)
 c.box(Vector3(0,2.064,-.32),Vector3(2.19,.068,.046),"ShadeClothEdge",DARK)
 for i in 6:
  var x:float=-.89+float(i)*.356
  var m:=BoxMesh.new()
  m.size=Vector3(.337,.033,.92)
  c.add(m,Transform3D(Basis(Vector3.RIGHT,.035),Vector3(x,2.106,-.36)),"WovenShade%d"%(i%2),SLATE.lightened(.06*float(i%2)))
 for x:float in [-.79,.79]:
  for z:float in [-.63,-.11]:
   c.box(Vector3(x,.42,z),Vector3(.10,.70,.10),"TrestleLeg",DARK)
 c.box(Vector3(0,.79,-.36),Vector3(1.88,.10,.70),"PottingShelf",WOOD)
 obstacles.append(_footprint(Rect2(-.99,-.80,1.98,.82),spec))
 for i in 4:
  var x:float=-.67+i*.444
  c.box(Vector3(x,.94,-.33),Vector3(.38,.16,.47),"StarterTroughs",CLAY)
  c.box(Vector3(x,1.025,-.33),Vector3(.33,.027,.421),"PottingSoil",Color("655041"))
  for row in 3:
   var p:=Vector3(x+(row-1)*.091,1.039,-.33)
   c.rod(p,p+Vector3.UP*(.09+.023*float((i+row)%3)),.013,"SaplingStems",LEAF,.007,6)
   for s:float in [-1.,1.]:
    var tip:=p+Vector3(s*.072,.10,.032*s)
    c.egg(tip,Vector3(.077,.042,.037),"OrnamentalLeaves",LEAF.lightened(.035*i),Basis(Vector3.FORWARD,s*.50),8)
 # A small folded canvas and empty clay pots on the under shelf.
 c.box(Vector3(0,.35,-.35),Vector3(1.76,.06,.50),"LowerShelf",WARM)
 for i in 4:
  var x:float=-.64+i*.42
  c.rod(Vector3(x,.38,-.36),Vector3(x,.56,-.36),.075,"EmptyPots",CLAY,.102,12)
  c.rod(Vector3(x,.556,-.36),Vector3(x,.572,-.36),.095,"PotInterior",DARK,.095,12)
