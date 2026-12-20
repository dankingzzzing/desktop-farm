extends SceneTree

# K21 integration: input is delivered to the shipping scene, never to the
# animal action method. Only test setup/reticle placement is scripted.
var farm: Node
var game: Node3D
var field: Node3D
var camera: Camera3D
var checks:=0
var failures:=0
var shoot:=false

func _initialize() -> void:
 create_timer(100.).timeout.connect(func():quit(90))
 call_deferred("run")

func check(ok: bool, label: String) -> void:
 checks+=1
 if not ok:
  failures+=1
  push_error(label)
 print("K21_ANIMAL ",ok," ",label)

func key(code: Key, echo: bool=false) -> void:
 var ev:=InputEventKey.new()
 ev.keycode=code
 ev.physical_keycode=code
 ev.pressed=true
 ev.echo=echo
 game._input(ev)

func mouse(button: MouseButton, shift: bool=false) -> void:
 var ev:=InputEventMouseButton.new()
 ev.button_index=button
 ev.pressed=true
 ev.shift_pressed=shift
 game._input(ev)

func stand(at: Vector2) -> void:
 field.position=Vector3(at.x,field.floor_height(at),at.y)
 field.velocity=Vector2.ZERO
 field._follow_y=field.position.y
 field.avatar.reset_feet()
 game._update_camera()

func point(at: Vector3, refresh: bool=true) -> void:
 var ray:=camera.global_position.direction_to(at)
 game._camera_yaw=rad_to_deg(atan2(-ray.x,-ray.z))
 field.first_person.pitch=-rad_to_deg(asin(ray.y))
 game._update_camera()
 if refresh:field._update_prompt()

func frame_actor(actor: Node3D, at: Vector2, from: Vector2) -> void:
 actor.position=Vector3(at.x,field.world.animal_floor_height(actor.habitat_key,at.x,at.y,actor.life_scale)+.025,at.y)
 stand(from)
 point(actor.position+Vector3.UP*actor.height*.50)
 check(field._interactable.get("id",-9)==actor.animal_id,"aim actual "+str(actor.data.type))

func tick(frames: int) -> void:
 for i in frames:field.step(Vector2.ZERO,1./60.)

func wait_for_previous_notice() -> void:
 if not shoot:return
 var deadline:=Time.get_ticks_msec()+7400
 while game.hud.toast.is_visible_in_tree() and Time.get_ticks_msec()<deadline:
  await process_frame

func shot(tag: String) -> void:
 if not shoot:return
 for i in 2:await process_frame
 await RenderingServer.frame_post_draw
 var image:=root.get_texture().get_image()
 check(image.get_width()==root.size.x and image.save_jpg(farm.save_dir.path_join("k21_"+tag+".jpg"),.90)==OK,"actual frame "+tag)

func add_actor(kind: String) -> Node3D:
 var row: Dictionary=farm.make_animal(kind)
 farm.animals.append(row)
 farm.changed.emit()
 var actor:=game.residents.get_node("Animal_%d"%row.id) as Node3D
 actor.set_process(false)
 return actor

func settled(actor: Node3D) -> bool:
 var pos:=Vector2(actor.position.x,actor.position.z)
 return (not actor.field_handled and not is_instance_valid(field.held) and field.arcs.is_empty()
  and field.world.animal_bounds(actor.habitat_key,actor.radius).has_point(pos)
  and field.world.animal_point_clear(actor.habitat_key,pos,actor.radius))

func run() -> void:
 farm=root.get_node("Farm")
 if not farm.test_mode or not Array(OS.get_cmdline_user_args()).has("--save-dir="+farm.save_dir) or not DirAccess.get_files_at(farm.save_dir).is_empty() or not DirAccess.get_directories_at(farm.save_dir).is_empty():
  push_error("K21 requires a fresh, explicitly supplied save directory")
  quit(2)
  return
 shoot=OS.get_cmdline_user_args().has("--k21-shots") and DisplayServer.get_name()!="headless"
 print("K21_PID ",OS.get_process_id()," shoot=",shoot)
 game=load("res://scenes/main.tscn").instantiate()
 root.add_child(game)
 current_scene=game
 while not game._world_ready:await process_frame
 game.set_process(false)
 for a in game.residents.get_children():a.set_process(false)
 field=game.field_control
 camera=game.world.camera
 if shoot:
  root.mode=Window.MODE_WINDOWED
  root.size=Vector2i(1920,1080)
  await process_frame
 var chicken:=add_actor("chicken")
 var cow:=add_actor("cow")
 var chick:=add_actor("chick")
 var duck:=add_actor("duck")
 var rabbit:=add_actor("rabbit")
 var poultry:=Vector2(2.64,5.16)
 var approach:=poultry+Vector2(0.,1.19)
 var clean: Dictionary=chicken.data.duplicate(true)
 var wallet: int=farm.coins
 var inventory: Dictionary=farm.inventory.duplicate(true)
 key(KEY_C)
 check(field.first_person.active and camera.current and not field.avatar.visible,"actual eye camera is active")
 frame_actor(chicken,poultry,approach)
 await wait_for_previous_notice()
 await shot("01_aim")
 # Stale ray/prompt must not lift the bird last drawn on the HUD.
 point(chicken.position+Vector3(1.9,1.4,0.),false)
 key(KEY_F)
 mouse(MOUSE_BUTTON_LEFT,true)
 check(field.held==null and field.arcs.is_empty(),"stale prompt cannot redirect F or modified click")
 point(chicken.position+Vector3.UP*chicken.height*.5)
 var before:=chicken.position
 var neutral_eye:=camera.global_transform
 mouse(MOUSE_BUTTON_LEFT,true)
 check(chicken.field_handled and field.arcs.size()==1 and field.first_person.active,"nudge starts once in first person")
 if not chicken.field_handled:
  print("K21_BASELINE_MISSING")
  finish()
  return
 mouse(MOUSE_BUTTON_LEFT,true)
 check(field.arcs.size()==1,"rapid second click cannot hit twice")
 tick(4)
 check(chicken.position.distance_to(before)<.01,"start of foot gesture precedes reaction")
 tick(10)
 var boot:=camera.get_node_or_null("AnimalEyeCostume/SidestepBoot") as Node3D
 check(boot!=null and boot.is_visible_in_tree(),"actual costume boot in the perspective shot")
 await shot("02_foot")
 tick(30)
 check(camera.global_transform.is_equal_approx(neutral_eye),"aim stays stable during the foot gesture")
 print("K21_NUDGE_METRES ",before.distance_to(chicken.position))
 check(settled(chicken) and chicken.position.distance_to(before)>.10,"actual landing is inside species enclosure")
 check(chicken.data==clean and wallet==farm.coins and inventory==farm.inventory,"nudge no gameplay damage or reward")
 frame_actor(chicken,poultry,approach)
 await wait_for_previous_notice()
 key(KEY_F)
 check(field.held==chicken and chicken.field_handled and field.first_person.active and camera.current,"F lifts the looked-at bird without leaving camera")
 if field.held!=chicken:
  finish()
  return
 key(KEY_F,true)
 check(field.held==chicken,"keyboard repeat cannot set the bird down")
 tick(14)
 await shot("03_held")
 var palms:=camera.get_node_or_null("AnimalEyeCostume/SupportLeft") as Node3D
 check(palms!=null and palms.is_visible_in_tree(),"visible supporting glove is attached to the real camera")
 var tracked:=camera.unproject_position(chicken.position+Vector3.UP*chicken.height*.50)
 var view:=camera.get_viewport().get_visible_rect()
 print("K21_PROJ point=",tracked," visible=",view," raw=",root.size," camera space=",camera.to_local(chicken.position+Vector3.UP*chicken.height*.5))
 check(not camera.is_position_behind(chicken.position) and view.has_point(tracked),"actual held animal remains inside perspective frame")
 var id:=chicken.get_instance_id()
 var roll0: float=chicken.visual.rotation.z
 tick(17)
 var roll1: float=chicken.visual.rotation.z
 check(absf(roll1-roll0)>.012,"visible body rolls in a bounded wriggle")
 await shot("04_wriggle")
 tick(96)
 var quiet: float=chicken.visual.rotation.z
 await shot("06_settled_hold")
 # At eye level the existing camera can look ahead while the animal travels
 # in the player's hands. This is an actual camera mouse-motion input.
 var look:=InputEventMouseMotion.new()
 look.screen_relative=Vector2(0,-field.first_person.pitch/.105+48.)
 game._input(look)
 tick(3)
 await shot("07_look_ahead")
 tick(20)
 check(is_equal_approx(quiet,chicken.visual.rotation.z),"body settles without a perpetual struggle")
 check(chicken.get_instance_id()==id and field.held==chicken and chicken.field_handled and field.first_person.active,"hold does not exchange or drop the resident")
 var original_cam:=camera.global_position
 for i in 18:field.step(Vector2(.36,.2),1./60.)
 check(camera.global_position.distance_to(original_cam)>.05 and field.held==chicken and field.first_person.active,"camera walks with the same live animal")
 mouse(MOUSE_BUTTON_RIGHT)
 tick(38)
 check(settled(chicken) and field.first_person.active,"right mouse returns the bird to valid ground")
 point(chicken.position+Vector3.UP*chicken.height*.50)
 await shot("05_after")
 check(chicken.data==clean and wallet==farm.coins and inventory==farm.inventory,"lift/wriggle/set down do not duplicate rewards or mutate the animal record")
 var cattle:=Vector2(-5.1,7.20)
 frame_actor(cow,cattle,cattle+Vector2(0.,1.20))
 key(KEY_F)
 check(field.held==null and not cow.field_handled,"full-size cow cannot be pocketed")
 # Closed cardinal solid side, away from the gate: player on public lane,
 # chicken just inside. Distance alone would suffice; occlusion must win.
 var edge:=Vector2(.97,5.12)
 chicken.position=game.world.ground_position(edge)
 stand(Vector2(.20,edge.y))
 point(chicken.position+Vector3.UP*chicken.height*.50)
 key(KEY_F)
 mouse(MOUSE_BUTTON_LEFT,true)
 check(field.held==null and field.arcs.is_empty(),"closed poultry fence rejects both actions")
 # Remaining allowed species (no mocks). Fixture resets happen only between inputs.
 for entry in [[chick,poultry,approach],[duck,Vector2(-9.56,5.55),Vector2(-9.50,6.62)],[rabbit,Vector2(12.4,-13.75),Vector2(12.4,-12.85)]]:
  var actor: Node3D=entry[0]
  # Move other birds clear of the shared camera ray in this deterministic fixture.
  chicken.position=game.world.ground_position(Vector2(4.7,5.6))
  if actor!=chick:chick.position=game.world.ground_position(Vector2(4.9,4.85))
  if actor!=duck:duck.position=game.world.ground_position(Vector2(5.6,5.36))
  frame_actor(actor,entry[1],entry[2])
  await wait_for_previous_notice()
  key(KEY_F)
  check(field.held==actor,"direct pick-up: "+str(actor.data.type))
  if field.held==actor:
   tick(25)
   var glance:=InputEventMouseMotion.new()
   glance.screen_relative=Vector2(0,-field.first_person.pitch/.105+76.)
   game._input(glance)
   tick(1)
   await shot("held_"+str(actor.data.type))
   key(KEY_F)
   tick(37)
   check(not actor.field_handled and field.held==null and field.first_person.active,"F release: "+str(actor.data.type))
 # A camera exit is an interruption, not a throw or a hidden permanently held pet.
 chick.position=game.world.ground_position(Vector2(4.9,4.85))
 duck.position=game.world.ground_position(Vector2(5.6,5.36))
 for exit_key in [KEY_ESCAPE,KEY_C,KEY_F7]:
  if not field.active:key(KEY_F7)
  if not field.first_person.active:key(KEY_C)
  frame_actor(chicken,poultry,approach)
  key(KEY_F)
  check(field.held==chicken,"interruption setup "+str(exit_key))
  key(exit_key)
  tick(36)
  check(not field.first_person.active and not chicken.field_handled and field.held==null,"restore safely on "+str(exit_key))
 check(chicken.data==clean and wallet==farm.coins and inventory==farm.inventory,"interruptions retain animal/economy")
 # Release works even when Tab has hidden the HUD. Hidden HUD must not start a pickup.
 if not field.active:key(KEY_F7)
 if not field.first_person.active:key(KEY_C)
 frame_actor(chicken,poultry,approach)
 key(KEY_F)
 key(KEY_TAB)
 var hidden: bool=not game.hud.root.visible
 mouse(MOUSE_BUTTON_RIGHT)
 tick(38)
 check(hidden and settled(chicken),"release works with HUD hidden")
 key(KEY_F)
 check(field.held==null,"hidden HUD cannot start pick-up")
 key(KEY_TAB)
 frame_actor(chicken,poultry,approach)
 key(KEY_F)
 game.notification(Node.NOTIFICATION_WM_WINDOW_FOCUS_OUT)
 tick(40)
 check(settled(chicken) and not field.first_person.active,"loss of window focus releases camera and animal")
 # Carrying toward a closed side does not place a bird outside its own pen.
 if not field.active:key(KEY_F7)
 if not field.first_person.active:key(KEY_C)
 frame_actor(chicken,poultry,approach)
 key(KEY_F)
 var kept: bool=chicken.field_handled
 stand(Vector2(.13,5.16))
 point(Vector3(-1.5,.18,5.16),false)
 mouse(MOUSE_BUTTON_RIGHT)
 check(kept and field.held==chicken and chicken.field_handled,"unsafe discharge leaves the same resident in arms")
 key(KEY_ESCAPE)
 tick(38)
 check(settled(chicken),"interrupt returns rejected drop to verified enclosure")
 print("K21_DISCHARGE actual=",chicken.position," area=",field.world.animal_bounds(chicken.habitat_key,chicken.radius))
 # A runtime change to the resident roster cannot redirect the stale hit to
 # a replacement with the same game ID but a different runtime node.
 key(KEY_C)
 frame_actor(chicken,poultry,approach)
 var row: Dictionary=chicken.data.duplicate(true)
 var keep_id: int=chicken.animal_id
 farm.animals.erase(chicken.data)
 farm.changed.emit()
 await process_frame
 farm.animals.append(row)
 farm.changed.emit()
 var replacement:=game.residents.get_node("Animal_%d"%keep_id) as Node3D
 replacement.set_process(false)
 replacement.position=game.world.ground_position(poultry)
 key(KEY_F)
 check(replacement.get_instance_id()!=id and field.held==null,"a replaced resident with the same ID cannot receive stale input")
 finish()

func finish() -> void:
 print("K21_ANIMAL_RESULT ",checks-failures,"/",checks)
 quit(int(failures>0))