extends SceneTree

# -- --test --save-dir=<empty> [--cast-wake-shots]; never reads the user's slot.
var farm: Node
var game: Node3D
var rod: Node3D
var passed:=0
var total:=0

func _initialize() -> void:
 call_deferred("run")

func check(ok: bool,what: String) -> void:
 total+=1
 if ok:passed+=1
 else:push_error("CAST_WAKE: "+what)

func capture(tag: String) -> void:
 if "--cast-wake-shots" not in OS.get_cmdline_user_args():return
 assert(DisplayServer.get_name()!="headless")
 rod.update_framing()
 for frame in 3:await process_frame
 await RenderingServer.frame_post_draw
 var image:=root.get_texture().get_image()
 check(image and image.save_png(farm.save_dir.path_join(tag+".png"))==OK,tag)

func run() -> void:
 farm=root.get_node("Farm")
 if not farm.test_mode or not Array(OS.get_cmdline_user_args()).any(func(a):return a.begins_with("--save-dir=")) or not DirAccess.get_files_at(farm.save_dir).is_empty():
  push_error("Pass --test --save-dir=<empty>.")
  quit(2)
  return
 game=load("res://scenes/main.tscn").instantiate();root.add_child(game);current_scene=game
 while not game._world_ready:await process_frame
 game.set_process(false)
 rod=game.fishing
 var shore: Dictionary=rod.spots[0]
 var field: Node3D=game.field_control
 field.position=shore.stand
 field.avatar.reset_feet()
 for method in ["float","bottom","lure"]:
  rod.rng.seed=339113
  rod.start(shore)
  rod.toggle_view()
  rod.select_method(method)
  check(rod.stage==rod.Stage.PREP and not rod.cast_wake.visible and rod.first_person,"real prep in eye view")
  rod.begin_charge()
  rod.cast_power=rod.target_power()
  rod.release_cast()
  check(rod.stage==rod.Stage.CAST,"cast")
  for frame in 55:rod._step_line(1./60.)
  check(rod.stage==rod.Stage.CAST and not rod.cast_wake.visible,"no airborne ripple")
  for frame in 8:rod._step_line(1./60.)
  var at: Vector3=rod.cast_wake.position
  check(rod.stage==rod.Stage.WAIT and rod.cast_wake.visible and rod.cast_wake.age<.04,"real water contact")
  check(Vector2(at.x,at.z).distance_to(Vector2(rod.cast_origin.x,rod.cast_origin.z))<.0001,"actual landing not aim or bait")
  check(is_equal_approx(at.y,rod._water_height(shore.kind,Vector2(at.x,at.z))-.006),"local water height")
  var radius: float=rod.cast_wake.surface_radius
  check(radius>0. and radius<=rod.cast_wake.MAX_RADIUS,"bounded reach")
  for radial in 12:
   var edge:=Vector2(at.x,at.z)+Vector2.from_angle(TAU*float(radial)/12.)*radius
   check(rod._shore(shore.kind,edge)<0.,"ring footprint inside water")
  var state: int=rod.rng.state
  for frame in 21:rod._step_line(1./60.)
  check(rod.cast_wake.visible and rod.cast_wake.position==at and not rod.ripple.visible,"crest anchored; no moving target halo")
  check(rod.bobber.position.distance_to(at)>.016,"tackle moves but drawn contact does not")
  var age: float=rod.cast_wake.age
  farm.paused=true
  rod.step(.8)
  farm.paused=false
  check(age==rod.cast_wake.age,"pause freezes response")
  if method=="float":await capture("01-cast-contact")
  for frame in 48:rod._step_line(1./60.)
  check(rod.stage==rod.Stage.WAIT and not rod.cast_wake.visible and not rod.ripple.visible,"single pass settles")
  check(rod.rng.state==state and rod.bobber.visible,"no wake RNG or hidden bait")
  if method=="float":await capture("02-quiet-float")
  rod.nudge_bait()
  rod._step_line(.01)
  check(not rod.cast_wake.visible and (rod.ripple.visible==(method!="bottom")),"only real nudge can disturb the rig")
  rod.elapsed=rod.wait_time-.01
  rod._step_line(.011);rod._step_line(.01)
  check(rod.stage==rod.Stage.BITE and not rod.cast_wake.visible and rod.ripple.visible,"actual bite still distinct")
  rod.stop()
  check(not rod.cast_wake.visible and not rod.ripple.visible and rod.stage==rod.Stage.IDLE,"cleanup")
 game.queue_free()
 await process_frame
 await process_frame
 print("K23_CAST_WAKE ",passed,"/",total," PID ",OS.get_process_id())
 quit(int(passed!=total))
