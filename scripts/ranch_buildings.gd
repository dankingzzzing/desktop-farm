extends RefCounted

const Layout=preload("res://scripts/ranch_layout.gd")
const Wilds=preload("res://scripts/wilds_terrain.gd")
const Stream=preload("res://scripts/valley_stream.gd")
const RoadClearance=preload("res://scripts/road_clearance.gd")
const HouseWing=preload("res://scripts/farmhouse_wing.gd")
var house_wing_enabled:=false
var house_wing_blockers:Array[String]=[]
const SAVE_KEY:="building_offsets"
const TURN_KEY:="building_turns"
const ROTATABLE:=["farmhouse","warehouse"]
const PENS:=["cattle","sheep","pigs","poultry","rabbits"]
const FOUNDATION_EDGE:=.68
const CLEARANCE:=.11

var world: Node3D
var sites: Dictionary={}
var _offsets: Dictionary={}
var _turns: Dictionary={}
var _obstacles: Array[Rect2]=[]
var _fixed_clearance: Array[Rect2]=[]
var _owned_clearance: Array[Dictionary]=[]

func setup(land: Node3D) -> void:
 world=land
 _add("farm","菜园（南北区）",Layout.FARM_RECT)
 for section in range(Layout.field_for_plot(Layout.STARTING_PLOTS),Layout.FIELD_SECTIONS.size()):
  var field: Dictionary=Layout.FIELD_SECTIONS[section]
  _add(field.gate,field.name,field.rect,field.rect.grow_individual(.48,.08,.08,.08))
 for id in PENS:
  var pen: Dictionary=Layout.ZONES[id]
  _add(id,pen.name,pen.rect)
 for id in Layout.OUTPOSTS:
  var site: Dictionary=Layout.OUTPOSTS[id]
  _add(id,site.name,site.rect,site.rect.grow_individual(.48,.08,.08,.08))
 _add("farmhouse","农舍",Rect2(Layout.HOUSE-Vector2(2.18,1.93)*Layout.HOUSE_SCALE,Vector2(4.36,4.55)*Layout.HOUSE_SCALE))
 _add("warehouse","仓库",Rect2(Layout.WAREHOUSE-Vector2(2.55,.18),Vector2(5.10,3.98)))

func _add(id: String,title: String,rect: Rect2,base_footprint := Rect2()) -> void:
 sites[id]={"title":title,"rect":rect,"footprint":base_footprint if base_footprint.has_area() else rect,"members":[],"foundation":null}

func track(id: String,node: Node3D) -> void:
 if not sites.has(id):return
 node.set_meta("ranch_building",id)
 node.set_meta("batchable",false)
 sites[id].members.append({"node":node,"position":node.position,"basis":node.basis})

func displacement(id: String) -> Vector3:
 return _offsets.get(id,Vector3.ZERO)

func horizontal(id: String) -> Vector2:
 var shift:=displacement(id)
 return Vector2(shift.x,shift.z)

func translated_rect(id: String,rect: Rect2) -> Rect2:
 return proposed_rect(id,rect,horizontal(id),turns(id))

func turns(id:String)->int:
 return int(_turns.get(id,0))

# Positions, bounds, models and pickers all use the same quarter-turn pivot.
func pose(id:String,shift:Vector3,q:int)->Transform3D:
 if q==0 or not sites.has(id):return Transform3D(Basis.IDENTITY,shift)
 var p:Vector2=sites[id].rect.get_center()
 var center:=Vector3(p.x,0.,p.y)
 var axis:=Basis(Vector3.UP,(q%4)*PI*.5)
 return Transform3D(axis,center+shift-axis*center)

func pose_for(id:String)->Transform3D:
 return pose(id,displacement(id),turns(id))

func map_point(id:String,p:Vector2)->Vector2:
 var result:=pose_for(id)*Vector3(p.x,0.,p.y)
 return Vector2(result.x,result.z)

func proposed_rect(id:String,rect:Rect2,target:Vector2,q:int)->Rect2:
 if q==0:return Rect2(rect.position+target,rect.size)
 var transform:=pose(id,Vector3(target.x,0,target.y),q)
 var mid:=rect.get_center()
 var centre:=transform*Vector3(mid.x,0,mid.y)
 var size:=Vector2(rect.size.y,rect.size.x) if q%2 else rect.size
 return Rect2(Vector2(centre.x,centre.z)-size*.5,size)

func oriented_half(id:String,half:Vector2)->Vector2:
 return Vector2(half.y,half.x) if turns(id)%2 else half

func footprint(id: String) -> Rect2:
 return translated_rect(id,sites[id].footprint)

func authored_site_at(point: Vector2) -> String:
 for id in sites:
  if Rect2(sites[id].footprint).has_point(point):return id
 return ""

func _flat_box(bounds: AABB) -> Rect2:
 return Rect2(Vector2(bounds.position.x,bounds.position.z),Vector2(bounds.size.x,bounds.size.z))

func _circle_box(point: Vector2,radius: float) -> Rect2:
 return Rect2(point-Vector2.ONE*radius,Vector2.ONE*radius*2.)

func prepare_obstacles() -> void:
 # Preserve authored furniture footprints alongside the building they serve.
 for site in sites.values():
  for member in site.members:
   if is_instance_valid(member.node):
    member.position=member.node.position
    member.basis=member.node.basis
 for area in world.dressing_clearance:
  if area==HouseWing.reserve_rect():continue # guarded extension, not an existing obstruction
  var id: String=world.homestead.clearance_owner.get(area,authored_site_at(area.get_center()))
  if not sites.has(id):_fixed_clearance.append(area)
  else:_owned_clearance.append({"id":id,"rect":area})
 # Do not fill the empty corners between a site and its separate equipment.
 for id in sites:
  var parts: Array[Rect2]=[sites[id].footprint]
  var support: Rect2=sites[id].footprint
  for row in _owned_clearance:
   if row.id!=id or not world.homestead.clearance_owner.has(row.rect):continue
   support=support.merge(row.rect)
   if not parts[0].encloses(row.rect):parts.append(row.rect.grow(-.04))
  sites[id].parts=parts
  sites[id].foundation_rect=support
  if id=="farmhouse":
   sites[id].base_parts=parts.duplicate()
   sites[id].base_foundation=support
 _obstacles.assign(_fixed_clearance)
 for p in Layout.COURTYARD_LAMPS:_obstacles.append(_circle_box(p,.17))
 for id in ["companions","meadow"]:
  _obstacles.append(Layout.ZONES[id].rect)
 var meadow: Dictionary=Layout.SHELTERS.meadow
 _obstacles.append(Rect2(meadow.position-Vector2(meadow.width*.5,0),Vector2(meadow.width,meadow.depth)))
 for key in Layout.PET_HOMES:
  _obstacles.append(_flat_box(world._geometry_bounds(world.pet_home_nodes[key])))
 _obstacles.append(_circle_box(Layout.MILL,1.8))
 _obstacles.append(world.kitchen.worktop_footprint())
 _obstacles.append(Layout.FORGE_FLOOR_BOUNDS.grow(.30))
 _obstacles.append(Layout.FORGE_GALLERY_BOUNDS.grow(.20))
 _obstacles.append(Rect2(Layout.FORGE_APRON_CENTER-Layout.FORGE_APRON_HALF,Layout.FORGE_APRON_HALF*2.))
 _obstacles.append_array(world.shrub_obstacles)
 for child in world.get_children():
  if not child is Node3D or child.has_meta("ranch_building"):continue
  var asset: String=child.get_meta("source_asset","")
  if asset.begins_with("oak_"):
   _obstacles.append(_circle_box(Vector2(child.position.x,child.position.z),.32*maxf(child.scale.x,child.scale.z)))
  elif asset.begins_with("rock_") or asset in ["forest_log","forest_stump","ranch_barrel","farm_crate","garden_cart","bench","ranch_well"]:
   var rect:=_flat_box(world._geometry_bounds(child))
   if rect.has_area():_obstacles.append(rect)
 for animal in world.details.wildlife.animals:
  _obstacles.append(_circle_box(animal.home,.80))

func reserve_fixed(area:Rect2)->void:
 _obstacles.append(area)
 _fixed_clearance.append(area)

func clearance_rects() -> Array[Rect2]:
 var result:=_fixed_clearance.duplicate()
 for entry in _owned_clearance:result.append(translated_rect(entry.id,entry.rect))
 return result

func yard_space(p: Vector2,radius: float,road: bool) -> String:
 if not p.is_finite() or not Wilds.contains(p):return "已超出陆地"
 if not road and RoadClearance.all_edge(p)<radius+RoadClearance.EDGE_BUFFER:return "请留出道路完整通行宽度"
 if Wilds.in_lake_margin(p,radius+.3) or Layout.pond_distance(p)<radius+.1 or Stream.sample(p).x<radius+.2 or Stream.inlet_distance(p)<radius+.2:
  return "请离水岸远一些"
 var area:=_circle_box(p,radius)
 if is_instance_valid(world.creek_crossing) and world.creek_crossing.protection_intersects(area):return "请留出石桥、桥头与座椅通行空间"
 var low:=INF
 var high:=-INF
 for corner in [area.position,area.end,Vector2(area.position.x,area.end.y),Vector2(area.end.x,area.position.y)]:
  if not Wilds.contains(corner):return "请留在陆地内"
  var y: float=world.walk_height_at(corner.x,corner.y)
  low=minf(low,y)
  high=maxf(high,y)
 if high-low>(.25 if road else .18):return "坡度太大"
 for id in sites:
  if area.intersects(translated_rect(id,sites[id].foundation_rect)):return "与%s重叠"%sites[id].title
 for obstacle in _obstacles:
  if obstacle.intersects(area):return "这里有树石或固定设施"
 for row in _owned_clearance:
  if translated_rect(row.id,row.rect).intersects(area):return "请给设施留出空位"
 if not road and Farm.yard.overlaps(area):return "请给小路留出空间"
 return ""

func _valid_saved_offset(value: Variant, allow_rotation_y:=false) -> Vector3:
 if not value is Array or value.size()!=3:return Vector3.ZERO
 for coordinate in value:
  if not (coordinate is int or coordinate is float) or not is_finite(float(coordinate)):return Vector3.ZERO
 var delta:=Vector3(value[0],value[1],value[2])
 if absf(delta.x)>120. or absf(delta.z)>120. or absf(delta.y)>16.:return Vector3.ZERO
 if not allow_rotation_y and delta.x==0. and delta.z==0.:return Vector3.ZERO
 return delta

func restore() -> void:
 var saved:Variant=Farm.layout_migration_plan.get("offsets",{}) if Farm.layout_migration_pending else Farm.progress_data.get(SAVE_KEY,{})
 var orientations:Variant=Farm.progress_data.get(TURN_KEY,{})
 if saved is Dictionary:
  for id in sites:
   var raw:Variant=orientations.get(id,0) if orientations is Dictionary and id in ROTATABLE else 0
   var q:=int(raw) if (raw is int or raw is float) and is_finite(float(raw)) and float(raw)>=0. and float(raw)<=3. and float(raw)==floorf(float(raw)) else 0
   var delta:=_valid_saved_offset(saved.get(id),q!=0)
   if delta==Vector3.ZERO and q==0:continue
   var center: Vector2=sites[id].rect.get_center()+Vector2(delta.x,delta.z)
   if Wilds.contains(center):_apply(id,delta,q)
 _resolve_house_wing()
 world.homestead.sync_layout()
 _update_ground_materials()

# Load old custom positions unchanged; if there is no legal room for new
# geometry, retain the complete original cottage. The proposed extension is
# never a reason to delete/shift a paid road, placed object, or building.
func _resolve_house_wing() -> void:
 if not sites.has("farmhouse") or not sites.farmhouse.has("base_parts"):return
 var id:="farmhouse"
 var reserve:=HouseWing.reserve_rect()
 var rect:=translated_rect(id,reserve)
 house_wing_blockers.clear()
 var clear:=not Farm.yard.overlaps(rect.grow(.06)) and not RoadClearance.intersects(rect,.12,true)
 if not clear:house_wing_blockers.append("paving/road")
 for other in sites:
  if other==id:continue
  for part in sites[other].parts:
   if rect.grow(CLEARANCE).intersects(translated_rect(other,part)):
    clear=false;house_wing_blockers.append("building "+str(other))
 for obstacle in _obstacles:
  if rect.intersects(obstacle.grow(.06)):
   clear=false;house_wing_blockers.append("obstacle "+str(obstacle))
 for row in _owned_clearance:
  if row.id!=id and rect.intersects(translated_rect(row.id,row.rect).grow(.06)):
   clear=false;house_wing_blockers.append("owned "+str(row.id))
 for decor in Farm.progress_data.get("decor",[]):
  var spec:Dictionary=Farm.journey.DECOR.get(decor.get("key",""),{})
  if rect.grow(float(spec.get("radius",.4))+.08).has_point(Vector2(decor.x,decor.z)):
   clear=false;house_wing_blockers.append("decoration")
 for x in [rect.position.x,rect.end.x,rect.get_center().x]:
  for z in [rect.position.y,rect.end.y,rect.get_center().y]:
   var p:=Vector2(x,z)
   if not Wilds.contains(p) or Wilds.in_lake_margin(p,.40) or Layout.pond_distance(p)<.36 or Stream.sample(p).x<.34 or Stream.inlet_distance(p)<.34:clear=false
 if is_instance_valid(world.creek_crossing) and world.creek_crossing.protection_intersects(rect):clear=false
 if clear and game_player_inside_wing(rect):clear=false
 var site:Dictionary=sites[id]
 var changed:=clear!=house_wing_enabled
 house_wing_enabled=clear
 site.parts=site.base_parts.duplicate()
 site.foundation_rect=site.base_foundation
 if clear:
  site.parts.append(reserve)
  site.foundation_rect=Rect2(site.foundation_rect).merge(reserve)
 if changed:_build_foundation(id)

func game_player_inside_wing(rect:Rect2)->bool:
 # No player exists during initial world assembly. A live F9 move must not
 # materialize a wall around the player while recovering a previously blocked wing.
 var parent:=world.get_parent()
 if parent==null:return false
 var player:Variant=parent.get("field_control")
 if not is_instance_valid(player) or not player.active:return false
 return rect.grow(.25).has_point(Vector2(player.position.x,player.position.z))

func _decor_changes(id: String,target: Vector2,q:int) -> Dictionary:
 var source:=footprint(id)
 var tx:=pose(id,Vector3(target.x,displacement(id).y,target.y),q)*pose_for(id).affine_inverse()
 var rows: Array=Farm.progress_data.get("decor",[])
 var carried: Dictionary={}
 var updated:=rows.duplicate(true)
 for i in rows.size():
  var row: Dictionary=rows[i]
  if not source.has_point(Vector2(row.x,row.z)):continue
  carried[i]=true
  var at:=tx*Vector3(row.x,0.,row.z)
  updated[i].x=at.x
  updated[i].z=at.z
  if q!=turns(id):updated[i].yaw=wrapf(float(row.get("yaw",0.))+(q-turns(id))*PI*.5,-PI,PI)
 return {"carried":carried,"rows":updated}

func check(id: String,target: Vector2,residents: Node3D=null,requested_turn:int=-1) -> Dictionary:
 if not sites.has(id) or not target.is_finite():return {"error":"无法定位建筑"}
 var q:=turns(id) if requested_turn<0 else posmod(requested_turn,4)
 if q and id not in ROTATABLE:return {"error":"连续田区与牧圈只可整体搬迁"}
 var authored:=target==Vector2.ZERO and q==0
 var source: Rect2=sites[id].foundation_rect
 var area:=proposed_rect(id,source,target,q)
 if target.abs().x>120. or target.abs().y>120.:return {"error":"超出可建设的陆地"}
 if target.is_equal_approx(horizontal(id)) and q==turns(id):return {"shift":displacement(id)}
 var decor:=_decor_changes(id,target,q)
 for index in decor.carried:
  var row: Dictionary=decor.rows[index]
  var radius: float=Farm.journey.DECOR[row.key].radius
  area=area.merge(_circle_box(Vector2(row.x,row.z),radius))
 var moving: Array[Rect2]=[]
 if id=="farmhouse" and house_wing_enabled and RoadClearance.intersects(proposed_rect(id,HouseWing.reserve_rect(),target,q),.12,true):
  return {"error":"农舍新翼必须留出道路通行空间"}
 if Farm.yard.overlaps(area):return {"error":"与自铺道路重叠，请先收起路面"}
 for part in sites[id].parts:moving.append(proposed_rect(id,part,target,q).grow(CLEARANCE))
 for index in decor.carried:
  var row: Dictionary=decor.rows[index]
  moving.append(_circle_box(Vector2(row.x,row.z),Farm.journey.DECOR[row.key].radius+CLEARANCE))
 for rect in moving:
  if is_instance_valid(world.creek_crossing) and world.creek_crossing.protection_intersects(rect):return {"error":"建筑不能阻断石桥及桥头座椅"}
  for other in sites:
   if other==id:continue
   # Hand-placed neighbours were composed together. Still test relocated neighbours.
   if authored and not _offsets.has(other):continue
   for part in sites[other].parts:
    if rect.intersects(translated_rect(other,part)):return {"error":"与%s重叠"%sites[other].title}
  if not authored:
   for obstacle in _obstacles:
    if rect.intersects(obstacle):return {"error":"目标有树木、岩石或固定设施"}
   for row in _owned_clearance:
    if row.id==id or world.homestead.clearance_owner.has(row.rect):continue
    if rect.intersects(translated_rect(row.id,row.rect)):return {"error":"目标有其他建筑的设施"}
 var decorations: Array=Farm.progress_data.get("decor",[])
 for i in decorations.size():
  if decor.carried.has(i):continue
  var row: Dictionary=decorations[i]
  var radius: float=Farm.journey.DECOR[row.key].radius
  if area.grow(CLEARANCE).intersects(_circle_box(Vector2(row.x,row.z),radius)):
   return {"error":"目标有已摆放的装饰"}
 if residents:
  for actor in residents.get_children():
   if world.animal_zone(actor.habitat_key)==id:continue
   if area.grow(actor.radius).has_point(Vector2(actor.position.x,actor.position.z)):
    return {"error":"目标有其他动物"}
  var player: Node3D=residents.get_parent().field_control
  if player:
   var point:=Vector2(player.position.x,player.position.z)
   if area.grow(.25).has_point(point) and not footprint(id).has_point(point):
    return {"error":"目标有玩家角色"}
 for wild in world.details.wildlife.animals:
  var node: Node3D=wild.node
  if node.is_visible_in_tree() and area.grow(float(wild.radius)).has_point(Vector2(node.global_position.x,node.global_position.z)):
   return {"error":"目标有野生动物"}
 if authored:return {"shift":Vector3.ZERO}
 return _check_ground(id,area,target,q)

func _check_ground(id:String,destination: Rect2,target: Vector2,q:int) -> Dictionary:
 var area:=destination.grow(.18)
 var inverse:=pose(id,Vector3(target.x,0.,target.y),q).affine_inverse()
 var columns:=ceili(area.size.x/.68)
 var rows:=ceili(area.size.y/.68)
 var low:=INF
 var high:=-INF
 for j in rows+1:
  for i in columns+1:
   var point:=area.position+area.size*Vector2(float(i)/columns,float(j)/rows)
   var base:=inverse*Vector3(point.x,0.,point.y)
   if not Wilds.contains(point):return {"error":"超出可建设的陆地"}
   if Wilds.in_lake_margin(point,.60) or Layout.pond_distance(point)<.36 or Stream.sample(point).x<.34 or Stream.inlet_distance(point)<.34:
    return {"error":"目标与水域重叠"}
   var height_difference: float=world.height_at(point.x,point.y)-world.height_at(base.x,base.z)
   low=minf(low,height_difference)
   high=maxf(high,height_difference)
 if high-low>.83:return {"error":"地面落差太大"}
 return {"shift":Vector3(target.x,high+.014,target.y)}

func commit(id: String,target: Vector2,game: Node3D,requested_turn:int=-1) -> Dictionary:
 var q:=turns(id) if requested_turn<0 else posmod(requested_turn,4)
 var result:=check(id,target,game.residents,q)
 if result.has("error"):return result
 var shift: Vector3=result.shift
 var delta:=shift-displacement(id)
 if delta.is_zero_approx() and q==turns(id):return {"unchanged":true}
 var tx:=pose(id,shift,q)*pose_for(id).affine_inverse()
 var source:=footprint(id)
 var previous: Variant=Farm.progress_data.get(SAVE_KEY)
 var offsets: Dictionary=previous.duplicate(true) if previous is Dictionary else {}
 if shift==Vector3.ZERO:offsets.erase(id)
 else:offsets[id]=[shift.x,shift.y,shift.z]
 var decor:=_decor_changes(id,target,q)
 var old_decor: Variant=Farm.progress_data.get("decor")
 var before_turns:Variant=Farm.progress_data.get(TURN_KEY)
 var orientations:Dictionary=before_turns.duplicate(true) if before_turns is Dictionary else {}
 if q:orientations[id]=q
 else:orientations.erase(id)
 if orientations.is_empty():Farm.progress_data.erase(TURN_KEY)
 else:Farm.progress_data[TURN_KEY]=orientations
 Farm.progress_data[SAVE_KEY]=offsets
 if not decor.carried.is_empty():Farm.progress_data["decor"]=decor.rows
 if not Farm.save_game():
  if before_turns==null:Farm.progress_data.erase(TURN_KEY)
  else:Farm.progress_data[TURN_KEY]=before_turns
  if previous==null:Farm.progress_data.erase(SAVE_KEY)
  else:Farm.progress_data[SAVE_KEY]=previous
  if not decor.carried.is_empty():Farm.progress_data["decor"]=old_decor
  return {"error":"存档写入失败，建筑仍在原位"}
 _apply(id,shift,q)
 _resolve_house_wing()
 if id=="farmhouse" and is_instance_valid(world.homestead.farmhouse_door):world.homestead.farmhouse_door.sync()
 world.homestead.sync_layout()
 _update_ground_materials()
 for actor in game.residents.get_children():
  if world.animal_zone(actor.habitat_key)==id:actor.relocate_habitat(delta)
 var player: Node3D=game.field_control
 if source.has_point(Vector2(player.position.x,player.position.z)):player.position=tx*player.position
 player.refresh_solids()
 game.roof_visibility.relocate(id,delta)
 if Rect2(preload("res://scripts/duck_waterways.gd").BOUNDS).intersects(source.merge(footprint(id))):world.duck_waterways.grids.clear()
 preload("res://scripts/companion_adventures.gd").invalidate_layout(world)
 game.decorating.refresh_navigation()
 game.decorating.rebuild_roads(true)
 Farm.changed.emit()
 return result

func _apply(id: String,shift: Vector3,q:int=0) -> void:
 var delta:=shift-displacement(id)
 if q:_turns[id]=q
 else:_turns.erase(id)
 if shift==Vector3.ZERO and q==0:_offsets.erase(id)
 else:_offsets[id]=shift
 var tx:=pose(id,shift,q)
 for member in sites[id].members:
  if not is_instance_valid(member.node):continue
  var node: Node3D=member.node
  if node.is_queued_for_deletion():continue
  if id in ROTATABLE:node.transform=tx*Transform3D(member.basis,member.position)
  else:node.position=member.position+shift
 for entry in world.gates.entries:
  if entry.get("building")==id:entry.centre+=delta
 for facility in world._facilities_by_zone.get(id,[]):
  facility.position=Layout.zone_data(id)[facility.role]+horizontal(id)
  facility.top_y+=delta.y
 world._obstacle_cache.clear()
 _build_foundation(id)

func _foundation_height(id: String,point: Vector2,terrain: float) -> float:
 var base:=point-horizontal(id)
 if turns(id)!=0:
  var local:=pose_for(id).affine_inverse()*Vector3(point.x,0.,point.y)
  base=Vector2(local.x,local.z)
 var rect: Rect2=sites[id].foundation_rect
 var distance:=base.distance_to(base.clamp(rect.position,rect.end))
 var height: float=world.height_at(base.x,base.y)+displacement(id).y
 return lerpf(maxf(terrain,height),terrain,smoothstep(0.,FOUNDATION_EDGE,distance))

func walk_height(point: Vector2,terrain: float) -> float:
 for id in _offsets:
  if translated_rect(id,sites[id].foundation_rect).grow(FOUNDATION_EDGE).has_point(point):
   terrain=_foundation_height(id,point,terrain)
 return terrain

func _build_foundation(id: String) -> void:
 var old: MeshInstance3D=sites[id].foundation
 if is_instance_valid(old):
  var cut:=old.get_node_or_null("DesktopYardCut")
  if cut:world.island_edges.erase(cut)
  old.hide()
  old.queue_free()
 sites[id].foundation=null
 if not _offsets.has(id):return
 var area:=translated_rect(id,sites[id].foundation_rect).grow(FOUNDATION_EDGE)
 var across:=ceili(area.size.x/.32)
 var down:=ceili(area.size.y/.32)
 var vertices:=PackedVector3Array()
 for z in down+1:
  for x in across+1:
   var p:=area.position+area.size*Vector2(float(x)/across,float(z)/down)
   var y:=_foundation_height(id,p,world.height_at(p.x,p.y))
   vertices.append(Vector3(p.x,y+.006,p.y))
 var surface:=SurfaceTool.new()
 surface.begin(Mesh.PRIMITIVE_TRIANGLES)
 for z in down:
  for x in across:
   var a:=z*(across+1)+x
   var b:=a+across+1
   for index in [a,a+1,b+1,a,b+1,b]:surface.add_vertex(vertices[index])
 surface.generate_normals()
 var foundation:=MeshInstance3D.new()
 foundation.name="GroundFor_"+id
 foundation.mesh=surface.commit()
 foundation.material_override=world.ground_material
 foundation.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
 world.add_child(foundation)
 sites[id].foundation=foundation
 if id=="rabbits":
  # F9 can relocate the yard beyond the desktop island. Its existing foundation
  # supplies the grass; use that exact grid perimeter for the matching cut edge.
  var rim: Array=[]
  var stride:=across+1
  for segment in [[across,-1,across],[0,stride,down],[stride*down,1,across],[vertices.size()-1,-stride,down]]:
   for i in segment[2]:
    var point:=vertices[segment[0]+i*segment[1]]
    rim.append([point.x,point.z])
  var cut:=preload("res://scripts/compact_land.gd").edge(world,rim,world.get_meta("cut_earth_material"))
  cut.name="DesktopYardCut"
  # The foundation outer row samples the terrain at +.006; edge() starts at +.001.
  cut.position.y=.005
  foundation.add_child(cut)
  world.island_edges.append(cut)
  cut.visible=not world.background_land.visible

func _update_ground_materials() -> void:
 world.update_cultivated_positions()
 var rectangles:=PackedVector4Array()
 for id in _offsets:
  var rect:=translated_rect(id,sites[id].foundation_rect)
  rectangles.append(Vector4(rect.get_center().x,rect.get_center().y,rect.size.x*.5,rect.size.y*.5))
 rectangles.resize(15)
 if world.details and world.details.margin_material:
  world.details.margin_material.set_shader_parameter("relocated_ground",rectangles)
  world.details.margin_material.set_shader_parameter("relocated_ground_count",_offsets.size())
 for material in [world.ground_material,world.grass_material,world.forest_grass_material]:
  if not material is ShaderMaterial:continue
  material.set_shader_parameter("relocated_ground",rectangles)
  material.set_shader_parameter("relocated_ground_count",_offsets.size())
  material.set_shader_parameter("pig_wallow_shift",horizontal("pigs")+Layout.site_shift("pigs"))
  material.set_shader_parameter("hen_yard_shift",horizontal("poultry")+Layout.site_shift("poultry"))
  material.set_shader_parameter("garden_shift",horizontal("farm"))

func keep_clear(point: Vector2,radius: float) -> bool:
 # Wildlife navigation only reaches the northern edge of the home island.
 for id in _offsets:
  if footprint(id).grow(radius).has_point(point):return false
 return true
