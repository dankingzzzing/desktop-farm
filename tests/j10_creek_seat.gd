extends "res://tests/j9_landscape_walk.gd"
## Exact same normal player inputs on both sides. Only initial feet are staged.
## Capture is the live player viewport, no alternate camera or overlay.
var chair:Node3D
var bridge:Node3D
var lens:Camera3D
var logrows:=PackedStringArray(["frame,local_x,local_y,local_z,clearance_above_plank_m,clearance_from_back_front_m,center_ray_hits_bench,eye_x,eye_y,eye_z,yaw,pitch"])
var facets:=PackedVector3Array()
var gaze_hit:bool
var anchor:Vector3
var frames_on:=false
var old_review:=false
func _initialize()->void:
 print("J10_CREEK_CHAIR_PID ",OS.get_process_id())
 create_timer(230.).timeout.connect(func():quit(90))
 call_deferred("run")
func relative_mouse(d:Vector2)->void:
 var ev:=InputEventMouseMotion.new()
 ev.position=root.get_visible_rect().size*.5;ev.screen_relative=d;ev.relative=d
 root.push_input(ev,true)
func real_bench_ray()->bool:
 var eye:=lens.global_position;var ray:=-lens.global_basis.z
 for j in range(0,facets.size(),3):
  var pt:Variant=Geometry3D.ray_intersects_triangle(eye,ray,facets[j],facets[j+1],facets[j+2])
  if pt!=null and eye.distance_to(pt)<1.35:return true
 return false
func bottom_ray(ray:Vector3)->bool:
 # Use nearest actual mesh triangle, not a collider proxy or face-normal guess.
 var eye:=lens.global_position;var d2:=1.60*1.60;var facing:=Vector3.ZERO
 for j in range(0,facets.size(),3):
  var hit:Variant=Geometry3D.ray_intersects_triangle(eye,ray,facets[j],facets[j+1],facets[j+2])
  if hit==null or eye.distance_squared_to(hit)>=d2:continue
  d2=eye.distance_squared_to(hit)
  facing=(facets[j+1]-facets[j]).cross(facets[j+2]-facets[j]).normalized()
  if facing.dot(ray)>0.:facing=-facing
 return facing.y<-.55
func limits()->void:
 var underneath:=0;var total:=0;var wrong_center:=0
 var size:=root.get_visible_rect().size
 var center_yaw:float=game._camera_yaw;var center_pitch:float=field.first_person.pitch
 for yaw:float in [-128.,0.,128.]:
  for pitch:float in [-32.,0.,28.]:
   var dx:=wrapf(center_yaw+yaw-float(game._camera_yaw),-180.,180.)
   relative_mouse(Vector2(-dx,pitch-field.first_person.pitch)/.105);field.step(Vector2.ZERO,1./30.)
   if real_bench_ray():wrong_center+=1
   for y in 7:
    for x in 11:
     if bottom_ray(lens.project_ray_normal(size*Vector2(lerpf(.001,.999,float(x)/10.),lerpf(.001,.999,float(y)/6.)))):underneath+=1
     total+=1
 print("J10_BENCH_FRUSTUM ",underneath," underside rays over ",total," center blocks=",wrong_center," viewport=",size)
 check(underneath==0 and wrong_center==0,"eye never peers under a seat plank at 9 look extremes / 693 perimeter and interior rays")
 relative_mouse(Vector2(-wrapf(center_yaw-float(game._camera_yaw),-180.,180.),center_pitch-field.first_person.pitch)/.105)
func record_step(i:int)->void:
 var eye:Vector3=lens.global_position;var local:=chair.to_local(eye);gaze_hit=real_bench_ray()
 var sp:float=eye.y-chair.to_global(Vector3(0.,.62,0.)).y
 var back:float=(local.z+.205)*chair.global_basis.z.length()
 logrows.append("%d,%.6f,%.6f,%.6f,%.6f,%.6f,%d,%.6f,%.6f,%.6f,%.5f,%.5f"%[i,local.x,local.y,local.z,sp,back,int(gaze_hit),eye.x,eye.y,eye.z,game._camera_yaw,field.first_person.pitch])
 if pictures:
  await RenderingServer.frame_post_draw
  var im:=root.get_texture().get_image()
  if frames_on: im.save_jpg(private_dir.path_join("live-%03d.jpg"%i),.92)
  if i in [14,55,75,108,132,161]:im.save_webp(private_dir.path_join("pose-%03d.webp"%i),false,.97)
func run()->void:
 farm=root.get_node("Farm");flags=Array(OS.get_cmdline_user_args())
 var slot:String=farm.save_dir
 if not farm.test_mode or not flags.has("--save-dir="+slot) or slot==OS.get_user_data_dir() or not DirAccess.get_files_at(slot).is_empty():quit(2);return
 old_review=flags.has("--j9-seat");pictures=flags.has("--shots");frames_on=flags.has("--frames")
 private_dir=OS.get_environment("FARM_QA_IMAGE_DIR")
 if pictures and (DisplayServer.get_name()=="headless" or not DirAccess.dir_exists_absolute(private_dir)):quit(3);return
 root.mode=Window.MODE_WINDOWED;root.size=Vector2i(1280,800)
 preload("res://tests/established_farm.gd").prepare(farm);farm.coins=1000;farm.muted=true
 farm.weather="sun";farm.weather_mode="sun";farm.minute=760.
 for t in [1,2,3,4]:farm.lapidary.workshop_upgrade(t)
 change_scene_to_file("res://scenes/main.tscn");await scene_changed;game=current_scene
 while not game._world_ready:await process_frame
 game.set_process(false);field=game.field_control;hud=game.hud
 if not field.active:key(KEY_F7);await settle(4)
 if not field.first_person.active:key(KEY_C);await settle(6)
 bridge=game.world.creek_crossing;chair=bridge.seat;lens=field.first_person.camera
 check(bridge.owner_clear and chair.is_visible_in_tree(),"creek chair available")
 for m:MeshInstance3D in chair.find_children("*","MeshInstance3D",true,false):
  if not m.mesh:continue
  for p:Vector3 in m.mesh.get_faces():facets.append(m.to_global(p))
 var front:Vector3=chair.to_global(Vector3(.03,0.,1.37))
 stand_at(Vector2(front.x,front.z));await aim_world(chair.to_global(Vector3(.01,.64,.14)))
 anchor=lens.global_position
 var feet:Vector3=field.global_position
 var start_yaw:float=game._camera_yaw;var start_pitch:float=field.first_person.pitch
 var initial_bytes:=save_bytes();var wallet:int=farm.coins
 if not checked(field._interactable.get("id",0)==field.rest.CREEK_SEAT_ID and field.prompt.is_visible_in_tree(),"normal reticle sees the creek bench, not courtyard"):await finish();return
 var settled_direction:=Vector3.ZERO;var had_block:=false;var release_step:=0.;var prior_eye:=anchor
 var max_rise_step:=0.;var clearance:=INF
 for i in 167:
  if i==22:key(KEY_E)
  if i==24:relative_mouse(Vector2(.25,.01)) # realistic small residual device movement
  if i==85:relative_mouse(Vector2(2100.,560.)) # examine free-look at back/down limit
  if i==101:relative_mouse(Vector2(-2100.,-560.))
  if i==126:key(KEY_E)
  field.step(Vector2.ZERO,1./30.)
  var one_step:float=prior_eye.distance_to(lens.global_position)
  if i==126:release_step=one_step
  if i>=126:max_rise_step=maxf(max_rise_step,one_step)
  prior_eye=lens.global_position
  await record_step(i)
  if i==75:
   settled_direction=-lens.global_basis.z;had_block=gaze_hit
   print("J10_CHAIR_REST old=",old_review," world=",lens.global_position," local=",chair.to_local(lens.global_position)," chair=",chair.global_transform," forward=",settled_direction," wood=",gaze_hit," bridge=",bridge.centre," water=",bridge.crest)
   check(field.rest.active(),"E entered rest state")
  if i>=24 and i<=150:clearance=minf(clearance,lens.global_position.y-chair.to_global(Vector3(0.,.62,0.)).y)
  await process_frame
 if pictures:
  var csv:=FileAccess.open(private_dir.path_join("camera-path.csv"),FileAccess.WRITE)
  csv.store_string("\n".join(logrows));csv.close()
 var goal:Vector3=bridge._p(.18,-.12,bridge.crest+.06)
 var axis:=Vector2(settled_direction.x,settled_direction.z).normalized()
 var heading:=Vector2(goal.x-chair.global_position.x,goal.z-chair.global_position.z).normalized()
 print("J10_CHAIR_MEASURE restored=",lens.global_position.distance_to(anchor)," yaw=",angle_difference(deg_to_rad(start_yaw),deg_to_rad(game._camera_yaw))," pitch=",field.first_person.pitch-start_pitch," deck_gap=",clearance," aim_dot=",axis.dot(heading)," wood=",had_block," E_step=",release_step," max_exit_step=",max_rise_step)
 check(not field.rest.active() and lens.global_position.distance_to(anchor)<.002 and absf(angle_difference(deg_to_rad(start_yaw),deg_to_rad(game._camera_yaw)))<.002 and absf(field.first_person.pitch-start_pitch)<.03,"restores standing eye and view")
 check(field.global_position.distance_to(feet)<.004 and initial_bytes==save_bytes() and farm.coins==wallet,"seating changes no standing collision origin, save or wallet")
 if not old_review:
  check(axis.dot(heading)>.975 and not had_block,"residual mouse event cannot trap gaze in real wood")
  check(clearance>.35,"camera remains above actual wood top through settle and exit")
  check(max_rise_step<.16 and release_step<.09,"E exit unfolds without one-frame teleport")
  await aim_world(chair.to_global(Vector3(.01,.64,.14)));key(KEY_E)
  for k in 39:field.step(Vector2.ZERO,1./30.)
  # The acceptance clip keeps its original window; check additional aspect
  # ratios separately in no-window regression to avoid contaminating footage.
  limits()
  if not pictures:
   for ratio:Vector2i in [Vector2i(1600,900),Vector2i(1890,810)]:
    root.size=ratio;await settle(4);limits()
   root.size=Vector2i(1280,800);await settle(3)
  relative_mouse(Vector2(2100.,610.));field.step(Vector2.ZERO,1./30.)
  check(not real_bench_ray(),"intentional extreme downward/back look stays in open arc")
  field.step(Vector2(.55,0.),1./30.)
  for k in 45:field.step(Vector2(.55,0.),1./30.)
  check(not field.rest.active() and field.global_position.distance_to(feet)>.20,"movement exit returns real walking with collisions")
  stand_at(Vector2(front.x,front.z));await aim_world(chair.to_global(Vector3(.01,.64,.14)));key(KEY_E);field.step(Vector2.ZERO,.10);key(KEY_C)
  check(not field.first_person.active and not field.rest.active(),"camera switch safely interrupts settle")
  key(KEY_C);stand_at(Vector2(front.x,front.z));await aim_world(chair.to_global(Vector3(.01,.64,.14)))
  var retry_eye:Vector3=lens.global_position;var retry_yaw:float=game._camera_yaw;var retry_pitch:float=field.first_person.pitch
  key(KEY_E);field.step(Vector2.ZERO,.15);key(KEY_E);field.step(Vector2.ZERO,.06);key(KEY_E)
  for k in 30:field.step(Vector2.ZERO,1./30.)
  check(not field.rest.active() and lens.global_position.distance_to(retry_eye)<.003 and absf(angle_difference(deg_to_rad(retry_yaw),deg_to_rad(game._camera_yaw)))<.002 and absf(field.first_person.pitch-retry_pitch)<.03,"early stand and repeated E resolve original view exactly")
  await aim_world(chair.to_global(Vector3(.01,.64,.14)));key(KEY_E);field.step(Vector2.ZERO,.10);key(KEY_F7);await settle(3)
  check(not field.active and not field.rest.active(),"F7 exits in-flight seating and releases first-person camera")
  key(KEY_F7);key(KEY_C);stand_at(Vector2(front.x,front.z));await aim_world(chair.to_global(Vector3(.01,.64,.14)));key(KEY_E);field.step(Vector2.ZERO,.10);key(KEY_F8);await settle(3)
  check(game.desktop_mode and not field.rest.active() and not chair.is_visible_in_tree(),"F8 yields camera and hides creek seat without a ghost")
  key(KEY_F8);await settle(3)
  check(not game.desktop_mode and bridge.owner_clear and chair.is_visible_in_tree(),"full farm restores actual creek bench")
 print("RESULT J10_CREEK_SEAT ",checks-failures,"/",checks)
 await finish()
