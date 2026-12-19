extends RefCounted

var actor: Node3D
var _controller: WeakRef
var controller: RefCounted:
 get:return _controller.get_ref()
var legs: Array[Dictionary]=[]
var skeleton: Skeleton3D
var planted_count=0
var swing_count=0
var swim_mix:=0.
var _was_free:=false
var max_lift=0.
var skin: Array[MeshInstance3D]=[]
static var _leg_mesh: CylinderMesh
static var _skin_material: ShaderMaterial

func setup(node: Node3D,owner_turtles: RefCounted):
 actor=node
 _controller=weakref(owner_turtles)
 for old in node.find_children("Flipper*","MeshInstance3D",true,false):old.hide()
 if not _leg_mesh:
  _leg_mesh=CylinderMesh.new()
  # Keep the source mesh inside the shell bounds. The shader expands each leg
  # toward its planted foot, while custom_aabb covers its full animated reach.
  _leg_mesh.bottom_radius=.12
  _leg_mesh.top_radius=.12
  _leg_mesh.height=.38
  _leg_mesh.radial_segments=14
  _leg_mesh.rings=14
  _skin_material=ShaderMaterial.new()
  _skin_material.shader=preload("res://shaders/turtle_skin.gdshader")
 for i in 4:
  var limb:=MeshInstance3D.new()
  limb.name="ContinuousLeg_%d"%i
  limb.mesh=_leg_mesh
  limb.material_override=_skin_material
  limb.custom_aabb=AABB(Vector3(-.8,-.5,-.8),Vector3(1.6,1.2,1.6))
  limb.set_meta("reflection_ignore",true)
  actor.add_child(limb)
  skin.append(limb)
 skeleton=Skeleton3D.new();skeleton.name="TurtleSkeleton";actor.add_child(skeleton)
 skeleton.add_bone("ShellRoot");skeleton.set_bone_rest(0,Transform3D.IDENTITY)
 var index=0
 for z in [.27,-.27]:
  for side in [-1.,1.]:
   legs.append({"hip":Vector3(side*.25,.13,z),"rest":Vector3(side*.39,0,z+(.035 if z>0 else -.035)),"side":side,"phase":[0.,.5,.75,.25][index],"planted":Vector3.INF,"swing":false,"from":Vector3.ZERO,"to":Vector3.ZERO,"foot_world":Vector3.ZERO})
   var root=skeleton.get_bone_count()
   for bone in ["Hip","Knee","Ankle"]:skeleton.add_bone("Leg%d%s"%[index,bone])
   skeleton.set_bone_parent(root,0);skeleton.set_bone_rest(root,Transform3D(Basis.IDENTITY,legs.back()["hip"]))
   skeleton.set_bone_parent(root+1,root);skeleton.set_bone_rest(root+1,Transform3D(Basis.IDENTITY,Vector3(side*.11,-.03,0)))
   skeleton.set_bone_parent(root+2,root+1);skeleton.set_bone_rest(root+2,Transform3D(Basis.IDENTITY,Vector3(side*.10,-.10,.025)))
   legs.back()["bone"]=root;legs.back()["last_foot"]=Vector3.INF;legs.back()["settle"]=0.
   index+=1
func pose(a:Dictionary,moving:bool,delta:float=.016,water:float=0.,stroke:float=0.) -> void:
 planted_count=0;swing_count=0
 swim_mix=water
 var forward:=Vector3(sin(a["heading"]),0,cos(a["heading"]))
 var free:=water>.94
 if free and not _was_free:
  # Water never carries a planted target to the opposite bank.
  for leg in legs:
   leg["planted"]=Vector3.INF
   leg["swing"]=false
   leg["settle"]=0.
 _was_free=free
 for index in legs.size():
  var leg:Dictionary=legs[index]
  var hip:Vector3=leg["hip"]
  var side:=float(leg["side"])
  var target:Vector3
  if not free:target=_ground_target(leg,moving,forward,float(a["walk_phase"]),delta)
  var pressure:=0.
  if water>.001:
   # A diagonal pair pulls while the opposite pair feathers near the shell.
   # Early extension, broad rearward power stroke, tuck, and a genuine coast.
   var cycle:=fposmod(stroke+(0. if index in [0,3] else .5),1.)
   var front:=hip.z>0.
   var extend:=smoothstep(.02,.17,cycle)*(1.-smoothstep(.23,.39,cycle))
   var sweep:=smoothstep(.13,.32,cycle)*(1.-smoothstep(.34,.445,cycle))
   var tuck:=smoothstep(.31,.41,cycle)*(1.-smoothstep(.54,.64,cycle))
   var foot_local:=Vector3(side*(.355+.162*extend+.047*sweep-.010*tuck),
     .076-.024*sweep+.037*tuck,
     hip.z+(.056 if front else .031)+.060*extend-(.157 if front else .126)*sweep)
   var wet:=actor.to_global(foot_local)
   wet.y=maxf(wet.y,controller.floor_height(Vector2(wet.x,wet.z))+.009)
   target=wet if free else target.lerp(wet,water)
   pressure=water*(.34+.66*extend)
  leg["foot_world"]=target
  var foot:=actor.to_local(target)
  var delta_foot:=foot-hip
  var reach:=clampf(delta_foot.length(),.035,.30)
  var direction:=delta_foot.normalized()
  var pole:=Vector3(side,lerpf(.65,.22,water),lerpf(-.18,-.32,water))
  pole=(pole-direction*pole.dot(direction)).normalized()
  var knee:=hip+direction*reach*.5+pole*sqrt(maxf(.00001,.155*.155-reach*reach*.25))
  var bone:int=leg["bone"]
  skeleton.set_bone_global_pose(bone,Transform3D(Basis(Quaternion(Vector3.RIGHT*side,(knee-hip).normalized())),hip))
  skeleton.set_bone_global_pose(bone+1,Transform3D(Basis(Quaternion(Vector3.RIGHT*side,(foot-knee).normalized())),knee))
  skeleton.set_bone_global_pose(bone+2,Transform3D(Basis.IDENTITY,foot))
  var limb:=skin[index]
  limb.set_instance_shader_parameter("hip",hip)
  limb.set_instance_shader_parameter("knee",knee)
  limb.set_instance_shader_parameter("paw",foot+Vector3(side*lerpf(.056,.044,water),lerpf(.027,.005,water),lerpf(.043,.014,water)))
  limb.set_instance_shader_parameter("paddle",pressure)

func _ground_target(leg:Dictionary,moving:bool,forward:Vector3,walk_phase:float,delta:float)->Vector3:
 var rest:=actor.to_global(leg["rest"])
 rest.y=controller.floor_height(Vector2(rest.x,rest.z))+.008
 var phase:=fposmod(walk_phase/TAU+float(leg["phase"]),1.)
 if not leg["planted"].is_finite():leg["planted"]=rest
 var target:Vector3=leg["planted"]
 if moving and phase>.70:
  if not leg["swing"]:leg["from"]=target;leg["to"]=rest+forward*.075;leg["swing"]=true;leg["settle"]=0.
  var t:=(phase-.70)/.30
  target=Vector3(leg["from"]).lerp(leg["to"],smoothstep(0.,1.,t))
  target.y=controller.floor_height(Vector2(target.x,target.z))+.008+sin(t*PI)*.036
  max_lift=maxf(max_lift,sin(t*PI)*.036);swing_count+=1
  return target
 if leg["swing"]:
  if moving:leg["planted"]=leg["to"];leg["swing"]=false
  else:
   leg["settle"]=minf(1.,float(leg["settle"])+delta*6.)
   leg["planted"]=Vector3(leg["from"]).lerp(leg["to"],smoothstep(0.,1.,leg["settle"]))
   if float(leg["settle"])>=1.:leg["swing"]=false
 target=leg["planted"]
 if target.distance_to(rest)>.25 and moving:target=rest;leg["planted"]=target
 target.y=controller.floor_height(Vector2(target.x,target.z))+.008
 planted_count+=1
 return target
