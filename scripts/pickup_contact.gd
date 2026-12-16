extends RefCounted

# Field movement uses its own XZ cylinder and jump integrator. A StaticBody
# (or the union of hidden garage meshes) would not stop the farmer.
var vehicle: Node3D
var boxes: Array[AABB]=[]
var _spec:=Vector3i(-1,-1,-1)

func _init(model: Node3D) -> void:
 vehicle=model

func configure(tier: int,engine: int,rack: int) -> void:
 var spec:=Vector3i(tier,engine,rack)
 if spec==_spec:return
 _spec=spec
 boxes.clear()
 # Dimensions in vehicle space, including the .075 model-to-ground offset.
 # Split the cargo section, handlebar/cab and nose so the player can round
 # the narrow front of the trike or step from the pickup hood onto its roof.
 match tier:
  0,1:
   if tier==1:_part(.58,-1.046,-.315,.831)
   else:_part(.232,-.985,-.315,1.04)
   _part(.22,-.315,.18,1.01)
   _part(.341,.18,.445,1.146)
   _part(.077,.445,1.026,.767)
  2:
   _part(.88,-1.665,-.135,[.992,1.244,1.348][rack])
   _part(.88,-.135,1.09,1.487)
   _part(.915,.767,.913,1.192)
   _part(.88,1.09,1.738 if engine>0 else 1.668,.82)
  3:
   _part(.831,-1.915,.52,2.02)
   _part(.884,.52,1.915,1.70)

func _part(half: float,rear: float,front: float,top: float) -> void:
 boxes.append(AABB(Vector3(-half,.075,rear),Vector3(2.*half,top-.075,front-rear)))

func _center() -> Vector2:
 return Vector2(vehicle.position.x,vehicle.position.z)

# Ignore decorative suspension roll. The cylinder contacts the rounded
# corners of each oriented footprint, not the larger world-axis bounds.
func top_at(point: Vector2,radius: float) -> float:
 var offset:=point-_center()
 if offset.length_squared()>9. or not vehicle.is_visible_in_tree():return -INF
 var p:=offset.rotated(vehicle.rotation.y)
 var top:=-INF
 for box in boxes:
  var dx:=maxf(0.,absf(p.x)-box.end.x)
  var dz:=p.y-clampf(p.y,box.position.z,box.end.z)
  if dx*dx+dz*dz<radius*radius:top=maxf(top,box.end.y)
 return top+vehicle.position.y

# The vehicle can return into an occupied parking space or change size
# while the garage is open. Find the nearest safe exit without crossing a
# fence, wall or resident. This path is not used for ordinary walking.
func clear_arrival(field: Node3D,point: Vector2,feet_y: float) -> Vector2:
 if top_at(point,field.RADIUS)<=feet_y+field.SURFACE_SKIN:return point
 var result:=point
 var limit:=40
 for i in [0,4,2,6,1,3,5,7]:
  var stride:=Vector2.RIGHT.rotated(i*PI/4.-vehicle.rotation.y)*.06
  var previous:=point
  for n in range(1,limit):
   var next:=point+stride*n
   if not field._clear(next,previous,feet_y,true):break
   if absf(field.floor_height(next)-field.floor_height(previous))>.28:break
   if top_at(next,field.RADIUS)<=feet_y+field.SURFACE_SKIN:
    limit=n
    result=next
    break
   previous=next
 return result

func garage(field: Node3D) -> Dictionary:
 if not vehicle.is_visible_in_tree() or not Farm.delivery.is_empty() or not field.can_reach(vehicle.position,3.3):return {}
 var p:=vehicle.to_local(field.position)
 var best:=INF
 var point:=Vector3.ZERO
 for box in boxes:
  var hit:=p.clamp(box.position,box.end)
  hit.y=minf(.74,box.end.y-.04)
  var dist:=Vector2(hit.x-p.x,hit.z-p.z).length_squared()
  if dist<best:
   best=dist
   point=vehicle.to_global(hit)
 # Preserve reach on the smaller vehicles. The centre of a long truck
 # cannot be reached from the bumper, so also accept its nearest surface.
 if best>1.05*1.05 and not field.can_reach(vehicle.position,2.06):return {}
 return {"kind":"garage","id":"garage","point":point,"label":"打开运货车库"}

# Use the same hull to aim at a parked vehicle or to block a reach through
# a passing one. Distance is measured on the actual eye ray, not to origin.
func ray_depth(eye: Vector3,direction: Vector3) -> float:
 if not vehicle.is_visible_in_tree() or eye.distance_squared_to(vehicle.global_position)>36.:return INF
 var origin:=vehicle.to_local(eye)
 var ray:=vehicle.global_basis.inverse()*direction
 var best:=INF
 for box in boxes:
  var hit: Variant=box.intersects_ray(origin,ray)
  if hit!=null:best=minf(best,origin.distance_to(hit))
 return best
