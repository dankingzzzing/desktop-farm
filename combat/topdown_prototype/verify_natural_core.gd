extends "res://combat/topdown_prototype/expedition_hub/verify_hub.gd"
var farm
func stamp():
 return [Performance.get_monitor(Performance.MEMORY_STATIC),get_node_count(),Performance.get_monitor(Performance.OBJECT_ORPHAN_NODE_COUNT)]
func verify() -> void:
 farm=root.get_node("Farm")
 if not farm.test_mode or farm.save_dir.simplify_path().get_file()!="Combat_Stage01_QA_test_save" or OS.get_environment("HUB_SHOTS").is_empty() or DisplayServer.get_name()=="headless":
  push_error("Require a dedicated Combat_Stage01_QA_test_save directory, --test, HUB_SHOTS and graphics")
  quit(2)
  return
 root.size=Vector2i(1280,720)
 var game=load("res://scenes/main.tscn").instantiate()
 root.add_child(game)
 await RenderingServer.frame_post_draw
 print("MAIN first drawn ms ",Time.get_ticks_msec())
 for tick in 1200:
  if game._world_ready:break
  await process_frame
 await RenderingServer.frame_post_draw
 print("MAIN ready ms ",Time.get_ticks_msec()," ",stamp())
 check(game._world_ready,"farm loaded")
 await step(25)
 await capture("formal-main")
 farm.progress_data.moon_story.stage=9
 check(farm.save_game(),"chapter fixture")
 var moon=game.moon_expedition
 var begin=Time.get_ticks_usec()
 check(moon.enter("core"),"core")
 print("BUILD_MS ",(Time.get_ticks_usec()-begin)/1000.)
 await RenderingServer.frame_post_draw
 print("FIRST_DRAW_MS ",(Time.get_ticks_usec()-begin)/1000.)
 for id in ["stabilizer"]+moon.LINKS:
  moon.position_xz=moon.site.landmarks[id]
  moon._interact()
 moon.position_xz=moon._foe_position()+Vector2.RIGHT*3.7
 print("BEGIN_FRAME ",Engine.get_process_frames())
 var echo_seen=false
 var released=[0,0,0]
 var prev=-1
 var attack=-1
 var side=Vector2.ZERO
 var trace=[]
 var dashed=false
 for tick in 4200:
  await physics_frame
  if moon.foe_hp==0 or moon._result:break
  var phase=moon.core_boss.phase
  var pos: Vector2=moon.position_xz
  var boss: Vector2=moon._foe_position()
  var delta:=boss-pos
  var move:=Vector2.ZERO
  if trace.is_empty() or trace.back()!=moon.foe_hp:
   trace.append(moon.foe_hp)
   print("HP ",moon.foe_hp," time ",moon._phase_age," hearts ",moon.hearts)
  if moon.foe_state==moon.Enemy.WARN or moon.foe_state==moon.Enemy.CHARGE:
   if attack!=moon._attacks:
    attack=moon._attacks
    dashed=false
    side=moon._aim.orthogonal()
    if side.dot(pos)>0:side=-side
    print("CAST ",phase," ",attack," pulse ",moon._pulse," returning ",moon.core_boss.returning)
   if moon._pulse:
    if moon._echo:echo_seen=true
    if delta.length()<moon._pulse_radius()+.32:move=-delta
   else:
    var target: Vector2=moon._charge_end+side*1.32
    move=target-pos
    if (pos-boss).dot(side)<1.12:move=side
  elif moon.foe_state==moon.Enemy.RECOVER:
   if prev!=moon.Enemy.RECOVER:released[phase]+=1
   if delta.length()>1.26:move=delta
   if delta.length()<1.49 and tick%4==0:key(KEY_SPACE)
  elif moon.foe_state==moon.Enemy.EVADE:
   if delta.length()>3.45:move=delta
  prev=moon.foe_state
  steer(move)
  if moon.foe_state==moon.Enemy.WARN and not moon._pulse and not dashed and moon._enemy_clock>.62 and move.length()>.9 and moon._dash_cooldown<=0.:
   key(KEY_SHIFT)
   dashed=true
 steer(Vector2.ZERO)
 print("NATURAL released ",released," hp ",trace," hearts ",moon.hearts," time ",moon._phase_age)
 check(echo_seen,"final echo")
 check(released.min()>=3,"three complete openings in every phase")
 print("distance ",moon.position_xz.distance_to(moon._foe_position()))
 print("END hp ",moon.foe_hp," attacks ",moon._attacks," hearts ",moon.hearts)
 check(moon.foe_hp==0,"Space impacts down boss")
 await capture("duel-end")
 if moon.foe_hp==0:
  for approach in 100:
   var to_seal: Vector2=moon._foe_position()-moon.position_xz
   if to_seal.length()<1.32:break
   steer(to_seal)
   await physics_frame
  steer(Vector2.ZERO)
  await step(45)
  key(KEY_E)
  await step(90)
  check(moon._victory,"seal E")
  if moon._victory:
   moon._complete()
   await step(110)
   await capture("after-seal")
 print("APPROACH passed=",passed," failed=",failed)
 game.queue_free()
 await step(8)
 quit(failed)


func steer(axis: Vector2) -> void:
 for code in [KEY_A,KEY_D,KEY_W,KEY_S]:
  var go:=InputEventKey.new()
  go.physical_keycode=code
  go.keycode=code
  go.pressed=axis.dot({KEY_A:Vector2.LEFT,KEY_D:Vector2.RIGHT,KEY_W:Vector2.UP,KEY_S:Vector2.DOWN}[code])>.12
  Input.parse_input_event(go)
 Input.flush_buffered_events()
