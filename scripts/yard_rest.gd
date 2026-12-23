extends RefCounted
## First-person viewing for players' own bought/blueprinted garden benches.
## No saved fields, character teleport, rewards, or alternate collision body.
const REACH:=1.74
const EASE:=.48
# Existing shipped garden bench after the existing .85 yard scale. The back is
# on -Z, the seat top is .527 m above its origin, and +Z faces the view.
const SEAT_EYE:=Vector3(0.,1.045,.17)
const SEAT_BOUNDS:=AABB(Vector3(-.81,.26,-.28),Vector3(1.62,.79,.55))
const CREEK_SEAT_ID:=-907
const COURT_SEAT_ID:=-908
var field:Node3D
var _seat:Node3D
var _where:=Vector3.INF
var _from:=Vector3.ZERO
var _exit_yaw:=0.
var _exit_pitch:=0.
var _clock:=0.
var _yaw_to:=0.
var _settle_look:=false
# Bridge seat uses measured geometry and a sightline anchored to the stone span.
# Legacy player-placed furniture keeps its original look and controls.
const CREEK_IN:=.86
const CREEK_OUT:=.72
const PLANK_TOP:=.62 # Source GLB top before applying this specific instance's transform.
const SEATED_TORSO:=.445 # World metres: player anatomy, never scaled with furniture.
var _creek:=false
var _rising:=false
var _rise_from:=Vector3.ZERO
var _rise_yaw:=0.
var _rise_pitch:=0.
var _look_delta:=Vector2.ZERO
var _creek_pitch:=0.

func _creek_eye()->Vector3:
 return _seat.to_global(Vector3(0.,PLANK_TOP,.155))+Vector3.UP*SEATED_TORSO

func _creek_view(t:float)->void:
 var u:=smoothstep(0.,.90,t)
 field.game._camera_yaw=rad_to_deg(lerp_angle(deg_to_rad(_exit_yaw),deg_to_rad(_yaw_to),u))+_look_delta.x*u
 field.first_person.pitch=lerpf(_exit_pitch,_creek_pitch+_look_delta.y,u)

func creek_look(motion:Vector2,sensitivity:float)->bool:
 if not _creek or not active():return false
 if _rising:return true
 # A camera capture/warp or residual mouse sample must not cancel the entire
 # turn. Seated head travel is relative to the view, not a free orbit behind it.
 # Protect both edges even on wide windows. The bridge lies off the bench's
 # own centreline; the limits belong to the open face of the furniture.
 var size:Vector2=field.first_person.camera.get_viewport().get_visible_rect().size
 var hfov:=rad_to_deg(atan(tan(deg_to_rad(field.first_person.camera.fov)*.5)*size.x/maxf(1.,size.y)))
 var arc:=clampf(99.-hfov,22.,57.)
 var out:=_seat.global_basis.z.normalized()
 var facing:=rad_to_deg(atan2(-out.x,-out.z))
 var requested:=wrapf(_yaw_to+_look_delta.x-facing,-180.,180.)-motion.x*sensitivity
 _look_delta.x=wrapf(facing+clampf(requested,-arc,arc)-_yaw_to,-180.,180.)
 _look_delta.y=clampf(_look_delta.y+motion.y*sensitivity,-32.-_creek_pitch,28.-_creek_pitch)
 _creek_view(clampf(_clock/CREEK_IN,0.,1.))
 return true

func active()->bool:
 return is_instance_valid(_seat)

func allowed()->bool:
 return field.first_person.active and field.first_person.can_walk() and not field.shore.wet() and not field.airborne and not field._pending.is_valid() and field.world.lake_harbor.field!=field and not field.game.pipe_editor.active and not field.game.order_field_locator.active

func _node(id:Variant)->Node3D:
 if id==COURT_SEAT_ID:
  var roads:Node3D=field.world.service_roads
  if is_instance_valid(roads) and is_instance_valid(roads.orchard) and roads.orchard.open and roads.orchard.is_visible_in_tree():return roads.orchard.seat
  return null
 if id==CREEK_SEAT_ID:
  var b:Node3D=field.world.creek_crossing
  if is_instance_valid(b) and b.owner_clear and b.is_visible_in_tree():return b.seat
  return null
 return field.game.decorating.nodes.get(id)

func trace(origin:Vector3,direction:Vector3)->Dictionary:
 if not allowed():return {}
 var decorating=field.game.decorating
 if not is_instance_valid(decorating):return {}
 var result:Dictionary={}
 var closest:=INF
 var candidates:Array=[CREEK_SEAT_ID,COURT_SEAT_ID]
 for row:Dictionary in Farm.progress_data.decor:
  if row.key=="bench":candidates.append(row.id)
 for id:Variant in candidates:
  var node:Node3D=_node(id)
  if not is_instance_valid(node) or not node.is_visible_in_tree() or not field.can_reach(node.global_position,REACH):continue
  var inverse:=node.global_transform.affine_inverse()
  # Only enter from the open front, not through the backrest or a fence.
  if (inverse*field.global_position).z<.38:continue
  var hit:Variant=SEAT_BOUNDS.intersects_ray(inverse*origin,inverse.basis*direction)
  if hit==null:continue
  var distance:=origin.distance_to(node.to_global(hit))
  if distance>=closest:continue
  var focus:=node.to_global(Vector3(0.,.65,.10))
  result={"kind":"yard_rest","point":focus,"label":"坐下看风景","id":id,"reach":REACH,"distance":distance}
  closest=distance
 return result

func begin(item:Dictionary)->bool:
 if active() or not allowed() or item.get("kind","")!="yard_rest":return false
 var node:Node3D=_node(item.id)
 if not is_instance_valid(node) or not node.is_visible_in_tree() or not field.can_reach(node.global_position,REACH):return false
 var view=field.first_person
 if not view.target.reachable(item):return false
 _seat=node;_where=node.global_position;_from=view.camera.global_position
 _clock=0.;_exit_yaw=field.game._camera_yaw;_exit_pitch=view.pitch;_settle_look=true
 var outward:=node.global_basis.z
 _yaw_to=rad_to_deg(atan2(-outward.x,-outward.z))
 _creek=item.id==CREEK_SEAT_ID
 _rising=false;_look_delta=Vector2.ZERO
 if _creek:
  var bridge:Node3D=field.world.creek_crossing
  var sight:Vector3=bridge._p(.18,-.12,bridge.crest+.06)
  var dir:=_creek_eye().direction_to(sight)
  _yaw_to=rad_to_deg(atan2(-dir.x,-dir.z))
  _creek_pitch=clampf(-rad_to_deg(asin(dir.y)),-12.,16.)
 field.velocity=Vector2.ZERO
 field.avatar.clear_farm_gesture()
 field.game.hud.set_field_mode(true,true)
 field._update_prompt()
 return true

func cue()->Dictionary:
 if _creek and _rising:return {"kind":"yard_rest","point":_where+Vector3.UP*.75,"label":"起身中","id":-1,"enabled":false}
 return {"kind":"yard_rest","point":_where+Vector3.UP*.75,"label":"起身 · 也可按移动键","id":-1}

func stand()->void:
 if not _creek or not active():
  stop()
  return
 if _rising:return
 _rise_from=field.first_person.camera.global_position
 _rise_yaw=field.game._camera_yaw;_rise_pitch=field.first_person.pitch
 _clock=0.;_rising=true

func stop(restore_look:bool=true)->void:
 if not active() and not _where.is_finite():return
 _seat=null;_where=Vector3.INF;_creek=false;_rising=false;_look_delta=Vector2.ZERO
 if field.first_person.active:
  if restore_look:
   field.game._camera_yaw=_exit_yaw
   field.first_person.pitch=_exit_pitch
  field.game.hud.set_field_mode(field.active,true)

func step(delta:float,axis:Vector2)->bool:
 if not active():
  if _where.is_finite():stop(false)
  return false
 if (axis.length_squared()>.0121 and not _creek) or not allowed() or not _seat.is_visible_in_tree() or _seat.is_queued_for_deletion() or _seat.global_position.distance_squared_to(_where)>.0036:
  # Walk in the current look direction, not in the old heading behind the chair.
  stop(false)
  return false
 if _creek:
  if axis.length_squared()>.0121:stand()
  if _rising:
   _clock=minf(CREEK_OUT,_clock+delta)
   var u:=smoothstep(.17,1.,_clock/CREEK_OUT)
   field.game._camera_yaw=rad_to_deg(lerp_angle(deg_to_rad(_rise_yaw),deg_to_rad(_exit_yaw),u))
   field.first_person.pitch=lerpf(_rise_pitch,_exit_pitch,u)
   if _clock>=CREEK_OUT:
    stop();field.first_person.sync_camera();field._update_prompt()
    return false
  else:
   _clock=minf(CREEK_IN,_clock+delta)
   _creek_view(_clock/CREEK_IN)
  field.velocity=Vector2.ZERO;field.first_person.sync_camera();field._update_prompt()
  return true
 var old:=_clock/EASE
 _clock=minf(EASE,_clock+delta)
 if old<1. and _settle_look:
  var t:=smoothstep(0.,1.,_clock/EASE)
  field.game._camera_yaw=rad_to_deg(lerp_angle(deg_to_rad(_exit_yaw),deg_to_rad(_yaw_to),t))
  field.first_person.pitch=lerpf(_exit_pitch,3.,t)
 field.velocity=Vector2.ZERO
 field.first_person.sync_camera()
 field._update_prompt()
 return true

func eye(default:Vector3)->Vector3:
 if not active() or not _seat.is_visible_in_tree() or _seat.is_queued_for_deletion() or _seat.global_position.distance_squared_to(_where)>.0036:return default
 if _creek:
  if _rising:
   var t:=clampf(_clock/CREEK_OUT,0.,1.)
   return _rise_from.lerp(default,smoothstep(0.,.89,t))+Vector3.UP*(sin(PI*t)*.018)
  var t:=clampf(_clock/CREEK_IN,0.,1.)
  return _from.lerp(_creek_eye(),smoothstep(.15,1.,t))+Vector3.UP*(sin(PI*t)*.016)
 return _from.lerp(_seat.to_global(SEAT_EYE),smoothstep(0.,1.,_clock/EASE))

func let_mouse_look()->void:
 # Immediately respect manual camera movement during the seat transition.
 _settle_look=false
