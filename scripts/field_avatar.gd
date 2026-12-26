extends Node3D

const HIP_HEIGHT:=.259
const THIGH:=.122
const SHIN:=.110
# Stride is one full two-step cycle. Limit the planted arc to the legs' reach.
const STRIDE:=.74
const RUN_STRIDE:=1.06
const PLANT_SPAN:=.292
const SOLE:=.061
var _airborne:=false
var _landing_time:=1.
var _settle_time:=1.
var _first_step:=0
var _settle_from: Array[Vector3]=[Vector3.ZERO,Vector3.ZERO]
var _settle_lift: Array[float]=[0.,0.]
var turn_bank:=0.
var breath:=0.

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
var rod_guides: Array[MeshInstance3D]=[]
var rod_grip: Marker3D
var rod_reel: Node3D
var reel_crank: Node3D
var reel_knob: MeshInstance3D
var _retrieve_angle:=0.
var _support_slide:=0.
var _reel_grip_mix:=0.
var _rod_length:=1.38
var _rod_flex:=1.
var _rod_material:=StandardMaterial3D.new()
var _rod_grip_material:=StandardMaterial3D.new()
var _rod_trim_material:=StandardMaterial3D.new()
var knife: Node3D
var knife_drawn:=false
var oar_grips: Array[Marker3D]=[]
var rod_aim:=Vector3.ZERO
var rod_load:=0.
var rod_side_load:=0.
var tip_recoil:=0.
var eyes: Array[MeshInstance3D]=[]
var _brows:Array[Node3D]=[]
var _pupils:Array[Node3D]=[]
var _glints:Array[Node3D]=[]
var _sleeve_rigs:Array[Skeleton3D]=[]
var _leaf_velocity:=Vector3.ZERO
var _look_time:=0.
var gaze:=Vector2.ZERO
var mouth: Node3D
var effort_mouth: MeshInstance3D
var blink_clock:=0.
var gestures:=preload("res://scripts/field_gestures.gd").new()
var _swim_clock:=0.
var _swim_effort:=0.

# Boat/fishing cameras own separate, elongated render proxies. The sleeve
# material and profile still come from this avatar's tailoring.
func make_water_sleeve(index:int)->MeshInstance3D:
 var source:=_sleeve_rigs[index].get_node("TailoredWorkSleeve") as MeshInstance3D
 return preload("res://scripts/field_sprout_sleeve.gd").water_copy(source)

func set_walk_camera(camera: Camera3D) -> void:
 gestures.set_camera(camera,hands)

func clear_farm_gesture() -> void:
 gestures.clear()

func farm_gesture(verb: String,point: Vector3,actor: Node3D=null) -> void:
 gestures.play(verb,self,point,actor)

func _exit_tree() -> void:
 gestures.dispose()

func build() -> void:
 _sphere.radius=.5;_sphere.height=1.;_sphere.radial_segments=16;_sphere.rings=9
 skeleton=Skeleton3D.new();skeleton.name="FarmerRig";add_child(skeleton)
 skeleton.add_bone("Root")
 trunk=_pivot(self,Vector3.ZERO)
 const Wardrobe=preload("res://scripts/field_wardrobe.gd")
 var wardrobe:=Wardrobe.new()
 var milk:=_mat("edb749")
 var light:=_mat("f8e5a9")
 var cheek:=_mat("ee9479")
 var iris:=_mat("6b5948")
 var coffee:=_mat("543338")
 var eye:=_mat("322428")
 var glint:=_mat("fff7da")
 var craft=preload("res://scripts/mesh_craft.gd").new()
 var body:=_ball(trunk,Wardrobe.CENTER,Wardrobe.SIZE,milk)
 Wardrobe.coat(body)
 var coat:=ShaderMaterial.new()
 coat.shader=preload("res://shaders/field_avatar_body.gdshader")
 coat.set_shader_parameter("coat",milk.albedo_color)
 coat.set_shader_parameter("belly",light.albedo_color)
 body.material_override=coat
 wardrobe.satchel(trunk)
 head=_pivot(trunk,Vector3(0,.676,.010))
 wardrobe.crown(head)
 for x in [-.110,.110]:
  var blink:=_pivot(trunk,Vector3.ZERO)
  blink.transform=Wardrobe.face(x,.658)
  var eye_disc:=_ball(blink,Vector3.ZERO,Vector3(.081,.083,.038),iris)
  eyes.append(eye_disc)
  _pupils.append(_ball(eye_disc,Vector3(-x*.35,.048,.155),Vector3(.85,.86,.83),eye))
  _glints.append(_ball(eye_disc,Vector3(-.112,.211,.524),Vector3(.242,.232,.173),glint))
  var brow_anchor:=_pivot(trunk,Vector3.ZERO)
  brow_anchor.transform=Wardrobe.face(x*1.02,.715)
  var brow:=_pivot(brow_anchor,Vector3.ZERO)
  wardrobe.brow(brow,signf(x))
  _brows.append(brow)
  var blush:=_pivot(trunk,Vector3.ZERO)
  blush.transform=Wardrobe.face(x*1.47,.588)
  _ball(blush,Vector3.ZERO,Vector3(.088,.042,.018),cheek)
 mouth=_pivot(trunk,Vector3.ZERO)
 mouth.transform=Wardrobe.face(0,.564)
 wardrobe.smile(mouth)
 var effort:=_pivot(trunk,Vector3.ZERO)
 effort.transform=mouth.transform
 effort_mouth=_ball(effort,Vector3.ZERO,Vector3(.055,.043,.023),coffee)
 effort_mouth.hide()
 for index in 2:
  var side:=float(index*2-1)
  var arm:=_pivot(trunk,Vector3(side*.267,.479,.005))
  var elbow:=_pivot(arm,Vector3.DOWN*.172)
  _sleeve_rigs.append(preload("res://scripts/field_sprout_sleeve.gd").mount(arm,side))
  var hand:=_pivot(elbow,Vector3.DOWN*.166)
  wardrobe.mitten(hand,side)
  arms.append(arm);elbows.append(elbow);hands.append(hand)
  var first:=skeleton.get_bone_count()
  leg_bones.append(first)
  for label in ["Hip","Knee","Ankle"]:
   var index_bone:=skeleton.get_bone_count()
   skeleton.add_bone("%s_%d"%[label,index])
   skeleton.set_bone_parent(index_bone,index_bone-1 if index_bone>first else 0)
  _ball(_attachment(first),Vector3(0,-.065,0),Vector3(.135,.156,.133),milk)
  wardrobe.sock(_attachment(first+1))
  wardrobe.boot(_attachment(first+2))
  _pose_leg(index,Vector3(side*.115,HIP_HEIGHT,0),Vector3(side*.115,.061,.015))
 rod=_pivot(hands[1],Vector3.ZERO)
 rod_grip=Marker3D.new()
 rod.add_child(rod_grip)
 rod_grip.position=Vector3(0,-.009,.171)
 var handle:=CylinderMesh.new()
 handle.radial_segments=10;handle.height=.34;handle.top_radius=.034;handle.bottom_radius=.038
 var rod_handle:=MeshInstance3D.new();rod_handle.mesh=handle;rod_handle.material_override=_rod_grip_material
 rod.add_child(rod_handle)
 rod_handle.position.z=.095;rod_handle.rotation.x=PI*.5
 var band:=CylinderMesh.new()
 band.radial_segments=10;band.height=.026;band.top_radius=.037;band.bottom_radius=.037
 for z in [-.057,.237]:
  var trim:=MeshInstance3D.new()
  trim.mesh=band;trim.material_override=_rod_trim_material;rod.add_child(trim)
  trim.position.z=z;trim.rotation.x=PI*.5
 # Leave a little daylight between the line drum and the oversized field
 # mittens. Forward of the grip, its profile stays readable from eye level.
 rod_reel=_pivot(rod,Vector3(-.034,-.135,.217))
 _segment(rod_reel,Vector3(.034,.135,0),Vector3(.020,.085,-.015),.017,_rod_trim_material)
 _segment(rod_reel,Vector3(.020,.085,-.015),Vector3(0,.038,0),.017,_rod_grip_material)
 var spool:=CylinderMesh.new()
 spool.radial_segments=12;spool.height=.072;spool.top_radius=.048;spool.bottom_radius=.048
 var reel_spool:=MeshInstance3D.new();reel_spool.mesh=spool;reel_spool.material_override=_rod_trim_material
 rod_reel.add_child(reel_spool);reel_spool.rotation.z=PI*.5
 # Two flanges bound the line pack: the near lip and its inset dark winding
 # remain visible as the glove moves past, even with the HUD hidden.
 var lip:=CylinderMesh.new()
 lip.radial_segments=16;lip.height=.009;lip.top_radius=.061;lip.bottom_radius=.061
 for side in [-1.,1.]:
  var edge:=MeshInstance3D.new();edge.mesh=lip;edge.material_override=_rod_trim_material;rod_reel.add_child(edge)
  edge.rotation.z=PI*.5;edge.position.x=float(side)*.037
 reel_spool.material_override=_mat("526a63")
 # Cross-axis reel: the axle is fixed to the foot. Only the curved arm and
 # its handle turn, on the support-hand side rather than through the rod.
 reel_crank=_pivot(rod_reel,Vector3(-.039,0,0))
 _segment(reel_crank,Vector3.ZERO,Vector3(-.026,-.043,.010),.009,_rod_trim_material)
 _segment(reel_crank,Vector3(-.026,-.043,.010),Vector3(-.056,-.079,.017),.008,_rod_trim_material)
 reel_knob=_ball(reel_crank,Vector3(-.076,-.079,.017),Vector3(.055,.028,.029),_rod_grip_material)
 for i in 4:
  var shaft:=CylinderMesh.new()
  shaft.radial_segments=8
  shaft.bottom_radius=.015-float(i)*.003
  shaft.top_radius=shaft.bottom_radius*.79
  var part:=MeshInstance3D.new()
  part.mesh=shaft;part.material_override=_rod_material;rod.add_child(part)
  rod_pieces.append(part)
  var ring:=TorusMesh.new()
  ring.rings=10;ring.ring_segments=6
  ring.inner_radius=.017-float(i)*.0025
  ring.outer_radius=ring.inner_radius+.005
  var guide:=MeshInstance3D.new()
  guide.mesh=ring;guide.material_override=_rod_trim_material;rod.add_child(guide)
  guide.rotation.x=PI*.5
  rod_guides.append(guide)
 rod_tip=Marker3D.new();rod.add_child(rod_tip)
 _bend_rod(0.)
 rod.hide()
 knife=_pivot(hands[1],Vector3.ZERO)
 craft.rod(Vector3(0,-.095,0),Vector3(0,.11,0),.030,"KnifeHandle",Color("704b3a"))
 craft.rounded_box(Vector3(0,.247,0),Vector3(.16,.29,.027),.014,"KnifeBlade",Color("b8c9c7"))
 craft.box(Vector3(0,.11,0),Vector3(.13,.026,.045),"KnifeBolster",Color("ae996b"))
 craft.mount(knife)
 knife.hide()

func configure_rod(spec: Dictionary) -> void:
 _rod_length=float(spec["length"])
 _rod_flex=float(spec["flex"])
 _rod_material.albedo_color=Color(spec["cane"]);_rod_material.roughness=.58
 _rod_grip_material.albedo_color=Color(spec["grip"]);_rod_grip_material.roughness=.86
 _rod_trim_material.albedo_color=Color(spec["metal"]);_rod_trim_material.metallic=.34;_rod_trim_material.roughness=.33
 var reel_style: int=spec["reel"]
 _retrieve_angle=0.
 _support_slide=0.
 _reel_grip_mix=0.
 reel_crank.rotation.x=0.
 rod_reel.visible=reel_style>0
 rod_reel.scale=Vector3(.96,1.,1.) if reel_style==1 else Vector3(1.28,1.16,.95)
 _bend_rod(rod_load)

# Visual input only. Never account for distance, catch progress, durability
# or drag here: a player can operate the handle without gaining any line.
func set_retrieve_input(delta: float,working: bool,line_load: float) -> void:
 if working:
  var cadence:=lerpf(1.30,.61,clampf(line_load,0.,1.))
  _retrieve_angle=fposmod(_retrieve_angle+TAU*cadence*delta,TAU)
  reel_crank.rotation.x=_retrieve_angle
 # A hand pole has no reel. The support mitten changes purchase along its
 # cork rather than turning an invisible crank. Releasing settles the grip.
 var stroke:=(.5-.5*cos(_retrieve_angle)) if working else 0.
 _support_slide=lerpf(_support_slide,stroke,1.-exp(-delta*16.))

func _bend_rod(load_amount: float) -> void:
 # Rotate four fixed-length segments. Rebuilding longer cylinders under
 # tension stretched the tip and regenerated four meshes every frame.
 var previous:=Vector3(0.,0.,.25)
 var segment:=Vector2(_rod_length,.10).length()/rod_pieces.size()
 var rest:=atan2(.10,_rod_length)
 var bend:=clampf(load_amount*_rod_flex,0.,1.15)
 for i in rod_pieces.size():
  var u:=(float(i)+.5)/rod_pieces.size()
  var arc:=u*(.62+.38*u)
  # A flex wave reaches the thin end after the grip. Keep every joint the
  # same length even during the small overshoot following a line release.
  var angle:=rest-1.16*bend*arc-tip_recoil*u*u*u
  var lateral:=rod_side_load*_rod_flex*arc*.38
  var tangent:=Vector3(sin(lateral)*cos(angle),sin(angle),cos(lateral)*cos(angle))
  var next:=previous+tangent*segment
  var part:=rod_pieces[i]
  var shaft:=part.mesh as CylinderMesh
  if not is_equal_approx(shaft.height,segment):shaft.height=segment
  var axis:=Basis(Quaternion(Vector3.UP,tangent))
  part.transform=Transform3D(axis,(next+previous)*.5)
  var down:=Vector3.DOWN.slide(tangent).normalized()
  rod_guides[i].transform=Transform3D(axis,next+down*(.029-float(i)*.005))
  previous=next
 rod_tip.position=rod_guides.back().position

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
 _settle_time=1.
 _settle_lift.fill(0.)
 _leg_phase[0]=phase
 _leg_phase[1]=fposmod(phase+.5,1.)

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

func _advance_steps(delta: float,motion: Vector3,moving: bool,free_feet: bool) -> void:
 if moving:
  _settle_time=0.
  var facing:=motion.normalized()
  var turn_dot:=travel_heading.dot(facing)
  if turn_dot<.30:
   _swing_goal.fill(Vector3.INF)
   travel_heading=facing
  else:
   var turn_weight:=1.-exp(-delta*14.)
   # Very small turns make slerp's cross axis unreliable in float32.
   var eased:=travel_heading.lerp(facing,turn_weight) if turn_dot>.999 else travel_heading.slerp(facing,turn_weight)
   travel_heading=eased.normalized()
 elif not free_feet:
  _settle_time=1.
  _settle_lift.fill(0.)
 elif _settle_time==0.:
  # A final pickup, not a two-foot glide. Finish whichever foot is in the air.
  _first_step=1 if _settle_lift[1]>_settle_lift[0] else 0
  if _settle_lift[0]==_settle_lift[1] and feet[0].is_finite() and feet[1].is_finite():
   _first_step=1 if absf(to_local(feet[1]).z-.016)>absf(to_local(feet[0]).z-.016) else 0
  for index in 2:_settle_from[index]=feet[index]
 if not moving:_settle_time=minf(1.,_settle_time+delta)

# XYZ is the world ankle target, W is the local toe pitch.
func _ankle(index: int,x: float,delta: float,moving: bool,stride: float,gait: float,speed: float,support_y: float) -> Vector4:
 var contact:=PLANT_SPAN/stride
 var beat:=fposmod(phase+index*.5,1.)
 var rest:=to_global(Vector3(x,0,.016))
 var at:=feet[index]
 var lift:=0.
 var toe:=0.
 if not at.is_finite() or Vector2(at.x-rest.x,at.z-rest.z).length()>.52:
  at=rest
  _swing_goal[index]=Vector3.INF
  _settle_from[index]=rest
 if not moving:
  at=rest
  _swing_goal[index]=Vector3.INF
  if _settle_time<.22:
   var offset:=0. if index==_first_step else .11
   var t:=clampf((_settle_time-offset)/.11,0.,1.)
   var ease:=smoothstep(0.,1.,t)
   var origin:=_settle_from[index]
   var gap:=Vector2(origin.x-rest.x,origin.z-rest.z).length()
   at=origin.lerp(rest,ease)
   lift=lerpf(_settle_lift[index],0.,ease)+.020*smoothstep(.01,.12,gap)*sin(t*PI)
 elif beat>=contact:
  # Predict mid-stance. A late swing can be farther behind than a planted
  # foot at low frame rates; treating that as a teleport used to skip a step.
  var lead:=PLANT_SPAN*.5*smoothstep(0.,1.20,speed)
  var goal:=rest+travel_heading*(lead+stride*(1.-beat))
  if _leg_phase[index]<contact or not _swing_goal[index].is_finite():
   _swing_origin[index]=at
   _swing_goal[index]=goal
  else:_swing_goal[index]=_swing_goal[index].lerp(goal,1.-exp(-delta*24.))
  var step:=clampf((beat-contact)/(1.-contact),0.,1.)
  at=_swing_origin[index].lerp(_swing_goal[index],smoothstep(0.,1.,step))
  lift=sin(step*PI)*lerpf(.045,.078,gait)*weight
  toe=sin(step*TAU)*lerpf(.13,.22,gait)*weight
 elif beat<_leg_phase[index] and _swing_goal[index].is_finite():
  at=_swing_goal[index]
 if moving:_settle_lift[index]=lift
 _leg_phase[index]=beat
 feet[index]=at
 var floor_height: float=get_parent().floor_height(Vector2(at.x,at.z))
 at.y=maxf(floor_height,support_y)+SOLE+lift
 return Vector4(at.x,at.y,at.z,toe)

func animate(delta: float,motion: Vector3,carrying: bool,gesture: String,action: float,land: Node3D,support_y: float=-INF) -> void:
 var travel:=Vector2(motion.x,motion.z).length()
 var speed:=travel/maxf(.001,delta)
 var jumping:=gesture=="jump"
 var tuck:=smoothstep(0.,1.,action) if jumping else 0.
 var swimming:=gesture=="swim"
 var fishing:=gesture.begins_with("fish_")
 var afloat: bool=is_instance_valid(land.lake_harbor) and land.lake_harbor.field==get_parent()
 var seated: bool=gesture in ["ride","buck","rowboat"] or (fishing and afloat)
 var free_feet:=not (seated or fishing or jumping or swimming)
 gestures.step(delta,free_feet and not carrying and not knife_drawn and gesture in ["","work","harvest","gather"])
 # Braking must not leave a stationary character running in place. The controller
 # owns displacement, so these filtered values affect pose, not movement.
 var target_speed:=minf(speed,4.22) if free_feet else 0.
 var response:=18. if target_speed>stride_speed else 32.
 stride_speed=lerpf(stride_speed,target_speed,1.-exp(-delta*response))
 var gait:=smoothstep(2.65,4.15,stride_speed)
 var stride:=lerpf(STRIDE,RUN_STRIDE,gait)
 var moving:=free_feet and speed>=.07
 var local_motion:=global_basis.inverse()*motion.normalized()
 var corner:=clampf(local_motion.x,-1.,1.) if moving and gesture=="" else 0.
 turn_bank=lerpf(turn_bank,corner,1.-exp(-delta*13.))
 breath=fposmod(breath+delta*2.9,TAU)
 if moving:phase=fposmod(phase+travel/stride,1.)
 weight=move_toward(weight,smoothstep(.07,.85,target_speed),delta*8.)
 if seated or fishing:
  weight=0.
  turn_bank=0.
  stride_speed=0.
  gait=0.
 # Opposite arm leads at heel strike; side-to-side balance peaks mid-stance.
 var arm_phase:=(phase-lerpf(.195,.165,gait))*TAU
 var swing:=sin(arm_phase)*weight
 if swimming:
  _swim_effort=move_toward(_swim_effort,clampf(speed/1.08,0.,1.),delta*4.8)
  _swim_clock=fposmod(_swim_clock+delta*lerpf(1.9,5.4,_swim_effort),TAU)
  gestures.swim_stroke(_swim_clock,_swim_effort)
 else:
  _swim_effort=0.
  gestures.stride(delta,moving,gesture=="" and not carrying and not knife_drawn and not afloat,arm_phase,weight,gait)
 var stance:=cos(phase*TAU)
 var pose:=sin(clampf(action,0.,1.)*PI)
 # Reach the crop at the controller's gather callback, then lift and recover.
 var picking:=gesture in ["harvest","gather"]
 var harvest:=smoothstep(.03,.57,action)*(1.-smoothstep(.57,1.,action)) if picking else 0.
 _landing_time=0. if _airborne and free_feet else minf(1.,_landing_time+delta)
 _airborne=jumping
 if not free_feet:_landing_time=1.
 var landing:=smoothstep(0.,.05,_landing_time)*(1.-smoothstep(.05,.22,_landing_time))
 var pull:=reel_brace if gesture=="fish_reel" else Vector2.ZERO
 var effort:=reel_effort if gesture in ["fish_reel","fish_bite"] else 0.
 var rolling:=sin(phase*TAU)*weight*(1.-.34*gait)
 _advance_steps(delta,motion,moving,free_feet)
 var ankles: Array[Vector3]=[]
 var foot_pitch: Array[float]=[]
 var hip_limit:=INF
 for index in 2:
  var x: float=[-.106,.106][index]
  if swimming:
   var kick:=sin(_swim_clock+PI*index)*_swim_effort
   ankles.append(Vector3(x*.99,SOLE+.10+kick*.043,-.072+kick*.031))
   foot_pitch.append(.16+kick*.09)
   continue
  if jumping:
   var stagger:=.085 if index==0 else -.065
   ankles.append(Vector3(x,SOLE+.090*tuck,.016+stagger*tuck))
   foot_pitch.append(-.24*tuck)
   continue
  var target:=_ankle(index,x,delta,moving,stride,gait,speed,support_y)
  var ankle:=to_local(Vector3(target.x,target.y,target.z))
  if seated:
   ankle=Vector3(x*1.44,.111,.133) if afloat else Vector3(x*1.98,.017,.079)
  elif gesture=="kick" and index==1:
   ankle+=Vector3(0,.10*pose,.23*pose)
  if fishing and not seated:ankle=Vector3(x*1.48,SOLE,.12 if index==1 else -.075)
  if not seated and not fishing and not jumping and gesture!="kick":
   ankle.x=clampf(ankle.x,x-.050,x+.050)
   ankle.z=clampf(ankle.z,-.149,.165)
  var span:=Vector2(ankle.x-x,ankle.z).length()
  var reach:=THIGH+SHIN-.008
  hip_limit=minf(hip_limit,ankle.y+sqrt(maxf(.006,reach*reach-span*span)))
  ankles.append(ankle)
  foot_pitch.append(target.w)
 var baseline:=HIP_HEIGHT-.010*weight-.013*gait-.043*harvest-effort*.047-.038*landing
 var idle:=sin(breath)*.004*(1.-weight) if gesture=="" else 0.
 var desired:=minf(baseline+(.008-.011*stance*stance)*weight+idle,hip_limit)
 if seated:desired=.206 if afloat else .194
 pelvis_height=lerpf(pelvis_height if pelvis_height>0. else desired,desired,1.-exp(-delta*20.))
 if not seated:pelvis_height=minf(pelvis_height,hip_limit+.004)
 var sway:=Vector3(-rolling*.022+pull.x*.063,pelvis_height-HIP_HEIGHT,-effort*.075)
 var lean:=gestures.bow()+.042*weight+.16*gait+.33*harvest-effort*.38+pull.y*.17+.11*landing
 if swimming:lean=-.14-.10*_swim_effort
 if jumping:lean=.19*tuck
 if gesture=="fish_bite":lean=.22*effort
 if gesture=="buck":lean=-.30*action
 var trunk_basis:=Basis.from_euler(Vector3(lean,-swing*.115+pull.x*.22+turn_bank*.15,rolling*.062-pull.x*.21-turn_bank*.13))
 var pivot:=Vector3(0,HIP_HEIGHT,0)
 trunk.transform=Transform3D(trunk_basis,pivot-trunk_basis*pivot+sway)
 skeleton.set_bone_global_pose(0,trunk.transform)
 # Only the paired leaves inherit this secondary motion; the face stays on the coat.
 var leaf_idle:=sin(breath)*.064*(1.-weight) if gesture=="" else 0.
 # Soft stems follow *after* the body changes direction. Analytic damped
 # response stays bounded on slow frames and never moves the planted feet.
 var crown_goal:=Vector3(-lean*.45+.27*harvest+.060*landing,-rolling*.075+turn_bank*.36,-trunk.rotation.z*.72+leaf_idle)
 var spring_dt:=clampf(delta,0.,.15)
 var difference:=head.rotation-crown_goal
 var w:=12.5
 var c:=_leaf_velocity+w*difference
 var damp:=exp(-w*spring_dt)
 head.rotation=crown_goal+(difference+c*spring_dt)*damp
 _leaf_velocity=(_leaf_velocity-c*(w*spring_dt))*damp
 for index in 2:
  var side: float=[-1.,1.][index]
  var hip: Vector3=trunk.transform*Vector3(side*.115,HIP_HEIGHT,0.)
  _pose_leg(index,hip,ankles[index],foot_pitch[index])
  hands[index].position=Vector3.DOWN*.166
  hands[index].rotation.z=0.
  var free_arms:=not carrying and gesture in ["","jump","work","harvest","gather"]
  var spread:=.16+.10*weight+.22*tuck if free_arms else -.055
  var drive:=swing*side
  arms[index].rotation=Vector3(drive*lerpf(.51,.74,gait),0,side*(spread+.19*landing))
  elbows[index].rotation=Vector3(-.23-maxf(0.,-drive)*.33-.18*gait,0.,0.)
  if gesture=="" and not carrying and not knife_drawn and gestures.kind.is_empty():
   # A resting hand naturally sits near the satchel. The asymmetry releases
   # into running instead of disturbing rowing or authored two-hand grips.
   var rest:float=1.-weight
   var quieter:float=.5+.5*sin(breath+(.24 if index==0 else -.19))
   arms[index].rotation.x-=(.102 if index==0 else .032)*rest
   elbows[index].rotation.x-=((.19 if index==0 else .055)+.047*quieter)*rest
   hands[index].rotation.z=side*(.087+.024*quieter)*rest
  if swimming:
   var stroke:=sin(_swim_clock+PI*index)
   arms[index].rotation=Vector3(-.94-.46*stroke*_swim_effort,0.,side*(.37+.24*cos(_swim_clock+PI*index)*_swim_effort))
   elbows[index].rotation.x=-.62+.16*stroke
  elif seated and not fishing:
   arms[index].rotation.x=-.90-action*(.30 if gesture=="rowboat" else .14)
   elbows[index].rotation.x=-.73
  elif carrying:
   arms[index].rotation.x=-1.13;elbows[index].rotation.x=-.53
  elif jumping:
   arms[index].rotation.x=-.27-.62*tuck
   elbows[index].rotation.x=-.35-.33*tuck
  elif fishing:
   arms[index].rotation.x=-.57 if index==1 else -.43
   elbows[index].rotation.x=-.86 if index==1 else -.98
   if gesture=="fish_cast":
    var windup:=sin(smoothstep(0.,.56,action)*PI*.5)
    var cast:=smoothstep(.46,1.,action)
    var sweep:=sin(PI*cast)
    arms[index].rotation.x-=windup*(1.-cast)*(1.37 if index==1 else 1.05)
    arms[index].rotation.y+=side*(-.15*windup+.23*sweep)*(1.-cast)
    hands[index].rotation.z=side*(.19*windup-.29*sweep)*(1.-cast*.75)
    elbows[index].rotation.x+=cast*(.69 if index==1 else .41)
   elif gesture=="fish_reel" or gesture=="fish_land":
    arms[index].rotation.x-=action*(1.05 if index==1 else .58)
    elbows[index].rotation.x+=action*.37
    if gesture=="fish_reel":
     arms[index].rotation.y=pull.x*.53
     arms[index].rotation.z+=pull.x*.25
     arms[index].rotation.x+=pull.y*.31-effort*.17
  elif gesture.begins_with("resource_") and index==1:
   var chop:=smoothstep(.22,.67,pose)
   arms[index].rotation=Vector3(-2.12+chop*2.00,0.,-.32+chop*.48)
   elbows[index].rotation.x=lerpf(-.82,-.24,chop)
  elif picking:
   var scoop:=smoothstep(.56,.72,action)*(1.-smoothstep(.72,1.,action))
   arms[index].rotation.x-=harvest*(1.00 if index==1 else .87)
   arms[index].rotation.z=side*(.16+harvest*.09)
   arms[index].rotation.y=-side*harvest*.27
   elbows[index].rotation.x-=scoop*.71
  elif gesture=="work":
   arms[index].rotation.x-=pose*(1.04 if index==1 else .70)
   elbows[index].rotation.x-=pose*.43
  if not gestures.kind.is_empty():gestures.pose_arm(index,arms[index],elbows[index],hands[index])
  if knife_drawn and not carrying and not fishing and not seated and index==1:
   arms[index].rotation=Vector3(-.96-.43*pose,0.,-.25)
   elbows[index].rotation.x=-1.32
 gestures.paint_water(self)
 if gesture=="rowboat" and oar_grips.size()==2:
  for i in 2:_grip(i,oar_grips[i].global_position)
 rod.visible=fishing
 knife.visible=knife_drawn and not seated and not fishing and not carrying
 if fishing:
  var yaw: float=atan2(rod_aim.x,rod_aim.z) if rod_aim.length_squared()>.001 else global_rotation.y
  var pitch:=-.30-action*.54+pull.y*.21
  if gesture=="fish_cast":
   var wind:=smoothstep(.12,.51,pose)
   var snap:=smoothstep(.47,.73,pose)
   pitch=-.42-.91*wind+.94*snap-.07*sin(smoothstep(.71,1.,pose)*PI)
  if gesture=="fish_wait":pitch+=.014*sin(breath*1.31)
  if gesture=="fish_land":pitch-=.15*sin(PI*action)
  rod.global_basis=Basis(Vector3.UP,yaw)*Basis(Vector3.RIGHT,pitch)
  _bend_rod(rod_load)
  _reel_grip_mix=move_toward(_reel_grip_mix,1. if gesture=="fish_reel" else 0.,delta*6.)
  if gesture!="fish_cast" or action<.45:
   var brace_point:=rod_grip.global_position
   var retrieve_point:=reel_knob.global_position if rod_reel.visible else rod.to_global(rod_grip.position+Vector3(0.,0.,-.116*_support_slide))
   var support:=brace_point.lerp(retrieve_point,smoothstep(0.,1.,_reel_grip_mix))
   if gesture=="fish_land":
    var palm:=to_global(Vector3(-.105,.80,.285))
    support=support.lerp(palm,smoothstep(.11,.86,action))
    hands[0].rotation.z=.29*smoothstep(.30,.83,action)
   _grip(0,support)
 # Follow the final elbow/grip pose, not an earlier transient animation pose.
 for i in _sleeve_rigs.size():
  _sleeve_rigs[i].set_bone_pose_rotation(1,elbows[i].quaternion)
  var length_ratio:=clampf(hands[i].position.length()/.166,.82,1.7)
  _sleeve_rigs[i].set_bone_pose_scale(1,Vector3(1.,length_ratio,1.))
 # Gaze anticipates a turn and lowers toward the crop/work. During quiet
 # moments one brief glance breaks the doll-like forward stare.
 _look_time=fposmod(_look_time+delta,9.6)
 var glance:=smoothstep(1.8,1.99,_look_time)*(1.-smoothstep(2.55,2.84,_look_time))
 var down:=maxf(harvest,pose if gesture=="work" else 0.)
 var focus:=Vector2(clampf(turn_bank*.16+glance*.087*(1.-weight)+pull.x*.05,-.15,.15),-.12*down-.032*effort)
 gaze=gaze.lerp(focus,1.-exp(-delta*15.))
 blink_clock=fposmod(blink_clock+delta,7.9)
 for i in eyes.size():
  var t:=blink_clock+(0.009 if i==1 else 0.)
  var blinking:=minf(smoothstep(.014,.095,absf(t-2.91)),smoothstep(.016,.105,absf(t-7.28)))
  eyes[i].scale.y=.083*maxf(.13,minf(blinking,1.-effort*.66))
  _pupils[i].position.x=.0385*(1.-2.*i)+gaze.x;_pupils[i].position.y=.048+gaze.y
  _glints[i].position.x=-.112+gaze.x*.77;_glints[i].position.y=.211+gaze.y*.67
  var side:float=i*2.-1.
  _brows[i].rotation.z=side*(.035+.16*effort+.12*down)-gaze.x*.58
  _brows[i].position.y=.0035*glance*(1. if i==0 else .33)-.0025*down
 mouth.visible=effort<.38 and gesture!="fish_bite"
 effort_mouth.visible=not mouth.visible
 effort_mouth.scale.y=.043+effort*.019
