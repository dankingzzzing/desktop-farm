extends SkeletonModifier3D

# A brief glance, not an AI state. Do not turn the collision hull, delay a
# route, or draw from the animal's navigation / production random stream.
var actor: Node3D
var greeting:=false
var _head:=-1
var _offset:=Vector3.ZERO
var _phase:=0.
var _next_look:=0.
var _noticed:=false
var _near_time:=0.
var _cooldown:=0.
var _elapsed:=0.
var _duration:=0.
var _yaw:=0.
var _tilt_side:=1.
var _quick:=false
var _companion:=false
var _touch_left:=0.
var _touch_yaw:=0.

func _ready() -> void:
 _head=get_skeleton().find_bone("Head")
 _phase=fposmod(actor.animal_id*.618034,1.)
 _next_look=4.+_phase*9.
 _quick=actor.data["type"] in ["chick","chicken","duck","rabbit"]
 _companion=actor.data["type"] in ["dog","cat"]

func _process_modification_with_delta(delta: float) -> void:
 if _head<0 or not is_instance_valid(actor):return
 if not Farm.paused and delta>0.:_tick(delta)
 if _offset.is_zero_approx():return
 # FBX and glTF imports do not share bone axes. Turn in the model's frame
 # on top of its authored animation, never overwrite the head translation.
 var skeleton:=get_skeleton()
 var axes: Basis=(skeleton.global_basis.inverse()*actor.visual.global_basis).orthonormalized()
 var pose:=skeleton.get_bone_global_pose(_head)
 pose.basis=axes*Basis.from_euler(_offset)*axes.transposed()*pose.basis
 skeleton.set_bone_global_pose(_head,pose)

func _relaxed() -> bool:
 if actor.field_handled or actor.state!="idle" or actor._clip!="Idle" or actor._pet_time>0.:return false
 if Farm.weather=="rain" or Farm.is_night() or actor.rest_visual.closure>0.:return false
 if actor.adventure and actor.adventure.phase!="home":return false
 return minf(actor.data["hunger"],actor.data["thirst"])>=65.

# Only field petting starts this layer. Lean into the second stroke in the
# authored head frame. Rest, husbandry and navigation retain priority.
func nuzzle(from: Vector3) -> void:
 if actor.field_handled or actor.state!="idle" or actor._pet_time<=0.:return
 var toward: Vector3=from-actor.global_position
 _touch_yaw=clampf(angle_difference(actor.visual.rotation.y,atan2(toward.x,toward.z)),-.21,.21)
 _touch_left=.94
 _duration=0.
 greeting=false

func _tick(delta: float) -> void:
 if _touch_left>0.:
  if actor.field_handled or actor.state!="idle" or actor._pet_time<=0. or actor.rest_visual.closure>0. or (actor.adventure and actor.adventure.phase!="home"):
   _touch_left=0.
   _offset=Vector3.ZERO
   return
  _touch_left=maxf(0.,_touch_left-delta)
  var t:=1.-_touch_left/.94
  var lean:=smoothstep(.12,.43,t)*(1.-smoothstep(.67,1.,t))
  var stroke:=sin((t-.27)*TAU*2.8)
  _offset=Vector3(-.13+.042*stroke,_touch_yaw,stroke*(.14 if _companion else .085))*lean
  return
 _cooldown=maxf(0.,_cooldown-delta)
 _next_look=maxf(0.,_next_look-delta)
 if not _relaxed():
  _duration=0.
  greeting=false
  _near_time=0.
  _offset=Vector3.ZERO
  return
 var farmer: Node3D=actor.world.get_parent().get("field_control")
 var near:=false
 var angle:=0.
 var radius: float=2.15+actor.radius
 if is_instance_valid(farmer) and farmer.active and farmer.is_visible_in_tree():
  var gap:=farmer.global_position-actor.global_position
  var d2:=Vector2(gap.x,gap.z).length_squared()
  if d2>(radius+.6)*(radius+.6) or absf(gap.y)>1.15:_noticed=false
  elif d2<=radius*radius:
   angle=angle_difference(actor.visual.rotation.y,atan2(gap.x,gap.z))
   near=absf(angle)<1.65
 else:_noticed=false
 if _duration>0.:
  _animate(delta,near,angle)
  return
 _near_time=_near_time+delta if near else 0.
 if _cooldown>0. or actor.state_time<1.05:return
 if near:
  if _noticed or _near_time<.12+_phase*.36:return
  # Hysteresis: standing by the fence must not repeatedly cue a greeting.
  if not _can_notice(farmer):
   _cooldown=.55
   return
  _noticed=true
 elif _next_look>0.:return
 greeting=near
 _elapsed=0.
 _duration=minf(actor.state_time-.05,(1.28 if _quick else 1.95)+.36*_phase)
 _yaw=clampf(angle,-.32,.32) if near else (.18 if _phase>.5 else -.18)
 _tilt_side=signf(_yaw) if absf(_yaw)>.02 else (1. if _phase>.5 else -1.)
 _phase=fposmod(_phase+.618034,1.)
 _next_look=13.+_phase*11.
 _cooldown=5.+_phase*2. if near else _duration+.35

func _can_notice(farmer: Node3D) -> bool:
 # Only check at the start of an encounter, not for every animal every frame.
 for other in actor.get_parent().get_children():
  if other==actor or not other is Node3D:continue
  var peer=other.get("attention")
  if peer and peer.greeting and actor.global_position.distance_squared_to(other.global_position)<12.25:
   _noticed=true
   return false
 var start:=Vector2(actor.position.x,actor.position.z)
 var finish:=Vector2(farmer.position.x,farmer.position.z)
 var zone: String=actor.world.animal_zone(actor.habitat_key)
 if farmer.pens.has(zone) and not farmer.pens[zone].has_point(finish):
  var boundary: AABB=actor.world._route_box(farmer.pens[zone])
  var hit=boundary.intersects_segment(Vector3(finish.x,0.,finish.y),Vector3(start.x,0.,start.y))
  if hit==null or not farmer._gate_clear(zone,Vector2(hit.x,hit.z)):return false
 var obstacles: Dictionary=actor.world._obstacle_profile(actor.habitat_key,0.)
 return actor.world._route_segment(start,finish,obstacles["boxes"])

func _animate(delta: float,near: bool,angle: float) -> void:
 _elapsed+=delta
 if greeting:
  if near:_yaw=move_toward(_yaw,clampf(angle,-.32,.32),delta*.86)
  else:_elapsed+=delta*1.8
 var t:=minf(1.,_elapsed/_duration)
 var turn:=smoothstep(0.,.22 if _quick else .30,t)*(1.-smoothstep(.6,1.,t))
 # Look up first, then tip an ear. The head settles before the next stride.
 var tip:=smoothstep(.18,.42,t)*(1.-smoothstep(.53,.87,t))
 var tilt:=.18 if _companion else (.105 if _quick else .065)
 _offset=Vector3(-.13 if greeting else .045,_yaw,0.)*turn
 _offset.z=-_tilt_side*tilt*tip*(1. if greeting else .6)
 if t>=1.:
  greeting=false
  _duration=0.
  _offset=Vector3.ZERO
