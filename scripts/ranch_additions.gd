extends RefCounted
const Layout=preload("res://scripts/ranch_layout.gd")
const RoadClearance=preload("res://scripts/road_clearance.gd")
var world: Node3D
var mailbox: Node3D
func setup(land: Node3D,blockers: Array[Vector3],paced: bool=false) -> void:
 world=land
 _clear_rabbits(blockers);_clear_kitchen(blockers);_clear_forge(blockers)
 preload("res://scripts/scene_refinement.gd").new().setup(world,blockers)
 _fishing_aprons(blockers)
 _clear_road_dressing(blockers)
 _prop_contacts();_clear_road_dressing(blockers,true);_clear_forge(blockers);_outdoor_mud()
 var post:Vector2=preload("res://scripts/j19_homestead_plan.gd").MAIL_POST
 mailbox=world.model("entrance_mailbox",world.ground_position(post),.85,-.12);mailbox.name="EntranceMailbox";mailbox.set_meta("batchable",false)
 var post_rect:=Rect2(post-Vector2.ONE*.38,Vector2.ONE*.76)
 # Its centre lies inside the farmhouse parcel, so the existing footprint
 # mapper follows F9 moves/turns without extending the porch foundation.
 world.dressing_clearance.append(post_rect)
 world.buildings.track("farmhouse",mailbox)
 world.rabbit_enclosure=preload("res://scripts/rabbit_enclosure.gd").new();world.add_child(world.rabbit_enclosure);world.rabbit_enclosure.setup(world)
 world.buildings.track("rabbits",world.rabbit_enclosure)
 world.kitchen=preload("res://scripts/garden_kitchen.gd").new();world.add_child(world.kitchen);world.kitchen.setup(world)
 world.apiary=preload("res://scripts/apiary_scene.gd").new();world.add_child(world.apiary);world.apiary.setup(world)
 await preload("res://scripts/living_scene.gd").new().setup(world,paced)
 _rabbit_life()
 tick()
func _fishing_aprons(blockers: Array[Vector3]):
 for index in [146,136]:
  var p=preload("res://scripts/valley_stream.gd").bank_point(index)
  for prop in world.get_children():
   if not prop is Node3D:continue
   var asset: String=prop.get_meta("source_asset","")
   if asset not in ["bank_reeds","woodland_fern","woodland_flowers","flowers","bush"] and not asset.begins_with("rock_") and not asset.begins_with("forest_berry"):continue
   var old=Vector2(prop.position.x,prop.position.z)
   var bounds: AABB=world._geometry_bounds(prop);var footprint=Rect2(Vector2(bounds.position.x,bounds.position.z),Vector2(bounds.size.x,bounds.size.z))
   if not footprint.grow(.46).has_point(p):continue
   for i in range(blockers.size()-1,-1,-1):
    if Vector2(blockers[i].x,blockers[i].y).distance_to(old)<.04:blockers.remove_at(i)
   world.placements=world.placements.filter(func(item):return item["point"].distance_to(old)>.04)
   world.remove_child(prop);prop.queue_free()
  world.dressing_clearance.append(Rect2(p-Vector2(.50,.50),Vector2(1.,1.)))
func tick() -> void:
 if not mailbox:return
 var count=Farm.market.unread()+Farm.dish_mail.unread()
 var flag=mailbox.find_child("MailFlag*",true,false)
 if flag:flag.visible=count>0
func _clear_rabbits(blockers: Array[Vector3]):
 var area: Rect2=Layout.ZONES["rabbits"]["rect"]
 for prop in world.get_children():
  if not prop is Node3D:continue
  var asset: String=prop.get_meta("source_asset","")
  if not (asset.begins_with("oak_") or asset.begins_with("forest_") or asset.begins_with("rock_") or asset in ["bush","woodland_fern","woodland_flowers","leaf_litter"]):continue
  var old=Vector2(prop.position.x,prop.position.z)
  if not area.grow(.60).has_point(old):continue
  var target=Vector2(old.x,area.position.y-.95-absf(sin(old.x))*1.3)
  prop.position=world.ground_position(target)
  for i in blockers.size():
   if Vector2(blockers[i].x,blockers[i].y).distance_to(old)<.04:blockers[i]=Vector3(target.x,target.y,blockers[i].z)
  for row in world.placements:
   if row["asset"]==asset and row["point"].distance_to(old)<.04:row["point"]=target
func _clear_road_dressing(blockers: Array[Vector3],plants_only:bool=false) -> void:
 # Run once before reserve/collision indexing, and once after nearby plants
 # have found their prop contacts. Low intentional pavers are not obstacles.
 for prop in world.get_children():
  if not prop is Node3D:continue
  var asset: String=prop.get_meta("source_asset","")
  var plant:=asset in ["woodland_fern","woodland_flowers","flowers","kitchen_herbs","bank_reeds","forest_mushrooms"]
  var solid:=asset in ["farm_crate","ranch_barrel","garden_cart","bench","forest_log","forest_stump","hay_bundle","firewood_stack","bush","farm_tools","forage_rack","farm_scarecrow"] or asset.begins_with("forest_berry")
  var rock:=asset.begins_with("rock_")
  if not plant and (plants_only or not solid and not rock):continue
  var at:=Vector2(prop.position.x,prop.position.z)
  var box:AABB=world._geometry_bounds(prop)
  if box.size.length_squared()<.002:continue
  if rock and box.end.y-world.height_at(at.x,at.y)<.12:continue
  var footprint:=Rect2(Vector2(box.position.x,box.position.z),Vector2(box.size.x,box.size.z))
  if not RoadClearance.intersects(footprint,0. if plant else RoadClearance.EDGE_BUFFER,true):continue
  # Remove only the authored decoration and its own reservations; never
  # carry over invisible navigation/placement blockers from a removed mesh.
  for i in range(blockers.size()-1,-1,-1):
   if Vector2(blockers[i].x,blockers[i].y).distance_to(at)<.04:blockers.remove_at(i)
  world.placements=world.placements.filter(func(row):return row["asset"]!=asset or row["point"].distance_to(at)>.04)
  for i in range(world.dressing_clearance.size()-1,-1,-1):
   var rect:Rect2=world.dressing_clearance[i]
   if rect.get_center().distance_to(at)<.055 and footprint.grow(.22).has_point(rect.get_center()):world.dressing_clearance.remove_at(i)
  for i in range(world.dressing_obstacles.size()-1,-1,-1):
   var rect:Rect2=world.dressing_obstacles[i].rect
   if rect.get_center().distance_to(at)<.055:world.dressing_obstacles.remove_at(i)
  var owner:String=prop.get_meta("ranch_building","")
  if world.buildings.sites.has(owner):
   var members:Array=world.buildings.sites[owner].members
   for i in range(members.size()-1,-1,-1):
    if members[i].node==prop:members.remove_at(i)
  world.remove_child(prop);prop.queue_free()

func _prop_contacts():
 var solids: Array[Rect2]=[Rect2(1.85,-5.05,5.00,3.60)]
 for prop in world.get_children():
  if not prop is Node3D:continue
  var asset: String=prop.get_meta("source_asset","")
  if asset=="garden_cart":prop.position=world.ground_position(Vector2(16.55,-9.5))
  if not (asset.begins_with("shelter_") or asset.begins_with("home_") or asset in ["cottage","farm_warehouse","farm_crate","ranch_barrel","garden_cart","firewood_stack"]):continue
  var box: AABB=world._geometry_bounds(prop)
  var rect=Rect2(Vector2(box.position.x,box.position.z),Vector2(box.size.x,box.size.z)).grow(.12)
  solids.append(rect);world.dressing_clearance.append(rect)
 for plant in world.get_children():
  if not plant is Node3D:continue
  var asset: String=plant.get_meta("source_asset","")
  if asset not in ["woodland_flowers","woodland_fern","kitchen_herbs","flowers","leaf_litter"]:continue
  var p=Vector2(plant.position.x,plant.position.z)
  for rect in solids:
   if not rect.grow(.18).has_point(p):continue
   var candidates=[Vector2(rect.position.x-.35,p.y),Vector2(rect.end.x+.35,p.y),Vector2(p.x,rect.position.y-.35),Vector2(p.x,rect.end.y+.35)]
   candidates.sort_custom(func(a,b):return a.distance_squared_to(p)<b.distance_squared_to(p))
   for q in candidates:
    if solids.any(func(r):return r.grow(.15).has_point(q)):continue
    if not preload("res://scripts/compact_land.gd").contains(q):continue
    plant.position=world.ground_position(q);p=q;break
func _outdoor_mud():
 var centre=Vector2(1.65,-3.55)+Layout.site_shift("pigs");var builder=SurfaceTool.new();builder.begin(Mesh.PRIMITIVE_TRIANGLES)
 var points=[centre]
 for i in 32:
  var angle=i*TAU/32.;var extent=.96+sin(i*2.3)*.07+cos(i*.91)*.05;points.append(centre+Vector2(cos(angle)*.72,sin(angle)*.82)*extent)
 for i in 32:
  for p in [points[0],points[1+i],points[1+(i+1)%32]]:
   builder.set_uv((p-centre)/2.+Vector2(.5,.5));builder.add_vertex(world.ground_position(p)+Vector3(0,.009,0))
 builder.generate_normals();var node=MeshInstance3D.new();node.name="OutdoorPigWallow";node.mesh=builder.commit();node.material_override=world.material("warm_outdoor_pig_mud",Color("a08a67"));world.add_child(node)
 world.buildings.track("pigs",node)
 world.dressing_clearance.append(Rect2(centre-Vector2(.78,.87),Vector2(1.56,1.74)))

func _rabbit_life():
 # The complete rear fence sits behind the hutch; the hutch is not a fence.
 for old in [Vector2(14.05,-13.7),Vector2(11.25,-13.65)]:
  var pos:Vector2=old+Layout.site_shift("rabbits")
  var p=world.ground_position(pos)
  world.buildings.track("rabbits",world.model("forest_log",p,.25,.25))
  world.dressing_obstacles.append({"zone":"rabbits","rect":Rect2(pos-Vector2(.34,.21),Vector2(.68,.42))})
  world.dressing_clearance.append(Rect2(pos-Vector2(.36,.25),Vector2(.72,.5)))
 var point=Vector2(15.55,-14.35)+Layout.site_shift("rabbits")
 world.buildings.track("rabbits",world.model("hay_bundle",world.ground_position(point),.40,.12))
 world.dressing_obstacles.append({"zone":"rabbits","rect":Rect2(point-Vector2(.39,.30),Vector2(.78,.60))})
 for offset in [Vector2(-.43,.28),Vector2(-.25,.43),Vector2(.37,.36)]:
  world.buildings.track("rabbits",world.model("kitchen_herbs",world.ground_position(point+offset),.50))

# The newly authored workshop needs its door, annex and real working deck,
# not the old woodland dressing. Only generated props existing before the
# player's saved decorations are instantiated are eligible.
func _clear_forge(blockers:Array[Vector3])->void:
 var zones:=[Layout.FORGE_FLOOR_BOUNDS.grow(.26),Layout.FORGE_GALLERY_BOUNDS.grow(.26),Rect2(Layout.FORGE_APRON_CENTER-Layout.FORGE_APRON_HALF,Layout.FORGE_APRON_HALF*2.).grow(.14)]
 for prop in world.get_children():
  if not prop is Node3D or prop.has_meta("ranch_building"):continue
  var asset:String=prop.get_meta("source_asset","")
  if not (asset.begins_with("oak_") or asset.begins_with("rock_") or asset.begins_with("forest_") or asset in ["ranch_barrel","farm_crate","garden_cart","bench","bush","woodland_fern","woodland_flowers","leaf_litter","farm_tools","flowers"]):continue
  var box:AABB=world._geometry_bounds(prop)
  var rect:=Rect2(Vector2(box.position.x,box.position.z),Vector2(box.size.x,box.size.z))
  if not zones.any(func(area):return area.intersects(rect)):continue
  var p:=Vector2(prop.position.x,prop.position.z)
  for j in range(blockers.size()-1,-1,-1):
   if p.distance_to(Vector2(blockers[j].x,blockers[j].y))<.06:blockers.remove_at(j)
  world.placements=world.placements.filter(func(row):return row.point.distance_to(p)>.05)
  world.remove_child(prop);prop.queue_free()

func _clear_kitchen(blockers: Array[Vector3]):
 # The user's requested gap is a working kitchen, not another prop display.
 # Keep the two buildings; remove the old rock, tree, barrel, tools and paving.
 var area=Rect2(1.65,-5.25,5.40,5.25)
 for prop in world.get_children():
  if not prop is Node3D:continue
  var asset: String=prop.get_meta("source_asset","")
  if asset in ["cottage","farm_warehouse"] or asset.begins_with("shelter_") or asset.begins_with("home_"):continue
  var old=Vector2(prop.position.x,prop.position.z)
  if asset=="" or not area.has_point(old):continue
  for i in range(blockers.size()-1,-1,-1):
   if Vector2(blockers[i].x,blockers[i].y).distance_to(old)<.05:blockers.remove_at(i)
  for i in range(world.placements.size()-1,-1,-1):
   if world.placements[i]["asset"]==asset and world.placements[i]["point"].distance_to(old)<.05:world.placements.remove_at(i)
  prop.get_parent().remove_child(prop);prop.queue_free()
