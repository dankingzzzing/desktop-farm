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
 # Keep the actual field-management pick point and its bounds unchanged.
 # The narrow cast-iron fitting rises from buried local supply; it is not
 # the neighbour's paid pump outlet. Seat its drain flush with turf.
 var slab:=Color("73766a")
 c.rod(Vector3(-.025,-.425,.046),Vector3(-.025,-.369,.046),.182,"StonePlinth",slab,.178,12)
 c.rod(Vector3(-.053,-.369,.076),Vector3(-.053,-.36,.076),.124,"StonePlinth",slab,.113,10)
 c.mount(anchor);c=Craft.new()
 var casting_scale:=Vector3(.85,.55,.85)
 var casting_offset:=Vector3(-.01,-.147,.006)
 # Drain slots share the iron batch: three draw groups, as on the old fixture.
 for i in 4:
  var at:=(Vector3(-.096+i*.029,-.356,.091)-casting_offset)/casting_scale
  c.box(at,Vector3(.011,.006,.075)/casting_scale,"CastIron",HARDWARE)
 var foot:=Vector3(-.09,-.467,0)
 # Bell flange passes down through the plinth instead of terminating in midair.
 c.rod(foot,foot+Vector3.UP*.070,.108,"CastIron",HARDWARE,.086,12)
 c.rod(foot+Vector3.UP*.062,Vector3(-.09,-.307,0),.082,"CastIron",HARDWARE,.056,12)
 for j in 4:
  var screw:=foot+Vector3.UP*.067+Vector3(.078,0,0).rotated(Vector3.UP,j*TAU/4.)
  c.rod(screw,screw+Vector3.UP*.010,.012,"ValveEnamel",tint,.012,6)
 c.rod(Vector3(-.09,-.325,0),Vector3(-.09,.182,0),.057,"CastIron",HARDWARE,.049)
 c.rod(Vector3(-.09,.14,0),Vector3(-.09,.14,.157),.052,"CastIron",HARDWARE,.037)
 c.rod(Vector3(-.09,.15,.135),Vector3(-.09,.065,.151),.039,"CastIron",HARDWARE,.034)
 for height in [-.245,-.12,.062]:
  c.rod(Vector3(-.09,height,0),Vector3(-.09,height+.033,0),.069,"ValveEnamel",tint,.066)
 c.rod(Vector3(-.09,.16,0),Vector3(-.09,.28,0),.023,"CastIron",HARDWARE)
 for i in 8:
  var a:=Vector3(-.09,.275,0)+Vector3(.122,0,0).rotated(Vector3.UP,float(i)*TAU/8.)
  var b:=Vector3(-.09,.275,0)+Vector3(.122,0,0).rotated(Vector3.UP,float(i+1)*TAU/8.)
  c.rod(a,b,.015,"ValveEnamel",tint,.015,5)
  if i%2==0:c.rod(a,Vector3(-.09,.275,0),.012,"ValveEnamel",tint,.012,5)
 for part:MeshInstance3D in c.mount(anchor):
  part.scale=casting_scale;part.position=casting_offset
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
