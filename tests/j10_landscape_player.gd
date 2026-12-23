extends "res://tests/j9_landscape_views.gd"
## Reproducible normal HUD / first-person evidence. The first feet and aim are
## staged once per take, then actual physical W and pointer events drive each
## frame. No camera teleport, animation, detached lens or diagnostic overlay
## during the continuous walk. Each take is a separately identified movie.
func _initialize()->void:
 print("J10_LAND_ROUTE_PID ",OS.get_process_id())
 create_timer(155.).timeout.connect(func():quit(90))
 call_deferred("run")
func press_walk(down:bool)->void:
 var ev:=InputEventKey.new();ev.keycode=KEY_W;ev.physical_keycode=KEY_W;ev.pressed=down
 Input.parse_input_event(ev);Input.flush_buffered_events()
func look_delta(dx:float,dy:float)->void:
 var ev:=InputEventMouseMotion.new();ev.relative=Vector2(dx,dy);ev.screen_relative=ev.relative
 ev.position=root.get_visible_rect().size*.5;root.push_input(ev,true)
func at_feet(p:Vector2,look:Vector2,angle:float)->void:
 field.position=Vector3(p.x,field.floor_height(p),p.y);field.airborne=false;field.velocity=Vector2.ZERO
 field.avatar.reset_feet()
 game._camera_yaw=rad_to_deg(atan2(-look.x,-look.y));field.first_person.pitch=angle
 field.first_person.sync_camera()
func snap_live(label:String)->void:
 if DisplayServer.get_name()!="headless":await still(label)
 print("J10_LAND_MARK ",Engine.get_process_frames()," ",label," eye=",game.world.camera.global_position," fov=",game.world.camera.fov," yaw=",game._camera_yaw," pitch=",field.first_person.pitch)
func run()->void:
 farm=root.get_node("Farm");flags=Array(OS.get_cmdline_user_args())
 var slot:String=farm.save_dir;private_dir=OS.get_environment("FARM_QA_IMAGE_DIR")
 if not farm.test_mode or not flags.has("--save-dir="+slot) or slot==OS.get_user_data_dir() or not DirAccess.get_files_at(slot).is_empty():quit(2);return
 if DisplayServer.get_name()!="headless" and not DirAccess.dir_exists_absolute(private_dir):quit(2);return
 root.mode=Window.MODE_WINDOWED;root.size=Vector2i(1280,800)
 preload("res://tests/established_farm.gd").prepare(farm)
 farm.coins=1000;farm.muted=true;farm.weather="sun";farm.weather_mode="sun";farm.minute=760.
 for i in [1,2,3,4]:check(farm.lapidary.workshop_upgrade(i),"existing workshop level reached")
 change_scene_to_file("res://scenes/main.tscn");await scene_changed
 game=current_scene
 while not game._world_ready:await process_frame
 game.set_process(false);field=game.field_control;hud=game.hud
 if not field.active:key(KEY_F7);await settle(4)
 if not field.first_person.active:key(KEY_C);await settle(8)
 if not checked(field.first_person.active and field.active and hud.visible and not game.desktop_mode,"normal playable camera and ordinary HUD"):await finish();return
 var b:Node3D=game.world.creek_crossing
 await walk_take(flags.has("--landscape-road"))
 if flags.has("--j10-both"):await walk_take(not flags.has("--landscape-road"))
 if DisplayServer.get_name()!="headless" and flags.has("--j10-fixed"):
  # After TAKE_OUT only; these comparison tableaux never enter the route film.
  await station("03-entrance",Vector2(7.58,27.2),Vector3(6.,1.50,14.2))
  await station("05-workshop",Vector2(7.48,21.3),Vector3(3.7,1.75,13.7))
  await station("07-stream-crossing",b.centre+b.axis*2.75+b.along*2.85,b._p(0.,0.,b.crest-.04))
  # Match the existing J10 chair's first normal seated pose, not an orbit lens.
  var chair:Node3D=b.seat
  var front:Vector3=chair.to_global(Vector3(.03,0.,1.37))
  at_feet(Vector2(front.x,front.z),b.axis,12.)
  await aim_world(chair.to_global(Vector3(.01,.64,.14)))
  if checked(field._interactable.get("id",0)==field.rest.CREEK_SEAT_ID,"creek seat acquired by ordinary reticle"):
   key(KEY_E)
   for i in 34:
    if i==2:look_delta(.25,.01)
    field.step(Vector2.ZERO,1./30.)
    await process_frame
   check(field.rest.active() and root.get_camera_3d()==game.world.camera,"stable real E seating, not a posed camera")
   await snap_live("08-creek-seated")
   key(KEY_E)
   for i in 36:field.step(Vector2.ZERO,1./30.)
 print("RESULT J10_LAND_ROUTE ",checks-failures,"/",checks)
 await finish()


func walk_take(road:bool)->void:
 var b:Node3D=game.world.creek_crossing;var g:Node3D=game.world.service_roads.orchard
 var label:="road" if road else "creek"
 var heading:=Vector2(0.,-1.) if road else Vector2(b.axis)
 var start:Vector2=Vector2(7.55,26.30) if road else Vector2(b.centre)-heading*(b.REACH+.28)
 var target:Vector2=start+heading*(5.85 if road else 5.08)
 var wallet:int=farm.coins
 check(b.owner_clear and g.open,"public landscape available without changing player layout")
 at_feet(start,heading,9. if road else 12.)
 await settle(6)
 var maximum_jump:=0.;var wet:=false;var last:Vector3=field.position
 var began:=false;var ended:=false
 print("J10_LAND_TAKE_IN ",Engine.get_process_frames()," type=",label)
 await snap_live(label+"-01-approach")
 for i in 166:
  if i==20:press_walk(true);began=true
  if began and not ended and Vector2(field.position.x,field.position.z).distance_to(start)>=target.distance_to(start)-.10:
   press_walk(false);ended=true
  # Read exactly the WASD input mapping used by main. The private graphics
  # desktop is never focused, so feed the sampled axis into production step.
  field.step(game._wasd(),1./30.)
  maximum_jump=maxf(maximum_jump,last.distance_to(field.position));last=field.position
  wet=wet or field.shore.wet()
  if i==55:await snap_live(label+"-02-mid")
  if ended and i>105 and i<130:look_delta(-.40 if road else .85,-.14)
  await process_frame
 press_walk(false);await snap_live(label+"-03-view")
 print("J10_LAND_TAKE_OUT ",Engine.get_process_frames()," type=",label)
 var finish_xz:=Vector2(field.position.x,field.position.z)
 check(began and ended and finish_xz.distance_to(target)<.40,"physical W traverses full production route")
 check(maximum_jump<.19 and not wet,"grounded journey without camera/feet jump or underwater transition")
 check(root.get_camera_3d()==game.world.camera and field.first_person.active and hud.visible,"player camera and ordinary HUD still active")
 check(farm.coins==wallet and farm.save_game() and farm.load_game(false,false) and wallet==farm.coins,"unchanged wallet and round-trip on isolated slot")
 print("J10_LAND_ROUTE ",label," start=",start," target=",target," end=",finish_xz," max_step=",maximum_jump," dry=",not wet)
