extends SceneTree

# Real session, isolated inventory. Does not interact with the player's save.
var game: Node3D
var farm: Node
var field: Node3D
var fish: Node3D
var avatar: Node3D
var checks:=0
var failures:=0

func _initialize() -> void:
 create_timer(75.).timeout.connect(func():quit(90))
 call_deferred("run")

func check(ok: bool,label: String) -> void:
 checks+=1
 if not ok:
  failures+=1
  push_error(label)

func advance(frames: int) -> void:
 for i in frames:fish._step_line(1./60.)
 fish.update_framing()

func picture(tag: String) -> void:
 if "--k23-reel-stills" not in OS.get_cmdline_user_args() or DisplayServer.get_name()=="headless":return
 await RenderingServer.frame_post_draw
 var image:=root.get_texture().get_image()
 check(image!=null and image.save_jpg(farm.save_dir.path_join(tag+".jpg"),.92)==OK,"capture "+tag)

func run() -> void:
 farm=root.get_node("Farm")
 if not farm.test_mode or not Array(OS.get_cmdline_user_args()).any(func(x):return x.begins_with("--save-dir=")) or not DirAccess.get_files_at(farm.save_dir).is_empty():
  push_error("Pass --test and a fresh --save-dir")
  quit(2)
  return
 print("K23_REEL_PID ",OS.get_process_id())
 game=load("res://scenes/main.tscn").instantiate()
 root.add_child(game)
 current_scene=game
 while not game._world_ready:await process_frame
 game.set_process(false)
 game.set_process_input(false)
 if "--k23-reel-stills" in OS.get_cmdline_user_args() and DisplayServer.get_name()!="headless":
  root.mode=Window.MODE_WINDOWED
  root.size=Vector2i(1440,900)
  for frame in 4:await process_frame
 game.hud._process(7.)
 game.hud._fit_layout()
 field=game.field_control
 fish=game.fishing
 avatar=field.avatar
 var shore: Dictionary=fish.spots[0]
 field.position=shore.stand
 field.velocity=Vector2.ZERO
 avatar.reset_feet()
 field.step(Vector2.ZERO,.02)
 game.hud.field_toggle.item_selected.emit(game.PlayView.FIRST)
 for style in ["reed","willow","deep"]:
  fish.Gear.data().rods[style]=true
  check(fish.Gear.equip_rod(style),"equip "+style)
  fish.rng.seed=105147
  fish.start(shore)
  check(fish.stage==fish.Stage.PREP and fish.first_person,"genuine first-person session")
  fish.begin_charge()
  fish.cast_power=fish.target_power()
  fish.release_cast()
  advance(66)
  check(fish.stage==fish.Stage.WAIT and is_zero_approx(avatar.reel_crank.rotation.x),"waiting does not reel")
  check(avatar.rod_reel.visible==(style!="reed"),"only equipped reel visible")
  fish.elapsed=fish.wait_time-.01
  advance(1)
  check(fish.stage==fish.Stage.BITE and is_zero_approx(avatar.reel_crank.rotation.x),"bite alone does not reel")
  fish.handle_mouse(true)
  advance(12)
  check(fish.stage==fish.Stage.FIGHT and fish.holding,"real hooked fight")
  var full_length:=Vector2(avatar._rod_length,.10).length()
  var measured:=0.
  for piece in avatar.rod_pieces:measured+=piece.mesh.height
  check(absf(measured-full_length)<.001,style+" loaded rod does not stretch")
  var straight_tip: Vector3=avatar.rod_tip.position
  var old_load: float=avatar.rod_load
  avatar._bend_rod(1.)
  check(avatar.rod_tip.position.y<straight_tip.y and avatar.rod_tip.position.z<straight_tip.z,style+" tension bends tip toward water")
  avatar._bend_rod(old_load)
  var side: float=avatar.rod_side_load
  var speed: float=fish._rod_velocity
  var right: Vector3=game.world.camera.global_basis.x
  for sign_x in [-1.,1.]:
   avatar.rod_side_load=0.
   avatar._bend_rod(old_load)
   var centered: Vector3=avatar.rod_tip.global_position
   fish._load_rod(.1,old_load,sign_x)
   avatar._bend_rod(old_load)
   var shift: Vector3=avatar.rod_tip.global_position-centered
   check(shift.dot(right)*sign_x>0.,style+" tip follows screen-space pull")
  avatar.rod_side_load=side
  avatar.rod_load=old_load
  fish._rod_velocity=speed
  avatar._bend_rod(old_load)
  var from: Vector3=avatar.rod.to_local(avatar.hands[0].global_position)
  if style in ["reed","willow"]:await picture(style+"_early")
  var angle: float=avatar._retrieve_angle
  advance(14)
  if style in ["reed","willow"]:await picture(style+"_late")
  var to: Vector3=avatar.rod.to_local(avatar.hands[0].global_position)
  var camera: Camera3D=game.world.camera
  var lens:=camera.get_viewport().get_visible_rect()
  var wrist: Vector3=avatar.hands[0].global_position
  var px:=camera.unproject_position(wrist)
  print("K23_POSE ",style," arc=",angle,"->",avatar._retrieve_angle," travel_mm=",roundi(1000.*from.distance_to(to))," hand_xy=",px/lens.size)
  check(absf(avatar._retrieve_angle-angle)>.44,"input advances retrieve")
  check(from.distance_to(to)>.024,"support hand moves in rod coordinates")
  check(not camera.is_position_behind(wrist) and lens.has_point(px),"active support hand in shot")
  check(fish.framing._arms.gloves[0].global_position.distance_to(wrist)<.001,"actual visible glove follows active support wrist")
  if style!="reed":check(wrist.distance_to(avatar.reel_knob.global_position)<.001,"glove on physical crank knob")
  else:check(absf(to.x)<.001 and absf(to.z-avatar.rod_grip.position.z)>.035,"reed hand braces along grip")
  fish.handle_mouse(false)
  angle=avatar._retrieve_angle
  advance(7)
  check(is_equal_approx(angle,avatar._retrieve_angle),"released input stops at current angle")
  fish.handle_mouse(true)
  fish.pay_out()
  advance(8)
  check(is_equal_approx(angle,avatar._retrieve_angle),"accepted line release interrupts winding")
  advance(10)
  check(not is_equal_approx(angle,avatar._retrieve_angle),"remaining cooldown does not freeze hand")
  fish.pull_direction=Vector2.ZERO
  fish._pump_cd=0.
  fish._pump_ready_time=.80
  fish.pump_rod()
  angle=avatar._retrieve_angle
  advance(3)
  check(fish.pump_feedback>0. and is_equal_approx(angle,avatar._retrieve_angle),"accepted lift braces instead of continuing to crank")
  fish.stop()
  check(fish.stage==fish.Stage.IDLE and not avatar.rod.visible,"quit hides rod")
 # Let the renderer finish the stop/hide frame before freeing the lit
 # world. Freeing it while its previous visibility list is live can race
 # Vulkan instance/light unpairing during this accelerated test.
 if DisplayServer.get_name()!="headless":
  for frame in 3:await RenderingServer.frame_post_draw
 game.queue_free()
 for i in 4:await process_frame
 print("K23_REEL ",checks-failures,"/",checks)
 quit(0 if failures==0 else 1)
