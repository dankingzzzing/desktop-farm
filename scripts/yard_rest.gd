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
 field.velocity=Vector2.ZERO
 field.avatar.clear_farm_gesture()
 field.game.hud.set_field_mode(true,true)
 field._update_prompt()
 return true

func cue()->Dictionary:
 return {"kind":"yard_rest","point":_where+Vector3.UP*.75,"label":"起身 · 也可按移动键","id":-1}

func stop(restore_look:bool=true)->void:
 if not active() and not _where.is_finite():return
 _seat=null;_where=Vector3.INF
 if field.first_person.active:
  if restore_look:
   field.game._camera_yaw=_exit_yaw
   field.first_person.pitch=_exit_pitch
  field.game.hud.set_field_mode(field.active,true)

func step(delta:float,axis:Vector2)->bool:
 if not active():
  if _where.is_finite():stop(false)
  return false
 if axis.length_squared()>.0121 or not allowed() or not _seat.is_visible_in_tree() or _seat.is_queued_for_deletion() or _seat.global_position.distance_squared_to(_where)>.0036:
  # Walk in the current look direction, not in the old heading behind the chair.
  stop(false)
  return false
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
 return _from.lerp(_seat.to_global(SEAT_EYE),smoothstep(0.,1.,_clock/EASE))

func let_mouse_look()->void:
 # Immediately respect manual camera movement during the seat transition.
 _settle_look=false
