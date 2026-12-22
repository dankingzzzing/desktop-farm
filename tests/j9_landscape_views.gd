extends "res://tests/j8_global_camera_review.gd"
## Identical 6 cameras and first-person eye offsets on J8 and J9; no user save, weather or HUD edits persisted.
func station(label:String, at:Vector2, target:Vector3)->void:
 field.global_position=game.world.walk_position(at)
 var eye:Vector3=field.global_position+Vector3.UP*field.first_person.EYE_HEIGHT
 var wanted:=eye.direction_to(target)
 game._camera_yaw=rad_to_deg(atan2(-wanted.x,-wanted.z))
 field.first_person.pitch=-rad_to_deg(asin(wanted.y))
 field.first_person.sync_camera()
 await settle(12)
 check(root.get_camera_3d()==game.world.camera and eye.distance_to(game.world.camera.global_position)<.035,label+" actual 1.12m player eye")
 await still(label)
 print("J9_STATION ",label," feet=",field.global_position," eye=",game.world.camera.global_position," fov=",game.world.camera.fov)
func run()->void:
 farm=root.get_node("Farm")
 var slot:String=farm.save_dir
 private_dir=OS.get_environment("FARM_QA_IMAGE_DIR")
 if not farm.test_mode or not Array(OS.get_cmdline_user_args()).has("--save-dir="+slot) or slot==OS.get_user_data_dir() or not DirAccess.get_files_at(slot).is_empty() or not DirAccess.dir_exists_absolute(private_dir) or DisplayServer.get_name()=="headless":quit(2);return
 root.mode=Window.MODE_WINDOWED;root.size=Vector2i(1280,800)
 preload("res://tests/established_farm.gd").prepare(farm)
 farm.coins=1000;farm.muted=true;farm.weather="sun";farm.weather_mode="sun";farm.minute=760.
 for t in [1,2,3,4]:
  if not checked(farm.lapidary.workshop_upgrade(t),"actual tier "+str(t+1)):quit(4);return
 change_scene_to_file("res://scenes/main.tscn");await scene_changed
 game=current_scene
 while not game._world_ready:await process_frame
 game.set_process(false);field=game.field_control;hud=game.hud
 await settle(24)
 var orig:=root.get_camera_3d();var survey:=Camera3D.new()
 survey.cull_mask=orig.cull_mask;survey.far=300.;survey.near=.05;game.add_child(survey)
 hud.hide()
 await overhead(survey,Vector2(-6.,-11.3),155.,"01-top")
 survey.projection=Camera3D.PROJECTION_PERSPECTIVE;survey.fov=51.
 survey.position=Vector3(34.,37.,37.);survey.look_at(Vector3(7.,0.,11.));survey.make_current()
 await settle(20);await still("02-oblique45");await perf("02-oblique45")
 orig.make_current();survey.queue_free();hud.show();await settle(4)
 if not field.active:key(KEY_F7);await settle(4)
 if not field.first_person.active:key(KEY_C);await settle(10)
 if not checked(field.first_person.active,"real F7/C first-person camera"):quit(4);return
 await station("03-entrance",Vector2(7.58,27.2),Vector3(6.,1.50,14.2))
 await station("04-home",Vector2(-.45,-1.65),Vector3(2.1,1.70,-9.3))
 await station("05-workshop",Vector2(7.48,21.3),Vector3(3.7,1.75,13.7))
 await station("06-field",Vector2(16.7,6.95),Vector3(12.8,.9,-.2))
 if Array(OS.get_cmdline_user_args()).has("--j9-nodes"):
  var bridge:Node3D=game.world.get("creek_crossing")
  var garden:Node3D=game.world.service_roads.get("orchard")
  if not checked(is_instance_valid(bridge) and bridge.owner_clear and is_instance_valid(garden) and garden.open,"both destinations are physically present"):quit(5);return
  var left:Vector2=bridge.centre-bridge.axis*(bridge.REACH+.35)
  field.position=Vector3(left.x,field.floor_height(left),left.y);field.airborne=false;field.velocity=Vector2.ZERO;field.avatar.reset_feet();field.first_person.sync_camera()
  if not await path_walk([bridge.centre,bridge.centre+bridge.axis*(bridge.REACH+.35)]):quit(5);return
  await station("07-stream-crossing",bridge.centre+bridge.axis*2.75+bridge.along*2.85,bridge._p(0.,0.,bridge.crest-.04))
  var chair:Node3D=garden.seat
  var p:Vector3=chair.to_global(Vector3(0.,0.,1.15))
  field.position=Vector3(p.x,field.floor_height(Vector2(p.x,p.z)),p.z);field.airborne=false;field.velocity=Vector2.ZERO;field.avatar.reset_feet();field.first_person.sync_camera()
  await aim_world(chair.to_global(Vector3(0.,.60,.12)))
  if not checked(field._interactable.get("id",0)==field.rest.COURT_SEAT_ID,"actual chair focus from standing eye"):quit(5);return
  await still("08-orchard-bench")
  key(KEY_E);await settle(3)
  for i in 36:field.step(Vector2.ZERO,1./60.)
  if not checked(field.rest.active(),"actual E takes the orchard seat looking back to the work street"):quit(5);return
  await settle(16);await still("09-seated-view")
  field.rest.stop()
 print("RESULT J9_LANDSCAPE_VIEWS ",checks-failures,"/",checks)
 game.queue_free();await process_frame;await process_frame;quit(int(failures>0))
