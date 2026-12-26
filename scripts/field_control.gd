extends Node3D

const Layout=preload("res://scripts/ranch_layout.gd")
const Wilds=preload("res://scripts/wilds_terrain.gd")
const Stream=preload("res://scripts/valley_stream.gd")
const Riding=preload("res://scripts/field_riding.gd")
const Avatar=preload("res://scripts/field_avatar.gd")
const Shore=preload("res://scripts/field_shore_motion.gd")
const RADIUS:=.245
const STEP_HEIGHT:=.23
const FOLLOW_SIZE:=5.8
const REACH:=2.15
const SPAWN:=Vector2(-.50,6.30)
const SMALL:=["chicken","chick","duck","rabbit"]
const JUMP_SPEED:=6.50
const GRAVITY:=18.0
const JUMP_BUFFER:=.12
const SURFACE_SKIN:=.025
const FENCE_MARGIN:=RADIUS+.045

var game: Node3D
var world: Node3D
var active:=false
var avatar: Node3D
var riding=Riding.new()
var collection_ui:CanvasLayer
var _collection_mouse_mode:int=Input.MOUSE_MODE_VISIBLE
var shore=Shore.new()
var first_person=preload("res://scripts/field_walk_camera.gd").new()
var heading:=0.
var velocity:=Vector2.ZERO
var airborne:=false
var _vertical_speed:=0.
var _jump_buffer:=0.
var solids: Array[Dictionary]=[]
var _homestead_revision := -1
var pens: Dictionary={}
var mailbox: Node3D
var story_pickup: Node3D
var held: Node3D
var held_origin:=Vector3.ZERO
var held_age:=-1. # Transient, never a resident stat or a save field.
var _held_last_ground:=Vector3.ZERO
var _held_reference:=Vector3.ZERO
var _held_building_offset:=Vector3.ZERO
var _held_visual_rest:=Vector3.ZERO
var arcs: Array[Dictionary]=[]
var gesture: String=""
var action_left:=0.
var hand_water_plot:=-1
var _hand_work_plot:=-1
var _hand_work_kind:=""
var last_action: String=""
var _turn_view: Dictionary={}
var prompt: PanelContainer
var prompt_text: Label
var _interactable: Dictionary={}
var action_duration:=.43
var _pending: Callable
var _follow_y := 0.
var resource_work:=preload("res://scripts/homestead_gathering.gd").new()
var encounter:=preload("res://scripts/field_encounter.gd").new()
var rest:=preload("res://scripts/yard_rest.gd").new()

func _exit_tree() -> void:
 first_person.animal_pose.dispose()

func setup(host: Node3D) -> void:
 game=host;world=game.world
 name="FieldFarmer"
 riding.field=self
 shore.field=self
 rest.field=self
 avatar=Avatar.new()
 add_child(avatar);avatar.build()
 position=world.ground_position(SPAWN)
 mailbox=world.get_node_or_null("EntranceMailbox")
 story_pickup=world.get_node_or_null("DeliveryPickup")
 refresh_homestead_bounds()
 hide()

func refresh_homestead_bounds() -> void:
 if _homestead_revision==world.homestead.revision:return
 _homestead_revision=world.homestead.revision
 refresh_solids()

func refresh_solids() -> void:
 solids.clear()
 pens.clear()
 for label in ["Farmhouse","FarmWarehouse","Windmill","EntranceMailbox","WorkingBeehive_0","WorkingBeehive_1","Home_cat","Home_dog","Home_duck"]:
  var prop:=world.get_node_or_null(label) as Node3D
  if not prop or not prop.visible:continue
  var bounds: AABB=world._geometry_bounds(prop)
  if bounds.size.x>.05 and bounds.size.z>.05:
   _add_solid(Rect2(Vector2(bounds.position.x,bounds.position.z),Vector2(bounds.size.x,bounds.size.z)),bounds.end.y)
 # These footprints combine walls and surfaces at different heights.
 if Farm.construction.built("kitchen"):_add_solid(world.kitchen.worktop_footprint())
 if is_instance_valid(world.home_pickup_shelter):
  for rect in world.home_pickup_shelter.solid_rects():_add_solid(rect)
 var landmark=world.get_node_or_null("FieldServiceLandmarks")
 if is_instance_valid(landmark):
  for rect:Rect2 in landmark.solid_rects():_add_solid(rect)
 for rect in world.forge_workshop.solid_rects(0.):
  _add_solid(rect)
 for zone in Layout.SHELTERS:
  if not world.shelter_nodes[zone].visible:continue
  var shelter: Dictionary=Layout.SHELTERS[zone]
  for block in shelter["blocked"]:
   var wall:=Rect2(Vector2(shelter["position"])+block.position,block.size)
   _add_solid(world.buildings.translated_rect(zone,wall))
 for item in world.facilities:
  if not item["node"].visible:continue
  var half: Vector2=item["half"]
  var id: String=item["zone"] if Layout.OUTPOSTS.has(item["zone"]) else ""
  _add_solid(Rect2(Vector2(item["position"])-half,half*2.),item["top_y"],id)
 for block in world.homestead.obstacles:_add_solid(block["rect"],block["top_y"])
 for zone in world.buildings.PENS:pens[zone]=world.buildings.translated_rect(zone,Layout.ZONES[zone].rect)
 pens["farm"]=world.buildings.translated_rect("farm",Layout.FARM_RECT)
 for section in range(Farm.fields.EXTENSION,Layout.FIELD_SECTIONS.size()):
  var data: Dictionary=Layout.FIELD_SECTIONS[section]
  pens[data.gate]=world.buildings.translated_rect(data.gate,data.rect)
 for id in Layout.OUTPOSTS:
  var site: Dictionary=Layout.OUTPOSTS[id]
  pens[id]=world.buildings.translated_rect(id,site.rect)
  for wall in Layout.SHELTERS["meadow"].blocked:
   _add_solid(world.buildings.translated_rect(id,Rect2(Vector2(site.shelter)+wall.position,wall.size)),INF,id)
 for row in world.dressing_obstacles:
  var rect: Rect2=world.buildings.translated_rect(row.zone,row.rect)
  var point:=rect.get_center()
  _add_solid(rect,world.walk_height_at(point.x,point.y)+.35)

func _add_solid(rect: Rect2,top_y: float=INF,outpost: String="") -> void:
 solids.append({"rect":rect.grow(RADIUS),"top_y":top_y,"outpost":outpost})

func setup_prompt() -> void:
 encounter.field=self
 first_person.setup(self)
 resource_work.setup(self)
 prompt=game.hud.panel(game.hud.root)
 prompt.mouse_filter=Control.MOUSE_FILTER_IGNORE
 prompt.z_index=78
 prompt.add_theme_stylebox_override("panel",game.hud.style(Color("fff7e6f5"),12,Color("b4c4a3")))
 prompt_text=game.hud.text(prompt,"",18)
 prompt_text.mouse_filter=Control.MOUSE_FILTER_IGNORE
 prompt.hide()

func set_active(enabled: bool) -> void:
 if active==enabled:return
 if not enabled:
  shore.return_to_bank()
  first_person.leave()
  avatar.clear_farm_gesture()
 active=enabled
 world.forge_workshop.update_walk_view(position,enabled,first_person.active)
 if enabled:
  _turn_view={"target":game._camera_target,"pan":game._pan,"size":game._camera_size,"view":game._view_mode,"pitch":game._camera_pitch,"yaw":game._camera_yaw}
  game._view_mode=0;game._camera_size=FOLLOW_SIZE;game._camera_pitch=34.;game._pan=Vector3.ZERO
  _follow_y=position.y
  game._camera_target=position+Vector3.UP*.50
  game._camera_dirty=true
  avatar.reset_feet()
  show()
 else:
  resource_work.cancel()
  game.fishing.stop()
  if world.lake_harbor.field==self:world.lake_harbor.disembark(true)
  riding.finish(false)
  if airborne:
   var foot:=Vector2(position.x,position.z)
   position.y=_support_height(foot,floor_height(foot),position.y)
  airborne=false
  _vertical_speed=0.
  _jump_buffer=0.
  _pending=Callable();action_left=0.
  if prompt:prompt.hide()
  settle_residents()
  velocity=Vector2.ZERO
  hide()
  game._camera_target=_turn_view["target"];game._pan=_turn_view["pan"]
  game._camera_size=_turn_view["size"];game._view_mode=_turn_view["view"]
  game._camera_pitch=_turn_view["pitch"];game._camera_yaw=_turn_view["yaw"]
  game._camera_dirty=true

func can_reach(point: Vector3,distance: float=REACH) -> bool:
 if airborne or not point.is_finite():return false
 return Vector2(point.x-position.x,point.z-position.z).length_squared()<=distance*distance

func _clear(point: Vector2,previous: Vector2,feet_y: float=-INF,skip_pickup: bool=false) -> bool:
 if world.service_roads and world.service_roads.orchard and world.service_roads.orchard.blocks(point,previous,RADIUS):return false
 if world.service_roads and world.service_roads.yard and world.service_roads.yard.blocks(point,previous,feet_y,RADIUS):return false
 if not skip_pickup and is_instance_valid(story_pickup) and story_pickup.contact.top_at(point,RADIUS)>feet_y+SURFACE_SKIN:return false
 if world.lake_harbor.deck_height(point)>-INF:return true
 if not Wilds.contains(point) or Layout.pond_distance(point)<.11:return false
 if (Wilds.in_lake_margin(point,.48) or Stream.sample(point).x<.10) and not shore.permits(point):
  if not is_instance_valid(world.creek_crossing) or world.creek_crossing.deck_height(point)==-INF:return false
 for obstacle in _ground_obstacles(point):
  if not obstacle["tree"] and float(obstacle["height"])<=STEP_HEIGHT:continue
  var rect: Rect2=Rect2(obstacle["rect"]).grow(RADIUS)
  if rect.has_point(point) and not rect.has_point(previous):
   if obstacle["tree"] or feet_y+SURFACE_SKIN<float(obstacle["top_y"]):return false
 for solid in solids:
  if solid.outpost!="" and not Farm.outposts.is_developed(solid.outpost):continue
  var rect: Rect2=solid["rect"]
  if feet_y+SURFACE_SKIN<float(solid["top_y"]) and rect.has_point(point) and not rect.has_point(previous):return false
 if not _animals_clear(point,previous):return false
 for row in Farm.progress_data.get("decor",[]):
  var origin:=Vector2(row["x"],row["z"])
  if row["key"]=="flowers" or row["key"]=="flowerbed":continue
  var clearance: float=Farm.journey.DECOR[row["key"]]["radius"]+RADIUS
  if point.distance_to(origin)<clearance and point.distance_to(origin)<previous.distance_to(origin):return false
 for zone in pens:
  if Layout.OUTPOSTS.has(zone) and not Farm.outposts.is_developed(zone):continue
  var r: Rect2=pens[zone]
  if not _on_fence_edge(r,point) or _gate_clear(zone,point):continue
  if _on_fence_edge(r,previous) and r.has_point(previous)==r.has_point(point):continue
  if feet_y+SURFACE_SKIN<_fence_top(zone,point):return false
 return true

func _animals_clear(point: Vector2,previous: Vector2) -> bool:
 for animal in game.residents.get_children():
  if animal.field_handled:continue
  var centre:=Vector2(animal.position.x,animal.position.z)
  var broad: float=animal.spacing.extent+RADIUS+.06
  if point.distance_squared_to(centre)>broad*broad:continue
  var hull: PackedVector2Array=animal.spacing.polygon(animal.position,animal.visual.rotation.y)
  var gap: float=animal.spacing.point_gap(point,hull)
  if gap<RADIUS+.025 and gap<animal.spacing.point_gap(previous,hull)-.0001:return false
 var forest=world.details.wildlife
 if forest:
  for animal in forest.animals:
   var node: Node3D=animal["node"]
   if node==riding.node:continue
   var centre:=Vector2(node.position.x,node.position.z)
   var broad: float=animal["turn_radius"]+RADIUS
   if point.distance_squared_to(centre)>broad*broad:continue
   var ends: PackedVector2Array=forest.motion.segment(animal,centre,animal["facing"])
   var limit: float=animal["radius"]+RADIUS
   var gap:=point.distance_to(Geometry2D.get_closest_point_to_segment(point,ends[0],ends[1]))
   var old_gap:=previous.distance_to(Geometry2D.get_closest_point_to_segment(previous,ends[0],ends[1]))
   if gap<limit and gap<old_gap-.0001:return false
 return true

func _gate_clear(zone: String,point: Vector2) -> bool:
 if Layout.OUTPOSTS.has(zone):
  var rect: Rect2=pens[zone]
  var gate_z: float=Layout.OUTPOSTS[zone].gate_z+world.buildings.horizontal(zone).y
  return absf(point.x-Layout.gate_x(zone,rect))<.42 and absf(point.y-gate_z)<Layout.OUTPOST_GATE_WIDTH*.5-RADIUS
 for gate in world.gates.entries:
  var relevant: bool=gate["zone"]==zone or (zone=="farm" and gate["zone"]=="field_link")
  if not relevant or float(gate["open"])<.72:continue
  var at: Vector3=gate["centre"]
  if absf(point.x-at.x)<.36 and absf(point.y-at.z)<float(gate["width"])*.5-RADIUS:return true
 return false

func _on_fence_edge(rect: Rect2,point: Vector2) -> bool:
 return rect.grow(FENCE_MARGIN).has_point(point) and not rect.grow(-FENCE_MARGIN).has_point(point)

func _fence_top(zone: String,point: Vector2) -> float:
 var height: float=Layout.OUTPOST_FENCE_HEIGHT if Layout.OUTPOSTS.has(zone) else Layout.FARM_FENCE_HEIGHT if zone=="farm" or zone.begins_with("field_") else Layout.ZONES[zone]["fence_height"]
 return world.walk_height_at(point.x,point.y)+height

func _ground_obstacles(point: Vector2) -> Array:
 return world.field_obstacles.get(Vector2i(floori(point.x/2.),floori(point.y/2.)),[])

func floor_height(point: Vector2) -> float:
 var deck: float=world.lake_harbor.deck_height(point)
 if deck>-INF:return deck
 if is_instance_valid(world.creek_crossing):
  var bridge_y:float=world.creek_crossing.deck_height(point)
  if bridge_y>-INF:return bridge_y
 var terrain: float=world.walk_height_at(point.x,point.y)
 if Farm.construction.built("kitchen"):terrain=world.kitchen.walk_height(point,terrain)
 if Layout.FORGE_FLOOR_BOUNDS.has_point(point) or Layout.FORGE_GALLERY_BOUNDS.has_point(point):
  terrain=world.forge_workshop.floor_at(point,terrain)
 var step_over:=0.
 for obstacle in _ground_obstacles(point):
  if obstacle["tree"] or float(obstacle["height"])>STEP_HEIGHT:continue
  var rect: Rect2=obstacle["rect"]
  var edge: float=(point-point.clamp(rect.position,rect.end)).length()
  step_over=maxf(step_over,float(obstacle["height"])*(1.-smoothstep(.0,.21,edge)))
 return shore.raised_support(point,terrain+step_over)

func _support_height(point: Vector2,terrain_y: float,feet_y: float) -> float:
 # A top can support a landing only if the feet reached it from above.
 var support:=terrain_y
 var ceiling:=feet_y+SURFACE_SKIN
 if is_instance_valid(story_pickup):
  var roof: float=story_pickup.contact.top_at(point,RADIUS)
  if roof<=ceiling:support=maxf(support,roof)
 for obstacle in _ground_obstacles(point):
  if obstacle["tree"] or float(obstacle["height"])<=STEP_HEIGHT:continue
  var top: float=obstacle["top_y"]
  if top>support and top<=ceiling and Rect2(obstacle["rect"]).grow(RADIUS).has_point(point):
   support=top
 for solid in solids:
  if solid.outpost!="" and not Farm.outposts.is_developed(solid.outpost):continue
  var top: float=solid["top_y"]
  if top>support and top<=ceiling and Rect2(solid["rect"]).has_point(point):
   support=top
 for zone in pens:
  if Layout.OUTPOSTS.has(zone) and not Farm.outposts.is_developed(zone):continue
  if not _on_fence_edge(pens[zone],point) or _gate_clear(zone,point):continue
  var top:=_fence_top(zone,point)
  if top>support and top<=ceiling:support=top
 return support

func _can_accept_jump() -> bool:
 return (
  active and not shore.wet() and not rest.active() and not Farm.paused and not riding.busy() and world.lake_harbor.field!=self
  and game.fishing.stage==game.fishing.Stage.IDLE and not game.hud.modal_open()
  and not (first_person.active and is_instance_valid(held)) and not game.decorating.active and not _pending.is_valid()
 )

func jump() -> void:
 if not _can_accept_jump():return
 if airborne:_jump_buffer=JUMP_BUFFER
 else:_take_off()

func _take_off() -> void:
 _jump_buffer=0.
 _vertical_speed=JUMP_SPEED
 airborne=true
 avatar.reset_feet()

func _move_on_foot(movement: Vector2,delta: float) -> float:
 var point:=Vector2(position.x,position.z)
 var feet_y:=position.y
 if is_instance_valid(story_pickup):point=story_pickup.contact.clear_arrival(self,point,feet_y)
 var ground_y:=floor_height(point)
 var on_platform:=not airborne and feet_y>ground_y+SURFACE_SKIN
 var slices:=maxi(1,ceili(movement.length()/.065))
 # Resolve vertical contact in steps no longer than a 60 Hz tick.
 if airborne or on_platform:
  slices=maxi(slices,ceili(delta*60.))
 var dt:=delta/slices
 var offsets: Array[Vector2]=[Vector2(movement.x/slices,0.),Vector2(0.,movement.y/slices)]
 for i in slices:
  _jump_buffer=maxf(0.,_jump_buffer-dt)
  var next_y:=feet_y
  if airborne:
   next_y+=(_vertical_speed-.5*GRAVITY*dt)*dt
   _vertical_speed-=GRAVITY*dt
  var clearance_y:=maxf(feet_y,next_y) if airborne or on_platform else -INF
  for offset in offsets:
   if offset==Vector2.ZERO:continue
   var proposed:=point+offset
   if not _clear(proposed,point,clearance_y):continue
   var height:=floor_height(proposed)
   if airborne:
    if height>clearance_y+SURFACE_SKIN:continue
   elif absf(height-ground_y)>.28:continue
   point=proposed
   ground_y=height
  if airborne and _vertical_speed<=0.:
   var surface:=_support_height(point,ground_y,clearance_y)
   if next_y<=surface:
    next_y=surface
    if _jump_buffer>0.:_take_off()
    else:
     _vertical_speed=0.
     airborne=false
     avatar.reset_feet()
  elif not airborne:
   var surface:=_support_height(point,ground_y,feet_y) if on_platform else ground_y
   if on_platform and surface<feet_y-SURFACE_SKIN:
    airborne=true
    avatar.reset_feet()
   else:next_y=surface
  feet_y=next_y
  on_platform=not airborne and feet_y>ground_y+SURFACE_SKIN
 position=Vector3(point.x,feet_y,point.y)
 return feet_y if on_platform else -INF

func step(axis: Vector2,delta: float,sprint: bool=false) -> void:
 if collection_open():
  velocity=Vector2.ZERO
  return
 if _jump_buffer>0. and not _can_accept_jump():_jump_buffer=0.
 if delta<=0.:
  if prompt:prompt.hide()
  return
 _update_arcs(delta)
 if game.fishing.stage!=game.fishing.Stage.IDLE:
  prompt.hide()
  if world.lake_harbor.field==self:world.lake_harbor.float_during_fishing(delta)
  _follow_y=position.y
  game.fishing.step(delta)
  return
 if world.lake_harbor.field==self:
  world.lake_harbor.tick(delta,axis)
  _follow_y=position.y
  game._camera_target=position+Vector3.UP*.55
  game._camera_dirty=true
  if first_person.active:first_person.sync_camera()
  _update_prompt()
  return
 if riding.busy():
  prompt.hide()
  riding.step(axis,delta)
  _follow_y=position.y
  return
 if _pending.is_valid():axis=Vector2.ZERO;velocity=Vector2.ZERO
 shore.update_contact()
 if rest.step(delta,axis):return
 var old:=Vector2(position.x,position.z)
 # Walking translates the camera; only a camera control changes its compass.
 var direction:=Vector2(axis.x,-axis.y).rotated(-deg_to_rad(game._camera_yaw))
 var water_speed:=1.10 if shore.floating() else 1.55
 var wanted:=direction.limit_length()*(water_speed if shore.wet() else (4.22 if sprint else 2.48))
 if not shore.wet() and Farm.yard.cells.has(Farm.yard.cell(old)):wanted*=1.15
 # Integrate the acceleration ramp, including the partial frame when it ends.
 var dt:=minf(.05,delta)
 var previous:=velocity
 var accel:=11.5 if previous.dot(wanted)>0. or previous==Vector2.ZERO else 26.
 if wanted==Vector2.ZERO:accel=21.
 var ramp:=minf(dt,previous.distance_to(wanted)/accel)
 velocity=previous.move_toward(wanted,accel*dt)
 var motion:=velocity*dt+(previous-velocity)*(.5*ramp)
 var support_y:=_move_on_foot(motion,minf(.10,delta))
 shore.update_contact()
 world.forge_workshop.update_walk_view(position,true,first_person.active)
 var displacement:=Vector2(position.x,position.z)-old
 if displacement.length_squared()>.00000001:
  var direction_angle:=atan2(displacement.x,displacement.y)
  heading=rotate_toward(heading,direction_angle,delta*minf(19.,absf(angle_difference(heading,direction_angle))*18.+.55))
  rotation.y=heading
 action_left=maxf(0.,action_left-delta)
 var progress:=1.-action_left/action_duration if action_left>0. else 0.
 var pose:="swim" if shore.floating() else (gesture if action_left>0. and not shore.wet() else "")
 if airborne and not shore.wet():
  pose="jump"
  progress=clampf(1.-absf(_vertical_speed)/JUMP_SPEED,0.,1.)
 if not in_pig_pen():avatar.knife_drawn=false
 avatar.animate(delta,Vector3(displacement.x,0.,displacement.y),is_instance_valid(held),pose,progress,world,support_y)
 resource_work.step(delta)
 if _pending.is_valid() and action_left<=action_duration*.43:
  var commit:=_pending
  _pending=Callable()
  commit.call()
 if is_instance_valid(held):held_age+=delta
 if not first_person.active:_update_held()
 _follow_y=lerpf(_follow_y,position.y,1.-exp(-delta*5.2))
 var aim:=Vector3(position.x,_follow_y+.52,position.z)
 if game._camera_target.distance_squared_to(aim)>.0000001:
  game._camera_target=aim
  game._camera_dirty=true
 if first_person.active:first_person.sync_camera()
 _update_prompt()

# Both viewpoints should offer exactly the action the soil accepts.
func plot_prompt(index: int,point: Vector3) -> Dictionary:
 var plot: Dictionary=Farm.plots[index]
 var kind: String=plot.crop
 var crop: String=Farm.PRODUCTS[kind if kind!="" else Farm.selected_crop].name
 var action: String="播种" if kind=="" else ("收割" if plot.progress>=1. else "浇水")
 var item:={"kind":"plot","id":index,"point":point,"reach":1.70,"label":action+" "+crop}
 if action=="浇水" and float(plot.get("moisture",0.))>82.:
  item["enabled"]=false
  item.label=crop+" · 水分充足"
 return item

func _nearest_interaction() -> Dictionary:
 if shore.wet():return {"kind":"shore_walk","label":shore.cue(),"point":position+Vector3.UP*.63,"enabled":false}
 if is_instance_valid(held):
  if first_person.active:return {"kind":"cradle","label":str(held.data.name)+"   ·   F / 右键轻放","id":held.animal_id,"enabled":false}
  return {}
 if _pending.is_valid():return {}
 var harbor: Node3D=world.lake_harbor
 if harbor.field==self:
  var spot: Dictionary=harbor.fishing_spot() if velocity==Vector2.ZERO else {}
  return {"kind":"boat_fish" if not spot.is_empty() else "boat_hint","id":"rowboat","enabled":not spot.is_empty(),"point":position+Vector3.UP*.59,"label":"选钓点   ·   F 回港" if not spot.is_empty() else ("划向湖心   ·   F 回港" if not harbor.returning else "正在回港")}
 if first_person.active:return rest.cue() if rest.active() else first_person.target.find()
 var rack:Dictionary=world.forge_workshop.collection_wall.nearest_target(position)
 if not rack.is_empty():return rack
 var jetty: Vector3=harbor.board_point()
 if can_reach(jetty,1.28) and position.y>jetty.y-.44:
  return {"kind":"boat","point":jetty+Vector3.UP*.42,"label":"登上划艇"}
 if world.forge_workshop.can_use_from(position):
  return {"kind":"forge","point":world.forge_workshop.interaction_point(),"label":"使用铸剑工位"}
 var best: Dictionary={}
 var score:=INF
 if world.service_roads and world.service_roads.orchard and world.service_roads.orchard.flower_court:
  for item:Dictionary in world.service_roads.orchard.flower_court.offerings():
   if first_person.target.reachable(item) and _rank(item.point)<score:
    best=item;score=_rank(item.point)
 var house: Node3D=game.decorating.greenhouse
 if is_instance_valid(house) and can_reach(house.position,2.35):
  score=_rank(house.position)-.28
  best={"kind":"flowers","point":house.position+Vector3.UP,"label":"收花" if Farm.yard.nursery.phase()==3 else "照看花房"}
 if is_instance_valid(story_pickup):
  var garage: Dictionary=story_pickup.contact.garage(self)
  if not garage.is_empty() and first_person.target.reachable(garage):
   best=garage
   score=_rank(garage.point)-.24
 if world.service_roads and world.service_roads.yard:
  var freight:Dictionary=world.service_roads.yard.offering()
  if not freight.is_empty() and first_person.target.reachable(freight) and _rank(freight.point)-.19<score:
   best=freight;score=_rank(freight.point)-.19
 if is_instance_valid(mailbox) and can_reach(mailbox.position,1.64):
  # The mailbox and west door share a patch of road. Respect facing
  # and distance instead of overwriting a closer garage interaction.
  var mail_score:=_rank(mailbox.position)-.25
  if mail_score<score:
   best={"kind":"mail","point":mailbox.position+Vector3.UP*.94,"label":"打开信箱"}
   score=mail_score
 if world.kitchen.visible and world.kitchen.can_use_from(position):
  var counter: Vector3=world.kitchen.interaction_point()
  best={"kind":"kitchen","point":counter,"label":"使用厨房"}
  score=_rank(counter)-.55
 for id in world.homestead.interaction_ids:
  if not can_reach(world.homestead.point(id),1.47):continue
  var option: Dictionary=world.homestead.interaction(id)
  if option.is_empty():continue
  if option.kind=="material" and not first_person.target.reachable(option):continue
  var bias:=.54 if option["kind"]=="farm_work" else .22
  var rank:=_rank(option["point"])-bias
  if rank<score:
   best=option
   score=rank
 for hive in world.apiary.hives:
  var front: Vector3=hive.global_position+hive.global_basis.z*.42
  if not can_reach(front,1.52):continue
  var rank:=_rank(front)-.23
  if rank>=score:continue
  var index: int=hive.get_meta("apiary_index")
  var count: int=Farm.apiary.state(Farm,index).get("ready",0)
  var label: String="收取蜂蜜 ×%d"%count if count>0 else "查看蜂箱"
  best={"kind":"hive","id":index,"point":front+Vector3.UP*.63,"label":label}
  score=rank
 for gate in world.gates.entries:
  var point: Vector3=gate["centre"]
  if not can_reach(point,1.50):continue
  var rank:=_rank(point)-.30
  if rank<score:
   best={"kind":"gate","gate":gate,"point":point,"label":world.gates.action_text(gate)}
   score=rank
 for section in Layout.FIELD_SECTIONS.size():
  var valve_point: Vector3=world.garden.automation_world.irrigation_valve_position(section)
  if not valve_point.is_finite() or not can_reach(valve_point,2.15):continue
  var valve_rank:=_rank(valve_point)-.18
  if valve_rank<score:
   var valve_option:=irrigation_valve_prompt(section,valve_point)
   if not valve_option.is_empty():
    best=valve_option
    score=valve_rank
 for section in world.garden.field_fixtures:
  var point: Vector3=world.garden.field_fixtures[section].global_position
  if not can_reach(point,1.55):continue
  var rank:=_rank(point)-.25
  if rank<score:
   best={"kind":"field_sign","id":section,"point":point,"label":"查看"+str(Layout.FIELD_SECTIONS[section].name)}
   score=rank
 for id in Layout.OUTPOSTS:
  var point: Vector3=world.outpost_view.service_position(id)
  if not can_reach(point,1.74):continue
  var rank:=_rank(point)-.25
  if rank<score:
   best={"kind":"outpost_sign","id":id,"point":point,"label":"查看"+str(Layout.OUTPOSTS[id].name)}
   score=rank
 # Skip distant blocks before looking up the plot or its relocation offset.
 var farmer_xz:=Vector2(position.x,position.z)
 var home_count: int=Farm.construction.field_count()
 var nearby:=false
 for index in Farm.plots.size():
  if index%Layout.PLOTS_PER_FIELD==0:
   var zone:=Layout.field_building(Layout.field_for_plot(index))
   nearby=Rect2(pens[zone]).grow(1.70).has_point(farmer_xz)
  if not nearby or (index<Layout.STARTING_PLOTS and index>=home_count):continue
  var point: Vector3=world.plot_position(index)
  if not can_reach(point,1.70):continue
  var rank:=_rank(point)
  if rank>=score:continue
  best=plot_prompt(index,point+Vector3.UP*.22)
  score=rank
 for animal in game.residents.get_children():
  var point: Vector3=animal.position
  if not can_reach(point,1.64) or animal.field_handled:continue
  var product: String=Farm.CATALOG[animal.data["type"]].get("product","")
  var collect: bool=int(animal.data.get("ready",0))>0 and not Farm.is_baby(animal.data) and product in ["milk","goat_milk","egg","duck_egg","wool"]
  # Give crop, construction and gate prompts priority over a casual greeting.
  var rank:=_rank(point)+(0. if collect else 1.20)
  if rank>=score or not encounter.available(animal):continue
  var label: String="收取 "+str(Farm.PRODUCTS[product].name) if collect else "摸摸 "+str(animal.data.name)
  best={"kind":"animal" if collect else "pet","id":animal.animal_id,"point":point+Vector3.UP*(animal.height+.22),"label":label}
  score=rank
 for nest in world.nests.slots:
  var point: Vector3=nest["position"]
  if not can_reach(point,1.52) or world.nests.count(nest["type"])<=0:continue
  var rank:=_rank(point)
  if rank>=score:continue
  best={"kind":"nest","id":nest["type"],"point":point,"label":"捡蛋"};score=rank
 if best.is_empty():
  var entry: Dictionary=game.fishing.nearby()
  if not entry.is_empty():return {"kind":"fish","point":Vector3(entry["stand"])+Vector3.UP*.68,"label":"钓鱼","spot":entry}
 if best.is_empty() and in_pig_pen():
  return {"kind":"knife_hint","point":position+Vector3.UP*.70,"label":"X   收刀" if avatar.knife_drawn else "X   举刀"}
 return best

func in_pig_pen() -> bool:
 return world.buildings.translated_rect("pigs",Layout.ZONES["pigs"]["rect"]).has_point(Vector2(position.x,position.z))

func toggle_knife() -> void:
 if not active or airborne or Farm.paused or game.hud.modal_open() or not in_pig_pen() or riding.busy() or is_instance_valid(held):return
 avatar.knife_drawn=not avatar.knife_drawn
 if avatar.knife_drawn:_play("raise_knife",.46)

func irrigation_valve_prompt(section: int,point: Vector3) -> Dictionary:
 var status: Dictionary=Farm.irrigation_status(section)
 if not point.is_finite() or not status.get("installed",false):return {}
 var usable: bool=status.get("can_toggle",false)
 return {"kind":"irrigation_valve","id":section,"point":point,"reach":2.15,"enabled":usable,
  "label":("关喷灌水阀" if status.open else "开喷灌水阀") if usable else "喷灌水阀 · "+str(status.reason)}

func _rank(point: Vector3) -> float:
 var offset:=Vector2(point.x-position.x,point.z-position.z)
 return offset.length()+.40*(1.-offset.normalized().dot(Vector2(sin(heading),cos(heading))))

func _update_prompt() -> void:
 if not prompt:return
 # Fishing owns the inputs until disposition. A late world/boat refresh
 # must not repaint the approach prompt above the reel or settlement.
 if is_instance_valid(game.fishing) and game.fishing.stage!=game.fishing.Stage.IDLE:
  prompt.hide()
  return
 if first_person.active:
  _interactable=_nearest_interaction() if first_person.can_walk(true) else {}
  first_person.prompt(_interactable)
  return
 if airborne or game.hud.modal_open() or game.hud.navigation_open() or game.decorating.active or resource_work.active():
  prompt.hide()
  return
 _interactable=_nearest_interaction()
 var mount: Dictionary={} if shore.wet() else riding.nearby()
 if _interactable.is_empty():
  if mount.is_empty():
   prompt.hide()
   return
  _interactable={"kind":"mount","point":mount["node"].position+Vector3.UP*mount["height"],"label":"骑上"+mount["name"]}
 var point: Vector3=_interactable["point"]
 if world.camera.is_position_behind(point):
  prompt.hide()
  return
 var hint: bool=not _interactable.get("enabled",true) or _interactable["kind"] in ["boat_hint","knife_hint"]
 var caption: String=("R   " if _interactable["kind"]=="mount" else "" if hint else "E   ")+_interactable["label"]
 if _interactable.kind in ["animal","pet"]:
  if encounter.can_offer():caption+="    ·    T 互动"
  if not mount.is_empty() and mount.node.get("animal_id")==_interactable.id:caption+="    R 骑乘"
 if prompt_text.text!=caption:prompt_text.text=caption
 var fit: Vector2=prompt.get_combined_minimum_size()
 prompt.size=fit
 var local: Vector2=game.hud.root.get_global_transform_with_canvas().affine_inverse()*world.camera.unproject_position(point)
 var horizontal: float=fit.x+31. if _interactable.kind in ["animal","pet"] else fit.x*.5
 prompt.position=(local-Vector2(horizontal,fit.y+27.)).clamp(Vector2(12,112),game.hud.root.size-fit-Vector2(86,142))
 var receipt: Control=game.hud.toast
 # The receipt already confirms a successful pour. Don't cover the spray
 # with the redundant wet-soil hint; a nearby usable action still wins.
 if hint and _interactable.kind=="plot" and avatar.gestures.kind=="water" and receipt.is_visible_in_tree():
  prompt.hide()
  return
 if receipt.is_visible_in_tree() and prompt.get_rect().intersects(receipt.get_rect()):
  prompt.position.y=maxf(112.,receipt.position.y-fit.y-9.)
 prompt.show()

func interact(pet_only: bool=false) -> void:
 if not active or shore.wet() or airborne or riding.busy() or Farm.paused or game.hud.modal_open() or game.decorating.active or game.fishing.stage!=game.fishing.Stage.IDLE:return
 if resource_work.active():
  resource_work.hit()
  return
 var item:=_nearest_interaction()
 if item.is_empty() or not item.get("enabled",true):return
 if first_person.active:
  if not first_person.can_walk():return
  var quiet_fishing:bool=not game.hud.root.visible and prompt.visible and item.kind in ["fish","boat_fish"]
  if not prompt.is_visible_in_tree() and not quiet_fishing:return
  if not first_person.target.same(item,_interactable):return
  if pet_only and item.kind not in ["animal","pet"]:return
  if item.kind=="yard_rest":
   if rest.active():
    rest.stand()
    first_person.sync_camera()
    _update_prompt()
   else:rest.begin(item)
   return
  if item.kind=="irrigation_power":
   if Farm.irrigation.configure(int(item.id),"power"):
    _play("work");avatar.farm_gesture("gate",item.point);_update_prompt()
   return
  if pet_only:item.kind="pet"

 _face(item["point"])
 match item["kind"]:
  "pen_litter","compost_yard":
   var ok:bool=false
   if item.kind=="pen_litter":ok=Farm.collect_manure(item.id)
   elif item.id=="ready":ok=Farm.collect_compost()
   elif item.id=="idle":ok=Farm.start_compost()
   if ok:
    _play("work")
    avatar.farm_gesture("gather",item.point)
    _update_prompt()
  "gate":
   var gate: Dictionary=item.gate
   var previous: bool=Farm.gates.get(gate.zone,false)
   world.gates.use(gate)
   if previous!=Farm.gates.get(gate.zone,false):
    _play("work")
    avatar.farm_gesture("gate",item.point)
  "pet":_pet_actor(game.residents.get_node_or_null("Animal_%d"%item.id))
  "care":
   if with_hand_work(str(item.hazard),int(item.id),Farm.remove_plot_hazard.bind(item.id,item.hazard,item.slot)):
    _play("work")
    avatar.farm_gesture(str(item.hazard),item.point)
  "irrigation_valve":
   if game.toggle_field_irrigation(item.id):_play("work")
  "court_flower":world.service_roads.orchard.flower_court.activate(int(item.id),game.hud)
  "field_sign":game.hud.field_ui.open_fields(item["id"])
  "flowers":game.building_editor.open_yard(4)
  "outpost_sign":game.hud.outpost_ui.open(item["id"])
  "construction":game.hud.buildings.open(item["id"])
  "farmhouse":game.farmhouse_visit.enter()
  "material":_gather_material(item["id"])
  "farm_work":_do_farm_work(item["id"])
  "plot":tend(item["id"],"auto")
  "animal":gather_animal(item["id"])
  "nest":
   if _queue_gather("gather",func():Farm.collect_nest(item["id"])):avatar.farm_gesture("gather",item.point)
  "fish":game.fishing.start(item["spot"])
  "mail":game.hud.town_ui.open_mailbox()
  "freight_counter":game.hud._shop_tab=2;game.hud.toggle_shop()
  "garage":game.hud.garage.open()
  "kitchen":game.hud.kitchen_ui.open()
  "forge":game.forge_station.enter()
  "collection":_open_collection(int(item.id))
  "hive":
   var index: int=item["id"]
   if int(Farm.apiary.state(Farm,index).get("ready",0))>0:
    if _queue_gather("gather",func():Farm.apiary.collect(Farm,index)):avatar.farm_gesture("gather",item.point)
   else:Farm.apiary.collect(Farm,index)
  "boat":world.lake_harbor.board(self)
  "boat_fish":
   var spot: Dictionary=world.lake_harbor.fishing_spot()
   if not spot.is_empty():
    world.lake_harbor.velocity=Vector2.ZERO
    game.fishing.start(spot)
 if first_person.active:first_person.update_pointer()

func collection_open() -> bool:
 return is_instance_valid(collection_ui) and not collection_ui.is_queued_for_deletion()

func _open_collection(slot:int) -> void:
 if collection_open() or not active or airborne:return
 var rack:Node3D=world.forge_workshop.collection_wall
 if not rack.reaches(position,slot):return
 collection_ui=preload("res://scripts/forge_collection_ui.gd").new()
 game.add_child(collection_ui)
 velocity=Vector2.ZERO
 _collection_mouse_mode=Input.mouse_mode
 if first_person.active:
  first_person._reticle.hide()
  Input.mouse_mode=Input.MOUSE_MODE_VISIBLE
 prompt.hide()
 collection_ui.closed.connect(_close_collection,CONNECT_ONE_SHOT)
 collection_ui.open(Farm,slot)

func _close_collection() -> void:
 var restore:=_collection_mouse_mode
 collection_ui=null
 if first_person.active:
  first_person._reticle.show()
  first_person.update_pointer()
 _update_prompt()

func _pet_actor(actor: Node3D) -> void:
 if actor and game._pet(actor.animal_id):
  _play("work")
  avatar.farm_gesture("pet",actor.position+Vector3.UP*actor.height*.62,actor)

func gather_animal(id: int) -> void:
 var actor: Node3D=game.residents.get_node_or_null("Animal_%d"%id)
 if actor and can_reach(actor.position) and not actor.field_handled:
  _face(actor.position)
  if _queue_gather("gather",func():Farm.collect(id)):
   avatar.farm_gesture("gather",actor.position+Vector3.UP*actor.height*.48,actor)

func _queue_gather(action: String,callback: Callable) -> bool:
 if Farm.paused or _pending.is_valid() or is_instance_valid(held):return false
 velocity=Vector2.ZERO
 # Keep the chosen ID for the delayed contact frame. A wandering animal
 # can leave arm's reach; never switch to another resident at commit.
 if first_person.active:
  var requested:=_interactable
  _pending=func():
   if first_person.target.reachable(requested):callback.call()
 else:_pending=callback
 _play(action,.62)
 return true

func _face(point: Vector3) -> void:
 var offset:=point-position
 if Vector2(offset.x,offset.z).length_squared()<.002:return
 heading=atan2(offset.x,offset.z)
 rotation.y=heading

func _gather_material(id: String) -> void:
 resource_work.start(id)

func _do_farm_work(id: String) -> void:
 if id in ["packing","serving"]:game.use_farm_work(id)
 else:_queue_gather("work",func():game.use_farm_work(id))

func _play(action: String,duration: float=.43) -> void:
 gesture=action;action_duration=duration;action_left=duration;last_action=action

func _ray_depth(origin: Vector3,direction: Vector3,point: Vector3,radius: float) -> float:
 var offset:=point-origin
 var depth:=offset.dot(direction)
 if depth<=0. or (offset-direction*depth).length_squared()>radius*radius:return INF
 return depth

func click(screen: Vector2,alternate: bool=false,inspect: bool=false) -> void:
 if shore.wet():return
 if first_person.active:
  interact()
  return
 if airborne or Farm.paused or riding.busy() or world.lake_harbor.field==self or is_instance_valid(held) or _pending.is_valid():return
 if resource_work.active():
  resource_work.hit()
  return
 var origin: Vector3=world.camera.project_ray_origin(screen)
 var direction: Vector3=world.camera.project_ray_normal(screen)
 var animal: Node3D
 var depth:=INF
 for actor in game.residents.get_children():
  if actor.field_handled:continue
  var hit:=_ray_depth(origin,direction,actor.position+Vector3.UP*actor.height*.49,maxf(actor.radius,.17))
  if hit<depth:depth=hit;animal=actor
 if game.decorating.flower_hit(origin,direction,depth):
  if can_reach(game.decorating.greenhouse.position,2.35):game.building_editor.open_yard(4)
  else:_far()
  return
 var work: Dictionary=world.homestead.hit(origin,direction,depth)
 if not work.is_empty():
  if not can_reach(work["point"]):_far();return
  _face(work["point"])
  match work["kind"]:
   "material":_gather_material(work["id"])
   "farm_work":_do_farm_work(work["id"])
   "construction":game.hud.buildings.open(work["id"])
   "farmhouse":
    if not alternate and not inspect:game.farmhouse_visit.enter()
  return
 if animal:
  if not can_reach(animal.position):_far();return
  _face(animal.position)
  if inspect:
   game._select(animal);return
  if alternate:
   _nudge_animal(animal)
  elif animal.data["type"] in SMALL:
   pickup(animal)
  else:
   game._select(animal)
   _pet_actor(animal)
  return
 if alternate and _startle_wild(origin,direction):return
 var egg: Dictionary=world.nests.hit(origin,direction)
 if not egg.is_empty():
  if can_reach(origin+direction*float(egg["distance"])):_queue_gather("gather",func():Farm.collect_nest(egg["type"]))
  else:_far()
  return
 var before:=Farm.gates.duplicate()
 if world.gates.pick(origin,direction,position):
  for gate in world.gates.entries:
   if before.get(gate.zone,false)!=Farm.gates.get(gate.zone,false):
    _play("work")
    avatar.farm_gesture("gate",gate.centre)
    break
  return
 if not alternate and not inspect:
  var valve: Dictionary=world.garden.automation_world.irrigation_valve_trace(origin,direction,position)
  if not valve.is_empty() and can_reach(valve.point,2.15):
   _face(valve.point)
   if game.toggle_field_irrigation(int(valve.section)):_play("work")
   return
 var section: int=world.garden.field_fixture_hit(origin,direction,position)
 if section>=0:game.hud.field_ui.open_fields(section);return
 var outpost: String=world.outpost_view.pick(origin,direction,position)
 if not outpost.is_empty():game.hud.outpost_ui.open(outpost);return
 var point: Vector3=game._ground_pick(screen)
 if not can_reach(point):_far();return
 var care: Dictionary=world.garden.care_hit(origin,direction)
 if not care.is_empty() and can_reach(world.plot_position(care["plot"])):
  Farm.remove_plot_hazard(care["plot"],care["kind"],care["slot"]);_play("work");return
 for i in Farm.plots.size():
  var at: Vector3=world.plot_position(i)
  if absf(point.x-at.x)<1.05 and absf(point.z-at.z)<1.03:
   tend(i,"plant_menu" if alternate else "auto")
   return
 game._pick_observation(screen)

# Narrow, synchronous presentation scope. Automation may change another bed or
# run while the player simply looks at it; neither receives a held-tool effect.
func hand_shows(effect:String,index:int)->bool:
 return _hand_work_plot==index and _hand_work_kind==effect

func with_hand_work(effect:String,index:int,operation:Callable)->bool:
 var previous_plot:=_hand_work_plot
 var previous_kind:=_hand_work_kind
 _hand_work_plot=index if first_person.active else -1
 _hand_work_kind=effect
 var accepted:bool=operation.call()
 _hand_work_plot=previous_plot
 _hand_work_kind=previous_kind
 return accepted

# The native harvest receipt, not the provisional plot or animation clock, is
# the authority on product, revealed mutation and size.
func hand_harvest_receipt(item:Dictionary)->void:
 if hand_shows("pluck",int(item.id)):
  avatar.gestures.confirm_harvest(str(item.product),str(item.get("variant","plain")),bool(item.get("giant",false)))

func _harvest_contact(index:int)->void:
 if first_person.active and avatar.gestures.kind=="harvest":
  with_hand_work("pluck",index,Farm.tend_plot.bind(index,"harvest"))
 else:Farm.tend_plot(index,"harvest")

func tend(index: int,action: String) -> bool:
 if index<0 or index>=Farm.plots.size() or not can_reach(world.plot_position(index),REACH+.24) or Farm.paused or _pending.is_valid():return false
 if not Farm.construction.plot_open(index):
  game.hud.buildings.open("fields")
  return false
 var plot: Dictionary=Farm.plots[index]
 if action=="plant_menu":
  game.hud.field_ui.open_plot(index)
  return true
 if action=="auto":
  if plot["crop"]=="":action="seed"
  elif float(plot["progress"])>=1.:action="harvest"
  else:action="water"
 if action=="harvest":
  if plot["crop"]=="" or float(plot["progress"])<1.:return false
  _face(world.plot_position(index))
  if not _queue_gather("harvest",_harvest_contact.bind(index)):return false
  avatar.farm_gesture("harvest",world.plot_position(index))
  return true
 # farm_action is synchronous. Reserve only this bed's visual effect; other views
 # and automation keep the original rain. plant_plot may also inspect a growing bed.
 var seeds_before:int=Farm.seeds
 var sowing_here:bool=action=="seed" and first_person.active and str(plot.crop).is_empty()
 hand_water_plot=index if action=="water" else -1
 var ok:bool
 if sowing_here:ok=with_hand_work("seed",index,Farm.plant_plot.bind(index))
 else:ok=Farm.plant_plot(index) if action=="seed" else Farm.tend_plot(index,action)
 hand_water_plot=-1
 if action=="seed" and first_person.active and (not sowing_here or Farm.seeds>=seeds_before):return ok
 if ok:
  _face(world.plot_position(index))
  _play("work")
  avatar.farm_gesture(action if action in ["water","seed"] else "gather",world.plot_position(index))
  if action=="seed" and first_person.active:
   avatar.gestures.seed_colour(Color.from_string(str(Farm.CROP_DATA.get(str(plot.crop),{}).get("color","b77743")),Color("b77743")))
 return ok

func _far() -> void:
 game.hud.show_toast("走近一点再互动 · WASD 移动")

func pickup(actor: Node3D) -> bool:
 if not is_instance_valid(actor) or not active or is_instance_valid(held) or not can_reach(actor.position) or actor.field_handled or actor.data["type"] not in SMALL:return false
 held=actor;held_origin=actor.position
 held_age=0.
 _held_last_ground=actor.position
 _held_reference=position
 _held_building_offset=world.buildings.displacement(world.animal_zone(actor.habitat_key))
 _held_visual_rest=actor.visual.rotation
 actor.begin_field_action()
 game._select(null)
 _update_held()
 if not first_person.active:game.hud.show_toast("抱起了 %s · 右键轻放"%actor.data["name"])
 return true

func clear_carry() -> void:
 held=null
 held_age=-1.
 first_person.animal_pose.clear()

func _sync_carry_habitat(actor:Node3D)->void:
 var shift:Vector3=world.buildings.displacement(world.animal_zone(actor.habitat_key))
 _held_last_ground+=shift-_held_building_offset
 held_origin+=shift-_held_building_offset
 _held_building_offset=shift

func _update_held() -> void:
 if not is_instance_valid(held) or not held.is_inside_tree() or held.is_queued_for_deletion():
  clear_carry()
  return
 if first_person.active:
  _sync_carry_habitat(held)
  # If a gate was opened the farmer may walk out, but the resident must not
  # end up across the pen. Leave it at its last clear, ground-level position.
  var zone:Rect2=world.animal_bounds(held.habitat_key,held.radius)
  if not zone.grow(.85).has_point(Vector2(position.x,position.z)):
   release(true)
   return
  var frame:Transform3D=world.camera.global_transform
  var wiggle:Vector3=first_person.animal_pose.wriggle(held_age,str(held.data.type))
  # Frame the centre of the real upright body, not its feet. A taller or
  # nearer head needs more breathing room below a downward-looking lens.
  var size:float=held.height
  var clearance:float=maxf(0.,frame.basis.z.y)*size*.75
  var anchor:=Vector3(wiggle.x,-.185-frame.basis.y.y*size*.44+wiggle.y,-(.76+size*.26+clearance))
  # Quarter-turn enough to read the eye and beak/muzzle together. The
  # world animal and the gloves both use the current unchanged eye transform.
  held.global_position=frame*anchor
  held.visual.rotation=Vector3(_held_visual_rest.x,deg_to_rad(game._camera_yaw)+.68,_held_visual_rest.z+wiggle.z)
  # Keep a reachable dry fallback as the farmer walks. Never test every
  # frame when still; a viewpoint change may interrupt carrying at any time.
  if not airborne and position.distance_squared_to(_held_reference)>.14*.14:
   _held_reference=position
   var fallback:=_carry_landing(held,false)
   if fallback.is_finite():_held_last_ground=fallback
  return
 held.position=position+Vector3(sin(heading)*.37,.58,cos(heading)*.37)
 held.visual.rotation.y=heading+.30

func _safe_landing(actor: Node3D,desired: Vector3,origin: Vector3) -> Vector3:
 var base:=Vector2(desired.x,desired.z)
 for radius in [0.,.26,.52,.80,1.08]:
  for i in (1 if radius==0. else 10):
   var candidate: Vector2=base+Vector2.from_angle(i*TAU/10.)*radius
   if not world.animal_point_clear(actor.habitat_key,candidate,actor.radius):continue
   var y: float=world.animal_floor_height(actor.habitat_key,candidate.x,candidate.y,actor.life_scale)+.025
   var at:=Vector3(candidate.x,y,candidate.y)
   if actor.spacing.clear(at,actor.visual.rotation.y,.04):return at
 return origin

# Validate BOTH animal movement and a player's reach from this side of the
# fence. The frequently-tested centre is cheap; release can search a wider fan.
func _carry_landing(actor: Node3D,fan: bool) -> Vector3:
 var forward:Vector3=-world.camera.global_basis.z
 var direction:=Vector2(forward.x,forward.z).normalized()
 var base:=Vector2(position.x,position.z)+direction*.75
 for radius in ([0.,.26,.50,.76] if fan else [0.]):
  for i in (1 if radius==0. else 8):
   var p:Vector2=base+Vector2.from_angle(i*TAU/8.)*radius
   var at:=_drop_ground(actor,p)
   if not at.is_finite():continue
   # Ground drop is a point target: it uses all solid and fence checks, without
   # the self-prop terminal exception or the handled-animal guard.
   if first_person.target.reachable({"kind":"ground_drop","point":at,"reach":1.64}):return at
 return Vector3.INF

# Test the yaw that will be restored, not the presentation yaw of the cuddle.
func _drop_ground(actor:Node3D,p:Vector2,require_route:bool=true)->Vector3:
 var last:=Vector2(_held_last_ground.x,_held_last_ground.z)
 var bounds:Rect2=world.animal_bounds(actor.habitat_key,actor.radius)
 if not bounds.has_point(p) or not world.animal_point_clear(actor.habitat_key,p,actor.radius):return Vector3.INF
 if require_route and not world.animal_segment_clear(actor.habitat_key,last,p,actor.radius):return Vector3.INF
 var at:=Vector3(p.x,world.animal_floor_height(actor.habitat_key,p.x,p.y,actor.life_scale)+.025,p.y)
 var player:=Vector2(position.x,position.z)
 if absf(at.y-position.y)<1.15 and actor.spacing.point_gap(player,actor.spacing.polygon(at,_held_visual_rest.y))<RADIUS+.035:return Vector3.INF
 if not actor.spacing.clear(at,_held_visual_rest.y,.04):return Vector3.INF
 return at

func _forced_ground(actor:Node3D)->Vector3:
 # Another resident may have wandered into yesterday's safe spot. No warp
 # to a neighbouring pen: search outward only from our last legal ground.
 var last:=Vector2(_held_last_ground.x,_held_last_ground.z)
 for radius in [0.,.27,.55,.90,1.35,2.05]:
  for i in (1 if radius==0. else 12):
   var at:=_drop_ground(actor,last+Vector2.from_angle(i*TAU/12.)*radius)
   if at.is_finite():return at
 # An edited shelter can invalidate the cached source itself. No valid route
 # can begin inside a new wall: only on forced cancellation recover within
 # the same habitat, checking the final body, terrain and player from scratch.
 var pasture:Rect2=world.animal_bounds(actor.habitat_key,actor.radius)
 for xi in 10:
  for zi in 10:
   var p:=pasture.position+pasture.size*Vector2((xi+.5)/10.,(zi+.5)/10.)
   var recovery:=_drop_ground(actor,p,false)
   if recovery.is_finite():return recovery
 # No peer-separated slot exists. Prefer a traversable home point to losing
 # the resident or restoring its transient camera pose.
 var p:Vector2=world.animal_free_point(actor.habitat_key,last,actor.radius)
 return Vector3(p.x,world.animal_floor_height(actor.habitat_key,p.x,p.y,actor.life_scale)+.025,p.y)

# Temporary world lenses can stop field ticks without changing play view.
# Release only transient resident work; never pay/debit farm transactions again.
func settle_residents() -> void:
 if is_instance_valid(held):release(true)
 for entry in arcs:_finish_arc(entry)
 arcs.clear()

func release(immediate: bool=false) -> bool:
 if not is_instance_valid(held):clear_carry();return false
 if airborne and not immediate:return false
 var actor:=held
 var desired:=position+Vector3(sin(heading)*.78,0,cos(heading)*.78)
 var at:Vector3
 if first_person.active:
  _sync_carry_habitat(actor)
  at=_carry_landing(actor,true)
  if not at.is_finite():
   if not immediate:
    game.hud.show_toast("这里放不稳，走到伙伴围栏里的空地再试")
    return false
   at=_forced_ground(actor)
  actor.visual.rotation=_held_visual_rest
 else:at=_safe_landing(actor,desired,held_origin)
 clear_carry()
 if immediate or not can_reach(at,1.7):
  actor.end_field_action(at)
 else:
  arcs.append({"node":actor,"start":actor.position,"end":at,"age":0.,"hop":0. if first_person.active else .28,"kind":"animal"})
 game.hud.show_toast("已经放下 %s"%actor.data["name"])
 return true

func _startle_wild(origin: Vector3,direction: Vector3) -> bool:
 var forest=world.details.wildlife
 var nearest:=INF
 var selected: Dictionary={}
 for animal in forest.animals:
  var actor: Node3D=animal["node"]
  if not can_reach(actor.position,1.45) or animal.get("mounted",false):continue
  var hit:=_ray_depth(origin,direction,actor.position+Vector3.UP*float(animal["height"])*.55,maxf(.24,animal["radius"]))
  if hit>=nearest:continue
  nearest=hit
  selected=animal
 if selected.is_empty():return false
 var point: Vector3=selected["node"].position
 var away:=Vector2(point.x-position.x,point.z-position.z).normalized()
 _face(point)
 _play("kick")
 forest._release(selected)
 if forest._route(selected,Vector2(point.x,point.z)+away*3.4,"roam"):
  selected["canter"]=true
 game.hud.show_toast("野生动物受惊了")
 return true

func _nudge_animal(actor: Node3D) -> void:
 encounter.bump(actor,"kick")

func _update_arcs(delta: float) -> void:
 for i in range(arcs.size()-1,-1,-1):
  var entry:=arcs[i]
  var node: Variant=entry["node"]
  if not is_instance_valid(node):
   encounter.cleanup(entry)
   arcs.remove_at(i)
   continue
  entry["age"]+=delta
  if entry.has("impact"):encounter.animate(entry)
  var t:=clampf((float(entry.age)-float(entry.get("windup",0.)))/float(entry.get("travel",.40)),0.,1.)
  if entry.has("impact"):encounter.move_reaction(entry,t)
  else:node.position=Vector3(entry["start"]).lerp(entry["end"],smoothstep(0.,1.,t))+Vector3.UP*sin(t*PI)*float(entry["hop"])
  if t>=1.:
   _finish_arc(entry)
   arcs.remove_at(i)

func _finish_arc(entry: Dictionary) -> void:
 encounter.cleanup(entry)
 var node: Variant=entry["node"]
 if not is_instance_valid(node):return
 node.end_field_action(encounter.safe_reaction_end(entry) if entry.has("impact") else entry["end"])
