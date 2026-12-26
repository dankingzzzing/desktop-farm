extends Node3D
const RanchLayout = preload("res://scripts/ranch_layout.gd")

signal selected(animal: Node3D)
var animal_id: int
var data: Dictionary
var world: Node3D
var visual: Node3D
var animation: AnimationPlayer
var target := Vector3.ZERO
var state: String = "idle"
var state_time: float = 0.0
var speed: float = 0.52
var radius: float = .4
var height: float = 1.0
var badge: Label3D
var ring: MeshInstance3D
var affection: Sprite3D
var _clip: String = ""
var _pet_time: float = 0.0
var _rng := RandomNumberGenerator.new()
var _facing: float = 0.0
var pasture: Rect2
var habitat_key: String
var zone_ordinal: int = 0
var _route: Array[Vector3] = []
var _goal := Vector3.ZERO
var _velocity := Vector3.ZERO
var _blocked_time := 0.0
var _still_time := 0.0
var _wait_time := 0.0
var _progress_time := 0.0
var _best_distance := INF
var navigation_recoveries := 0
var rest_visual: RefCounted
var spacing: RefCounted
var _care_defer := 0.0
var _route_retries := 0
var _home_defer := 0.0
var family_follow: RefCounted
var mood: Sprite3D
var visual_key: String
var slope_grounding: SkeletonModifier3D
var life_scale:=1.0
var fleece: RefCounted
var adventure: RefCounted
var _yield_timer:=0.0
var _turn_velocity:=0.0
var gait: SkeletonModifier3D
var field_handled:=false
var field_attending:=false
var _turn_escape_point:=Vector3.INF
var _turn_stuck:=0.
var attention: SkeletonModifier3D

func setup(record: Dictionary,land: Node3D,_index: int) -> void:
 data = record
 visual_key=Farm.Coats.visual_key(data)
 animal_id = int(record["id"])
 habitat_key=Farm.outposts.habitat(record)
 world = land
 _rng.seed = animal_id*7107+13
 radius = Farm.CATALOG[data["type"]]["radius"]
 height = Farm.CATALOG[data["type"]]["height"]
 radius *= 1.12*RanchLayout.animal_scale(data["type"])
 height *= 1.18*RanchLayout.animal_scale(data["type"])
 if data["type"] in ["duck","rabbit"] and Farm.is_baby(data):life_scale=.50 if data["type"]=="duck" else .55;height*=life_scale;radius*=life_scale
 speed = .45 if data["type"] in ["cow","sheep","pig"] else .63
 var model_key: String=Farm.animal_model(data["type"])
 visual = load("res://assets/animals/%s.glb" % model_key).instantiate()
 add_child(visual)
 world.adapt_animal_materials(visual,model_key,data.get("variant",""))
 Farm.Coats.apply_visual(visual,data)
 var bounds := _bounds(visual)
 if data["type"] in ["sheep","alpaca"]:
  fleece=preload("res://scripts/fleece_growth.gd").new();fleece.setup(self)
 # Measure imported mesh bounds in the scene's coordinate system, including FBX conversion transforms.
 var native_height: float = maxf(bounds.size.y,.01)
 var s := height/native_height
 visual.scale *= s
 visual.position.y = -bounds.position.y*s
 rest_visual=load("res://scripts/rest_presentation.gd").new()
 rest_visual.setup(self)
 animation = visual.find_child("AnimationPlayer",true,false)
 if animation:
  for key in animation.get_animation_list():
   if key != "RESET":animation.get_animation(key).loop_mode = Animation.LOOP_NONE if "Jump" in key else Animation.LOOP_LINEAR
  _play("Idle");animation.play(animation.current_animation,0.);animation.seek(0.,true);animation.advance(0.)
 spacing=preload("res://scripts/animal_spacing.gd").new()
 spacing.setup(self)
 pasture = world.animal_bounds(habitat_key,radius)
 for other in Farm.animals:
  if int(other["id"])==animal_id:break
  if world.animal_zone(Farm.outposts.habitat(other))==world.animal_zone(habitat_key):zone_ordinal+=1
 position = world.animal_spawn(habitat_key,zone_ordinal,radius,_rng)
 position = world.ground_position(world.animal_free_point(habitat_key,Vector2(position.x,position.z),radius))
 position.y = world.animal_floor_height(habitat_key,position.x,position.z,life_scale)+.025
 target = position
 state_time = _rng.randf_range(1.0,4.0)
 _facing = _rng.randf_range(-PI,PI)
 visual.rotation.y = _facing
 # Use the authored body, including its offset from the rig origin, when adding
 # a purchased neighbour. The small route circle alone cannot space two cows.
 if not spacing.clear(position,_facing,.055):
  for attempt in 160:
   var sample: Vector3=world.animal_roam_target(habitat_key,radius,_rng)
   var point:=Vector2(sample.x,sample.z)
   if not world.animal_point_clear(habitat_key,point,radius):continue
   var candidate:Vector3=world.ground_position(point)
   if spacing.clear(candidate,_facing,.055):
    position=candidate;position.y=world.animal_floor_height(habitat_key,point.x,point.y,life_scale)+.025
    target=position;break
 if data["type"]=="duck":
  var duck_pose=preload("res://scripts/duck_locomotion.gd").new();duck_pose.actor=self;visual.find_child("*Skeleton*",true,false).add_child(duck_pose)
 _make_badges()
 family_follow=preload("res://scripts/family_follow.gd").new();family_follow.setup(self)
 if data["type"] in ["cat","dog"]:
  adventure=preload("res://scripts/companion_adventures.gd").new();adventure.setup(self)
 mood=preload("res://scripts/animal_mood.gd").new();mood.setup(self,height+.23,animal_id)
 if model_key=="goata":
  var skeleton: Skeleton3D=visual.find_child("*Skeleton*",true,false)
  var neutral:=SkeletonModifier3D.new();neutral.influence=0.0
  var grounding=preload("res://scripts/forest_grounding.gd").new()
  grounding.world=world;grounding.animal={"node":self,"visual":visual,"type":"goata","height":height,"drink_pose":neutral}
  skeleton.add_child(neutral);skeleton.add_child(grounding);slope_grounding=grounding
 var rig:=visual.find_child("*Skeleton*",true,false) as Skeleton3D
 if rig and rig.find_bone("Head")>=0:
  attention=preload("res://scripts/animal_attention.gd").new()
  attention.actor=self
  rig.add_child(attention)
 preload("res://scripts/animal_litter_pose.gd").install(world,get_parent())


func _bounds(node: Node3D,t: Transform3D = Transform3D.IDENTITY) -> AABB:
 var current := t*node.transform
 var out := AABB()
 var first := true
 if node is MeshInstance3D:
  # Godot normalizes skinned FBX geometry into mesh space during glTF import.
  # Its AABB already includes the source FBX unit conversion.
  out = visual.transform*node.mesh.get_aabb() if node.skin != null else current*node.mesh.get_aabb()
  first = false
 for c in node.get_children():
  if c is Node3D:
   var b := _bounds(c,current)
   if b.size.length_squared() > 0.00001:
    out = b if first else out.merge(b)
    first = false
 return out

func _make_badges() -> void:
 badge = Label3D.new()
 badge.billboard = BaseMaterial3D.BILLBOARD_ENABLED
 badge.font = load("res://assets/ui/font.ttf")
 badge.font_size = 30
 badge.pixel_size = .010
 badge.position.y = height+.18
 badge.outline_size = 4
 badge.modulate = Color("fff7d5")
 badge.outline_modulate = Color("6b8057")
 badge.no_depth_test = false
 add_child(badge)
 ring = MeshInstance3D.new()
 var mesh := TorusMesh.new()
 mesh.inner_radius = radius*.95
 mesh.outer_radius = radius*1.06
 mesh.rings = 32
 mesh.ring_segments = 5
 ring.mesh = mesh
 var mat := StandardMaterial3D.new()
 mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
 mat.albedo_color = Color("f5dc92")
 ring.material_override = mat
 ring.position.y = .025
 if data["type"]=="duck":ring.position.y = RanchLayout.POND_WATER_Y+.025-position.y
 ring.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
 ring.visible = false
 add_child(ring)
 affection = Sprite3D.new()
 affection.texture = load("res://assets/ui/heart.svg")
 affection.billboard = BaseMaterial3D.BILLBOARD_ENABLED
 affection.pixel_size = .018
 affection.position.y = height+.30
 affection.no_depth_test = true
 affection.visible = false
 add_child(affection)

func set_selected(value: bool) -> void:
 var newly_selected := value and not ring.visible
 ring.visible = value
 if badge and int(data["ready"])>0 and _pet_time<=0:
  badge.text = _ready_note() if value else ""
  badge.modulate = Color("f3e8cde6")
 if newly_selected:
  selected.emit(self)

func _play(clip: String) -> void:
 if not animation or _clip == clip:return
 var key := ""
 var requested: String="RanchSleep" if clip=="Rest" else clip
 for a in animation.get_animation_list():
  if String(a).to_lower()==requested.to_lower():key=a;break
 if key != "":
  animation.play(key,.25)
  animation.speed_scale = .80 if clip == "Walk" else 1.0
  _clip = clip

func _set_target(goal: Vector3) -> void:
 _route = world.animal_route(habitat_key,position,goal,radius)
 _goal = _route.back()
 target = _route.pop_front()
 _blocked_time = 0.0
 _progress_time = 0.0
 _best_distance = INF
 _wait_time = 0.0
 _velocity = Vector3.ZERO
 _route_retries=0

func _recover_navigation() -> void:
 navigation_recoveries += 1
 _blocked_time = 0.0
 _progress_time = 0.0
 _best_distance = INF
 _velocity = Vector3.ZERO
 _play("Idle")
 if data["type"]=="duck" and state=="walk" and _goal.z<-.2 and _route_retries<3:
  # A passing neighbour can briefly close the creek mouth. Retain the
  # excursion for a few calm retries, rather than immediately abandoning
  # the upstream destination and swimming back into the oncoming duck.
  _route_retries+=1
  _route=world.animal_route("duck",position,_goal,radius)
  if not _route.is_empty():
   target=_route.pop_front();_wait_time=_rng.randf_range(.50,.90);return
 if state in ["feed_walk","water_walk","rain_walk","sleep_walk"]:spacing.ask_passage(_goal)
 if state in ["feed_walk","water_walk"] and _route_retries>=2 and _route_retries<5:
  # A neighbour can block the turn beyond a doorway even when the destination
  # is free. Commit to a body-safe lateral waypoint rather than repeatedly
  # selecting the same direct line from the same position.
  var care_detour: Vector3=spacing.recovery_point(_goal)
  _route_retries+=1
  if care_detour.is_finite():
   _route=world.animal_route(habitat_key,care_detour,_goal,radius,spacing.route_obstacles(_goal,care_detour))
   _route.push_front(care_detour);target=_route.pop_front();_wait_time=.25
   return
 if state in ["feed_walk","water_walk"] and _route_retries<2:
  _route_retries+=1
  _route=world.animal_route(habitat_key,position,_goal,radius,spacing.route_obstacles(_goal))
  target=_route.pop_front();_wait_time=_rng.randf_range(.35,.65)
 elif state in ["walk","feed_walk","water_walk"]:
  if state in ["feed_walk","water_walk"]:_care_defer=_rng.randf_range(4.0,7.0)
  _route.clear()
  state = "idle"
  state_time = _rng.randf_range(.65,1.30)
 else:
  var detour: Vector3=spacing.recovery_point(_goal)
  if detour.is_finite():
   _route=world.animal_route(habitat_key,detour,_goal,radius,spacing.route_obstacles(_goal,detour))
   _route.push_front(detour)
  else:_route=world.animal_route(habitat_key,position,_goal,radius,spacing.route_obstacles(_goal))
  target = _route.pop_front()
  _wait_time = _rng.randf_range(.30,.55)

func _move_to_target(delta: float,offset: Vector3) -> void:
 if _turn_escape_point.is_finite():
  var left:=_turn_escape_point-position;left.y=0.
  if left.length()<.025:_turn_escape_point=Vector3.INF;_progress_time=0.;_best_distance=INF
  else:
   var next_step=world.animal_step(habitat_key,position,position+left.normalized()*minf(left.length(),delta*maxf(.16,speed*.65)),radius)
   next_step.y=world.animal_floor_height(habitat_key,next_step.x,next_step.z,life_scale)+.025
   if not spacing.allows(next_step,_facing) or Vector2(next_step.x-position.x,next_step.z-position.z).length()<.00001:_turn_escape_point=Vector3.INF
   else:
    var step=next_step-position;position=next_step;_play("Walk");_progress_time=0.;_blocked_time=0.
    if animation:animation.speed_scale=-.8 if step.dot(visual.global_basis.z)<0. else .8
    return
 var distance := offset.length()
 if distance<_best_distance-.012:
  _best_distance = distance
  _progress_time = 0.0
 else:_progress_time += delta
 var desired := offset.normalized()
 var escaping: bool=not world.animal_point_clear(habitat_key,Vector2(position.x,position.z),radius)
 if escaping:
  var exit: Vector2=world.animal_free_point(habitat_key,Vector2(position.x,position.z),radius)
  desired=Vector3(exit.x-position.x,0,exit.y-position.z).normalized()
 var returning_home:=state in ["rain_walk","sleep_walk"]
 var approaching_care: bool=state in ["feed_walk","water_walk"] and _route.is_empty() and distance<.72
 var settling: bool=(returning_home or approaching_care) and _route.is_empty() and distance<.72
 if settling:
  var rest_yaw: float=world.animal_care_facing(habitat_key,"feed" if state=="feed_walk" else "water",_goal) if approaching_care else rest_visual.yaw(data["type"])
  var before_turn:=_facing;_face_towards(rest_yaw,delta)
  if absf(angle_difference(before_turn,_facing))>.0001:_progress_time=0.
  if absf(angle_difference(_facing,rest_yaw))>.12:
   _velocity=Vector3.ZERO;_play("Idle")
   if _progress_time>.55 and _try_turn_escape(rest_yaw):return
   if _progress_time>2.4:_recover_navigation()
   return
 if not escaping and not settling:desired=spacing.steer(desired,delta)
 if returning_home:
  for other in get_parent().get_children():
   if escaping:break
   if other==self or not other is Node3D:continue
   if world.animal_zone(other.habitat_key)!=world.animal_zone(habitat_key):continue
   var separation:Vector3=position-other.position;separation.y=0
   var safe:float=(radius+other.radius+.10+(.42 if data["type"]=="duck" and other.data["type"]=="duck" else 0.0))*.76
   if separation.length()<safe and separation.length()>.001:desired+=separation.normalized()*(1.0-separation.length()/safe)*1.1
 for facility in world.facility_footprints(habitat_key):
  if escaping:break
  var dp := Vector2(position.x,position.z)-Vector2(facility["position"])
  var half: Vector2 = facility["half"]
  if absf(dp.x)<radius+half.x-.03 and absf(dp.y)<half.y+radius:
   desired += Vector3(signf(dp.x)*1.7,0,0)
 # Remove outward steering near a wall before applying the hard spatial guard.
 var margin := .36
 if desired.x<0:desired.x *= smoothstep(0.0,margin,position.x-pasture.position.x)
 if desired.x>0:desired.x *= smoothstep(0.0,margin,pasture.end.x-position.x)
 if desired.z<0:desired.z *= smoothstep(0.0,margin,position.z-pasture.position.y)
 if desired.z>0:desired.z *= smoothstep(0.0,margin,pasture.end.y-position.z)
 # Keep the softened vector's magnitude: normalizing a tiny remaining sideways
 # component would amplify it back to full speed and cause wall-edge oscillation.
 var facing_error:=0.
 if not settling and desired.length_squared()>.0001:
  var wanted:=atan2(desired.x,desired.z);var before_turn:=_facing;_face_towards(wanted,delta)
  facing_error=absf(angle_difference(_facing,wanted))
  if absf(angle_difference(before_turn,_facing))>.0001:_progress_time=0.;_turn_stuck=0.
  elif facing_error>.45:_turn_stuck+=delta
  if _turn_stuck>.5 and _try_turn_escape(wanted):return
 var preferred := desired.limit_length(1.0)*speed*clampf(distance/.58,.24,1.0)*(1.-smoothstep(.18,.85,facing_error))
 _velocity = _velocity.move_toward(preferred,delta*1.8)
 var next := position+_velocity*delta
 next.x = clampf(next.x,pasture.position.x,pasture.end.x)
 next.z = clampf(next.z,pasture.position.y,pasture.end.y)
 next = world.animal_step(habitat_key,position,next,radius)
 next.y = world.animal_floor_height(habitat_key,next.x,next.z,life_scale)+.025
 if not spacing.allows(next,visual.rotation.y):
  # Test a short, committed sidestep before stopping. Only displacement that
  # clears both the real structures and the calibrated neighbour body is used.
  var passage:Vector3=spacing.passage_velocity(_velocity,target,delta)
  if passage.is_finite():
   _velocity=passage;next=world.animal_step(habitat_key,position,position+passage*delta,radius)
   next.y=world.animal_floor_height(habitat_key,next.x,next.z,life_scale)+.025
  else:
   _velocity=Vector3.ZERO;_play("Idle");_yield_timer=.65+float(animal_id%3)*.22
   _blocked_time+=.85
   if _blocked_time>2.4:_recover_navigation()
   return
 var actual := (next-position)/maxf(delta,.0001)
 actual.y = 0
 position = next
 var actual_speed := actual.length()
 if actual_speed<maxf(.004,speed*.035):
  _blocked_time += delta
 else:
  _blocked_time = 0.0
 # A residual slide of a few centimetres per second is already a stopped
 # stride. Keep this visual hysteresis separate from route-stall detection.
 _still_time = _still_time+delta if actual_speed<.045 else 0.0
 # Facing and stride follow displacement, so a blocked animal cannot thrash.
 if actual_speed>.045 and not settling:
  _face_towards(atan2(actual.x,actual.z),delta)
 if _still_time>.14:_play("Idle")
 elif actual_speed>.06:_play("Walk")
 if animation and _clip=="Walk":animation.speed_scale = clampf(actual_speed/maxf(.1,speed)*.8,.35,1.0)
 if _blocked_time>.65 or _progress_time>2.4:_recover_navigation()

func _try_turn_escape(yaw: float) -> bool:
 var forward:=Vector3(sin(_facing),0,cos(_facing));var start:=Vector2(position.x,position.z)
 for distance in [-.28,-.48,.30,-.72,.58]:
  var next=position+forward*float(distance);var to=Vector2(next.x,next.z)
  if not world.animal_segment_clear(habitat_key,start,to,radius):continue
  var safe:=true
  for i in range(1,9):
   var point=position.lerp(next,i/8.)
   if not spacing.allows(point,_facing):safe=false;break
  if not safe or not spacing.allows(next,yaw):continue
  _turn_escape_point=next;_turn_stuck=0.;_progress_time=0.;_blocked_time=0.;_velocity=Vector3.ZERO;return true
 return false

func _face_towards(yaw: float,delta: float) -> void:
 var angle:=angle_difference(_facing,yaw)
 var preferred:=clampf(angle*4.,-2.2,2.2)
 _turn_velocity=move_toward(_turn_velocity,preferred,delta*3.2)
 var step:=_turn_velocity*delta
 if absf(step)>absf(angle) and signf(step)==signf(angle):step=angle;_turn_velocity=0.
 var face:=_facing+step
 if spacing.allows(position,face):_facing=face;visual.rotation.y=face
 else:_turn_velocity=move_toward(_turn_velocity,0.,delta*6.4)

func relocate_habitat(delta: Vector3) -> void:
 position+=delta
 target+=delta
 _goal+=delta
 for i in _route.size():_route[i]+=delta
 if _turn_escape_point.is_finite():_turn_escape_point+=delta
 pasture=world.animal_bounds(habitat_key,radius)
 reset_physics_interpolation()

func begin_field_action() -> void:
 field_handled=true
 _route.clear()
 _velocity=Vector3.ZERO
 _play("Idle")
 ring.hide()
 affection.hide()
 badge.text=""

func end_field_action(where: Vector3) -> void:
 position=where
 target=where
 _goal=where
 state="idle"
 state_time=.45
 _home_defer=maxf(_home_defer,.6)
 _facing=visual.rotation.y
 _turn_velocity=0.
 field_handled=false
 _play("Idle")

func _process(delta: float) -> void:
 if field_handled or field_attending:return
 if data["type"]=="duck" and ring:
  var water_point:=Vector2(position.x,position.z)
  ring.position.y=world.duck_waterways.surface_height(water_point)+.025-position.y if world.duck_waterways.swimming(water_point,radius) else .025
 if fleece:fleece.tick()
 if Farm.paused:
  if animation:animation.speed_scale = 0.0
  return
 if animation:animation.speed_scale = .80 if _clip == "Walk" else 1.0
 rest_visual.tick(delta)
 if adventure and adventure.tick(delta):return
 if slope_grounding:slope_grounding.influence=0.0 if state in ["sleep","rain_rest"] else 1.0
 mood.tick(delta,float(data["hunger"])>68. and float(data["thirst"])>68.,state in ["sleep","rain_rest"])
 mood.needs(delta,float(data["hunger"]),float(data["thirst"]))
 _pet_time = maxf(0.0,_pet_time-delta)
 # A hand-fed bite is presentation only; autonomous "eat" still owns replenish.
 if state=="idle" and _clip=="Eat" and _pet_time<1.3:_play("Idle")
 affection.visible = _pet_time > 0.0
 state_time -= delta
 _care_defer=maxf(0.,_care_defer-delta)
 _home_defer=maxf(0.,_home_defer-delta)
 if _pet_time > 0:
  if badge.text != "":badge.text = ""
  affection.position.y = height+.30+(2.4-_pet_time)*.10
 elif int(data["ready"]) > 0:
  var note: String = _ready_note() if ring.visible else ""
  if badge.text != note:badge.text = note
  badge.modulate = Color("f3e8cde6")
 else:
  var rest: String = "z z" if state == "sleep" and ring.visible else ""
  if badge.text != rest:badge.text = rest
 if Farm.weather=="rain" and _home_defer<=0.0 and state not in ["rain_walk","rain_rest"]:
  _request_home("rain_walk")
 if Farm.weather!="rain" and state in ["rain_walk","rain_rest"]:
  state = "idle";state_time = _rng.randf_range(.2,1.2);_play("Idle")
 if state=="rain_rest":
  _play("Rest")
  return
 if Farm.is_night() and Farm.weather!="rain" and _home_defer<=0.0 and state not in ["sleep","sleep_walk"]:
  _request_home("sleep_walk")
 if not Farm.is_night() and state in ["sleep","sleep_walk"]:
  state = "idle"
  _play("Idle")
  state_time = _rng.randf_range(.1,1.5)
 family_follow.tick(delta)
 if state in ["walk","feed_walk","water_walk","sleep_walk","rain_walk"]:
  if _yield_timer>0.:_yield_timer-=delta;_play("Idle");return
  if _wait_time>0:
   _wait_time -= delta
   _play("Idle")
   return
  var offset := target-position
  offset.y = 0
  # The six coop beds have assigned spaces; stopping at any covered point
  # can leave a chicken across the doorway and block the following rabbit.
  var sheltered_arrival: bool=state=="rain_walk" and world.animal_zone(habitat_key) not in ["poultry","cattle","sheep","pigs","companions","pond"] and _progress_time>.70 and world.rain_shelters.safely_covered(habitat_key,position,radius)
  if sheltered_arrival:_route.clear()
  # The path's obstacle clearance is 5.5 cm. Skipping a corner from 16 cm
  # away cuts across the jamb and repeatedly recreates the same blocked route.
  var arrival_distance:=.035 if not _route.is_empty() else (.032 if state in ["rain_walk","sleep_walk"] else .12)
  if data["type"]=="duck" and state in ["rain_walk","sleep_walk"] and _route.is_empty() and world.rain_shelters.safely_covered("duck",position,radius) and spacing.rest_allowed(position,rest_visual.yaw("duck")):arrival_distance=.18
  if offset.length() < arrival_distance or sheltered_arrival:
   if not _route.is_empty():
    target = _route.pop_front()
    _best_distance = INF
    _progress_time = 0.0
    return
   if state in ["feed_walk","water_walk"]:
    var role := "feed" if state=="feed_walk" else "water"
    var yaw: float = world.animal_care_facing(habitat_key,role,position)
    if not spacing.clear(position,yaw,.015):
     _recover_navigation()
     return
   if state in ["rain_walk","sleep_walk"] and not spacing.rest_allowed(position,rest_visual.yaw(data["type"])):
    _recover_navigation()
    return
   _velocity = Vector3.ZERO
   _blocked_time = 0.0
   if state=="rain_walk":
    state = "rain_rest";state_time = 9999.0;_play("Rest")
    _facing = rest_visual.yaw(data["type"])
    visual.rotation.y = _facing
   elif state == "feed_walk":
    state = "eat";state_time = 4.2;_play("Eat")
    visual.rotation.y = world.animal_care_facing(habitat_key,"feed",position)
    _facing = visual.rotation.y
   elif state == "water_walk":
    state = "drink";state_time = 3.8;_play("Eat")
    visual.rotation.y = world.animal_care_facing(habitat_key,"water",position)
    _facing = visual.rotation.y
   elif state == "sleep_walk":
    state = "sleep";state_time = 9999.0;_play("Rest")
    _facing = rest_visual.yaw(data["type"])
    visual.rotation.y = _facing
   elif data["type"]=="duck" and world.duck_waterways.on_land(Vector2(position.x,position.z)):
    state="forage";state_time=_rng.randf_range(4.,8.);_play("Eat")
   else:state = "idle";state_time = _rng.randf_range(2.0,6.0);_play("Idle")
  else:
   _move_to_target(delta,offset)
 elif state_time <= 0.0:
  if state in ["eat","drink"]:Farm.replenish(animal_id,state);mood.show_mood("happy")
  if state=="forage":data["hunger"]=minf(90.,float(data["hunger"])+6.)
  if _care_defer<=0.0 and float(data["hunger"]) < 65.0 and Farm.supply_level(data["type"],"feed") > 0.5:
   if not _request_care("feed"):return
  elif _care_defer<=0.0 and float(data["thirst"]) < 65.0 and Farm.supply_level(data["type"],"water") > 0.5:
   if not _request_care("water"):return
  else:
   _set_target(world.animal_roam_target(habitat_key,radius,_rng))
   state = "walk"
  state_time = 15.0

func _request_home(next_state: String) -> void:
 if not world.rain_shelters.entry_available(self):
  _home_defer=_rng.randf_range(1.2,2.2);_care_defer=3.
  if state not in ["walk","idle"] or state=="idle" and state_time<=0 or data["type"]=="duck" and _goal.z< -2.5:
   var waiting: Vector3=world.animal_roam_target(habitat_key,radius,_rng)
   if data["type"]=="duck":
    var p:=RanchLayout.POND_CENTRE+Vector2.from_angle(animal_id*2.399)*1.50
    waiting=world.ground_position(world.animal_free_point("duck",p,radius))
   _set_target(waiting);state="walk";state_time=15.
  return
 state=next_state
 _set_target(world.animal_sleep_target(habitat_key,zone_ordinal,radius))

func _request_care(role: String) -> bool:
 var point: Vector3 = position if data["type"]=="duck" and role=="water" else world.animal_care_target(habitat_key,radius,role,_rng,self)
 if not point.is_finite():
  # Waiting in place can seal the only approach to a trough. Take an ordinary
  # short stroll, release the port, and check the need again after it ends.
  _set_target(world.animal_roam_target(habitat_key,radius,_rng))
  state="walk";state_time=15.;_wait_time=_rng.randf_range(.5,1.1);_play("Idle")
  return false
 _set_target(point);state="feed_walk" if role=="feed" else "water_walk"
 return true

func react(kind:String="pet") -> void:
 _pet_time = 2.4
 affection.visible = false
 mood.show_mood("heart",true)
 affection.position.y = height+.30
 state = "idle"
 state_time = 3.0
 # A whole cow should never leap at every stroke or handful of hay.
 if kind=="feed":_play("Eat")
 elif data["type"] in ["chick","chicken","rabbit"]:_play("Jump")
 else:_play("Idle")

const READY_NOTES := {"cow":"可以挤奶","milk_goat":"可以收取山羊奶","sheep":"可以剪毛","alpaca":"可以剪毛","chicken":"窝里有鸡蛋","duck":"窝里有鸭蛋","pig":"已经长成","rabbit":"已经长成"}

func _ready_note() -> String:
 return READY_NOTES.get(data["type"],"礼物已送到仓库")

func activity_name() -> String:
 if adventure and adventure.phase=="home":
  if int(data.get("adventure_day",-1))==Farm.day:return "今日已带回收获 · 明天再出发"
  if minf(float(data["hunger"]),float(data["thirst"]))<50.:return "出门前先吃饱喝水"
 if state in ["rain_walk","rain_rest"]:return "回小屋避雨" if state=="rain_walk" else "窝里听雨"
 return {"idle":"发会儿呆","walk":"慢慢散步","eat":"吃牧草","drink":"喝点水","feed_walk":"去吃饭","water_walk":"去喝水","sleep":"做个好梦","sleep_walk":"准备睡觉","adventure_walk":"出发去溪边" if data["type"]=="cat" else "出发去森林","adventure_return":"带着收获回家","fishing":"溪边探爪捕鱼","digging":"林间刨土寻宝","forage":"河岸低头找食"}.get(state,"自在生活")
