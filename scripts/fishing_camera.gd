extends RefCounted

var world: Node3D
var occluders: Array[Dictionary]=[]
var masked: Array[Dictionary]=[]
var _hidden_parts: Dictionary={}
var _arms:=preload("res://scripts/water_sleeves.gd").new()

# Keep the actual rod, guides, hands and bending rig. Do not hide the entire
# avatar: its hands are descendants of the torso. Layers survive blink updates.
func set_angler(avatar: Node3D,enabled: bool) -> void:
 if not enabled:
  for piece in _hidden_parts:
   if is_instance_valid(piece):piece.layers=_hidden_parts[piece]
  _hidden_parts.clear()
  _arms.hide()
  return
 if not _hidden_parts.is_empty():return
 for piece in avatar.find_children("*","GeometryInstance3D",true,false):
  if avatar.rod.is_ancestor_of(piece):continue
  _hidden_parts[piece]=piece.layers
  piece.layers=0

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
 camera.fov=66.
 camera.near=.04
 camera.size=session.farmer.FOLLOW_SIZE
 camera.global_transform=Transform3D(Basis(Vector3.UP,yaw-.12)*Basis(Vector3.RIGHT,-clampf(dip*.79+.075,.16,.94)),eye)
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
