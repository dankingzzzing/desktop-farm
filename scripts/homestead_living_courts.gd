extends Node3D
## J15: a quiet residential window box and a low herb garden in the old
## kitchen lot. No inventory, new action prompt, paid decor or save state.
## If a player builds over the herb verge, the scenery gives way to their plan.
const Road=preload("res://scripts/road_clearance.gd")
const Craft=preload("res://scripts/mesh_craft.gd")
const Trough=preload("res://assets/environment/porch_flower_trough_cc0.glb")
const Soil=preload("res://assets/environment/flowerbed_soil.glb")
const Herbs=preload("res://assets/environment/kitchen_herbs.glb")
const WildFlowers=preload("res://assets/environment/woodland_flowers.glb")
const BED_HALF:=Vector2(.76,.42)
const OLD_KITCHEN:=Vector2(7.35,-8.85)
const BED_SLOTS:=[Vector2(6.22,-9.58),Vector2(6.22,-8.48),Vector2(7.,-10.86),Vector2(8.92,-9.05),Vector2(8.92,-8.),Vector2(7.70,-10.86)]
# Search only the old kitchen and its immediate orchard shoulder. Never
# scatter the decorative garden into open pasture, fields or freight routes.
const SEARCH_ORIGIN:=Vector2(5.82,-11.55)
const SEARCH_STEP:=.42
const SEARCH_COLUMNS:=11
const SEARCH_ROWS:=11
var world: Node3D
var farm: Node
var window_box: Node3D
var beds: Array[Node3D]=[]
var bed_rects: Array[Rect2]=[]
var _stamp: String=""
var _slots: Array[Vector2]=[]
var _pavers: Array[Vector2]=[]
var placement_report: Dictionary={}

func build(land:Node3D)->void:
 world=land
 farm=world.get_node("/root/Farm")
 name="LivingCourts"
 _mount_window_box()
 _slots.assign(BED_SLOTS)
 var extra:Array[Vector2]=[]
 for x in SEARCH_COLUMNS:
  for z in SEARCH_ROWS:
   extra.append(SEARCH_ORIGIN+Vector2(x,z)*SEARCH_STEP)
 extra.sort_custom(func(a:Vector2,b:Vector2)->bool:return a.distance_squared_to(OLD_KITCHEN)<b.distance_squared_to(OLD_KITCHEN))
 _slots.append_array(extra)
 # Keep the little domestic stepping stones as well as the formal roads.
 for item:Dictionary in world.placements:
  if item.get("asset","")!="courtyard_paver":continue
  var p:Vector2=item.point
  if p.distance_to(OLD_KITCHEN)<5.:_pavers.append(p)
 for i in 2:
  var bed:=Node3D.new()
  bed.name="HerbVerge_%d"%i
  add_child(bed)
  _build_bed(bed,i)
  bed.visible=false
  beds.append(bed)
 refresh()
 if not farm.changed.is_connected(refresh):farm.changed.connect(refresh)

func _asset(parent:Node3D,scene:PackedScene,at:Vector3,sized:Vector3,yaw:float=0.)->Node3D:
 var node:=scene.instantiate() as Node3D
 parent.add_child(node)
 node.position=at
 node.scale=sized
 node.rotation.y=yaw
 node.set_meta("batchable",false)
 world._adapt_materials(node)
 return node

func _mount_window_box()->void:
 # Attached to the actual movable farmhouse, within its original roof/solid
 # silhouette. This does not extend the entrance or create another obstacle.
 var house:=world.get_node_or_null("Farmhouse") as Node3D
 if not is_instance_valid(house):return
 window_box=Node3D.new()
 window_box.name="HerbWindowBox"
 house.add_child(window_box)
 window_box.position=Vector3(1.81,.57,.345)
 _asset(window_box,Trough,Vector3.ZERO,Vector3.ONE*.72,PI*.5)
 var brackets:=Craft.new()
 for z:float in [-.22,.22]:
  brackets.box(Vector3(-.13,-.025,z),Vector3(.18,.047,.065),"OakBrackets",Color("886448"))
  brackets.box(Vector3(-.198,-.063,z),Vector3(.044,.114,.065),"OakBrackets",Color("886448"))
 brackets.mount(window_box)

func _build_bed(bed:Node3D,index:int)->void:
 # Flush, low soil and soft planting. Deliberately no tall edging, fence,
 # furniture, watering tap or misleading productive plot collision.
 _asset(bed,Soil,Vector3(0,.015,0),Vector3(.50,.36,.59))
 for i in 3:
  var x:float=-.45+float(i)*.45
  var z:float=-.075 if i%2==0 else .085
  var size:float=.46 if (i+index)%2==0 else .40
  _asset(bed,Herbs,Vector3(x,.043,z),Vector3.ONE*size,float(i)*.29+float(index)*.44)
 _asset(bed,WildFlowers,Vector3(-.51,.035,.19),Vector3.ONE*.38,1.06)
 _asset(bed,WildFlowers,Vector3(.50,.035,-.17),Vector3.ONE*.34,-.73)

func _rejection(area:Rect2,rotated:bool,factor:float)->String:
 # Both roads and an occupied player plot take priority over optional scenery.
 if Road.intersects(area,.12,true):return "road"
 if farm.yard.overlaps(area):return "player paving"
 for p:Vector2 in _pavers:
  if area.grow(.25).has_point(p):return "stepping stones"
 for item:Dictionary in farm.progress_data.get("decor",[]):
  var kind:Dictionary=farm.journey.DECOR.get(item.get("key",""),{})
  var r:float=maxf(float(kind.get("radius",.4)),.12)
  var p:=Vector2(float(item.get("x",0)),float(item.get("z",0)))
  if area.grow(r+.05).has_point(p):return "player furnishing"
 for id:String in world.buildings.sites:
  if area.intersects(world.buildings.footprint(id).grow(.13)):return "building "+id
 # Include the existing safety/ground/ownership policy, sampling along the
 # long bed dimension whichever direction the garden faces.
 var direction:=Vector2.DOWN if rotated else Vector2.RIGHT
 for t:float in [-.34,0.,.34]:
  var reason:String=world.buildings.yard_space(area.get_center()+direction*t*factor,.46*factor,false)
  if not reason.is_empty():return reason
 for rect:Rect2 in bed_rects:
  if area.grow(.27).intersects(rect):return "other herb bed"
 return ""

func _terrain_pose(p:Vector2,half:Vector2,rotated:bool,factor:float)->Dictionary:
 var a:float=world.walk_height_at(p.x-half.x,p.y-half.y)
 var b:float=world.walk_height_at(p.x+half.x,p.y-half.y)
 var c:float=world.walk_height_at(p.x-half.x,p.y+half.y)
 var d:float=world.walk_height_at(p.x+half.x,p.y+half.y)
 var centre:float=world.walk_height_at(p.x,p.y)
 var low:=minf(minf(a,b),minf(c,d))
 var high:=maxf(maxf(a,b),maxf(c,d))
 # Same conservative slope bound as the ordinary furnishing placer; unlike
 # a horizontal stamp, we can sit flush on a gentle sloped orchard shoulder.
 if high-low>.18:return {}
 var y:float=(a+b+c+d)*.25
 if absf(centre-y)>.032:return {}
 var dx:float=(b+d-a-c)/(4.*half.x)
 var dz:float=(c+d-a-b)/(4.*half.y)
 if absf(a-(y-dx*half.x-dz*half.y))>.028:return {}
 var up:=Vector3(-dx,1.,-dz).normalized()
 var right:=Vector3(1.,dx,0.).normalized()
 var frame:=Basis(right,up,right.cross(up).normalized())
 if rotated:frame=frame*Basis(Vector3.UP,PI*.5)
 return {"transform":Transform3D(frame.scaled_local(Vector3.ONE*factor),Vector3(p.x,centre-.013,p.y))}

func _find_bed()->Dictionary:
 # Try the full coherent tuft first, then a compact version if the player's
 # own plan or orchard equipment leaves a narrower strip.
 for factor:float in [1.,.82]:
  for p:Vector2 in _slots:
   for rotated:bool in [false,true]:
    var half:Vector2=(Vector2(BED_HALF.y,BED_HALF.x) if rotated else BED_HALF)*factor
    var zone:=Rect2(p-half,half*2.)
    var reason:=_rejection(zone,rotated,factor)
    if not reason.is_empty():
     placement_report[reason]=int(placement_report.get(reason,0))+1
     continue
    var result:=_terrain_pose(p,half,rotated,factor)
    if result.is_empty():
     placement_report["uneven terrain"]=int(placement_report.get("uneven terrain",0))+1
     continue
    result["rect"]=zone
    return result
 return {}

func refresh()->void:
 if not is_instance_valid(world):return
 if is_instance_valid(window_box):
  window_box.visible=not (world.buildings.house_wing_enabled and farm.construction.level("house")>=2)
 var signature:=str([farm.yard.cells.hash(),farm.progress_data.get("decor",[]).hash(),farm.progress_data.get(world.buildings.SAVE_KEY,{}).hash(),farm.progress_data.get(world.buildings.TURN_KEY,{}).hash()])
 if signature==_stamp:return
 _stamp=signature
 bed_rects.clear()
 placement_report.clear()
 for bed:Node3D in beds:
  bed.hide()
  var result:=_find_bed()
  if result.is_empty():continue
  bed.transform=result.transform
  bed.show()
  # Exact current model extent after scale, orientation and slope alignment.
  var box:AABB=world._geometry_bounds(bed)
  var measured:=Rect2(Vector2(box.position.x,box.position.z),Vector2(box.size.x,box.size.z))
  bed_rects.append(measured if measured.has_area() else result.rect)
 _sync_grass_mask()

func _sync_grass_mask()->void:
 # Keep this distinct from the player yard and building-relocation masks.
 # Only currently visible, selected beds contribute. Clearing/moving a bed
 # restores all original grass clumps; no multimesh topology is discarded.
 var boxes:=PackedVector4Array()
 boxes.resize(2)
 for i in mini(2,bed_rects.size()):
  var area:Rect2=bed_rects[i]
  var middle:=area.get_center()
  boxes[i]=Vector4(middle.x,middle.y,area.size.x*.5,area.size.y*.5)
 for mat:ShaderMaterial in [world.grass_material,world.forest_grass_material]:
  if not is_instance_valid(mat):continue
  mat.set_shader_parameter("living_court_grass_rects",boxes)
  mat.set_shader_parameter("living_court_grass_count",mini(2,bed_rects.size()))
