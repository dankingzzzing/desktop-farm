extends SkeletonModifier3D

# Late, terrain-aware two-bone IK. Phase follows measured travel, never a timer.
# A stance target is stored in world space until lift-off, including on turns.
var actor: Node3D
var visual: Node3D
var world: Node3D
var record: Dictionary={}
var species: String
var stature:=1.
var legs: Array[Dictionary]=[]
var phase:=0.
var planted_points:=PackedVector3Array()
var swing_flags: Array[bool]=[]
var travelled:=0.
var _previous:=Vector3.INF
var _yaw:=0.
var _blend:=0.
var _initialized:=false
var _was_active:=false
var _walked:=false
var _turn_radius:=.25
var distance_stride:=.50
var _reach:=.15
var _support_lower:=0.
var _root_bone:=-1
var _root_neutral:=Transform3D.IDENTITY
var _body_neutral: Dictionary={}
var _slope:=Quaternion.IDENTITY

func setup(body: Node3D,model: Node3D,land: Node3D,kind: String,size: float,forest: Dictionary={}) -> void:
 actor=body;visual=model;world=land;species=kind;stature=size;record=forest
 distance_stride=size*({"rabbit":.57,"chick":.48,"chicken":.44,"duck":.48,"cat":.61,"dog":.65}.get(kind,.54))
 name="TerrainSkeletalGait"

func _calibrate() -> void:
 legs.clear();_body_neutral.clear();_walked=false;_support_lower=0.
 var skeleton:=get_skeleton()
 _root_bone=skeleton.find_bone("Root")
 if _root_bone>=0:_root_neutral=skeleton.get_bone_global_pose(_root_bone)
 for label in ["Spine1","Spine2","Spine3","Chest","backRump_L","backRump_R","frontRump_L","frontRump_R","frontHip_L","frontHip_R","backHip_L","backHip_R"]:
  var bone=skeleton.find_bone(label)
  if bone>=0:_body_neutral[bone]=skeleton.get_bone_pose(bone)
 var chains: Array=[]
 if species in ["chicken","chick","duck"]:
  chains=[["HipL","LegL","FootL"],["HipR","LegtR","FootR"]]
 elif species in ["alpaca","goata","horse","deer_forest"]:
  for prefix in ["front","back"]:
   for side in ["_L","_R"]:chains.append([prefix+"Rump"+side if skeleton.find_bone(prefix+"Rump"+side)>=0 else prefix+"Hip"+side,prefix+"Knee"+side,prefix+"Ankle"+side])
 else:
  for side in ["L1","R1","L2","R2"]:chains.append(["Hip_"+side,"Knee_"+side,"Foot_"+side])
 for i in chains.size():
  var names: Array=chains[i];var ids:=Vector3i(skeleton.find_bone(names[0]),skeleton.find_bone(names[1]),skeleton.find_bone(names[2]))
  if mini(ids.x,mini(ids.y,ids.z))<0:continue
  var hip:=skeleton.get_bone_global_pose(ids.x);var knee:=skeleton.get_bone_global_pose(ids.y);var foot:=skeleton.get_bone_global_pose(ids.z)
  var at:=skeleton.global_transform*foot.origin
  var pole:=visual.global_basis.inverse()*(skeleton.global_basis*(knee.origin-hip.origin)).normalized()
  var hip_local=visual.to_local(skeleton.global_transform*hip.origin);var centred=visual.to_local(at)
  var centering=1. if species=="rabbit" else .75 if species=="alpaca" else .25
  centred.z=lerpf(centred.z,hip_local.z,centering);centred.x=lerpf(centred.x,hip_local.x,.12)
  legs.append({"walk_neutral":centred,"chain":ids,"neutral":visual.to_local(at),"offset":clampf(at.y-actor.global_position.y,.008,stature*.19),"pole":pole,"basis":visual.global_basis.inverse()*skeleton.global_basis*foot.basis,"anchor":at,"swing":false,"from":at,"to":at,"settle":0.,"index":i})
 var reaches: Array[float]=[]
 for leg in legs:
  var chain: Vector3i=leg["chain"];var h=skeleton.global_transform*skeleton.get_bone_global_pose(chain.x).origin;var k=skeleton.global_transform*skeleton.get_bone_global_pose(chain.y).origin;var f=skeleton.global_transform*skeleton.get_bone_global_pose(chain.z).origin
  reaches.append(h.distance_to(k)+k.distance_to(f))
 if not reaches.is_empty():
  reaches.sort();_reach=reaches[0] if species in ["rabbit","alpaca","cat","chicken","chick"] else reaches[reaches.size()/2];distance_stride=_reach*1.05
  if species=="rabbit":distance_stride=reaches.back()*1.40
 for leg in legs:
  var foot=visual.to_global(leg["neutral"]);_turn_radius=maxf(_turn_radius,Vector2(foot.x-actor.global_position.x,foot.z-actor.global_position.z).length())
 if record.is_empty():actor.speed=minf(actor.speed,clampf(distance_stride*2.2,.10,.60))
 else:
  record["walk_speed"]=minf(float(record["walk_speed"]),clampf(distance_stride*2.1,.24,.85))
  record["run_speed"]=minf(float(record["run_speed"]),distance_stride*1.65*4.)
 _previous=actor.global_position;_yaw=visual.global_rotation.y;_initialized=true

func owns_feet() -> bool:
 if not actor or Farm.paused:return false
 if not record.is_empty():return record.get("clip","") in ["Walk","Run","Idle"] and float(record.get("rest_blend",0.))<.01 and record.get("mode","") not in ["drink","browse"]
 if species=="duck" and world.duck_waterways.swimming(Vector2(actor.position.x,actor.position.z),actor.radius):return false
 return actor._clip in ["Walk","Idle"] and actor.state not in ["sleep","rain_rest","eat","drink","forage","fishing","digging"]

func _floor(at: Vector3) -> float:
 if not record.is_empty():return world.walk_height_at(at.x,at.z)+.008
 return world.animal_floor_height(species,at.x,at.z,actor.life_scale)+.025

func _process_modification_with_delta(delta: float) -> void:
 if not actor or not visual:return
 if not _initialized:_calibrate()
 var now:=actor.global_position;var yaw:=visual.global_rotation.y
 var step_vector:=now-_previous;step_vector.y=0.
 var distance:=step_vector.length()
 var yaw_step:=angle_difference(_yaw,yaw);var turning:=absf(yaw_step)
 _previous=now;_yaw=yaw
 if not owns_feet():_was_active=false;_blend=0.;return
 if not _was_active:
  for leg in legs:leg["anchor"]=Vector3.INF;leg["swing"]=false
  _was_active=true
 var running: bool=record.get("running",false)
 var stride:=distance_stride*(1.65 if running else 1.)
 var moving:=distance>.000025 or turning>.00035
 if moving:_walked=true
 if distance>stature*.45 or turning>.60: # Spawn/teleport is not a stride or a planted turn.
  for leg in legs:leg["anchor"]=Vector3.INF;leg["swing"]=false
  distance=0.;step_vector=Vector3.ZERO;yaw_step=0.;turning=0.;moving=false
 travelled+=distance
 var phase_step:=maxf(distance,turning*_turn_radius)/maxf(.025,stride)
 phase+=phase_step
 _blend=move_toward(_blend,1.,delta*7.)
 planted_points.clear();swing_flags.clear()
 var skeleton:=get_skeleton()
 if _root_bone>=0:
  var root_pose=skeleton.get_bone_global_pose(_root_bone)
  root_pose.basis=_root_neutral.basis.slerp(root_pose.basis,.12)
  root_pose.origin=_root_neutral.origin+(root_pose.origin-_root_neutral.origin)*.10+skeleton.global_basis.inverse()*Vector3.DOWN*_reach*(0. if legs.size()==2 else .065)*_blend
  if legs.size()==4:
   var feet: Array[Vector3]=[]
   for leg in legs:
    var at=visual.to_global(leg["neutral"]);at.y=_floor(at);feet.append(at)
   var front=(feet[0]+feet[1])*.5;var rear=(feet[2]+feet[3])*.5;var left=(feet[0]+feet[2])*.5;var right=(feet[1]+feet[3])*.5
   var length=maxf(.12,Vector2(front.x-rear.x,front.z-rear.z).length());var width=maxf(.12,Vector2(left.x-right.x,left.z-right.z).length())
   var local_normal=Vector3(clampf((left.y-right.y)/width,-.24,.24),1.,clampf((rear.y-front.y)/length,-.28,.28)).normalized()
   var normal=visual.global_basis.orthonormalized()*local_normal
   var wanted=Quaternion(Vector3.UP,normal.normalized());_slope=_slope.slerp(wanted,1.-exp(-delta*7.))
   root_pose.basis=skeleton.global_basis.inverse()*Basis(_slope)*skeleton.global_basis*root_pose.basis
  skeleton.set_bone_global_pose(_root_bone,root_pose)
 for bone in _body_neutral:
  var pose: Transform3D=_body_neutral[bone];skeleton.set_bone_pose(bone,pose.interpolate_with(skeleton.get_bone_pose(bone),.18 if running else .10))
 var forward:=visual.global_basis.z.normalized();forward.y=0.;forward=forward.normalized()
 var backing: bool=record.get("backing",false)
 if backing:forward=-forward
 for leg in legs:
  var i: int=leg["index"]
  var offsets: Array=[0.,.5,.75,.25] # Four-beat walk: LH -> LF -> RH -> RF.
  if running:offsets=[0.,.5,.5,0.]
  if legs.size()==2:offsets=[0.,.5]
  if species=="rabbit":offsets=[0.,.06,.48,.54]
  var t:=fposmod(phase+float(offsets[i]),1.)
  var stance:=.66 if not running else .52
  if species=="rabbit":stance=.30 if i<2 else .46
  var rest: Vector3=visual.to_global(leg["walk_neutral"] if _walked else leg["neutral"])
  rest.y=_floor(rest)+float(leg["offset"])
  if not Vector3(leg["anchor"]).is_finite():leg["anchor"]=rest
  var target: Vector3=leg["anchor"]
  if moving and t>=stance:
   if not leg["swing"]:
    leg["from"]=target
    var ahead=1.-stance*.5;var angle_ahead=clampf(yaw_step/maxf(.00001,phase_step)*ahead,-.80,.80)
    var radial=rest-actor.global_position
    var shift=(step_vector/maxf(.00001,phase_step)*ahead).rotated(Vector3.UP,angle_ahead*.5)
    leg["to"]=actor.global_position+radial.rotated(Vector3.UP,angle_ahead)+shift
    leg["to"].y=_floor(leg["to"])+float(leg["offset"]);leg["swing"]=true;leg["settle"]=0.
   var u: float=(t-stance)/(1.-stance)
   target=Vector3(leg["from"]).lerp(leg["to"],smoothstep(0.,1.,u))
   target.y+=sin(u*PI)*minf(_reach*.38,stature*(.095 if species=="rabbit" else .067 if legs.size()==2 else .055))
  elif leg["swing"]:
   if moving:leg["anchor"]=leg["to"];leg["swing"]=false;target=leg["anchor"]
   else:
    leg["settle"]=minf(1.,float(leg["settle"])+delta*9.)
    target=Vector3(leg["from"]).lerp(leg["to"],smoothstep(0.,1.,leg["settle"]))
    if float(leg["settle"])>=1.:leg["anchor"]=leg["to"];leg["swing"]=false
  # A teleported target is reset above; ordinary stance never follows the body.
  if target.distance_to(rest)>stature*.48 and not leg["swing"]:
   leg["from"]=target;leg["to"]=rest;leg["swing"]=true;leg["settle"]=0.
  planted_points.append(target);swing_flags.append(leg["swing"])
 var required:=-INF;var permitted:=INF
 for i in legs.size():
  var chain: Vector3i=legs[i]["chain"];var h=skeleton.global_transform*skeleton.get_bone_global_pose(chain.x).origin;var k=skeleton.global_transform*skeleton.get_bone_global_pose(chain.y).origin;var f=skeleton.global_transform*skeleton.get_bone_global_pose(chain.z).origin
  var t: Vector3=planted_points[i];var upper=h.distance_to(k);var lower=k.distance_to(f);var reach=(upper+lower)*.987
  var minimum=absf(upper-lower)*1.025
  var horizontal=Vector2(h.x-t.x,h.z-t.z).length();var vertical=sqrt(maxf(.000001,reach*reach-horizontal*horizontal))
  required=maxf(required,h.y-t.y-vertical)
  permitted=minf(permitted,h.y-t.y-sqrt(maxf(0.,minimum*minimum-horizontal*horizontal)))
 _support_lower=move_toward(_support_lower,clampf(minf(maxf(0.,required),permitted),-stature*.07,stature*.09),delta*stature*.40)
 if _root_bone>=0 and absf(_support_lower)>.00001:
  var root_pose=skeleton.get_bone_global_pose(_root_bone);root_pose.origin+=skeleton.global_basis.inverse()*Vector3.DOWN*_support_lower*_blend;skeleton.set_bone_global_pose(_root_bone,root_pose)
 for i in legs.size():
  var ankle_world:=skeleton.global_transform*skeleton.get_bone_global_pose(legs[i]["chain"].z).origin
  _place(skeleton,legs[i],ankle_world.lerp(planted_points[i],_blend))

func _place(skeleton: Skeleton3D,leg: Dictionary,target_world: Vector3) -> void:
 var chain: Vector3i=leg["chain"]
 var hip:=skeleton.get_bone_global_pose(chain.x);var knee:=skeleton.get_bone_global_pose(chain.y);var foot:=skeleton.get_bone_global_pose(chain.z)
 var upper:=hip.origin.distance_to(knee.origin);var lower:=knee.origin.distance_to(foot.origin)
 if minf(upper,lower)<.00001:return
 var target:=skeleton.global_transform.affine_inverse()*target_world
 var direction: Vector3=(target-hip.origin).normalized()
 var length:=clampf(hip.origin.distance_to(target),absf(upper-lower)+.0001,(upper+lower)*.997)
 var pole:=skeleton.global_basis.inverse()*visual.global_basis*Vector3(leg["pole"])
 pole-=direction*pole.dot(direction)
 if pole.length_squared()<.000001:pole=Vector3.RIGHT-direction*direction.x
 pole= pole.normalized()
 var cosine:=clampf((upper*upper+length*length-lower*lower)/(2.*upper*length),-1.,1.)
 var desired:=hip.origin+direction*upper*cosine+pole*upper*sqrt(maxf(0.,1.-cosine*cosine))
 hip.basis=Basis(Quaternion((knee.origin-hip.origin).normalized(),(desired-hip.origin).normalized()))*hip.basis;skeleton.set_bone_global_pose(chain.x,hip)
 knee=skeleton.get_bone_global_pose(chain.y);foot=skeleton.get_bone_global_pose(chain.z)
 knee.basis=Basis(Quaternion((foot.origin-knee.origin).normalized(),(hip.origin+direction*length-knee.origin).normalized()))*knee.basis;skeleton.set_bone_global_pose(chain.y,knee)
 foot=skeleton.get_bone_global_pose(chain.z)
 foot.basis=skeleton.global_basis.inverse()*visual.global_basis*Basis(leg["basis"])
 skeleton.set_bone_global_pose(chain.z,foot)
