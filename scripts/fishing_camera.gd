extends RefCounted

var world: Node3D
var occluders: Array[Dictionary]=[]
var masked: Array[Dictionary]=[]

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
