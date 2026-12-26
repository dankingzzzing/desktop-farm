extends SceneTree

# --script res://tests/first_person_water.gd -- --test --save-dir=<empty> [--water-stills]
var game: Node3D
var farm: Node
var field: Node3D
var harbor: Node3D
var camera: Camera3D
var rod: Node3D
var checks:=0
var failures:=0

func _initialize() -> void:
 create_timer(80.).timeout.connect(func():quit(90))
 call_deferred("run")

func check(ok: bool,label: String) -> void:
 checks+=1
 if not ok:
  failures+=1
  push_error(label)

func key(code: Key,down: bool=true) -> void:
 var event:=InputEventKey.new()
 event.keycode=code
 event.pressed=down
 game._input(event)

func aim(target: Vector3) -> void:
 var ray:=camera.global_position.direction_to(target)
 game._camera_yaw=rad_to_deg(atan2(-ray.x,-ray.z))
 field.first_person.pitch=-rad_to_deg(asin(ray.y))
 game._update_camera()
 field._update_prompt()

func stand(place: Vector3) -> void:
 field.position=place
 field.velocity=Vector2.ZERO
 field.avatar.reset_feet()
 field.step(Vector2.ZERO,.02)

func picture(tag: String) -> void:
 rod.update_framing()
 if DisplayServer.get_name()=="headless":return
 for i in 3:await process_frame
 var area:=Rect2(Vector2.ZERO,rod.ui.size)
 if rod.stage==rod.Stage.PREP:
  check(area.encloses(rod.ui.tackle.get_rect()),tag+" tackle fits")
  check(not rod.ui.lens_status.get_global_rect().intersects(rod.ui.tackle_title.get_global_rect()),"inherited lens label has its own space")
 if not "--water-stills" in OS.get_cmdline_user_args():return
 await RenderingServer.frame_post_draw
 check(root.get_texture().get_image().save_png(farm.save_dir.path_join(tag+".png"))==OK,"capture "+tag)

func in_frame(point: Vector3,tag: String) -> void:
 check(not camera.is_position_behind(point),tag+" forward")
 var screen: Vector2=rod.ui.get_global_transform_with_canvas().affine_inverse()*camera.unproject_position(point)
 check(Rect2(Vector2.ZERO,rod.ui.size).has_point(screen),tag+" on screen "+str(screen))
 if rod.ui.tackle.visible:check(not rod.ui.tackle.get_rect().has_point(screen),tag+" clear of tackle")
 if rod.ui.banner.visible:check(not rod.ui.banner.get_rect().has_point(screen),tag+" clear of notice")
 if rod.stage==rod.Stage.FIGHT:check(not rod.ui.fight_bounds().has_point(screen),tag+" clear of tension meter")

func session(tag: String) -> void:
 check(rod.stage==rod.Stage.PREP and rod.first_person and field.first_person.active,tag+" inherited eye lens")
 if rod.stage!=rod.Stage.PREP:return
 check(Input.mouse_mode!=Input.MOUSE_MODE_CAPTURED,tag+" pointer for tackle")
 field.step(Vector2.ZERO,.015)
 await picture(tag+"_prep")
 in_frame(rod.aim_ring.global_position,tag+" aim")
 var snapshot: Dictionary=rod.spot.duplicate(true)
 var lens_pose:=camera.global_transform
 var lens_fov:=camera.fov
 key(KEY_C)
 check(rod.first_person and not rod.framing._hidden_parts.is_empty() and camera.global_transform==lens_pose and camera.fov==lens_fov,tag+" C cannot switch rod lens")
 check(rod.spot==snapshot and game.hud.field_toggle.disabled and rod.ui.lens_status is Label,tag+" same spot and one disabled dedicated selector")
 if tag=="lake":
  for point in rod.cast_points:
   if point.zone!="shore":continue
   rod.select_point(point)
   await picture("boat_side")
   in_frame(rod.aim_ring.global_position,"boat-side aim")
   check(absf(harbor.boat.to_local(rod.aim_ring.global_position).x)>1.7,"short cast clears bow")
   rod.select_point(snapshot)
   break
  key(KEY_E)
  key(KEY_E,false)
  check(rod.stage==rod.Stage.PREP and "船头" in rod.ui.fishing_forecast.text,"do not cast into the hull")
 key(KEY_E)
 rod.cast_power=rod.target_power()
 key(KEY_E,false)
 check(rod.stage==rod.Stage.CAST and rod.cast_accuracy>.99,tag+" accurate cast")
 if rod.stage!=rod.Stage.CAST:return
 for i in 80:rod._step_line(1./60.)
 rod.update_framing()
 check(rod.stage==rod.Stage.WAIT and field.avatar.rod.is_visible_in_tree(),tag+" rod remains visible")
 await picture(tag+"_wait")
 in_frame(rod.bobber.global_position,tag+" bobber")
 in_frame(field.avatar.rod_tip.global_position,tag+" rod tip")
 rod.elapsed=rod.wait_time-.01
 rod._step_line(.02)
 rod._step_line(.12)
 rod.update_framing()
 check(rod.stage==rod.Stage.BITE,tag+" bite")
 in_frame(rod.bobber.global_position+Vector3.UP*.47,tag+" signal")
 await picture(tag+"_bite")
 var click:=InputEventMouseButton.new()
 click.button_index=MOUSE_BUTTON_LEFT
 click.pressed=true
 game._input(click)
 rod._step_line(.05)
 check(rod.stage==rod.Stage.FIGHT,tag+" left click hooks the fish")
 await picture(tag+"_fight")
 in_frame(rod.bobber.global_position,tag+" catch")
 key(KEY_C)
 key(KEY_C)
 check(rod.stage==rod.Stage.FIGHT and rod.first_person and rod.holding,tag+" ignored C retains tension input")
 rod.holding=false
 rod.fish_energy=.10
 rod.progress=.9999
 rod.tension=rod.target
 rod._step_line(.01)
 for i in 70:rod._step_line(1./60.)
 check(rod.stage==rod.Stage.RESULT,tag+" landed")
 key(KEY_F8)
 check(not game.desktop_mode and rod.stage==rod.Stage.RESULT and not rod.catch_data.has("xp"),"F8 cannot decide an unsettled catch")
 check(rod.decide(false),"release fish")
 rod.recast()
 check(rod.first_person and rod.stage==rod.Stage.PREP,"recast keeps view")
 key(KEY_ESCAPE)
 check(not rod.first_person and field.first_person.active and rod.framing._hidden_parts.is_empty() and rod.stage==rod.Stage.IDLE and not game.hud.field_toggle.disabled,"Esc restores selected first-person lens safely")

func run() -> void:
 farm=root.get_node("Farm")
 var args:=Array(OS.get_cmdline_user_args())
 if not farm.test_mode or not args.any(func(x):return x.begins_with("--save-dir=")) or FileAccess.file_exists(farm.save_dir.path_join("farm.json")) or FileAccess.file_exists(farm.save_dir.path_join("farm.backup.json")):
  push_error("Use --test and an empty --save-dir.")
  quit(2)
  return
 print("WATER_PID ",OS.get_process_id())
 game=load("res://scenes/main.tscn").instantiate()
 root.add_child(game)
 current_scene=game
 while not game._world_ready:await process_frame
 game.set_process(false)
 game.set_process_input(false)
 if DisplayServer.get_name()!="headless":
  root.mode=Window.MODE_WINDOWED
  root.size=Vector2i(900,600) if "--compact-water" in args else Vector2i(1440,900)
 for i in 4:await process_frame
 game.hud._fit_layout()
 field=game.field_control
 harbor=game.world.lake_harbor
 camera=game.world.camera
 rod=game.fishing
 rod.simple_mode=false # This regression exercises the optional precision controls.
 rod.rng.seed=43871
 game._update_camera()
 var near:=camera.near
 var fov:=camera.fov
 stand(harbor.board_point())
 game.hud.field_toggle.item_selected.emit(game.PlayView.FIRST)
 aim(harbor.boat.global_position+Vector3.UP*.23)
 check(field._interactable.get("kind")=="boat","target boat seat from pier")
 key(KEY_E)
 check(field.first_person.active and harbor.field==field,"board without leaving first-person")
 if harbor.field!=field:
  quit(3)
  return
 check("划船" in game.hud.control_hint.text,"boat controls replace walking hint")
 key(KEY_R)
 check(field.first_person.active and harbor.field==field and not field.riding.busy(),"ignore riding shortcut at sea")
 var yaw:=camera.global_basis
 var seat_y:=camera.global_position.y
 for i in 93:field.step(Vector2(0.,1.),1./60.)
 check(camera.global_basis.is_equal_approx(yaw) and is_equal_approx(camera.global_position.y,seat_y),"steady horizon through rowing")
 check(harbor.row_arms.gloves.size()==2,"two mittens on the oars")
 for i in harbor.row_arms.gloves.size():
  check(harbor.row_arms.gloves[i].is_visible_in_tree() and harbor.row_arms.gloves[i].global_position.is_equal_approx(harbor.grips[i].global_position),"hands on moving oars")
 game.hud._process(7.) # let the new-farm introduction expire before framing the oars
 await picture("rowing")
 for i in 68:field.step(Vector2.ZERO,1./60.)
 check(field._interactable.get("kind")=="boat_fish","entered lake")
 key(KEY_E)
 check(harbor.row_arms.gloves.all(func(g):return not g.visible),"stow hands while fishing")
 await session("lake")
 check(harbor.row_arms.gloves.size()==2 and harbor.row_arms.gloves.all(func(g):return g.is_visible_in_tree()),"stowed oar hands return after closing tackle")
 key(KEY_F)
 for i in 800:
  if harbor.field!=field:break
  field.step(Vector2.ZERO,1./60.)
 check(harbor.field==null and field.first_person.active and field.first_person._reticle.visible,"F returns to pier with land lens")
 check("漫步" in game.hud.control_hint.text,"walking hint after landing")
 var shore: Dictionary=rod.spots[0]
 stand(shore.stand)
 aim(shore.water)
 key(KEY_E)
 await session("creek")
 game.hud.field_toggle.item_selected.emit(game.PlayView.THIRD)
 check(near==camera.near and fov==camera.fov and field.avatar.visible,"normal camera after fishing")
 key(KEY_TAB)
 check(not game.hud.root.visible,"quiet HUD")
 key(KEY_E)
 check(rod.stage==rod.Stage.PREP and rod.ui.tackle.is_visible_in_tree(),"fishing restores its UI even from Tab")
 key(KEY_ESCAPE)
 game.queue_free()
 for i in 4:await process_frame
 print("WATER_VIEW ",checks-failures,"/",checks)
 quit(0 if failures==0 else 1)
