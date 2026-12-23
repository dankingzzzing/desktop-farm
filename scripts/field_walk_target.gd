extends RefCounted

# The ranch is built from render meshes and custom movement bounds, not
# PhysicsBodies. Compare hits on the centre ray, then check reach and blockers.
const Layout=preload("res://scripts/ranch_layout.gd")
var field: Node3D
var world: Node3D
var _eye_height: float
var _eye: Vector3
var _ray: Vector3
var _closest: float
var _choice: Dictionary

func setup(player: Node3D,eye_height: float) -> void:
 _eye_height=eye_height
 field=player
 world=field.world

func find() -> Dictionary:
 if field.airborne or Farm.paused:return {}
 _eye=world.camera.global_position
 _ray=-world.camera.global_basis.z
 _closest=2.65
 _choice={}
 _gates()
 _animals()
 _plots()
 _work()
 _bedding()
 var seat:Dictionary=field.rest.trace(_eye,_ray)
 if not seat.is_empty():_offer(seat,seat.distance)
 if _choice.is_empty() or not reachable(_choice):return {}
 return _choice

# A moving animal or a newly-ready harvest must not silently replace the
# last prompt between rendering that frame and receiving the button press.
func same(a: Dictionary,b: Dictionary) -> bool:
 return not a.is_empty() and not b.is_empty() and a.kind==b.kind and a.id==b.id and a.label==b.label and a.get("slot")==b.get("slot") and a.get("resident_instance")==b.get("resident_instance")

func _hit(item: Dictionary,half: Vector3,offset:=Vector3.ZERO) -> void:
 var center: Vector3=item.point+offset
 var contact: Variant=AABB(center-half,half*2.).intersects_ray(_eye,_ray)
 if contact!=null:_offer(item,_eye.distance_to(contact))

# Lapidary caps and its counter are thin front-to-back, not on a fixed
# world axis. Test their local bounds along the true workshop facing.
func _hit_lapidary(item:Dictionary,half:Vector3)->void:
 var bench:Node3D=world.lapidary_workshop
 var center:Vector3=bench.to_local(item.point)
 var local_eye:=bench.to_local(_eye)
 var local_ray:=bench.global_basis.inverse()*_ray
 var contact:Variant=AABB(center-half,half*2.).intersects_ray(local_eye,local_ray)
 if contact!=null:_offer(item,_eye.distance_to(bench.to_global(contact)))

func _offer(item: Dictionary,depth: float) -> void:
 if depth<.001 or depth>=_closest:return
 _closest=depth
 _choice=item

func _gates() -> void:
 for gate in world.gates.entries:
  if not field.can_reach(gate.centre,1.50):continue
  var item:={"kind":"gate","id":gate.zone,"gate":gate,"point":gate.centre,"label":world.gates.action_text(gate),"reach":1.50}
  # Read the same sloped moving leaf as pointer picking. An open passage is
  # not a target, and the visible lower edge of the rabbit gate still is.
  for hinge in gate.hinges:
   var hit: Variant=world.gates.leaf_hit(gate,hinge,_eye,_ray)
   if hit==null:continue
   var leaf: Dictionary=item.duplicate()
   leaf["point"]=hit
   _offer(leaf,_eye.distance_to(leaf.point))

func _animals() -> void:
 for actor in field.game.residents.get_children():
  if actor.field_handled or not actor.is_visible_in_tree() or not field.can_reach(actor.position,1.64):continue
  var data: Dictionary=actor.data
  var product: String=Farm.CATALOG[data.type].get("product","")
  var collect: bool=int(data.get("ready",0))>0 and not Farm.is_baby(data) and product in ["milk","goat_milk","egg","duck_egg","wool"]
  var radius:=maxf(.15,actor.radius)
  var label: String="收取 "+Farm.PRODUCTS[product].name if collect else "摸摸 "+str(data.name)
  _hit({"kind":"animal" if collect else "pet","id":actor.animal_id,"resident_instance":actor.get_instance_id(),
   "point":actor.position+Vector3.UP*actor.height*.50,"label":label,"reach":1.64},
   Vector3(radius,maxf(.12,actor.height*.50),radius))

func _plots() -> void:
 var at:=Vector2(field.position.x,field.position.z)
 for index in Farm.plots.size():
  if not Farm.construction.plot_open(index):continue
  var soil: Vector3=world.plot_position(index)
  if at.distance_squared_to(Vector2(soil.x,soil.z))>1.7*1.7:continue
  var plot: Dictionary=Farm.plots[index]
  var kind: String=plot.crop
  var item: Dictionary=field.plot_prompt(index,soil+Vector3.UP*.12)
  var scale:=Layout.plot_scale(index)
  var half:=Vector3(.95*scale.x,.07,.99*scale.y)
  _hit(item,half,Vector3.DOWN*.04)
  if kind!="":
   # Keep the canopy narrower than the soil bed. A tall crop directly under
   # the farmer must not swallow the forward ray intended for the next bed.
   var h:=clampf(float(Farm.CROP_DATA[kind].height)*(.45+.55*float(plot.progress)),.12,1.35)
   var crown:=AABB(soil+Vector3(-.68,.10,-.69),Vector3(1.36,h,1.38))
   if not crown.has_point(_eye):
    var hit: Variant=crown.intersects_ray(_eye,_ray)
    if hit!=null:_offer(item,_eye.distance_to(hit))
  for slot in world.garden.care_targets[index]:
   var box: AABB=slot.box
   box.position+=world.buildings.displacement(Layout.field_building(Layout.field_for_plot(index)))
   var hit: Variant=box.grow(.045).intersects_ray(_eye,_ray)
   if hit==null:continue
   var depth:=_eye.distance_to(hit)
   if _choice.get("kind")=="plot" and _choice.id==index:depth=minf(depth,_closest-.0001)
   _offer({"kind":"care","id":index,"slot":slot.slot,"hazard":slot.kind,"point":box.get_center(),
    "label":"拔草" if slot.kind=="weed" else "捉虫","reach":2.65},depth)

func _bedding()->void:
 var pen_yard:Node3D=world.homestead.pen_litter
 for pen:String in pen_yard.piles:
  var patch:Node3D=pen_yard.piles[pen]
  if not patch.is_visible_in_tree() or not field.can_reach(patch.global_position,1.56):continue
  var count:=mini(int(Farm.compost.ready_in_pen(pen)),int(Farm.compost.bucket_room()))
  var pnt:=patch.global_position+Vector3.UP*.088
  _hit({"kind":"pen_litter","id":pen,"point":pnt,"reach":1.56,"enabled":count>0,
   "label":"铲起粪料 ×%d"%count if count>0 else "粪料桶已满 · 先去投料"},Vector3(.245,.10,.205))
 var bin:Node3D=world.homestead.compost_yard
 if not bin.is_visible_in_tree():return
 var pnt:=bin.to_global(Vector3(0.,.45,.28))
 if not field.can_reach(pnt,1.62):return
 var state:Dictionary=Farm.compost.world_bin()
 _hit({"kind":"compost_yard","id":state.stage,"point":pnt,"reach":1.62,"enabled":state.enabled,"label":state.label},Vector3(.44,.42,.40))

func _work() -> void:
 if world.service_roads and world.service_roads.yard:
  var freight:Dictionary=world.service_roads.yard.offering()
  if not freight.is_empty():_hit(freight,Vector3(.18,.105,.15))
 var field_game: Node3D=field.game
 var yard: Node=field_game.decorating
 var depth: float=yard.flower_depth(_eye,_ray)
 if depth<_closest:
  var house: Node3D=yard.greenhouse
  _offer({"kind":"flowers","id":house.get_instance_id(),"point":house.position+Vector3.UP*.8,
   "reach":2.35,"label":"收花" if Farm.yard.nursery.phase()==3 else "照看花房"},depth)
 for id in world.homestead.interaction_ids:
  if not field.can_reach(world.homestead.point(id),1.47):continue
  var item: Dictionary=world.homestead.interaction(id)
  if item.is_empty():continue
  var half: Vector3=item.get("half",Vector3(.43,.36,.39) if item.kind=="material" else Vector3(.27,.36,.15))
  _hit(item,half,Vector3.DOWN*.15)
 var nest: Dictionary=world.nests.hit(_eye,_ray)
 if not nest.is_empty() and nest.distance<1.55:
  _offer({"kind":"nest","id":nest.type,"point":_eye+_ray*float(nest.distance),"label":"捡蛋"},nest.distance)
 for hive in world.apiary.hives:
  if not hive.is_visible_in_tree():continue
  var front: Vector3=hive.global_position+hive.global_basis.z*.42
  if not field.can_reach(front,1.52):continue
  var id: int=hive.get_meta("apiary_index")
  var n: int=Farm.apiary.state(Farm,id).get("ready",0)
  _hit({"kind":"hive","id":id,"point":front+Vector3.UP*.51,
   "label":"收取蜂蜜 ×%d"%n if n>0 else "查看蜂箱"},Vector3(.36,.50,.38))
 var valve: Dictionary=world.garden.automation_world.irrigation_valve_trace(_eye,_ray,field.position)
 if not valve.is_empty() and field.can_reach(valve.point,2.15):
  var valve_option: Dictionary=field.irrigation_valve_prompt(valve.section,valve.point)
  if not valve_option.is_empty():_offer(valve_option,float(valve.distance))
 # Distinct physical motor rocker: normal 1P reticle/reach/occlusion rules.
 for section:int in world.garden.automation_world._pipes:
  var motor:Vector3=world.garden.automation_world.pump_switch_position(section)
  if not motor.is_finite() or not field.can_reach(motor,2.15):continue
  var st:Dictionary=Farm.irrigation_network_state(section)
  if st.get("supply",{}).is_empty():continue
  _hit({"kind":"irrigation_power","id":section,"point":motor,"reach":2.15,"enabled":st.editable,
   "label":"启动水泵" if st.supply.get("stopped",false) else "停止水泵"},Vector3(.092,.082,.085))
 for section in world.garden.field_fixtures:
  var point: Vector3=world.garden.field_fixtures[section].global_position
  if field.can_reach(point,1.55):
   _hit({"kind":"field_sign","id":section,"point":point,"label":"查看"+str(Layout.FIELD_SECTIONS[section].name)},world.garden.Props.FIELD_HALF)
 for id in Layout.OUTPOSTS:
  var point: Vector3=world.outpost_view.service_position(id)
  if field.can_reach(point,1.74):
   _hit({"kind":"outpost_sign","id":id,"point":point,"label":"查看"+str(Layout.OUTPOSTS[id].name)},world.outpost_view.Props.PASTURE_HALF)
 if is_instance_valid(field.mailbox) and field.can_reach(field.mailbox.position,1.64):
  _hit({"kind":"mail","id":"mail","point":field.mailbox.position+Vector3.UP*.84,"label":"打开信箱"},Vector3(.24,.46,.27))
 if is_instance_valid(field.story_pickup):
  var garage: Dictionary=field.story_pickup.contact.garage(field)
  if not garage.is_empty():_offer(garage,field.story_pickup.contact.ray_depth(_eye,_ray))
 if world.kitchen.visible and world.kitchen.can_use_from(field.position):
  _hit({"kind":"kitchen","id":"kitchen","point":world.kitchen.position+Vector3(0.,1.10,-.03),"label":"使用厨房"},Vector3(1.22,.5,.44))
 if world.lapidary_workshop and world.lapidary_workshop.is_near(field.position):
  var saw:Node3D=world.lapidary_workshop.free_saw
  var on_entry:=false
  if is_instance_valid(saw) and is_instance_valid(saw.entry) and saw.entry.is_visible_in_tree():
   var before:=_closest
   _hit_lapidary({"kind":"lapidary_free_saw","id":"free_saw","point":world.lapidary_workshop.saw_entry_point(),"label":"进入自由切割工位"},Vector3(.13,.07,.038))
   on_entry=_closest<before
  var finisher:Node3D=world.lapidary_workshop.finishing
  if is_instance_valid(finisher) and is_instance_valid(finisher.entry) and finisher.entry.is_visible_in_tree():
   var before:=_closest
   _hit_lapidary({"kind":"lapidary_finishing","id":"finishing","point":world.lapidary_workshop.finish_entry_point(),"label":"进入磨抛鉴定工位"},Vector3(.13,.043,.037))
   on_entry=on_entry or _closest<before
  var shop:Node3D=world.lapidary_workshop
  if shop.large_hall:
   var before:=_closest
   _hit_lapidary({"kind":"lapidary_storage","id":"raw_stock","point":shop.storage_entry_point(),"label":"核对当前原石与切件"},Vector3(.25,.083,.028))
   if is_instance_valid(shop.appraisal_tab) and shop.appraisal_tab.is_visible_in_tree():
    _hit_lapidary({"kind":"lapidary_appraisal","id":"mineral_loupe","point":shop.appraisal_entry_point(),"label":"在透光台查看当前切件"},Vector3(.151,.075,.032))
   on_entry=on_entry or _closest<before
  var plans:Node3D=world.lapidary_workshop.plans
  if is_instance_valid(plans) and is_instance_valid(plans.entry) and plans.entry.is_visible_in_tree():
   var before:=_closest
   _hit_lapidary({"kind":"lapidary_plans","id":"workshop_plans","point":world.lapidary_workshop.plan_entry_point(),"label":"查看工坊蓝图与升级报价"},Vector3(.137,.059,.031))
   on_entry=on_entry or _closest<before
  var intake:Node3D=world.lapidary_workshop.intake
  if is_instance_valid(intake) and is_instance_valid(intake.entry) and intake.entry.is_visible_in_tree():
   var before:=_closest
   _hit_lapidary({"kind":"lapidary_intake","id":"intake","point":world.lapidary_workshop.intake_entry_point(),"label":"到实体料架选原石"},Vector3(.135,.068,.035))
   on_entry=on_entry or _closest<before
  var settlement:Node3D=world.lapidary_workshop.settlement
  if is_instance_valid(settlement) and is_instance_valid(settlement.entry) and settlement.entry.is_visible_in_tree():
   var before:=_closest
   _hit_lapidary({"kind":"lapidary_settlement","id":"settlement","point":world.lapidary_workshop.settlement_entry_point(),"label":"查看收藏、出售与成交记录"},Vector3(.135,.062,.036))
   on_entry=on_entry or _closest<before
  var collection:AABB=world.lapidary_workshop.archive_target_bounds()
  if collection.has_volume():
   var before:=_closest
   _hit({"kind":"lapidary_collection","id":"workshop_collection","point":collection.get_center(),"label":"查看这件收藏"},collection.size*.5)
   on_entry=on_entry or _closest<before
  if not on_entry:
   var study:Node3D=world.lapidary_workshop.mineral_study
   var control:Dictionary=study.trace(_eye,_ray,field.position) if is_instance_valid(study) else {}
   if not control.is_empty():
    if reachable(control):_offer(control,float(control.distance))
   else:
    _hit_lapidary({"kind":"lapidary","id":"lapidary","point":world.lapidary_workshop.interaction_point(),"label":"旧手记 · "+world.lapidary_workshop.workflow_step},Vector3(.86,.42,.20))
 if world.forge_workshop.can_use_from(field.position):
  _hit({"kind":"forge","id":"forge","point":world.forge_workshop.interaction_point(),"label":"使用铸剑工位"},Vector3(.76,.5,.4))
 var gallery:Node3D=world.forge_workshop.collection_wall
 for option:Dictionary in gallery.aim_targets(field.position):
  _hit(option,option.half)
 var jetty: Vector3=world.lake_harbor.board_point()
 if field.can_reach(jetty,1.28) and field.position.y>jetty.y-.44:
  var board:={"kind":"boat","id":"boat","point":jetty,"label":"登上划艇"}
  _hit(board,Vector3(.64,.38,.85))
  # Aiming at the visible seats from the pier is more natural than aiming at
  # one's feet. Reach and obstruction still refer to the boarding point.
  var seat: Vector3=world.lake_harbor.boat.global_position+Vector3.UP*.23
  _hit(board,Vector3(.54,.24,.87),seat-jetty)
 var spot: Dictionary=field_game.fishing.nearby()
 if not spot.is_empty() and _ray.dot(_eye.direction_to(spot.water))>.91 and _choice.is_empty():
  _choice={"kind":"fish","id":spot.id,"spot":spot,"point":spot.stand,"label":"钓鱼"}

func reachable(item: Dictionary) -> bool:
 if item.is_empty():return false
 var point: Vector3=item.point
 if item.kind in ["animal","pet"]:
  var actor: Node3D=field.game.residents.get_node_or_null("Animal_%d"%item.id)
  if not actor or actor.field_handled or not actor.is_visible_in_tree():return false
  point=actor.position+Vector3.UP*actor.height*.5
 if not field.can_reach(point,item.get("reach",field.REACH)):return false
 if absf(point.y-field.position.y)>1.7:return false
 # C can restore an overhead camera before the delayed contact frame.
 var origin: Vector3=field.global_position+Vector3.UP*_eye_height
 if item.kind!="garage" and is_instance_valid(field.story_pickup):
  var hit_depth: float=field.story_pickup.contact.ray_depth(origin,origin.direction_to(point))
  if hit_depth<origin.distance_to(point):return false
 var start:=Vector2(origin.x,origin.z)
 var finish:=Vector2(point.x,point.z)
 var path:=Rect2(start,Vector2.ZERO).expand(finish).grow(.001)
 for zone in field.pens:
  if Layout.OUTPOSTS.has(zone) and not Farm.outposts.is_developed(zone):continue
  if item.kind=="gate" and item.gate.building==zone:continue
  var rect: Rect2=field.pens[zone]
  if not rect.intersects(path) or rect.encloses(path):continue
  # A visible crop over a low rail isn't reachable through that rail.
  for edge in 4:
   var hit: Variant=Geometry2D.segment_intersects_segment(start,finish,rect.get_center()+rect.size*_corner(edge),rect.get_center()+rect.size*_corner((edge+1)%4))
   if hit!=null and not field._gate_clear(zone,hit):return false
 for solid in field.solids:
  if solid.outpost!="" and not Farm.outposts.is_developed(solid.outpost):continue
  var rect: Rect2=Rect2(solid.rect).grow(-field.RADIUS)
  if not path.intersects(rect):continue
  # A terminal such as the mailbox occupies its own blocking footprint.
  if item.kind not in ["plot","care","gate","animal","pet","ground_drop","pen_litter"] and rect.has_point(finish):continue
  if _blocks(origin,point,rect,solid.top_y):return false
 for x in range(floori(path.position.x/2.),floori(path.end.x/2.)+1):
  for z in range(floori(path.position.y/2.),floori(path.end.y/2.)+1):
   for obstacle in world.field_obstacles.get(Vector2i(x,z),[]):
    if _blocks(origin,point,obstacle.rect,INF if obstacle.tree else obstacle.top_y):return false
 return true

static func _corner(i: int) -> Vector2:
 return Vector2(-.5 if i in [0,3] else .5,-.5 if i<2 else .5)

static func _blocks(eye: Vector3,point: Vector3,rect: Rect2,top: float) -> bool:
 if minf(eye.y,point.y)>=top:return false
 var bottom:=minf(eye.y,point.y)-.1
 var height:=minf(top,maxf(eye.y,point.y)+.1)-bottom
 return AABB(Vector3(rect.position.x,bottom,rect.position.y),Vector3(rect.size.x,height,rect.size.y)).intersects_segment(eye,point)!=null
