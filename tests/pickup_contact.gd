extends SceneTree

const Layout=preload("res://scripts/ranch_layout.gd")
const Land=preload("res://scripts/compact_land.gd")
var game: Node3D
var field: Node3D
var truck: Node3D
var farm: Node
var checks:=0
var failed:=0

func _initialize() -> void:
 create_timer(80.).timeout.connect(func():quit(90))
 call_deferred("run")

func check(result: bool,label: String) -> void:
 checks+=1
 if not result:
  failed+=1
  push_error(label)

func press(code: Key) -> void:
 var key:=InputEventKey.new()
 key.keycode=code
 key.pressed=true
 game._input(key)

func here() -> Vector2:
 return Vector2(field.position.x,field.position.z)

func at(x: float,z: float) -> Vector2:
 return Vector2(truck.position.x,truck.position.z)+Vector2(x,z).rotated(-truck.rotation.y)

func place(p: Vector2) -> void:
 field.position=Vector3(p.x,field.floor_height(p),p.y)
 field.velocity=Vector2.ZERO
 field.avatar.reset_feet()
 field.airborne=false
 field._vertical_speed=0.

func approach(axis: Vector2,count: int) -> void:
 for i in count:field.step(axis,1./30.,true)

func capture_compact()->void:
 if not Array(OS.get_cmdline_user_args()).has("--shots"):return
 var path:=OS.get_environment("FARM_QA_IMAGE_DIR")
 if not path.is_absolute_path() or not DirAccess.dir_exists_absolute(path) or DisplayServer.get_name()=="headless":
  check(false,"native screenshot needs a private graphics viewport and isolated output");return
 var animation:=game.is_processing()
 game.set_process(false)
 for i in 5:await process_frame
 await RenderingServer.frame_post_draw
 var img:=root.get_texture().get_image()
 check(not img.is_empty() and img.save_webp(path.path_join("compact-freight.webp"),false,.91)==OK,"real mini-island screenshot")
 game.set_process(animation)

func run() -> void:
 farm=root.get_node("Farm")
 if not farm.test_mode or not Array(OS.get_cmdline_user_args()).any(func(x):return x.begins_with("--save-dir=")) or FileAccess.file_exists(farm.save_dir.path_join("farm.json")) or FileAccess.file_exists(farm.save_dir.path_join("farm.backup.json")):
  push_error("Use --test and an empty --save-dir.")
  quit(2)
  return
 print("CONTACT_PID ",OS.get_process_id())
 game=load("res://scenes/main.tscn").instantiate()
 root.add_child(game)
 current_scene=game
 while not game._world_ready:await process_frame
 field=game.field_control
 truck=game.world.pickup_model
 check(field.story_pickup==truck and field.active and farm.pickup.selected()==0,"initial farm delivery bike")
 # Walk from the actual starting path and open the garage in third person.
 game._camera_yaw=0.
 for target:Vector2 in [Vector2(-.5,10.7),Vector2(-.5,13.7),Vector2(-.5,18.64),Vector2(7.57,18.64),Vector2(7.57,Layout.PICKUP.y),Layout.PICKUP-Vector2(1.36,0)]:
  for j in 520:
   var drift:=target-here()
   if drift.length()<.045:break
   field.step(Vector2(drift.x,-drift.y).normalized(),.029)
  approach(Vector2.ZERO,6)

 check(here().x<Layout.PICKUP.x and here().x>1.2 and field._nearest_interaction().get("kind")=="garage","start path to parked bicycle")
 press(KEY_E)
 check(game.hud.garage.panel.visible,"third-person garage E")
 farm.pickup.data().unlocked=3
 game.hud.garage.fleet_buttons[3].pressed.emit()
 press(KEY_ESCAPE)
 field.step(Vector2.ZERO,1./60.)
 check(farm.pickup.selected()==3 and not game.hud.modal_open() and field._clear(here(),here()),"select long truck beside bike; no trapping")
 for tier in [0,1,2,3]:
  check(farm.pickup.select_vehicle(tier),"select vehicle "+str(tier))
  check(not field._clear(Layout.PICKUP,Layout.PICKUP+Vector2.RIGHT*1.5),"no entry through centre "+str(tier))
  # Swept production movement at a coarse timestep, in both directions.
  for side in [-1.,1.]:
   var start:=at(side*1.72,0.)
   place(start)
   for frame in 12:field._move_on_foot(Vector2(-side*.21,0.),.05)
   field.heading=-side*PI*.5
   var touch:=here()-Vector2(side*.066,0.)
   check(truck.to_local(field.position).x*side>0. and field._clear(here(),here()) and not field._clear(touch,here()),"side contact %d / %d"%[tier,side])
   check(field._nearest_interaction().get("kind")=="garage","still interact at door")
  # Body-relative limits, rather than the merged bounds of hidden models.
  var front: float=[1.026,1.026,1.668,1.915][tier]
  var rear: float=[.985,1.046,1.665,1.915][tier]
  for edge in [-rear,front]:
   var offset: float=signf(edge)*field.RADIUS
   check(truck.contact.top_at(at(0.,edge+offset*.95),field.RADIUS)>-INF,"bumper contact")
   check(truck.contact.top_at(at(0.,edge+offset*1.05),field.RADIUS)==-INF,"no invisible extended bumper")
  place(at(0.,front+1.10))
  press(KEY_C)
  game._camera_yaw=rad_to_deg(truck.rotation.y)
  field.first_person.pitch=12.
  approach(Vector2.DOWN,19)
  approach(Vector2.ZERO,6)
  var z:=truck.to_local(field.position).z
  check(absf(z-front-field.RADIUS)<.10,"first-person sprint stops before bumper %d (%.3f)"%[tier,z])
  var eye: Vector3=game.world.camera.global_position
  var target:=truck.to_global(Vector3(0.,.55,front-.11))
  var ray:=eye.direction_to(target)
  field.first_person.pitch=-rad_to_deg(asin(ray.y))
  game._camera_yaw=rad_to_deg(atan2(-ray.x,-ray.z))
  field.first_person.sync_camera()
  field._update_prompt()
  check(field.prompt.visible and field._interactable.get("kind")=="garage","target from front in first person "+str(tier))
  press(KEY_E)
  check(game.hud.garage.panel.visible and not field.first_person.active,"C + E opens garage "+str(tier))
  press(KEY_ESCAPE)
  if field.first_person.active:press(KEY_ESCAPE)
  game._camera_yaw=0.
  if tier==1:
   check(field._clear(at(.54,.74),at(1.,.74)) and not field._clear(at(.54,-.68),at(1.,-.68)),"trike has narrow fork but wide rear")
  if tier==2:
   place(at(0.,2.05))
   press(KEY_SPACE)
   for n in 58:field._move_on_foot(Vector2(0.,-.041).rotated(-truck.rotation.y) if n<18 else Vector2.ZERO,1./60.)
   check(not field.airborne and absf(field.position.y-truck.position.y-.82)<.027,"jump onto hood without falling through")
   var forward:=at(0.,1.97)
   var before: float=truck.contact.top_at(at(0.,-.76),field.RADIUS)
   check(field._clear(forward,at(0.,2.26)),"standard bumper")
   farm.pickup.data().engine=2
   farm.pickup.data().rack=2
   farm.changed.emit()
   check(not field._clear(forward,at(0.,2.26)) and truck.contact.top_at(at(0.,-.76),field.RADIUS)>before+.30,"engine bumper and extended side rails")
 # Actually enter F8: the expanded freight bay is deliberately outside the small island.
 var full_park:Vector3=truck.position
 press(KEY_F8)
 check(game.desktop_mode and truck.is_visible_in_tree() and Vector2(truck.position.x,truck.position.z).distance_to(Layout.LEGACY_PICKUP)<.01,"F8 parks the active truck on its real compact bay")
 var net:Node3D=game.world.service_roads
 check(not net.is_visible_in_tree() and (not net.installed or (not net.region.enabled and net.body.collision_layer==0)),"F8 hides exterior road, collision and navigation")
 # The rotated long body fits both the chicken fence and the smaller F8 shore.
 for x in [-.884,.884]:
  for z in [-1.915,1.915]:
   var corner:=at(x,z)
   check(corner.y>Layout.ZONES.poultry.rect.end.y+.045 and Land.contains(corner),"truck fits compact island at "+str(corner))
 await capture_compact()
 var bill:Dictionary=farm.pickup.manifest(90,{"tomato":2})
 farm.delivery=bill;farm.delivery.seconds=float(bill.duration)-.97;game.world._update_pickup()
 check(not truck.visible and truck.contact.top_at(Vector2(truck.position.x,truck.position.z),.1)==-INF,"miniature trip hides model and collision at the shore")
 farm.delivery={};game.world._update_pickup()
 check(truck.visible and Vector2(truck.position.x,truck.position.z).distance_to(Layout.LEGACY_PICKUP)<.01,"finished shipment restores same compact parking")
 press(KEY_F8)
 check(not game.desktop_mode and truck.position.is_equal_approx(full_park) and net.visible and (not net.installed or (net.region.enabled and net.body.collision_layer==1)),"full estate restores the exact active parking, road and nav")
 if not field.active:press(KEY_F7)
 place(at(-1.19,0.))
 var end:=truck.to_global(Vector3(.54,.87,0.))
 check(not field.first_person.target.reachable({"kind":"material","point":end}),"no reaching through cargo box")
 var parked:=truck.position
 var payload: Dictionary=farm.pickup.manifest(90,{"tomato":2})
 farm.delivery=payload
 var duration: float=payload.duration
 for t in [0.,.525,2.,duration-.525,duration]:
  farm.delivery.seconds=duration-t
  game.world._update_pickup()
  check(truck.visible==(t!=2.),"visible during departure and return only")
  var centre:=Vector2(truck.position.x,truck.position.z)
  check(field._clear(Layout.PICKUP,at(1.4,0.))==(t>0. and t<duration),"no ghost in empty bay")
  if truck.visible:
   check(not field._clear(centre,centre+Vector2.RIGHT*2.),"moving hull follows rendered truck")
   place(centre)
   field.step(Vector2.ZERO,1./60.)
   check(field._clear(here(),here()) and here().distance_to(centre)<1.32 and field._nearest_interaction().get("kind")!="garage","passerby not trapped and no in-transit garage")
 farm.delivery={}
 game.world._update_pickup()
 check(truck.position.is_equal_approx(parked) and field._nearest_interaction().get("kind")=="garage","park position and E restored")
 verify_motion()
 var decor_before:Array=farm.progress_data.get("decor",[]).duplicate(true)
 farm.progress_data.decor=decor_before.duplicate(true)
 farm.progress_data.decor.append({"key":"crate","id":207,"x":Layout.LEGACY_PICKUP.x,"z":Layout.LEGACY_PICKUP.y,"yaw":0.0})
 press(KEY_F8)
 check(game.desktop_mode and not truck.visible and not net.visible and farm.progress_data.decor.back().id==207,"protected decor in the secondary bay is never overwritten to show a miniature vehicle")
 press(KEY_F8);farm.progress_data.decor=decor_before
 check(not game.desktop_mode and truck.visible and truck.position.is_equal_approx(parked),"return to full estate after secondary bay conflict")
 game.queue_free()
 await process_frame
 await process_frame
 print("PICKUP_CONTACT ",checks-failed,"/",checks)
 quit(int(failed>0))

func verify_motion() -> void:
 var world: Node3D=game.world
 farm.delivery=farm.pickup.manifest(90,{"tomato":2})
 var pending: Dictionary=farm.delivery.duplicate(true)
 var duration: float=pending.duration
 world._update_pickup()
 var previous: Vector3=truck.position
 var worst:=0.
 var samples:=0
 var clear:=true
 var moved:=0
 var visible:=true
 # Start part-way through an economic tick. A mid-frame pause and unrelated
 # farm refresh must not replay the first metres or advance the delivery.
 for frame in int(duration*60):
  world._drive_pickup(1./60.)
  if frame==9:
   var stopped: Vector3=truck.position
   farm.paused=true
   world._update_pickup()
   world._drive_pickup(.32)
   check(truck.position.is_equal_approx(stopped) and pending==farm.delivery,"paused visual time, immutable shipment")
   farm.paused=false
  if frame%30==15:
   farm.delivery.seconds=maxf(0.,farm.delivery.seconds-.5)
   world._update_pickup()
  if truck.visible and visible:
   worst=maxf(worst,absf(truck.position.z-previous.z))
   moved+=int(absf(truck.position.z-previous.z)>.001)
  if visible and not truck.visible:place(Layout.PICKUP)
  if truck.visible:
   field._move_on_foot(Vector2.ZERO,1./60.)
   clear=clear and truck.contact.top_at(here(),field.RADIUS)<=field.position.y+field.SURFACE_SKIN
   samples+=1
  visible=truck.visible
  previous=truck.position
 check(worst<.16 and moved>105,"60Hz in/out legs; largest frame %.3f m"%worst)
 check(clear and samples>100,"vehicle arrival does not trap standing visitor across %d visible frames"%samples)
 farm.delivery={}
 world._update_pickup()
