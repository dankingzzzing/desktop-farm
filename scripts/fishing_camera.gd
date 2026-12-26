extends RefCounted

var world: Node3D
var occluders: Array[Dictionary]=[]
var masked: Array[Dictionary]=[]
var _hidden_parts: Dictionary={}
# An optical look at the existing float, never a fish finder or a new cast target.
var observing_float:=false
var _lens_mix:=0.
var _lens_frame:=-1
const NORMAL_FOV:=66.
const FLOAT_FOV:=46.

func can_observe(session: Node3D) -> bool:
 return session.first_person and session.method=="float" and session.stage in [session.Stage.WAIT,session.Stage.BITE]

func toggle_observation(session: Node3D) -> void:
 if not can_observe(session) or Farm.paused:return
 observing_float=not observing_float
 session.ui.update_signal()

func _observation_fov(session: Node3D) -> float:
 if not can_observe(session):observing_float=false
 var frame:=Engine.get_process_frames()
 if frame!=_lens_frame:
  _lens_frame=frame
  _lens_mix=move_toward(_lens_mix,float(observing_float),minf(.05,session.get_process_delta_time())/.26)
 return lerpf(NORMAL_FOV,FLOAT_FOV,smoothstep(0.,1.,_lens_mix))
var _arms:=preload("res://scripts/water_sleeves.gd").new()

# Keep the actual rod, guides, hands and bending rig. Do not hide the entire
# avatar: its hands are descendants of the torso. Preserve the angler's shadow
# and avoid changing light layer membership while the player moves.
func set_angler(avatar: Node3D,enabled: bool) -> void:
 if not enabled:
  for piece in _hidden_parts:
   if is_instance_valid(piece):piece.cast_shadow=_hidden_parts[piece]
  _hidden_parts.clear()
  observing_float=false
  _lens_mix=0.
  _lens_frame=-1
  _arms.hide()
  return
 if not _hidden_parts.is_empty():return
 for piece in avatar.find_children("*","GeometryInstance3D",true,false):
  if avatar.rod.is_ancestor_of(piece):continue
  _hidden_parts[piece]=piece.cast_shadow
  piece.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_SHADOWS_ONLY

func angler_view(session: Node3D) -> void:
 var camera: Camera3D=world.camera
 var spot: Vector3=session.spot.water
 var feet: Vector3=session.farmer.global_position
 var forward:=Vector3(spot.x-feet.x,0.,spot.z-feet.z).normalized()
 if forward.is_zero_approx():forward=session.farmer.global_basis.z
 var aboard: bool=session.spot.kind=="lake"
 var eye:=feet-forward*.27
 eye.y=world.lake_harbor.Wilds.level(Vector2(feet.x,feet.z))+.97 if aboard else feet.y+session.farmer.first_person.EYE_HEIGHT
 # Keep the horizon level through swell, casts and hard pulls. Reserve space
 # at right for the tackle drawer and tension meter without chasing the float.
 var dip:=atan2(eye.y-spot.y,maxf(.2,(spot-eye).dot(forward)))
 var yaw:=atan2(-forward.x,-forward.z)
 camera.fov=_observation_fov(session)
 camera.near=.04
 camera.size=session.farmer.FOLLOW_SIZE
 camera.global_transform=Transform3D(Basis(Vector3.UP,yaw-.12)*Basis(Vector3.RIGHT,-clampf(dip*.79+.075,.16,.94)),eye)
 # On compact windows the actual tackle drawer can occupy nearly half the view.
 # Keep the selected point at least a thumb-width outside its real left edge;
 # correct only when needed, not according to where a moving fish happens to be.
 if session.stage==session.Stage.PREP and session.ui.tackle.is_visible_in_tree():
  var view_rect:=camera.get_viewport().get_visible_rect()
  var margin:=maxf(24.,view_rect.size.x*.055)
  var edge: Vector2=session.ui.tackle.get_global_transform_with_canvas()*Vector2.ZERO
  var safe_x:=maxf(view_rect.size.x*.19,edge.x-margin)
  var screen:=camera.unproject_position(spot)
  if screen.x>safe_x and view_rect.size.y>0.:
   var focal:=view_rect.size.y*.5/tan(deg_to_rad(camera.fov)*.5)
   var turn:=atan((screen.x-view_rect.size.x*.5)/focal)-atan((safe_x-view_rect.size.x*.5)/focal)
   camera.global_basis=Basis(Vector3.UP,-clampf(turn,0.,.26))*camera.global_basis
 session.game._camera_dirty=false
 var avatar: Node3D=session.farmer.avatar
 if avatar.rod.visible:_arms.pose(avatar,avatar.hands,session.farmer.global_transform)
 else:_arms.hide()

func setup(land: Node3D) -> void:
 world=land
 _register(world.get_children())
 if is_instance_valid(world.details) and is_instance_valid(world.details.background_layer):
  _register(world.details.background_layer.get_children())

func _register(nodes: Array) -> void:
 for node in nodes:
  if not node is Node3D or not node.visible or node.has_meta("cleared_harbor"):continue
  if node is MultiMeshInstance3D and node.get_meta("camera_tree",false):
   var mm: MultiMesh=node.multimesh
   for i in mm.instance_count:
    var at:=mm.get_instance_transform(i)
    var mesh_bounds: AABB=node.global_transform*at*mm.mesh.get_aabb()
    occluders.append({"box":mesh_bounds.grow(.08),"node":node,"index":i,"transform":at,"tree":true})
   continue
  var asset:=String(node.get_meta("source_asset",""))
  if not asset.begins_with("oak_") and asset not in ["stream_waterwheel","shelter_duck","home_duck","rock_0","rock_1","rock_2"]:continue
  var bounds: AABB=world._geometry_bounds(node)
  if bounds.size.y<.9:continue
  occluders.append({"box":bounds.grow(.06),"node":node,"index":-1,"tree":asset.begins_with("oak_")})

func choose(focus: Vector3,water: Vector3,person: Vector3,yaw: float,pitch: float,extent: float) -> Vector2:
 var best:=Vector2(yaw,pitch)
 var cost:=INF
 var distance:=extent*.5/tan(deg_to_rad(world.VIEW_FOV*.5))
 for tilt in [pitch,minf(pitch+13.,72.)]:
  for offset in [0.,36.,-36.,75.,-75.,115.,-115.,180.]:
   var h:=deg_to_rad(yaw+offset)
   var v:=deg_to_rad(tilt)
   var camera:=focus+Vector3(sin(h)*cos(v),sin(v),cos(h)*cos(v))*distance
   var blockers:=cover(camera,water,person)
   var score:=absf(offset)*.085+absf(tilt-pitch)*.25
   for entry in blockers:score+=2.8 if entry["tree"] else 170.
   for fraction in [.0,.26,.55,.79]:
    var sight:=camera.lerp(water,fraction)
    if world.height_at(sight.x,sight.z)>sight.y-.12:score+=95.
   if score<cost:
    cost=score;best=Vector2(yaw+offset,tilt)
   if score==0.:return best
 return best

func cover(camera: Vector3,water: Vector3,person: Vector3) -> Array[Dictionary]:
 var hits: Array[Dictionary]=[]
 var volume:=AABB(camera,Vector3.ZERO).expand(water).expand(person).grow(.15)
 for item in occluders:
  var bounds: AABB=item["box"]
  if not volume.intersects(bounds):continue
  if bounds.intersects_segment(camera,water)!=null or bounds.intersects_segment(camera,person)!=null:
   hits.append(item)
 return hits

func reveal(camera: Vector3,water: Vector3,person: Vector3) -> void:
 var hits:=cover(camera,water,person)
 for i in range(masked.size()-1,-1,-1):
  if masked[i] in hits:continue
  _set_visible(masked[i],true);masked.remove_at(i)
 for item in hits:
  if not item["tree"] or item in masked:continue
  _set_visible(item,false);masked.append(item)

func restore() -> void:
 for item in masked:_set_visible(item,true)
 masked.clear()

func _set_visible(item: Dictionary,on: bool) -> void:
 var node: Node3D=item["node"]
 if not is_instance_valid(node):return
 if item["index"]<0:
  node.visible=on
  return
 var at: Transform3D=item["transform"]
 if not on:at.basis=Basis.from_scale(Vector3.ZERO)
 node.multimesh.set_instance_transform(item["index"],at)
