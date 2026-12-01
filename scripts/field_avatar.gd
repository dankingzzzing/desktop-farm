extends Node3D

const HIP_HEIGHT:=.259
const THIGH:=.122
const SHIN:=.110
const STRIDE:=.53
const STANCE:=.61

var trunk: Node3D
var head: Node3D
var arms: Array[Node3D]=[]
var elbows: Array[Node3D]=[]
var hands: Array[Node3D]=[]
var skeleton: Skeleton3D
var leg_bones: Array[int]=[]
var feet: Array[Vector3]=[Vector3.INF,Vector3.INF]
var _leg_phase: Array[float]=[0.,.5]
var _swing_origin: Array[Vector3]=[Vector3.INF,Vector3.INF]
var _swing_goal: Array[Vector3]=[Vector3.INF,Vector3.INF]
var travel_heading:=Vector3.BACK
var pelvis_height:=0.
var stride_speed:=0.
var reel_brace:=Vector2.ZERO
var reel_effort:=0.
var _sphere:=SphereMesh.new()
var phase:=0.
var weight:=0.
var rod: Node3D
var rod_tip: Marker3D
var rod_pieces: Array[MeshInstance3D]=[]
var rod_grip: Marker3D
var knife: Node3D
var knife_drawn:=false
var oar_grips: Array[Marker3D]=[]
var rod_aim:=Vector3.ZERO
var rod_load:=0.
var eyes: Array[MeshInstance3D]=[]
var mouth: Node3D
var effort_mouth: MeshInstance3D
var blink_clock:=0.

func build() -> void:
 _sphere.radius=.5;_sphere.height=1.;_sphere.radial_segments=24;_sphere.rings=13
 skeleton=Skeleton3D.new();skeleton.name="FarmerRig";add_child(skeleton)
 skeleton.add_bone("Root")
 trunk=_pivot(self,Vector3.ZERO)
 var milk:=_mat("f2c94c")
 var light:=_mat("f8e5a9")
 var cheek:=_mat("e7a670")
 var iris:=_mat("91b766")
 var toe_color:=_mat("99834a")
 var coffee:=_mat("623e36")
 var eye:=_mat("382e30")
 var teal:=_mat("6d9a7e")
 var craft=preload("res://scripts/mesh_craft.gd").new()
 var body:=_ball(trunk,Vector3(0,.51,0),Vector3(.659,.696,.558),milk)
 _dress_body(body)
 var coat:=ShaderMaterial.new()
 coat.shader=preload("res://shaders/field_avatar_body.gdshader")
 coat.set_shader_parameter("coat",milk.albedo_color)
 coat.set_shader_parameter("belly",light.albedo_color)
 body.material_override=coat
 _ball(trunk,Vector3(.081,.414,.291),Vector3(.117,.122,.065),teal)
 _ball(trunk,Vector3(.081,.409,.323),Vector3(.044,.082,.018),light)
 head=_pivot(trunk,Vector3(0,.676,.010))
 var sprout:=_pivot(head,Vector3(-.055,.155,-.026))
 _ball(sprout,Vector3(-.040,.035,0),Vector3(.13,.061,.075),teal).rotation.z=-.54
 _ball(sprout,Vector3(.046,.052,0),Vector3(.136,.061,.064),teal).rotation.z=.65
 for x in [-.124,.124]:
  _ball(head,Vector3(x,.006,.175),Vector3(.143,.134,.177),milk)
  var blink:=_pivot(head,Vector3(x,.018,.261))
  var eye_disc:=_ball(blink,Vector3.ZERO,Vector3(.077,.083,.032),iris)
  eye_disc.rotation.y=x*2.05
  eyes.append(eye_disc)
  var pupil:=_ball(eye_disc,Vector3(.010,.004,.383),Vector3(.61,.66,.31),eye)
  _ball(pupil,Vector3(-.23,.21,.43),Vector3(.25,.22,.14),light)
  _ball(head,Vector3(x*1.53,-.080,.230),Vector3(.086,.041,.026),cheek)
 mouth=_pivot(head,Vector3(0,-.097,.265))
 for i in 7:
  var x: float=(i-3)*.012
  _ball(mouth,Vector3(x,x*x*15.,0),Vector3(.016,.014,.016),coffee)
 effort_mouth=_ball(head,Vector3(0,-.105,.268),Vector3(.055,.043,.023),coffee)
 effort_mouth.hide()
 for index in 2:
  var side:=float(index*2-1)
  var arm:=_pivot(trunk,Vector3(side*.267,.479,.005))
  _ball(arm,Vector3(0,-.079,0),Vector3(.108,.187,.116),milk)
  var elbow:=_pivot(arm,Vector3.DOWN*.172)
  _ball(elbow,Vector3(0,-.078,0),Vector3(.101,.175,.107),milk)
  var hand:=_pivot(elbow,Vector3.DOWN*.166)
  _ball(hand,Vector3.ZERO,Vector3(.130,.113,.118),toe_color)
  arms.append(arm);elbows.append(elbow);hands.append(hand)
  var first:=skeleton.get_bone_count()
  leg_bones.append(first)
  for label in ["Hip","Knee","Ankle"]:
   var index_bone:=skeleton.get_bone_count()
   skeleton.add_bone("%s_%d"%[label,index])
   skeleton.set_bone_parent(index_bone,index_bone-1 if index_bone>first else 0)
  _ball(_attachment(first),Vector3(0,-.065,0),Vector3(.135,.156,.133),milk)
  _ball(_attachment(first+1),Vector3(0,-.047,0),Vector3(.131,.134,.128),milk)
  _ball(_attachment(first+2),Vector3(0,-.005,.046),Vector3(.185,.111,.247),toe_color)
  _pose_leg(index,Vector3(side*.115,HIP_HEIGHT,0),Vector3(side*.115,.061,.015))
 rod=_pivot(hands[1],Vector3.ZERO)
 rod_grip=Marker3D.new()
 rod.add_child(rod_grip)
 rod_grip.position=Vector3(0,-.009,.171)
 var cane:=_mat("bc9258")
 _segment(rod,Vector3(0,0,-.10),Vector3(0,0,.29),.028,coffee)
 _ball(rod,Vector3(.036,-.047,.11),Vector3(.112,.104,.080),_mat("758b78"))
 for i in 4:
  var shaft:=CylinderMesh.new()
  shaft.radial_segments=8
  shaft.bottom_radius=.015-float(i)*.003
  shaft.top_radius=shaft.bottom_radius*.79
  var part:=MeshInstance3D.new()
  part.mesh=shaft;part.material_override=cane;rod.add_child(part)
  rod_pieces.append(part)
 rod_tip=Marker3D.new();rod.add_child(rod_tip)
 _bend_rod(0.)
 rod.hide()
 knife=_pivot(hands[1],Vector3.ZERO)
 craft.rod(Vector3(0,-.095,0),Vector3(0,.11,0),.030,"KnifeHandle",Color("704b3a"))
 craft.rounded_box(Vector3(0,.247,0),Vector3(.16,.29,.027),.014,"KnifeBlade",Color("b8c9c7"))
 craft.box(Vector3(0,.11,0),Vector3(.13,.026,.045),"KnifeBolster",Color("ae996b"))
 craft.mount(knife)
 knife.hide()

func _dress_body(node: MeshInstance3D) -> void:
 var mesh_arrays:=_sphere.surface_get_arrays(0)
 var points: PackedVector3Array=mesh_arrays[Mesh.ARRAY_VERTEX]
 var normals: PackedVector3Array=mesh_arrays[Mesh.ARRAY_NORMAL]
 for i in points.size():
  var point:=points[i]
  var scale_width:=lerpf(1.15,.78,smoothstep(-.27,.43,point.y))
  point.x*=scale_width
  point.z*=scale_width
  points[i]=point
  normals[i]=Vector3(normals[i].x/scale_width,normals[i].y,normals[i].z/scale_width).normalized()
 mesh_arrays[Mesh.ARRAY_VERTEX]=points
 mesh_arrays[Mesh.ARRAY_NORMAL]=normals
 var body_mesh:=ArrayMesh.new()
 body_mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,mesh_arrays)
 node.mesh=body_mesh

func _bend_rod(load_amount: float) -> void:
 var previous:=Vector3(0.,0.,.25)
 for i in rod_pieces.size():
  var t:=float(i+1)/rod_pieces.size()
  var next:=Vector3(0.,.10*t-load_amount*.78*t*t,.25+1.38*t)
  var part:=rod_pieces[i]
  var shaft:=part.mesh as CylinderMesh
  shaft.height=previous.distance_to(next)
  part.transform=Transform3D(Basis(Quaternion(Vector3.UP,(next-previous).normalized())),(next+previous)*.5)
  previous=next
 rod_tip.position=previous

func _grip(index: int,target: Vector3) -> void:
 var shoulder:=arms[index].global_position
 var offset:=target-shoulder
 var direction:=offset.normalized()
 if direction.is_zero_approx():return
 var reach:=clampf(offset.length(),.025,.337)
 var elbow_pole: Vector3=global_basis*Vector3(float(index*2-1)*.6,-1.,-.12)
 elbow_pole=(elbow_pole-direction*direction.dot(elbow_pole)).normalized()
 var along:=(.172*.172-.166*.166+reach*reach)/(2.*reach)
 var joint:=shoulder+direction*along+elbow_pole*sqrt(maxf(0.,.172*.172-along*along))
 arms[index].global_basis=Basis(Quaternion(Vector3.DOWN,(joint-shoulder).normalized()))
 elbows[index].global_basis=Basis(Quaternion(Vector3.DOWN,(target-joint).normalized()))
 hands[index].position=elbows[index].to_local(target)

func _attachment(index: int) -> BoneAttachment3D:
 var node:=BoneAttachment3D.new()
 skeleton.add_child(node)
 node.bone_idx=index
 return node

func _segment(parent: Node3D,a: Vector3,b: Vector3,radius: float,material: Material) -> void:
 var shaft:=CylinderMesh.new()
 shaft.height=a.distance_to(b);shaft.bottom_radius=radius;shaft.top_radius=radius*.68
 shaft.radial_segments=9
 var node:=MeshInstance3D.new();node.mesh=shaft;node.material_override=material
 parent.add_child(node)
 node.transform=Transform3D(Basis(Quaternion(Vector3.UP,(b-a).normalized())),(a+b)*.5)

func _mat(hex: String) -> StandardMaterial3D:
 var material:=StandardMaterial3D.new()
 material.albedo_color=Color(hex)
 material.roughness=.86
 return material

func _pivot(parent: Node3D,where: Vector3) -> Node3D:
 var pivot:=Node3D.new()
 parent.add_child(pivot)
 pivot.position=where
 return pivot

func _ball(parent: Node3D,where: Vector3,shape: Vector3,material: Material) -> MeshInstance3D:
 var part:=MeshInstance3D.new()
 part.mesh=_sphere;part.material_override=material
 parent.add_child(part)
 part.position=where
 part.scale=shape
 return part

func reset_feet() -> void:
 feet.fill(Vector3.INF)
 _swing_origin.fill(Vector3.INF)
 _swing_goal.fill(Vector3.INF)

func _pose_leg(index: int,hip: Vector3,ankle: Vector3,pitch: float=0.) -> void:
 var offset:=ankle-hip
 var direction:=offset.normalized()
 var reach:=clampf(offset.length(),absf(THIGH-SHIN)+.005,THIGH+SHIN-.001)
 var pole:=(Vector3.BACK-direction*direction.z).normalized()
 var along:=(THIGH*THIGH-SHIN*SHIN+reach*reach)/(2.*reach)
 var knee:=hip+direction*along+pole*sqrt(maxf(0.,THIGH*THIGH-along*along))
 var upper:=Basis(Quaternion(Vector3.DOWN,(knee-hip).normalized()))
 var end:=hip+direction*reach
 var lower:=Basis(Quaternion(Vector3.DOWN,(end-knee).normalized()))
 var bone:=leg_bones[index]
 skeleton.set_bone_global_pose(bone,Transform3D(upper,hip))
 skeleton.set_bone_global_pose(bone+1,Transform3D(lower,knee))
 skeleton.set_bone_global_pose(bone+2,Transform3D(Basis(Vector3.RIGHT,pitch),end))

func animate(delta: float,motion: Vector3,carrying: bool,gesture: String,action: float,land: Node3D,support_y: float=-INF) -> void:
 var travel:=Vector2(motion.x,motion.z).length()
 var speed:=travel/maxf(.001,delta)
 stride_speed=move_toward(stride_speed,speed,delta*8.)
 var gait:=smoothstep(2.65,4.15,stride_speed)
 var stride:=lerpf(STRIDE,.68,gait)
 phase=fposmod(phase+travel/stride,1.)
 weight=move_toward(weight,smoothstep(.03,.48,stride_speed),delta*5.8)
 var swing:=sin(phase*TAU)*weight
 var stance:=cos(phase*TAU)
 var pose:=sin(clampf(action,0.,1.)*PI)
 var harvest:=pose if gesture in ["harvest","gather"] else 0.
 var jumping:=gesture=="jump"
 var tuck:=smoothstep(0.,1.,action) if jumping else 0.
 var fishing:=gesture.begins_with("fish_")
 var afloat: bool=is_instance_valid(land.lake_harbor) and land.lake_harbor.field==get_parent()
 var seated: bool=gesture in ["ride","buck","rowboat"] or (fishing and afloat)
 var pull:=reel_brace if gesture=="fish_reel" else Vector2.ZERO
 var effort:=reel_effort if gesture in ["fish_reel","fish_bite"] else 0.
 var rolling:=sin(phase*TAU)*weight
 if travel>.0001:
  var facing:=motion.normalized()
  if travel_heading.dot(facing)<.30:
   reset_feet()
   travel_heading=facing
  else:
   travel_heading=travel_heading.slerp(facing,1.-exp(-delta*10.)).normalized()
 var ankles: Array[Vector3]=[]
 var foot_pitch: Array[float]=[]
 var hip_limit:=INF
 for index in 2:
  var x: float=[-.106,.106][index]
  if jumping:
   var stagger:=.085 if index==0 else -.065
   ankles.append(Vector3(x,.061+.090*tuck,.016+stagger*tuck))
   foot_pitch.append(-.24*tuck)
   continue
  var beat:=fposmod(phase+index*.5,1.)
  var rest:=to_global(Vector3(x,0,.016))
  var at:=feet[index]
  var lift:=0.
  var toe:=0.
  if not at.is_finite() or Vector2(at.x-rest.x,at.z-rest.z).length()>.29:
   at=rest
   _swing_goal[index]=Vector3.INF
  if speed<.07:
   at=at.lerp(rest,1.-exp(-delta*9.))
  elif beat>=STANCE:
   if _leg_phase[index]<STANCE or not _swing_goal[index].is_finite():
    _swing_origin[index]=at
    _swing_goal[index]=rest+travel_heading*(stride*.49)
   var step:=smoothstep(STANCE,1.,beat)
   at=_swing_origin[index].lerp(_swing_goal[index],step)
   lift=sin(step*PI)*lerpf(.051,.081,gait)*weight
   toe=sin(step*TAU)*.13*weight
  elif beat<_leg_phase[index] and _swing_goal[index].is_finite():
   at=_swing_goal[index]
  _leg_phase[index]=beat
  feet[index]=at
  var floor_height: float=get_parent().floor_height(Vector2(at.x,at.z))
  at.y=maxf(floor_height,support_y)+.061+lift
  var ankle:=to_local(at)
  if seated:
   ankle=Vector3(x*1.44,.111,.133) if afloat else Vector3(x*1.98,.017,.079)
  elif gesture=="kick" and index==1:
   ankle+=Vector3(0,.10*pose,.23*pose)
  if fishing and not seated:ankle=Vector3(x*1.48,.061,.12 if index==1 else -.075)
  var span:=Vector2(ankle.x-x,ankle.z).length()
  var reach:=THIGH+SHIN-.008
  hip_limit=minf(hip_limit,ankle.y+sqrt(maxf(.006,reach*reach-span*span)))
  ankles.append(ankle)
  foot_pitch.append(toe)
 var baseline:=HIP_HEIGHT-.010*weight-.013*gait-.043*harvest-effort*.047
 var desired:=minf(baseline+(absf(stance)*.019-.005)*weight,hip_limit)
 if seated:desired=.206 if afloat else .194
 pelvis_height=lerpf(pelvis_height if pelvis_height>0. else desired,desired,1.-exp(-delta*20.))
 if not seated:pelvis_height=minf(pelvis_height,hip_limit+.004)
 var sway:=Vector3(-rolling*.047+pull.x*.063,pelvis_height-HIP_HEIGHT,-effort*.075)
 var lean:=.042*weight+.16*gait+.33*harvest-effort*.38+pull.y*.17
 if jumping:lean=.19*tuck
 if gesture=="fish_bite":lean=.22*effort
 if gesture=="buck":lean=-.30*action
 var trunk_basis:=Basis.from_euler(Vector3(lean,-swing*.115+pull.x*.22,rolling*.102-pull.x*.21))
 var pivot:=Vector3(0,HIP_HEIGHT,0)
 trunk.transform=Transform3D(trunk_basis,pivot-trunk_basis*pivot+sway)
 skeleton.set_bone_global_pose(0,trunk.transform)
 head.rotation=Vector3(-lean*.42,-rolling*.045,-trunk.rotation.z*.60)
 for index in 2:
  var side: float=[-1.,1.][index]
  var hip: Vector3=trunk.transform*Vector3(side*.115,HIP_HEIGHT,0.)
  _pose_leg(index,hip,ankles[index],foot_pitch[index])
  hands[index].position=Vector3.DOWN*.166
  arms[index].rotation=Vector3(swing*side*lerpf(.41,.58,gait),0,side*-.055)
  elbows[index].rotation=Vector3(-.23-maxf(0.,swing*side)*.32,0.,0.)
  if seated and not fishing:
   arms[index].rotation.x=-.90-action*(.30 if gesture=="rowboat" else .14)
   elbows[index].rotation.x=-.73
  elif carrying:
   arms[index].rotation.x=-1.13;elbows[index].rotation.x=-.53
  elif jumping:
   arms[index].rotation.x=-.27-.50*tuck
   elbows[index].rotation.x=-.35-.33*tuck
  elif fishing:
   arms[index].rotation.x=-.57 if index==1 else -.43
   elbows[index].rotation.x=-.86 if index==1 else -.98
   if gesture=="fish_cast":
    var windup:=sin(smoothstep(0.,.56,action)*PI*.5)
    var cast:=smoothstep(.46,1.,action)
    arms[index].rotation.x-=windup*(1.-cast)*1.40
    elbows[index].rotation.x+=cast*.66
   elif gesture=="fish_reel" or gesture=="fish_land":
    arms[index].rotation.x-=action*(1.05 if index==1 else .58)
    elbows[index].rotation.x+=action*.37
    if gesture=="fish_reel":
     arms[index].rotation.y=pull.x*.53
     arms[index].rotation.z+=pull.x*.25
     arms[index].rotation.x+=pull.y*.31-effort*.17
  elif gesture=="expedition_swing" and index==1:
   arms[index].rotation=Vector3(-.82-1.12*pose,-.52+action*1.0,-.33)
   elbows[index].rotation.x=-.51-.36*pose
  elif gesture in ["harvest","gather","work"]:
   arms[index].rotation.x-=pose*(1.04 if index==1 else .70)
   elbows[index].rotation.x-=pose*.43
  if knife_drawn and not carrying and not fishing and not seated and index==1:
   arms[index].rotation=Vector3(-.96-.43*pose,0.,-.25)
   elbows[index].rotation.x=-1.32
 if gesture=="rowboat" and oar_grips.size()==2:
  for i in 2:_grip(i,oar_grips[i].global_position)
 rod.visible=fishing
 knife.visible=knife_drawn and not seated and not fishing and not carrying
 if fishing:
  var yaw: float=atan2(rod_aim.x,rod_aim.z) if rod_aim.length_squared()>.001 else global_rotation.y
  var pitch:=(-.36-1.24*pose) if gesture=="fish_cast" else (-.30-action*.54+pull.y*.21)
  rod.global_basis=Basis(Vector3.UP,yaw)*Basis(Vector3.RIGHT,pitch)
  _bend_rod(rod_load)
  if gesture!="fish_cast" or action<.45:_grip(0,rod_grip.global_position)
 blink_clock=fposmod(blink_clock+delta,4.1)
 var blinking:=smoothstep(.07,.11,absf(blink_clock-3.67))
 for i in eyes.size():
  eyes[i].scale.y=.083*maxf(.13,minf(blinking,1.-effort*.66))
 mouth.visible=effort<.38 and gesture!="fish_bite"
 effort_mouth.visible=not mouth.visible
 effort_mouth.scale.y=.043+effort*.019
