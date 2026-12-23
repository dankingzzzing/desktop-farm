extends SceneTree

# --headless --script res://tests/cooking_workflow.gd -- --test --save-dir=<new directory>
# Use the real kitchen, transfer tweens and ticket. Only advance the heat clock
# between inputs so timing checks do not depend on window focus or render speed.
class Room extends Node3D:
 var fishing: Node3D

var total:=0
var failed:=0

func _initialize() -> void:
 create_timer(105.).timeout.connect(func():quit(90))
 call_deferred("run")

func check(value: bool,label: String) -> void:
 total+=1
 if not value:
  failed+=1
  push_error(label)

func tap(steps: Control,key: int,shift:=false,echo:=false) -> void:
 var e:=InputEventKey.new()
 e.keycode=key
 e.shift_pressed=shift
 e.pressed=true
 e.echo=echo
 steps.handle_key(e)

func settle(station: Control) -> void:
 var deadline:=Time.get_ticks_msec()+5000
 while Time.get_ticks_msec()<deadline:
  if not station._loading_food and not station.tools.is_moving() and not station._pouring():return
  await process_frame
 check(false,"motion never settled: "+station.method)

func advance(station: Control,amount: float) -> void:
 for j in roundi(amount/.02):
  station.state.update(.02)
 station.tools.update(station.state,.02)
 station._refresh()

func verify_fit(steps: Control,msg: String) -> void:
 var r: Rect2=steps.card.get_global_rect()
 check(steps.get_global_rect().grow(2).encloses(r),"card within HUD: "+msg)
 check(steps.game.size.x>=steps.game.custom_minimum_size.x-.1,"minigame width: "+msg)

func run() -> void:
 var args:=Array(OS.get_cmdline_user_args())
 var farm:=root.get_node("Farm")
 if not farm.test_mode or not args.any(func(v):return v.begins_with("--save-dir=") and v.length()>11) or not DirAccess.get_files_at(farm.save_dir).is_empty() or not DirAccess.get_directories_at(farm.save_dir).is_empty():
  push_error("Use --test and a fresh --save-dir.")
  quit(2)
  return
 print("QA_PID ",OS.get_process_id())
 if DisplayServer.get_name()!="headless":
  push_error("Use --headless to isolate the cooking clock.")
  quit(2)
  return
 farm.muted=true
 farm.construction.data()["levels"]["kitchen"]=1
 var rules=preload("res://scripts/cooking_methods.gd")
 for tool in ["wok","claypot","oven","pan"]:
  var sim=rules.new(tool,"hodgepodge",{"tomato":1})
  sim.power=.65
  sim.load_food()
  sim.covered=tool=="oven"
  var eta: float=sim.time_to_edge()
  check(sim.clock==0. and sim.cooked==Vector2.ZERO and sim.temperature==20.,"forecast is read-only "+tool)
  for tick in 900:
   if sim.cooked.x>=rules.TARGET.x:break
   sim.update(.02)
  check(absf(sim.clock-eta)<.12,"cold-start prediction "+tool+" "+str([eta,sim.clock]))
  sim.power=0.
  sim.cooked.x=0.
  check(sim.time_to_edge()<0.,"cooling stove cannot finish "+tool)
  if tool=="claypot":
   sim.power=.65
   sim.water=.065
   check(sim.time_to_edge()<0.,"low water cannot finish")
 var room:=Room.new()
 root.add_child(room)
 var hud=load("res://scripts/hud.gd").new()
 room.add_child(hud)
 hud.build()
 if hud.plot_bubbles==null:
  quit(3)
  return
 hud.plot_bubbles.set_process(false)
 hud.plot_bubbles.hide()
 var ui=hud.kitchen_ui
 ui.open()
 var steps=ui.steps
 for item in farm.kitchen.INGREDIENTS:farm.lots.add(item,6)
 ui._select_method("wok")
 ui.adjust("tomato",2)
 ui.adjust("egg",2)
 check(not ui.cook_button.disabled,"valid pantry")
 ui.batch_buttons[10].pressed.emit()
 check(ui.batch==10 and ui.cook_button.disabled and ui.pot_hint.text.contains("番茄"),"stock shortfall with increased batch")
 ui.adjust("tomato",-1)
 check(ui.selected.get("tomato")==1,"one minus means one")
 ui.batch_buttons[1].pressed.emit()
 for item in ["corn","carrot","honey","fish","milk"]:ui.adjust(item,1)
 check(ui.selected.size()==6 and not ui.selected.has("milk"),"seventh kind not added")
 ui.selected.clear()
 ui.refresh(true)
 var before: Dictionary=farm.inventory.duplicate(true)
 var jobs:={"pan":"pan_fish","griddle":"griddle_corn_cake","pot":"veg_soup","claypot":"claypot_beef","steam":"steamed_fish","oven":"baked_pumpkin","fry":"crispy_fish","wok":"tomato_eggs","mix":"veggie_salad","mortar":"mortar_jam"}
 for method in jobs:
  var recipe: String=jobs[method]
  var spec: Dictionary=farm.kitchen.RECIPES[recipe]["ingredients"]
  check(steps.begin_experiment(spec,1,method),"begin "+method)
  if not steps.visible:continue
  check(steps.recipe==recipe,"real recipe "+method)
  await process_frame
  if steps.sequence[steps.stage].kind=="prep":
   tap(steps,KEY_P)
   tap(steps,KEY_SPACE)
   check(farm.paused and steps.game.count==0,"paused prep "+method)
   tap(steps,KEY_P)
   tap(steps,KEY_TAB)
   tap(steps,KEY_LEFT)
   tap(steps,KEY_SPACE)
   await create_timer(.36).timeout
   check(steps.game.count>0,"effective cut "+method)
   if steps.game.count==0:
    steps.cancel()
    continue
   tap(steps,KEY_ENTER)
   check(steps.waiting and steps.marks.get("prep")==70,"same prep score "+method)
   tap(steps,KEY_ENTER)
  await process_frame
  var stove=steps.game
  var state=stove.state
  check(stove.method==method and not stove.view_note.text.is_empty(),"live station "+method)
  tap(steps,KEY_L)
  check(stove.speed_button==null and stove._speed()==1.,"normal speed on real orders "+method)
  verify_fit(steps,method)
  tap(steps,KEY_ENTER)
  check(not steps.waiting,"cannot plate empty station "+method)
  if stove.heating:
   var power_range: Vector2i=state.heat_range()
   check(stove._cue().contains("建议炉火") and power_range.x>0 and power_range.y<=100,"heating hint "+method)
   tap(steps,KEY_RIGHT)
   tap(steps,KEY_LEFT,true)
   check(stove.heating.value==4.,"flame control "+method)
   stove.heating.value=roundi(((state.band.x+state.band.y)*.5-20.)/91.*100.)
   advance(stove,5.)
  if method in ["pot","claypot","steam"]:
   tap(steps,KEY_W)
   check(state.water>.9,"water "+method)
  tap(steps,KEY_1)
  tap(steps,KEY_1,false,true)
  await settle(stove)
  check(state.doses["salt"]==1,"one key, one dose "+method)
  tap(steps,KEY_A)
  await settle(stove)
  check(stove.tools.installed.size()==spec.size(),"all ingredients "+method)
  match state.mode:
   "steam","oven","fry":
    check(state.time_to_edge()<0.,"no estimate for inactive vessel "+method)
    tap(steps,KEY_SPACE)
    await settle(stove)
    check(state.time_to_edge()>0.,"active countdown "+method)
    check(state.covered or state.dipped,"lid, door or basket "+method)
    tap(steps,KEY_ENTER)
    check(not steps.waiting,"closed vessel cannot plate "+method)
    advance(stove,state.seconds)
    check(stove._cue().contains("提篮") or stove._cue().contains("出"),"right moment "+method+" "+stove._cue())
    tap(steps,KEY_SPACE)
    await settle(stove)
    if method=="fry":
     advance(stove,1.2)
     check(stove._cue().contains("沥油完成"),"drain cue")
   "pan":
    check(absf(state.time_to_edge()-state.seconds*(.91-state.cooked.x))<.02 and stove._reading(0).contains("达标"),"preheated countdown "+method)
    var start: Vector2=state.cooked
    state.cooked=Vector2(1.24,.42)
    check(stove._cue().contains("过火") and stove._cue().contains("翻面") and stove._reading(0).contains("过火"),"one side overdone "+method)
    state.side=1
    check(stove._cue().contains("正面过火") and stove._cue().contains("反面") and state.done_review().contains("反面"),"finish the other side "+method)
    state.cooked.y=1.
    check(stove._cue().contains("尽快") and state.done_review().contains("正面"),"both sides ready "+method)
    state.side=0
    state.cooked=start
    advance(stove,state.seconds)
    check(stove._reading(0).contains("还剩"),"green zone countdown "+method)
    check(stove._cue().contains("翻面") and state.cooked.y==0,"current side "+method)
    tap(steps,KEY_SPACE)
    await settle(stove)
    advance(stove,state.seconds)
    check(state.completion()>=.91 and state.side==1,"both sides "+method)
   "pot","wok":
    advance(stove,2.3)
    tap(steps,KEY_SPACE)
    await settle(stove)
    check(state.moves==1,"stir "+method)
    advance(stove,state.seconds-2.3)
   "mix":
    for i in (6 if method=="mortar" else 5):
     advance(stove,.50)
     tap(steps,KEY_SPACE)
     await settle(stove)
    check(state.completion()>=.99,"mix completion "+method)
  var expected: Dictionary=state.grade()
  tap(steps,KEY_ENTER)
  check(steps.waiting and steps.marks.get("done")==expected["done"],"unaltered stove marks "+method)
  tap(steps,KEY_ENTER)
  await process_frame
  var plate=steps.game
  verify_fit(steps,method+" plate")
  tap(steps,KEY_TAB)
  tap(steps,KEY_SPACE)
  tap(steps,KEY_E)
  tap(steps,KEY_RIGHT)
  tap(steps,KEY_SPACE)
  check(plate.landed.has(0) and not steps.next_button.disabled,"keyboard drop "+method)
  tap(steps,KEY_BACKSPACE)
  check(plate.landed.is_empty() and steps.next_button.disabled,"undo "+method)
  tap(steps,KEY_SPACE)
  tap(steps,KEY_SPACE)
  tap(steps,KEY_ENTER)
  await create_timer(1.04).timeout
  check(steps.waiting and steps.marks.get("plate")==plate._score() and steps.result_label.text.contains("综合"),"review "+method)
  print("RESULT ",method," ",steps.marks)
  if method=="mortar":
   var save_dir: String=farm.save_dir
   var ticket: RefCounted=steps.ticket
   var final_marks: Dictionary=steps.marks.duplicate()
   farm.save_dir=save_dir.path_join("missing/path")
   tap(steps,KEY_ENTER)
   farm.save_dir=save_dir
   check(steps.visible and steps.waiting and steps.marks==final_marks and steps.next_button.text.contains("重试"),"failed save keeps completed plate")
   check(steps.heading.text.contains("食材已退回") and steps.next_button.text.contains("保留成绩"),"error visible inside kitchen review")
   check(farm.kitchen.manual_active(ticket) and farm.inventory==before and farm.kitchen_data.is_empty(),"stock restored and ticket held")
   tap(steps,KEY_ENTER)
   check(not farm.kitchen.manual_active(ticket),"retry releases ticket")
   check(not steps.visible and farm.kitchen_data.get("method")=="mortar","single real reserve")
   check(farm.inventory["strawberry"]==before["strawberry"]-2 and farm.inventory["honey"]==before["honey"]-1,"only actual recipe stock debited")
  else:
   steps.cancel()
   check(farm.inventory==before and farm.kitchen_data.is_empty(),"cancel does not charge "+method)
 room.queue_free()
 await process_frame
 print("COOKING_WORKFLOW ",total-failed,"/",total)
 quit(int(failed>0))
