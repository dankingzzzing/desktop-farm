extends SceneTree

## Native photo fixture uses the player's render layers, not the mirror camera.
## --turtle-photos for a private native run. --turtle-baseline captures the
## same production pond and pose fixtures on an unmodified checkout.
const Layout=preload("res://scripts/ranch_layout.gd")
const WATER:=Layout.POND_WATER_Y
var farm:Node
var game:Node
var turtles:RefCounted
var lens:Camera3D
var main_lens:Camera3D
var checks:=0
var failures:=0
var photos:=false
var baseline:=false

func _initialize()->void:
 print("TURTLE_PROOF_PID ",OS.get_process_id())
 create_timer(205.).timeout.connect(func():quit(90))
 call_deferred("run")

func check(ok:bool, label:String)->void:
 checks+=1
 if ok:return
 failures+=1
 if failures<=12:push_error("TURTLE "+label)

func wait_frames(count:int)->void:
 for ix in count:await process_frame

func shot(id:String, anchor:Vector3, eye:Vector3, fov:float)->void:
 if not photos:return
 lens.fov=fov
 lens.look_at_from_position(eye,anchor,Vector3.UP)
 lens.make_current()
 await wait_frames(8)
 await RenderingServer.frame_post_draw
 var image:=root.get_texture().get_image()
 var valid:=image!=null and not image.is_empty() and image.get_width()>=900 and image.get_height()>=600
 if valid:
  var thumbnail:=image.duplicate() as Image
  thumbnail.resize(20,14,Image.INTERPOLATE_BILINEAR)
  var colors:={}
  for y in thumbnail.get_height():
   for x in thumbnail.get_width():colors[thumbnail.get_pixel(x,y).to_rgba32()]=true
  valid=colors.size()>45
 check(valid and image.save_jpg(farm.save_dir.path_join(id+".jpg"),.93)==OK,"native frame "+id)
 print("TURTLE_SHOT ",id," eye=",eye," target=",anchor," fov=",fov)

func match_pose(a:Dictionary, p:Vector2, heading:float, state:String, phase:float)->void:
 a.p=p
 a.heading=heading
 a.state=state
 a.moved=false
 a.walk_phase=phase*TAU
 for key in ["swimming","swim_blend","swim_phase","smooth_y","pitch","roll"]:a.erase(key)
 a.swim_phase=phase
 for leg in a.gait.legs:
  leg.planted=Vector3.INF
  leg.swing=false
 if not baseline:
  a.wake_opacity=0.
  if state=="swim":a.wake_opacity=.82
 for ix in 11:turtles._draw(a,.05)
 if not baseline and state=="swim":
  a.moved=true
  turtles._draw(a,.012)
  a.moved=false

func run()->void:
 farm=root.get_node("Farm")
 var flags:=Array(OS.get_cmdline_user_args())
 var save:String=farm.save_dir
 if not farm.test_mode or not save.is_absolute_path() or save==OS.get_user_data_dir() or not flags.has("--save-dir="+save) or not DirAccess.get_files_at(save).is_empty() or not DirAccess.get_directories_at(save).is_empty():quit(2);return
 photos=flags.has("--turtle-photos")
 baseline=flags.has("--turtle-baseline")
 if photos and DisplayServer.get_name()=="headless":quit(3);return
 preload("res://tests/established_farm.gd").prepare(farm)
 if not baseline:farm.animals.append(farm.make_animal("duck"))
 farm.weather_mode="sun";farm.weather="sun";farm.minute=745.
 if not farm.save_game():quit(4);return
 root.mode=Window.MODE_WINDOWED
 if photos:root.size=Vector2i(1360,900)
 change_scene_to_file("res://scenes/main.tscn")
 await scene_changed
 game=current_scene
 while not game._world_ready:await process_frame
 game.set_process(false);game.hud.hide()
 turtles=game.world.details.turtles
 main_lens=root.get_camera_3d()
 lens=Camera3D.new()
 lens.cull_mask=main_lens.cull_mask
 game.add_child(lens)
 await wait_frames(9)
 check(turtles.animals.size()==3 and game.world.pond_school.fish.size()==6 and game.world.details.stream_school.fish.size()==18,"live starting turtles and fish counts")
 if not baseline:
  duck_clearance()
  await behavioral_checks()
 if photos:await proof()
 main_lens.make_current()
 if not baseline:await first_person_check(turtles.animals[0])
 print("TURTLE_RESULT ",checks-failures,"/",checks)
 game.queue_free();await wait_frames(2);quit(int(failures>0))

func duck_clearance()->void:
 var duck:Node3D
 for actor in game.residents.get_children():
  if actor.get("data") is Dictionary and actor.data.get("type")=="duck":duck=actor;break
 check(is_instance_valid(duck),"a real owned duck is spawned through normal farm loading")
 if not is_instance_valid(duck):return
 var a:Dictionary=turtles.animals[0]
 var p:Vector2=a.p
 var spot:=Vector3(p.x,Layout.DUCK_FLOAT_Y,p.y)
 check(not duck.spacing.allows(spot,0.),"surface duck's physical contact rejects real overlapping turtle")
 check(duck.spacing.allows(spot+Vector3.UP*.30,0.),"duck and turtle can use genuinely separate vertical layers")
 var old:Vector3=duck.position
 var radius:float=duck.spacing.extent+.35
 duck.position=spot+Vector3.RIGHT*radius*.86
 check(not turtles._duck_clear(a,p+Vector2(.055,0.)) and turtles._duck_clear(a,p-Vector2(.055,0.)),"turtle cannot advance into live duck, but can retreat")
 duck.position=old

func behavioral_checks()->void:
 var swim_frames:=0
 var rolling_frames:=0
 var visible_wake_frames:=0
 var dry_wakes:=0
 var bottom_strikes:=0
 var ground_strikes:=0
 var dry_samples:=0
 var dry_land_gap:=0.
 var max_salvo:=0.
 var max_vertical_step:=0.
 var highest_swim_crown:=-INF
 var underbody_min:=INF
 var stops_on_rock:=0
 var rain_basks:=0
 var rain_start_returns:=0
 var max_body_jump:=0.
 var previous:Array[float]=[]
 var animals:Array[Dictionary]=turtles.animals
 for actor in animals:previous.append(actor.node.position.y)
 for tick in 2860:
  if tick==2075:farm.weather="rain";rain_start_returns=turtles.swim_visits
  turtles.advance_to(turtles.last_time+.037)
  for i in animals.size():
   var a:Dictionary=animals[i]
   var node:Node3D=a.node
   var move_y:=absf(previous[i]-node.position.y)
   previous[i]=node.position.y
   max_body_jump=maxf(max_body_jump,move_y)
   if a.wake.visible:
    visible_wake_frames+=1
    if a.state=="bask" or Layout.pond_distance(a.p)>-.54:dry_wakes+=1
   if a.state=="bask":
    if tick>2075:rain_basks+=1
    stops_on_rock+=1
   if a.gait.swim_mix>.98:
    swim_frames+=1
    if a.moved:rolling_frames+=1
    max_vertical_step=maxf(max_vertical_step,move_y)
    highest_swim_crown=maxf(highest_swim_crown,node.to_global(Vector3.UP*.412).y-WATER)
    var lift:float=node.position.y-turtles.floor_height(a.p)
    underbody_min=minf(underbody_min,lift)
    if lift<.042 or a.gait.planted_count!=0:bottom_strikes+=1
    var left_foot:Vector3=node.to_local(a.gait.legs[0].foot_world)
    var opposite:Vector3=node.to_local(a.gait.legs[1].foot_world)
    max_salvo=maxf(max_salvo,absf(absf(left_foot.x)-absf(opposite.x)))
   for leg in a.gait.legs:
    var foot:Vector3=leg.foot_world
    var gap:float=foot.y-turtles.floor_height(Vector2(foot.x,foot.z))
    if gap<-.006:ground_strikes+=1
    if a.state=="bask" and not leg.swing and a.gait.swim_mix<.001:
     dry_samples+=1;dry_land_gap=maxf(gap,dry_land_gap)
  if tick%90==0:await process_frame
 check(turtles.bask_visits>=2 and turtles.swim_visits>=2,"natural day shoreward, bask and return")
 check(rolling_frames>120 and swim_frames>300 and bottom_strikes==0,"actual deep-water swims have no bottom support or IK planting")
 check(max_salvo>.095,"diagonal paddle has real lateral travel")
 check(visible_wake_frames>100 and dry_wakes==0,"recorded native locomotion drives a short wake, never on the rock")
 check(highest_swim_crown<.001 and ground_strikes==0,"crown below physical water plane and feet never below local stone or bed")
 check(dry_samples>80 and dry_land_gap<=.010 and stops_on_rock>30,"four feet settle on real basking rock instead of hovering")
 check(max_body_jump<.065 and max_vertical_step<.040,"no snap at depth hysteresis crossing")
 check(rain_basks==0 and turtles.swim_visits>=rain_start_returns,"rain blocks new basking and allows return")
 print("TURTLE_DIAG swim=",swim_frames," moving=",rolling_frames," floor_hits=",bottom_strikes,
  " crown_offset=",highest_swim_crown," clearance=",underbody_min," core_dy=",max_vertical_step," any_dy=",max_body_jump," foot_hits=",ground_strikes,
  " dry_gap=",dry_land_gap," lateral_stroke=",max_salvo," bask=",turtles.bask_visits," return=",turtles.swim_visits)
 farm.weather="sun"

func proof()->void:
 var subjects:Array[Dictionary]=turtles.animals
 for a in subjects:
  match_pose(a,a.water,2.1,"swim",.17)
 var centre:=Vector3(Layout.POND_CENTRE.x,WATER,Layout.POND_CENTRE.y)
 await shot("01-overview",centre+Vector3(-.25,.1,0),centre+Vector3(4.8,5.4,7.2),46.)
 var lead:Dictionary=subjects[0]
 # These snapshots are frozen phase fixtures on the live production actors;
 # natural route progression is covered independently in behavioral_checks.
 var deep:=Vector2(-13.38,4.70)
 var near:=Vector3(deep.x,WATER,deep.y)
 match_pose(lead,deep,1.42,"swim",.18)
 await shot("02-deep",near+Vector3(0,-.22,0),near+Vector3(.23,.95,1.25),36.)
 match_pose(lead,deep,1.42,"swim",.47)
 await shot("03-glide",near+Vector3(0,-.22,0),near+Vector3(.23,.95,1.25),36.)
 var centre2:Vector2=lead.stone.centre
 var shore:=Vector3(centre2.x,WATER,centre2.y)
 var entry:=centre2.move_toward(Layout.POND_CENTRE,.79)
 var angle:=atan2(centre2.x-entry.x,centre2.y-entry.y)
 var rock_view:=shore+Vector3(1.55,1.05,-1.39)
 var rock_target:=shore+Vector3(.44,.04,-.35)
 match_pose(lead,entry,angle,"shoreward",.76)
 await shot("04-rock-approach",rock_target,rock_view,48.)
 match_pose(lead,centre2.move_toward(Layout.POND_CENTRE,.33),angle,"shoreward",.81)
 await shot("05-rock-climb",rock_target,rock_view,48.)
 match_pose(lead,centre2,angle,"bask",0.)
 await shot("06-rock-bask",rock_target,rock_view,48.)
 if not baseline:
  farm.weather_mode="rain";farm.weather="rain"
  game.world.update_state()
  for step in 300:
   turtles._step(lead,.05)
   if lead.state=="swim":break
  check(lead.state=="swim","live rain state recalls sunbather all the way back to water")
  for frame in 14:
   game.world.tick(.032)
   game.weather_fx.tick(.032)
   await process_frame
  await shot("07-rain",centre+Vector3(-.25,.1,0),centre+Vector3(4.8,5.4,7.2),46.)
  farm.weather_mode="sun";farm.weather="sun";game.world.update_state()

func press(code:Key)->void:
 var event:=InputEventKey.new()
 event.keycode=code;event.pressed=true;root.push_input(event,true)
 event.pressed=false;root.push_input(event,true)

func first_person_check(a:Dictionary)->void:
 var sights:Script=load("res://scripts/field_sketch_sights.gd")
 var field:Node3D=game.field_control
 var book:Control=game.hud.field_ui._sketches
 game.hud.show()
 press(KEY_C)
 if not field.first_person.active:
  check(false,"C enters the player's first-person mode")
  return
 check(true,"C enters the player's first-person mode")
 var target:Vector3=a.node.global_position+Vector3.UP*.10
 var centre:=Vector2(target.x,target.z)
 var visible:=false
 for i in 28:
  var bank:=centre+Vector2.from_angle(i*2.4)*(1.9+.11*i)
  if Layout.pond_distance(bank)<.14 or not field._clear(bank,Vector2.ZERO):continue
  if game.world.placements.any(func(p):return p.asset=="night_lantern" and Geometry2D.get_closest_point_to_segment(p.point,bank,centre).distance_to(p.point)<.40):continue
  field.position=Vector3(bank.x,field.floor_height(bank),bank.y)
  field.velocity=Vector2.ZERO;field._follow_y=field.position.y
  game._camera_target=field.position+Vector3.UP*.52
  game._update_camera()
  var ray:Vector3=main_lens.global_position.direction_to(target)
  game._camera_yaw=rad_to_deg(atan2(-ray.x,-ray.z))
  field.first_person.pitch=-rad_to_deg(asin(ray.y))
  game._update_camera()
  if not is_finite(float(sights.rank(field,target,5.,INF))):continue
  if DisplayServer.get_name()!="headless" and book._find(field).get("species")!="turtle":continue
  visible=true
  print("TURTLE_BANK_FRAME bank=",bank," subject=",target)
  if DisplayServer.get_name()!="headless":
   press(KEY_N)
   var pages:Array=farm.progress_data.get("valley_sketches",[])
   check(not pages.is_empty() and pages.back().species=="turtle","N records the pictured turtle in the isolated journal")
  if photos:
   game.hud.hide()
   await wait_frames(12)
   await RenderingServer.frame_post_draw
   var image:=root.get_texture().get_image()
   check(image!=null and not image.is_empty() and image.save_jpg(farm.save_dir.path_join("08-bank-first-person.jpg"),.93)==OK,"native actual first-person bank view")
  break
 check(visible,"real turtle visible from a reachable dry bank through the production journal ray")
 press(KEY_ESCAPE)
 check(not field.first_person.active,"escape restores regular view")
