extends Node3D
## Five editorial shots in the loaded Ranch. All travelling objects belong
## to this stage, never to a save, delivery, or an automation transaction.
const Art=preload("res://scripts/art_direction.gd")
const Living=preload("res://scripts/living_scene.gd")
const Avatar=preload("res://scripts/field_avatar.gd")
const Pipes=preload("res://scripts/farm_irrigation_pipes.gd")
const Flow=preload("res://scripts/farm_irrigation_flow.gd")
var game:Node3D
var world:Node3D
var cam:=Camera3D.new()
var home:=Vector3(2.8,0.,-9.338)
var shop:=Vector3(4.15,0.,14.45)
var field_at:=Vector3.ZERO
var door:=Vector3.ZERO
var face:=Vector3.FORWARD
var walk_start:=Vector3.ZERO
var truck:=Node3D.new()
var passenger:=Avatar.new()
var axles:Array[Node3D]=[]
var rolling_distance:=0.
var pickup_visible:=false
var avatar_visible:=false
var rain_visible:=false
var last_t:=-1.
var last_truck:=Vector3.ZERO
var last_feet:=Vector3.ZERO
var shot:=0
var grazer:Node3D
var graze_animation:AnimationPlayer
var graze_rig:Skeleton3D
var graze_clip:StringName
var graze_base:Vector3
var graze_hooves:Array[int]=[]
var head_index:=-1
var neck_index:=-1
var muzzle_index:=-1
var showcase_house:Node3D
var house_was_visible:=true
var demo_dose:Dictionary={}
var demo_plot:={"moisture":12.0}
var mock_pipe:Node3D
var mock_flow:Node3D
var did_water:=false
var film_weather:Environment
var original_rain:Node3D
var end_yaw:=0.
var end_pitch:=1.
var bed_edge:=Vector3.ZERO

func setup(owner_game:Node3D)->void:
 game=owner_game;world=game.world;name="ArrivalFilmStage"
 var house=world.get_node_or_null("Farmhouse")
 if is_instance_valid(house):
  home=house.global_position;showcase_house=house;house_was_visible=house.visible
  # The prologue previews the existing cottage prop for unbuilt starter
  # plots only; restoring its original visibility does not grant a house.
  house.show()
 if is_instance_valid(world.lapidary_workshop):shop=world.lapidary_workshop.global_position
 field_at=world.plot_position(0)
 door=game.field_control.global_position
 var direction:Vector2=Vector2(home.x-door.x,home.z-door.z).normalized()
 # Frame the walk toward the house without assuming the original plot layout.
 # Reject routes crossing a fence, water, obstruction or excessive grade.
 for deg in [0.,15.,-15.,30.,-30.,60.,-60.,90.,-90.,135.,-135.,180.]:
  var candidate:=direction.rotated(deg_to_rad(deg))
  var last:=Vector2(door.x,door.z)
  var valid:=true
  for j in range(1,16):
   var at:=Vector2(door.x,door.z)-candidate*float(j)*.18
   if not game.field_control._clear(at,last) or absf(world.height_at(at.x,at.y)-world.height_at(last.x,last.y))>.20:
    valid=false;break
   last=at
  if valid:
   walk_start=world.ground_position(last);break
 if walk_start==Vector3.ZERO:walk_start=door
 face=Vector3(direction.x,0.,direction.y)
 end_yaw=rad_to_deg(atan2(-face.x,-face.z))
 avatar_visible=game.field_control.avatar.visible;game.field_control.avatar.hide()
 pickup_visible=world.pickup_model.visible;world.pickup_model.hide()
 if is_instance_valid(game.weather_fx):
  original_rain=game.weather_fx;rain_visible=original_rain.visible;original_rain.hide()
 world._apply_sky(7.20,Art.daylight(7.20),.08)
 film_weather=world.environment.duplicate() as Environment
 film_weather.fog_enabled=true;film_weather.fog_light_color=Color("c3c5ad")
 film_weather.fog_density=.0028;film_weather.fog_sky_affect=.17
 cam.name="ArrivalLens";cam.near=.28;cam.far=190.;cam.environment=film_weather
 add_child(cam);cam.current=true
 var bokeh:=CameraAttributesPractical.new()
 if Farm.quality==1:
  bokeh.dof_blur_far_enabled=true;bokeh.dof_blur_far_distance=55.;bokeh.dof_blur_far_transition=30.;bokeh.dof_blur_amount=.055
 cam.attributes=bokeh
 add_child(truck);truck.name="ArrivalPickup";Living.build_pickup(truck,true)
 for part in truck.get_children():
  if part.has_meta("tyre_radius"):axles.append(part)
 add_child(passenger);passenger.name="ReturningFarmer";passenger.build()
 # The field is occupied differently in each save. Stage a copy of the
 # game's actual four-legged cow and its baked Eat clip at a clear verge.
 # It does not join the player's herd, animate a live animal or change hunger.
 grazer=Node3D.new();grazer.name="GrazingCow";add_child(grazer)
 var mesh=preload("res://assets/animals/cow.glb").instantiate()
 grazer.add_child(mesh);world.adapt_animal_materials(mesh,"cow","")
 var bounds:AABB=_visitor_bounds(mesh,mesh.transform,Transform3D.IDENTITY)
 var sc:=1.04/maxf(.001,bounds.size.y);mesh.scale*=sc
 mesh.position-=Vector3(bounds.get_center().x,bounds.position.y,bounds.get_center().z)*sc
 graze_base=world.ground_position(Vector2(18.6,19.5))
 grazer.position=graze_base;grazer.rotation.y=-.75
 graze_animation=mesh.find_child("AnimationPlayer",true,false)
 graze_rig=mesh.find_child("*Skeleton*",true,false)
 if graze_rig:
  head_index=graze_rig.find_bone("Head");neck_index=graze_rig.find_bone("Neck");muzzle_index=graze_rig.find_bone("Head_end")
  for key in ["Toes_L1","Toes_R1","Toes_L2","Toes_R2"]:
   var idx:=graze_rig.find_bone(key)
   if idx>=0:graze_hooves.append(idx)
 if graze_animation:
  graze_animation.callback_mode_process=AnimationMixer.ANIMATION_CALLBACK_MODE_PROCESS_MANUAL
  for key in graze_animation.get_animation_list():
   if String(key).to_lower()=="eat":
    graze_clip=key;graze_animation.play(key);graze_animation.seek(.0,true);break
 # A non-interactive irrigator demonstrator: its open valve, physical pipe
 # and visible replay share the same nozzle/mouth on this stage. Never call a
 # Farm watering or debit method from a cutscene, whether the plot is owned or not.
 var tree:=PackedVector3Array([Vector3(0,.10,.48),Vector3(0,.10,.20),Vector3(0,.10,0)])
 var branch:Array[PackedVector3Array]=[PackedVector3Array([Vector3(0,.10,0),Vector3(.31,.10,0),Vector3(.65,.10,0)])]
 var mouths:Array[PackedVector3Array]=[PackedVector3Array([Vector3(.31,.24,0)])]
 mock_pipe=Pipes.build(tree,branch,1,mouths)
 if mock_pipe:
  mock_pipe.name="OpeningDemonstrator";add_child(mock_pipe)
  mock_pipe.position=world.ground_position(Vector2(field_at.x-.63,field_at.z+1.11))
  bed_edge=world.ground_position(Vector2(field_at.x+.10,field_at.z+.61))
  mock_pipe.set_valve_open(true)
  mock_flow=Flow.new();mock_pipe.add_child(mock_flow)
  # A stage-local water supply/soil transaction. An isolated demo rig
  # can irrigate on an unowned plot; it never forges a player's receipt.
  var hydr=preload("res://scripts/field_hydraulics.gd")
  demo_dose=hydr.plan(0,hydr.fresh(),{"paths":{0:["6:2","5:2","5:1","5:0"]}},[0],[demo_plot])
 seek(0.,0.)

# Godot imported skinned FBX mesh AABBs already contain their unit conversion.
# Match resident.gd's rig normalization; applying FBX bones' 0.01 twice makes
# a field duck tower over the camera.
func _visitor_bounds(node:Node3D,visual_root:Transform3D,parent:Transform3D)->AABB:
 var xf:=parent*node.transform;var out:=AABB();var assigned:=false
 if node is MeshInstance3D and node.mesh:
  out=(visual_root if node.skin else xf)*node.mesh.get_aabb();assigned=true
 for child in node.get_children():
  if child is Node3D:
   var box:=_visitor_bounds(child,visual_root,xf)
   if box.size.length_squared()>.00001:
    out=out.merge(box) if assigned else box;assigned=true
 return out

func floor_height(p:Vector2)->float:
 return world.height_at(p.x,p.y)
func muzzle_at()->Vector3:
 if muzzle_index>=0:return bone_at(muzzle_index)
 return bone_at(head_index)+(bone_at(head_index)-bone_at(neck_index))*1.7
func bone_at(index:int)->Vector3:
 if not graze_rig or index<0:return grazer.global_position+Vector3.UP*.56
 return graze_rig.to_global(graze_rig.get_bone_global_pose(index).origin)

func _pose(p:Vector3,target:Vector3,lens:float,near_plane:float=.14,far_plane:float=190.)->void:
 # Prevent a relocated or unusually tall parcel putting the lens underground.
 p.y=maxf(p.y,world.height_at(p.x,p.z)+.16)
 cam.global_position=p;cam.look_at(target,Vector3.UP);cam.fov=lens
 cam.near=near_plane;cam.far=far_plane

func _ease(a:float,b:float,t:float)->float:
 return smoothstep(a,b,t)

func seek(t:float,delta:float)->void:
 if not world:return
 var prev:=last_t;last_t=t
 if grazer:grazer.visible=t>=10.65 and t<13.02
 truck.visible=t>=12.9 and t<18.;passenger.visible=t>=12.9 and t<21.40
 if mock_pipe:mock_pipe.visible=t>=7.90 and t<=10.75
 if t<4.:
  shot=0
  var u:=_ease(0.,4.,t)
  _pose(Vector3(25.,12.8,30.).lerp(Vector3(20.,10.1,24.),u),Vector3(.7,2.35,-4.8).lerp(Vector3(1.8,2.2,-2.3),u),lerpf(47.,44.,u),.28,190.)
 elif t<8.:
  shot=1
  if t<6.:
   var u:=_ease(4.,6.,t)
   _pose(home+Vector3(-3.35,2.40,7.05).lerp(Vector3(-2.10,2.28,6.72),u),home+Vector3.UP*2.25,56.,.18)
  else:
   var u:=_ease(6.,8.,t)
   _pose(shop+Vector3(5.65,2.72,7.15).lerp(Vector3(5.1,2.50,6.35),u),shop+Vector3(.4,2.14,-.18),54.,.18)
 elif t<10.75:
  shot=2
  var u:=_ease(8.,10.75,t)
  var top:Vector3=mock_pipe.to_global(mock_pipe.nozzle(0,0)) if mock_pipe else field_at
  # Look from the clear maintenance aisle towards (not through) the crop.
  _pose(top+Vector3(-1.28,1.04,.21).lerp(Vector3(-1.13,.89,.08),u),top.lerp(bed_edge,.38)+Vector3.UP*.18,48.,.10)
  if t>8.28 and not did_water and mock_flow and mock_pipe.get_meta("valve_open",false) and demo_dose.get("doses",{}).get(0,0.)>0.:
   did_water=true
   var mouth:Vector3=mock_pipe.to_global(mock_pipe.nozzle(0,0))
   var path:Array[Vector3]=[]
   for point:Vector3 in mock_pipe.flow_path(0,0):path.append(mock_pipe.to_global(point))
   if mock_flow.present_laid_water(path,mouth,bed_edge,false,demo_dose.pressures[0]):
    demo_plot.moisture+=demo_dose.doses[0]
 elif t<13.:
  shot=2
  var u:=_ease(10.75,13.,t)
  # One full cycle of the source cow's grazing animation. No XY motion:
  # all four feet are planted. Evaluate in timeline time, not wall time.
  if graze_animation and graze_clip:
   graze_animation.seek(minf(.999,u)*graze_animation.get_animation(graze_clip).length,true)
  if head_index>=0 and neck_index>=0:
   # Keep the baked ears, jaw, weight and feet; augment the neck's actual
   # reach toward grass rather than translating or scaling the whole cow.
   var f:=muzzle_at()-bone_at(neck_index);f.y=0.
   var lowering:=sin(u*PI)*.68
   var axis:=f.normalized().cross(Vector3.DOWN)
   if axis.length_squared()>.8:
    axis=(graze_rig.global_basis.inverse()*axis).normalized()
    var neck_pose:=graze_rig.get_bone_global_pose(neck_index)
    neck_pose.basis=neck_pose.basis.rotated(axis,lowering)
    graze_rig.set_bone_global_pose(neck_index,neck_pose)
  grazer.position=graze_base
  if graze_hooves.size()==4:
   var lift:=-INF
   for idx in graze_hooves:
    var hoof:=bone_at(idx)
    lift=maxf(lift,world.height_at(hoof.x,hoof.z)-hoof.y+.015)
   grazer.position.y+=clampf(lift,-.3,.3)
  var head:=bone_at(head_index)
  var forward:=(head-bone_at(neck_index));forward.y=0.;forward=forward.normalized()
  if forward.length_squared()<.8:forward=Vector3.FORWARD
  var side:=forward.cross(Vector3.UP)
  var center:=grazer.global_position+Vector3.UP*.52+forward*.14
  var eye:=center+(forward*.43+side*.90).normalized()*lerpf(3.05,2.78,u)+Vector3.UP*.30
  _pose(eye,center,43.,.12)
 elif t<18.:
  shot=3
  var u:=_ease(13.,16.05,t)
  # Arrival follows the actual southern approach, not an inert truck on a stage.
  var track:Vector3=world.pickup_street_pose(1.-u)
  var next:Vector3=world.ground_position(Vector2(track.x,track.y))-Vector3.UP*.038
  if prev>=13. and prev<18.:rolling_distance+=Vector2(next.x-last_truck.x,next.z-last_truck.z).length()
  last_truck=next
  truck.position=next;truck.rotation.y=track.z+PI
  for wheel in axles:wheel.rotation.x=rolling_distance/.282
  var hop:=_ease(16.05,17.62,t)
  var rider_local:=Vector3(-.1,.67,-.9).lerp(Vector3(1.45,.04,-1.22),hop)
  rider_local.y+=sin(hop*PI)*.42
  var feet:=truck.to_global(rider_local)
  if hop>=.999:feet.y=world.height_at(feet.x,feet.z)
  passenger.position=feet;passenger.rotation.y=truck.rotation.y+.55*PI
  passenger.animate(delta,Vector3.ZERO,false,"ride" if hop<=.001 else ("jump" if hop<.999 else ""),sin(hop*PI),world,feet.y)
  var eye:=truck.global_position+Vector3(-4.6,1.60,2.7).lerp(Vector3(-3.65,1.25,2.5),_ease(13.,18.,t))
  _pose(eye,truck.global_position+Vector3(0.,.82,0.).lerp((feet-truck.global_position)+Vector3.UP*.45,hop*.72),46.,.16)
 else:
  shot=4
  var u:=_ease(18.,21.8,t)
  var feet:=walk_start.lerp(door,u);feet.y=world.height_at(feet.x,feet.z)
  passenger.position=feet;passenger.rotation.y=atan2(face.x,face.z)
  var motion:=feet-last_feet if prev>=18. and prev<=t else Vector3.ZERO
  last_feet=feet;passenger.animate(delta,motion,false,"",0.,world,feet.y)
  var shoulder:=face.cross(Vector3.UP)*.78-face*2.85+Vector3.UP*1.33
  var alone:=_ease(19.78,21.32,t)
  var eye:=feet+shoulder.lerp(Vector3.UP*1.12,alone)
  var look:=feet+face*lerpf(.30,5.,alone)+Vector3.UP*lerpf(.63,1.12-tan(deg_to_rad(end_pitch))*5.,alone)
  if alone>.77:passenger.hide()
  _pose(eye,look,lerpf(49.,63.,alone),lerpf(.16,.065,alone),190.)
 if t<13. or t>=18.:last_truck=Vector3.ZERO

func teardown()->void:
 if not world:return
 if is_instance_valid(showcase_house):showcase_house.visible=house_was_visible
 world.pickup_model.visible=pickup_visible;game.field_control.avatar.visible=avatar_visible
 if is_instance_valid(original_rain):original_rain.visible=rain_visible
 world._lighting_stamp=Vector3(-999.,-999.,-999.)
 world.tick(0.)
 world.camera.current=true
 cam.current=false;cam.environment=null
 hide();world=null;queue_free()
