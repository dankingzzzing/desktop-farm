extends SceneTree

# Real fishing routing in an isolated empty save; fixed adversarial test inputs
# below exercise blocked motions even when that direction did not occur by chance.
var farm: Node
var game: Node3D
var rod: Node3D
var passed:=0
var total:=0
var pointer:=Vector2.ZERO
var physical_left_down:=false

func _initialize() -> void:
 create_timer(90.).timeout.connect(func():quit(90))
 call_deferred("run")

func check(ok: bool,what: String) -> void:
 total+=1
 if ok:passed+=1
 else:push_error("K23 BRACE "+what)

func key(code: Key,down: bool=true) -> void:
 var e:=InputEventKey.new()
 e.keycode=code;e.pressed=down;game._input(e)

func move_pointer(by: Vector2) -> void:
 var e:=InputEventMouseMotion.new()
 var transform: Transform2D=rod.ui.get_global_transform_with_canvas()
 var previous:=transform*pointer
 pointer+=by;e.position=transform*pointer;e.relative=e.position-previous;e.button_mask=MOUSE_BUTTON_MASK_LEFT if physical_left_down else 0;game._input(e)

func reel(down: bool) -> void:
 physical_left_down=down
 var e:=InputEventMouseButton.new()
 e.position=rod.ui.get_global_transform_with_canvas()*pointer
 e.button_index=MOUSE_BUTTON_LEFT;e.pressed=down;game._input(e)

func run() -> void:
 farm=root.get_node("Farm")
 if not farm.test_mode or not Array(OS.get_cmdline_user_args()).any(func(x):return x.begins_with("--save-dir=")) or FileAccess.file_exists(farm.save_dir.path_join("farm.json")) or FileAccess.file_exists(farm.save_dir.path_join("farm.backup.json")):
  push_error("Requires --test and new empty --save-dir");quit(2);return
 print("K23_MOUSE_PID ",OS.get_process_id())
 game=load("res://scenes/main.tscn").instantiate();root.add_child(game);current_scene=game
 while not game._world_ready:await process_frame
 game.set_process(false)
 for i in 3:await process_frame
 game.hud._fit_layout()
 rod=game.fishing
 rod.simple_mode=false # This regression exercises the optional precision controls.
 var field: Node3D=game.field_control
 var entry: Dictionary=rod.spots[0]
 field.position=entry.stand;field.avatar.reset_feet()
 game.hud.field_toggle.item_selected.emit(game.PlayView.FIRST)
 var dir:Vector3=game.world.camera.global_position.direction_to(entry.water)
 game._camera_yaw=rad_to_deg(atan2(-dir.x,-dir.z))
 field.first_person.pitch=-rad_to_deg(asin(dir.y))
 game._update_camera()
 field._update_prompt()
 check(field.prompt.visible and "钓鱼" in field.prompt_text.text,"bank affordance is initially visible")
 field.interact()
 check(not field.prompt.visible,"entry hides approach prompt immediately")
 check(rod.stage==rod.Stage.PREP,"production bank interaction")
 rod.rng.seed=43871
 key(KEY_C);check(rod.first_person and field.first_person.active,"rod inherits selected first; C does not leave")
 var area: Vector2=rod.ui.size
 pointer=Vector2(area.x*.30,area.y*.53)
 var stride:=minf(area.x,area.y)*.055
 var mode:=Input.mouse_mode
 key(KEY_E);check(rod.casting,"E charges")
 rod.cast_power=rod.target_power();key(KEY_E,false)
 for i in 80:
  rod._step_line(1./60.)
  if rod.stage==rod.Stage.WAIT:break
 check(rod.stage==rod.Stage.WAIT,"cast actually reached the water")
 var rng_state: int=rod.rng.state
 move_pointer(Vector2(stride,0.))
 check(rod._brace_axis==Vector2.ZERO and not rod.holding and rng_state==rod.rng.state,"wait motion did not set a direction, hook or roll")
 for i in 700:
  rod._step_line(1./60.)
  if rod.stage==rod.Stage.BITE:break
 check(rod.stage==rod.Stage.BITE,"real bite timer")
 move_pointer(Vector2(-stride,0.));check(rod.stage==rod.Stage.BITE,"motion cannot set the hook")
 reel(true);check(rod.stage==rod.Stage.FIGHT and rod.holding,"mouse button genuinely sets hook")
 reel(false)
 field._update_prompt()
 check(not field.prompt.visible,"late world refresh cannot obscure fight")
 var before: Variant=farm.inventory.duplicate(true)
 var stock: int=rod.Creel.available(rod.spot)
 # Queue a known horizontal run to cover wrong-direction, UI, warp, and
 # tiny-motion cases. The following fight uses the actual counter and catch loop.
 rod.pull_direction=Vector2.RIGHT;rod._pull_until=rod.elapsed+2.6
 move_pointer(Vector2(stride,0.));rod._step_line(.01)
 check(not rod.countering and not rod.holding,"following a fish is not countering or reeling")
 move_pointer(Vector2(-stride*2.,0.));rod._step_line(.01)
 check(rod.countering and rod._brace_from_mouse,"opposite mouse stroke braces")
 check(mode==Input.mouse_mode,"gesture never captures pointer")
 rod.get_window().focus_exited.emit()
 check(rod._brace_axis==Vector2.ZERO and not rod.countering and is_zero_approx(rod._counter_for),"focus loss clears partial progress")
 move_pointer(Vector2(-2.,0.));rod._step_line(.005)
 check(not rod.countering,"jitter did not brace")
 move_pointer(Vector2(0.,stride));rod._step_line(.005)
 check(not rod.countering,"vertical movement isn't lateral input")
 var saved:=pointer
 pointer=rod.ui.fight_bounds().get_center()
 move_pointer(Vector2(-stride,0.));rod._step_line(.005)
 check(not rod.countering,"HUD motion ignored")
 reel(true);pointer=saved
 move_pointer(Vector2(-stride,0.));rod._step_line(.005)
 check(not rod.holding and not rod.countering,"drag begun on UI neither reels nor steers when it crosses into water")
 reel(false)
 pointer=saved
 var warp:=minf(area.x,area.y)*.31
 move_pointer(Vector2(warp,0.));rod._step_line(.005)
 check(not rod.countering and rod._brace_axis==Vector2.ZERO,"large warp ignored")
 pointer=saved
 var brace_before:Vector2=rod._brace_axis
 var held_before:bool=rod.holding
 key(KEY_C)
 check(rod.first_person and rod._brace_axis==brace_before and rod.holding==held_before,"ignored C preserves original rod input state")
 # Repeated small movements can form a deliberate stroke. No input direction
 # from this run carries into a later one, including a repeated direction.
 for i in 5:move_pointer(Vector2(-stride/5.,0.))
 rod._step_line(.01)
 check(rod.countering,"distributed mouse movement registers")
 var counter_time:=0.
 while rod.pull_direction!=Vector2.ZERO and counter_time<1.:
  rod._step_line(.01);counter_time+=.01
 check(counter_time>=.59 and counter_time<.70 and rod.pull_direction==Vector2.ZERO,"original timed counter, not an instant skip ("+str(counter_time)+")")
 check(rod._brace_axis==Vector2.ZERO and not rod.countering and not rod.holding,"end of run clears gesture")
 check(before==farm.inventory and stock==rod.Creel.available(rod.spot) and not rod.catch_data.has("xp"),"gesture alone does not settle inventory/yield")
 # No writes to progress/energy/timers: land with real reeling inputs, wait
 # for the land animation, keep once, and compare actual stock and water receipt.
 for i in 3000:
  if rod.stage!=rod.Stage.FIGHT:break
  var need_reel: bool=rod.tension<rod.target
  if need_reel!=rod.holding:reel(need_reel)
  if rod.ready_to_pump():key(KEY_SPACE)
  rod._step_line(1./60.)
 check(rod.stage==rod.Stage.LAND,"real tension and pump inputs reached LAND")
 if rod.stage==rod.Stage.LAND:
  for i in 100:
   rod._step_line(1./60.)
   if rod.stage==rod.Stage.RESULT:break
 check(rod.stage==rod.Stage.RESULT and not rod.catch_data.has("xp"),"pending disposition, no automatic reward")
 if rod.stage==rod.Stage.RESULT:
  var old_count:=int(farm.inventory.get("fish",0))
  check(rod.decide(true) and rod.catch_data.has("xp"),"successful keep receipt")
  var kept_count:=int(farm.inventory.get("fish",0))
  check(kept_count==old_count+1 and rod.Creel.available(rod.spot)==stock-1,"one fish, one stock unit")
  check(rod.decide(true) and kept_count==int(farm.inventory.get("fish",0)) and rod.Creel.available(rod.spot)==stock-1,"repeat never duplicates")
  key(KEY_ESCAPE)
 check(rod.stage==rod.Stage.IDLE and rod._brace_axis==Vector2.ZERO,"exit clears direction")
 field._update_prompt()
 check(field.prompt.visible and "钓鱼" in field.prompt_text.text,"leaving restores the current bank interaction")
 game.queue_free();await process_frame;await process_frame
 print("K23_MOUSE_BRACE ",passed,"/",total)
 quit(int(passed!=total))