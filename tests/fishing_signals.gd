extends SceneTree

# --script res://tests/fishing_signals.gd -- --test --save-dir=<empty> [--capture-fishing] [--compact-fishing]
var game: Node3D
var farm: Node
var rod: Node3D
var ui: Control
var checks:=0
var failed:=0

func _initialize() -> void:
 create_timer(80.).timeout.connect(func():quit(90))
 call_deferred("run")

func check(ok: bool,label: String) -> void:
 checks+=1
 if ok:return
 failed+=1
 push_error(label)

func key(code: Key,down: bool=true) -> void:
 var event:=InputEventKey.new()
 event.keycode=code
 event.pressed=down
 game._input(event)

func settle_frame(tag: String) -> void:
 game._update_camera()
 rod.update_framing()
 ui.queue_redraw()
 for i in 3:await process_frame
 var area:=Rect2(Vector2.ZERO,ui.size)
 for panel in [ui.tackle,ui.banner,ui.result]:
  if panel.visible:check(area.encloses(panel.get_rect()),tag+" panel "+str(panel.get_rect())+" in "+str(area))
 if rod.stage==rod.Stage.FIGHT:check(area.encloses(ui.fight_bounds()),"fight fits "+str(area))
 if "--capture-fishing" in OS.get_cmdline_user_args() and DisplayServer.get_name()!="headless":
  await RenderingServer.frame_post_draw
  check(root.get_texture().get_image().save_png(farm.save_dir.path_join(tag+".png"))==OK,"capture "+tag)

func exercise_runs() -> void:
 # Repeat the pull clock without touching the live catch RNG or inventory.
 var sample=load("res://scripts/fishing.gd").new()
 sample.stage=sample.Stage.FIGHT
 sample.rng.seed=285
 var pulses: Array[float]=[]
 for style in ["dart","run","dive","roll"]:
  sample._profile=sample.Catalog.PROFILES[style]
  sample.pull_direction=Vector2.ZERO
  sample.fish_energy=1.
  sample._natural_run=1.5
  sample._next_pull=.8
  sample.elapsed=1.25
  check(sample.run_warning()>0. and sample.run_warning()<1.,style+" run telegraphed")
  sample.elapsed=1.51
  sample._step_pull(.01,Vector2.ZERO,true)
  check(sample.pull_direction!=Vector2.ZERO,style+" steady tension still permits a run")
  var peak: float=sample._burst_goal()
  sample.elapsed+=.21
  pulses.append(sample._burst_goal()-peak)
  var direction: Vector2=sample.pull_direction
  sample._step_pull(.3,direction,true)
  check(not sample.countering and sample._counter_for==0.,"following the fish earns no counter")
  for i in 40:
   sample.elapsed+=1./60.
   sample._step_pull(1./60.,-direction,true)
  check(sample.pull_direction==Vector2.ZERO and sample.counter_feedback>0.,style+" correct counter interrupts the run")
  sample.fish_energy=.1
  sample.elapsed=sample._natural_run+.1
  sample._step_pull(.02,Vector2.ZERO,true)
  check(sample.pull_direction==Vector2.ZERO and sample.run_warning()==0.,style+" tired fish rests")
 check(pulses[0]<-.3 and absf(pulses[1])<.01 and pulses[2]>0. and pulses[3]>.2,"dart, run, dive and roll have distinct forces")
 var tensions: Array[float]=[]
 for fps in [30,60,120]:
  sample.tension=.3
  sample._reel_drive=0.
  sample.holding=true
  for frame in roundi(fps*.4):sample._step_tension(1./fps)
  tensions.append(sample.tension)
  sample.holding=false
  sample._step_tension(1./fps)
  check(sample.tension<tensions.back(),"letting go eases load immediately")
 check(tensions.max()-tensions.min()<.007,"consistent line effort at 30, 60 and 120 Hz")
 sample.free()

func run() -> void:
 farm=root.get_node("Farm")
 var args:=Array(OS.get_cmdline_user_args())
 if not farm.test_mode or not args.any(func(x):return x.begins_with("--save-dir=")) or FileAccess.file_exists(farm.save_dir.path_join("farm.json")) or FileAccess.file_exists(farm.save_dir.path_join("farm.backup.json")):
  push_error("Use --test and an empty --save-dir.")
  quit(2)
  return
 print("FISHING_PID ",OS.get_process_id())
 exercise_runs()
 game=load("res://scenes/main.tscn").instantiate()
 root.add_child(game)
 current_scene=game
 while not game._world_ready:await process_frame
 game.set_process(false)
 if "--compact-fishing" in args:
  root.mode=Window.MODE_WINDOWED
  root.size=Vector2i(900,600)
 for i in 3:await process_frame
 game.hud._fit_layout()
 print("FISHING_VIEW ",root.size," focused=",root.has_focus())
 if "--compact-fishing" in args:check(root.size==Vector2i(900,600),"compact window")
 rod=game.fishing
 rod.simple_mode=false # This regression exercises the optional precision controls.
 ui=rod.ui
 var field: Node3D=game.field_control
 rod.rng.seed=43871
 var shore: Dictionary=rod.spots[0]
 field.position=shore.stand
 field.avatar.reset_feet()
 field.interact()
 check(rod.stage==rod.Stage.PREP and ui.tackle.visible,"shore action opens tackle")
 if rod.stage!=rod.Stage.PREP:
  quit(3)
  return
 rod.select_method("float")
 key(KEY_E)
 check(rod.casting,"E starts charge")
 rod.cast_power=rod.target_power()
 ui.update_cast_strength()
 check("现在松手" in ui.power_label.text,"aimed cast advice")
 await settle_frame("cast")
 check(ui.power_region.size.x>0. and ui.power_region.get_rect().has_point(ui.power_mark.get_rect().get_center()),"rendered aim band")
 check(ui.tackle.position.y>=94. and ui.fight_bounds().position.y>=94.,"clear of top bar")
 key(KEY_E,false)
 check(rod.stage==rod.Stage.CAST and rod.cast_accuracy>.99,"E release casts")
 # Advance the same simulation as step() without relying on operating-system focus.
 for i in 63:rod._step_line(1./60.)
 check(rod.stage==rod.Stage.WAIT,"cast flight to waiting")
 key(KEY_Q)
 var after: float=rod.wait_time
 key(KEY_Q)
 check(rod.bait_nudged and "已轻拨" in ui.hint.text and after==rod.wait_time,"float nudge once")
 rod.wait_time=maxf(rod.wait_time,2.)
 rod.elapsed=rod.wait_time-.93
 rod._step_line(.01)
 check(rod.nibble_strength()>.5 and rod.nibble_strength()<.6 and "试饵" in ui.title.text,"soft tap arrives first")
 rod.elapsed=rod.wait_time-.63
 rod._step_line(.01)
 check(rod.nibble_strength()==0. and "试饵" in ui.title.text,"signal persists during break between taps")
 rod.elapsed=rod.wait_time-.35
 rod._step_line(.01)
 check(rod.nibble_strength()>.95 and "试饵" in ui.title.text,"readable test bite before the strike")
 rod.handle_mouse(true)
 check(rod.stage==rod.Stage.WAIT and not rod.holding,"test bite cannot set hook")
 rod.handle_mouse(false)
 await settle_frame("nibble")
 rod.elapsed=rod.wait_time-.01
 rod._step_line(.02)
 check(rod.stage==rod.Stage.BITE,"wait to bite")
 rod.elapsed=rod._hook_seconds-.37
 ui.update_signal()
 check("0.4 秒" in ui.hint.text,"bite time is rounded up")
 rod._step_line(.001)
 await settle_frame("bite")
 var click:=InputEventMouseButton.new()
 click.button_index=MOUSE_BUTTON_LEFT
 click.pressed=true
 game._input(click)
 check(rod.stage==rod.Stage.FIGHT and rod.holding and not ui.banner.visible,"left mouse hooks; no duplicate banner")
 rod._step_line(.01)
 rod.tension=.05
 check("按住" in ui.tension_advice(),"low tension")
 var start_clock: float=rod.elapsed
 rod.elapsed=rod._natural_run-.22
 check("鱼要冲了" in ui.fight_action()[0],"warning before natural run")
 rod.elapsed=start_clock
 rod.counter_feedback=.4
 check("已稳住" in ui.fight_action()[0],"short counter feedback")
 rod.counter_feedback=0.
 rod.tension=.95
 check("松开" in ui.tension_advice(),"redline")
 key(KEY_R)
 check(rod._release_cd>0. and not rod.tension_danger(),"real R cooldown")
 rod.tension=rod.target
 rod._pump_ready_time=rod.PUMP_HOLD+.05
 check("空格" in ui.pump_advice(),"ready")
 key(KEY_SPACE)
 check("成功" in ui.pump_advice() and rod.progress>0.,"pump success")
 rod.pump_feedback=0.
 rod.progress=rod.REEL_LIMIT
 rod._pump_cd=0.
 rod.fish_energy=.34
 await settle_frame("fight")
 rod.progress=.58
 rod.pull_direction=Vector2.RIGHT
 rod._pull_until=rod.elapsed+1.
 rod._step_pull(.31,Vector2.LEFT,true)
 check(rod.countering and "稳住方向" in ui.pump_advice(),"counter")
 await settle_frame("counter")
 rod.pull_direction=Vector2.ZERO
 rod.holding=false
 rod.fish_energy=.10
 rod.progress=.9999
 rod.tension=rod.target
 rod._step_line(.01)
 check(rod.stage==rod.Stage.LAND,"fight to landed")
 for i in 70:rod._step_line(1./60.)
 check(rod.stage==rod.Stage.RESULT,"landed to pending decision")
 await create_timer(.28).timeout
 check("溪流" in ui.result_origin.text and "回车确认" in ui.result_text.text and "未选中按钮时回车" in ui.result_text.text and "自动入仓" in ui.result_text.text,"catch origin, explicit choice and quick keep")
 await settle_frame("catch")
 check(rod.decide(false) and "放回" in ui.result_title.text and "cm" in ui.result_stats.text,"released stats")
 rod.recast()
 rod.select_method("bottom")
 rod.begin_charge()
 rod.cast_power=rod.target_power()
 rod.release_cast()
 for i in 63:rod._step_line(1./60.)
 key(KEY_Q)
 check(not rod.bait_nudged and "Q" not in ui.hint.text,"bottom no prompts for inactive key")
 rod.elapsed=rod.wait_time-.39
 rod._step_line(.05)
 check("竿尖" in ui.title.text and field.avatar.rod_load>.05,"bottom rig telegraphs through rod flex")
 rod.stop()
 var ponds: Array=rod.spots.filter(func(p):return p.kind=="pond")
 if not ponds.is_empty():
  field.position=ponds[0].stand
  rod.start(ponds[0])
  check("池塘" in ui.tackle_title.text,"pond label")
  rod.stop()
 var boat: Node3D=game.world.lake_harbor
 boat.board(field)
 var center: Vector2=rod.Wilds.LAKE_CENTRE
 boat.boat.position.x=center.x
 boat.boat.position.z=center.y
 boat.float_during_fishing(.01)
 field.interact()
 check(rod.stage==rod.Stage.PREP and "船钓" in ui.tackle_title.text,"boat reaches production fishing")
 if rod.stage==rod.Stage.PREP:
  rod.select_method("lure")
  ui.cast_button.button_down.emit()
  rod.cast_power=rod.target_power()
  ui.cast_button.button_up.emit()
  check(rod.stage==rod.Stage.CAST,"mouse cast")
  for i in 63:rod._step_line(1./60.)
  check("秒后" in ui.hint.text,"lure cooldown")
  rod.elapsed=rod._jig_ready
  ui.update_signal()
  check("秒后" not in ui.hint.text,"lure available")
  key(KEY_Q)
  check(rod.bait_nudged and "秒后" in ui.hint.text,"lure cooldown resets")
  rod._step_line(.01)
  await settle_frame("lure")
  rod.elapsed=rod.wait_time-.15
  rod._jig_ready=0.
  var pending: float=rod.wait_time
  key(KEY_Q)
  check(rod.wait_time==pending,"late jig never delays an imminent bite")
  rod.catch_data=rod.Creel.landed(rod.fish,rod.length_cm)
  rod._advance(rod.Stage.RESULT)
  ui.show_result(rod.catch_data)
  key(KEY_ESCAPE)
  check(rod.stage==rod.Stage.IDLE and rod.catch_data.has("xp") and "入仓" in ui.result_title.text,"Esc keeps catch")
 boat.disembark(true)
 game.queue_free()
 await process_frame
 await process_frame
 print("FISHING_SIGNALS ",checks-failed,"/",checks)
 quit(int(failed>0))
