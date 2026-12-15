extends RefCounted

# Functional scenery in place of freestanding text signs. The same bounding
# box drives pointer and first-person picking; both meshes follow relocation.
const Craft=preload("res://scripts/mesh_craft.gd")
const FIELD_HALF:=Vector3(.40,.42,.28)
const PASTURE_HALF:=Vector3(.46,.31,.33)
const STONE:=Color("a59b88")
const HARDWARE:=Color("586760")
const WOOD:=Color("8c6247")
const CAP:=Color("cfa778")

static func irrigation(parent: Node3D,tint: Color) -> Node3D:
 var anchor:=Node3D.new()
 anchor.name="WaterServicePoint"
 parent.add_child(anchor)
 anchor.position.y=.40
 var c:=Craft.new()
 for i in 3:
  c.box(Vector3((i-1)*.20,-.36,.045),Vector3(.192,.085,.39),"StonePlinth",STONE)
 c.rod(Vector3(-.09,-.33,0),Vector3(-.09,.182,0),.057,"CastIron",HARDWARE,.049)
 c.rod(Vector3(-.09,.14,0),Vector3(-.09,.14,.157),.052,"CastIron",HARDWARE,.037)
 c.rod(Vector3(-.09,.15,.135),Vector3(-.09,.065,.151),.039,"CastIron",HARDWARE,.034)
 for height in [-.245,-.12,.062]:
  c.rod(Vector3(-.09,height,0),Vector3(-.09,height+.033,0),.069,"ValveEnamel",tint,.066)
 c.rod(Vector3(-.09,.16,0),Vector3(-.09,.28,0),.023,"CastIron",HARDWARE)
 for i in 8:
  var a:=Vector3(-.09,.275,0)+Vector3(.122,0,0).rotated(Vector3.UP,float(i)*TAU/8.)
  var b:=Vector3(-.09,.275,0)+Vector3(.122,0,0).rotated(Vector3.UP,float(i+1)*TAU/8.)
  c.rod(a,b,.015,"ValveEnamel",tint,.015,5)
  if i%2==0:c.rod((a+Vector3(-.09,.275,0))*.5,Vector3(-.09,.275,0),.012,"ValveEnamel",tint,.012,5)
 c.box(Vector3(.202,-.197,.096),Vector3(.23,.166,.204),"StonePlinth",STONE)
 c.mount(anchor)
 return anchor

static func pasture(parent: Node3D,tint: Color) -> Node3D:
 var anchor:=Node3D.new()
 anchor.name="CareChest"
 parent.add_child(anchor)
 anchor.position.y=.29
 var c:=Craft.new()
 c.box(Vector3(0,-.054,0),Vector3(.64,.267,.40),"ChestBoards",WOOD)
 for x in [-.236,.236]:
  c.box(Vector3(x,-.201,0),Vector3(.074,.105,.41),"ChestBoards",WOOD)
  c.box(Vector3(x,.086,0),Vector3(.063,.09,.46),"ChestBindings",tint)
 for z in [-.132,0.,.132]:
  c.box(Vector3(0,.104,z),Vector3(.675,.064,.123),"ChestLid",CAP)
 c.box(Vector3(0,.011,.214),Vector3(.118,.109,.031),"ChestBindings",tint)
 c.rod(Vector3(-.036,.038,.233),Vector3(.036,.038,.233),.016,"ChestIron",HARDWARE,.016,6)
 for x in [-.25,.25]:
  c.rod(Vector3(x,.042,.225),Vector3(x,.042,.235),.016,"ChestIron",HARDWARE,.015,6)
 c.mount(anchor)
 return anchor

static func bounds(center: Vector3,half: Vector3) -> AABB:
 return AABB(center-half,half*2.)
