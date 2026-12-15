extends SkeletonModifier3D

var world: Node3D
var animal: Dictionary={}
var soles: Array[Dictionary]=[]
var nose_local:=Vector3.ZERO
var planted_points:=PackedVector3Array()
var last_correction:=0.0
var support_gap:=0.0
var _root:=-1
var _supports: Array[Dictionary]=[]
var _legs: Array[Vector3i]=[]
var debug_vertices:=PackedVector3Array()
var _rest_points:=PackedVector3Array()
var _rest_key:=Vector4(INF,0,0,0)
var _rest_raise:=0.
var _rest_slope:=Quaternion.IDENTITY

func _ready() -> void:
 var skeleton:=get_skeleton()
 var data: Dictionary=JSON.parse_string(FileAccess.get_file_as_string("res://assets/animals/forest_contacts.json"))[animal["type"]]
 var support: Dictionary=JSON.parse_string(FileAccess.get_file_as_string("res://assets/animals/rest_profiles.json"))[animal["type"]]
 for p in support.get("contacts",[]):_rest_points.append(Vector3(p[0],p[1],p[2]))
 var n: Array=data["nose_local"];nose_local=Vector3(n[0],n[1],n[2])
 for source in data["soles"]:
  var point: Array=source["sole_local"]
  soles.append({"bone":skeleton.find_bone(source["bone"]),"local":Vector3(point[0],point[1],point[2])})
 for i in skeleton.get_bone_count():
  if skeleton.get_bone_parent(i)<0:_root=i;break
 for prefix in ["front","back"]:
  for side in ["_L","_R"]:_legs.append(Vector3i(skeleton.find_bone(prefix+"Hip"+side),skeleton.find_bone(prefix+"Knee"+side),skeleton.find_bone(prefix+"Ankle"+side)))
 # Cache only unique lower-leg vertices and their skin weights. A sole point
 # attached to a single toe bone misses the deformation at the ankle in Run.
 for node in animal["visual"].find_children("*","MeshInstance3D",true,false):
  if node.skin==null:continue
  var skin: Skin=node.skin;var box: AABB=node.mesh.get_aabb();var seen: Dictionary={}
  var allowed: Dictionary={}
  for pair in data.get("support_vertices",{}).get(String(node.name),[]):allowed[Vector2i(int(pair[0]),int(pair[1]))]=true
  for surface in node.mesh.get_surface_count():
   var arrays: Array=node.mesh.surface_get_arrays(surface)
   var vertices: PackedVector3Array=arrays[Mesh.ARRAY_VERTEX]
   var ids: PackedInt32Array=arrays[Mesh.ARRAY_BONES];var weights: PackedFloat32Array=arrays[Mesh.ARRAY_WEIGHTS]
   var count:=int(float(ids.size())/vertices.size())
   for i in vertices.size():
    var p:=vertices[i]
    if p.y>box.position.y+box.size.y*.13 or seen.has(p):continue
    if data.has("support_vertices") and not allowed.has(Vector2i(surface,i)):continue
    seen[p]=true
    var parts: Array=[];var sum:=0.;var strongest:=0.;var leg:=0
    for j in count:
     var weight:=weights[i*count+j]
     if weight<.00001:continue
     var bind:=ids[i*count+j];var bone:=skin.get_bind_bone(bind)
     if bone<0:bone=skeleton.find_bone(skin.get_bind_name(bind))
     if bone<0:continue
     parts.append({"bone":bone,"local":skin.get_bind_pose(bind)*p,"weight":weight});sum+=weight
     if weight>strongest:
      strongest=weight;var label:=String(skeleton.get_bone_name(bone)).to_lower()
      leg=(0 if "front" in label else 2)+(0 if label.ends_with("_l") else 1)
    if not parts.is_empty():_supports.append({"mesh":node,"surface":surface,"vertex_index":i,"position":p,"parts":parts,"remainder":1.-sum,"leg":leg})
 if _supports.is_empty():push_error("Forest contact support set is empty: "+String(animal["type"]))

func _process_modification_with_delta(_delta: float) -> void:
 if not world or _root<0 or soles.is_empty():return
 if float(animal.get("rest_blend",0.))>.01:
  if float(animal.get("rest_blend",0.))>=.99:_rest_contact()
  return
 _rest_key.x=INF
 if has_meta("gait") and get_meta("gait").owns_feet():return
 var skeleton:=get_skeleton();var gap:=INF;var points:=PackedVector3Array()
 var center: Vector3=animal["node"].position
 var drinking: float=animal["drink_pose"].influence
 var normal: Vector3=world.meadow_normal(center.x,center.z)
 var slope:=Quaternion(Vector3.UP,normal)
 if slope.get_angle()>.20:slope=Quaternion.IDENTITY.slerp(slope,.20/slope.get_angle())
 var root_pose:=skeleton.get_bone_global_pose(_root)
 root_pose.basis=skeleton.global_basis.inverse()*Basis(slope)*skeleton.global_basis*root_pose.basis
 if drinking>.001:
  var right: Vector3=animal["visual"].global_basis.x.normalized()
  root_pose.basis=skeleton.global_basis.inverse()*Basis(Quaternion(right,.13*drinking))*skeleton.global_basis*root_pose.basis
 skeleton.set_bone_global_pose(_root,root_pose)
 var low: Array[float]=[INF,INF,INF,INF];var foot_points: Array[Vector3]=[Vector3.ZERO,Vector3.ZERO,Vector3.ZERO,Vector3.ZERO]
 var transforms: Dictionary={}
 if has_meta("contact_debug"):debug_vertices.clear()
 for vertex in _supports:
  var p: Vector3=vertex["position"]*float(vertex["remainder"])
  for part in vertex["parts"]:
   var bone: int=part["bone"]
   if not transforms.has(bone):transforms[bone]=skeleton.get_bone_global_pose(bone)
   p+=(transforms[bone]*part["local"])*float(part["weight"])
  p=vertex["mesh"].global_transform*p
  if has_meta("contact_debug"):debug_vertices.append(p)
  var relative_height:=normal.dot(p-center)
  var leg: int=vertex["leg"]
  if relative_height<low[leg]:low[leg]=relative_height;foot_points[leg]=p
 for leg in 4:
  if is_inf(low[leg]):continue
  var point: Vector3=foot_points[leg];points.append(point);gap=minf(gap,point.y-world.walk_height_at(point.x,point.z))
 if points.is_empty():return
 var correction:=clampf(.015-gap,-.16,.16)
 var ankle_targets: Array[Vector3]=[]
 if drinking>.001:
  for leg in 4:
   var ankle: Vector3=skeleton.global_transform*skeleton.get_bone_global_pose(_legs[leg].z).origin
   var point: Vector3=foot_points[leg]
   ankle_targets.append(ankle+Vector3(0,world.walk_height_at(point.x,point.z)+.015-point.y,0))
 var pose:=skeleton.get_bone_global_pose(_root)
 var crouch:=float(animal["height"])*.17*drinking
 pose.origin+=skeleton.global_basis.inverse()*Vector3(0,correction-crouch,0)
 skeleton.set_bone_global_pose(_root,pose)
 if drinking>.001:
  for leg in 4:_plant_leg(skeleton,_legs[leg],ankle_targets[leg],leg<2)
 planted_points.clear()
 for point in points:planted_points.append(point+Vector3(0,correction,0))
 last_correction=correction;support_gap=gap+correction
 if has_meta("contact_debug"):
  for i in debug_vertices.size():debug_vertices[i]+=Vector3(0,correction-crouch,0)

func _rest_contact() -> void:
 if _rest_points.is_empty():return
 var skeleton:=get_skeleton();var pose:=skeleton.get_bone_global_pose(_root)
 var centre: Vector3=animal["node"].position;var yaw: float=animal["facing"]
 var key:=Vector4(centre.x,centre.y,centre.z,yaw)
 if key!=_rest_key:
  _rest_key=key
  var normal: Vector3=world.meadow_normal(centre.x,centre.z)
  _rest_slope=Quaternion(Vector3.UP,normal)
  if _rest_slope.get_angle()>.20:_rest_slope=Quaternion.IDENTITY.slerp(_rest_slope,.20/_rest_slope.get_angle())
  var pivot:=skeleton.global_transform*pose.origin
  var facing:=Basis(Vector3.UP,yaw);var height: float=animal["height"]
  _rest_raise=-INF
  for point in _rest_points:
   var p: Vector3=centre+facing*point*height+Vector3.UP*float(animal["rest_offset"])
   p=pivot+_rest_slope*(p-pivot)
   _rest_raise=maxf(_rest_raise,world.walk_height_at(p.x,p.z)+.009-p.y)
 pose.basis=skeleton.global_basis.inverse()*Basis(_rest_slope)*skeleton.global_basis*pose.basis
 pose.origin+=skeleton.global_basis.inverse()*Vector3(0,_rest_raise,0)
 skeleton.set_bone_global_pose(_root,pose)

func _plant_leg(skeleton: Skeleton3D,chain: Vector3i,target_world: Vector3,front: bool) -> void:
 if chain.x<0 or chain.y<0 or chain.z<0:return
 var hip:=skeleton.get_bone_global_pose(chain.x);var knee:=skeleton.get_bone_global_pose(chain.y);var ankle:=skeleton.get_bone_global_pose(chain.z)
 var foot_basis:=ankle.basis
 var target:=skeleton.global_transform.affine_inverse()*target_world
 var upper:=hip.origin.distance_to(knee.origin);var lower:=knee.origin.distance_to(ankle.origin)
 if minf(upper,lower)<.001:return
 var direction: Vector3=(target-hip.origin).normalized()
 var distance:=clampf(target.distance_to(hip.origin),absf(upper-lower)+.001,upper+lower-.001)
 var pole: Vector3=knee.origin-hip.origin-direction*(knee.origin-hip.origin).dot(direction)
 if pole.length_squared()<.0001:
  var forward: Vector3=skeleton.global_basis.inverse()*animal["visual"].global_basis.z*( -1.0 if front else 1.0)
  pole=forward-direction*forward.dot(direction)
 pole= pole.normalized()
 var cosine:=clampf((upper*upper+distance*distance-lower*lower)/(2.*upper*distance),-1.,1.)
 var desired_knee:=hip.origin+direction*(cosine*upper)+pole*(sqrt(maxf(0.,1.-cosine*cosine))*upper)
 hip.basis=Basis(Quaternion((knee.origin-hip.origin).normalized(),(desired_knee-hip.origin).normalized()))*hip.basis
 skeleton.set_bone_global_pose(chain.x,hip)
 knee=skeleton.get_bone_global_pose(chain.y);ankle=skeleton.get_bone_global_pose(chain.z)
 var desired_ankle:=hip.origin+direction*distance
 knee.basis=Basis(Quaternion((ankle.origin-knee.origin).normalized(),(desired_ankle-knee.origin).normalized()))*knee.basis
 skeleton.set_bone_global_pose(chain.y,knee)
 ankle=skeleton.get_bone_global_pose(chain.z);ankle.basis=foot_basis;skeleton.set_bone_global_pose(chain.z,ankle)
