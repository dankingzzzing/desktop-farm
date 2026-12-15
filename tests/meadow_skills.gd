extends SceneTree

var farm: Node
var game: Node3D
var lab: Node
var checks:=0
var failures:=0

func _initialize() -> void:
 create_timer(100.).timeout.connect(func():quit(90))
 call_deferred("run")

func check(ok: bool,what: String) -> void:
 checks+=1
 if not ok:
  failures+=1
  push_error(what)

func tap(id: String) -> bool:
 var button:=game.hud.root.find_child(id,true,false) as Button
 if not button or button.disabled or not button.is_visible_in_tree():return false
 button.pressed.emit()
 return true

func snap(id: String) -> void:
 if not "--captures" in OS.get_cmdline_user_args() or DisplayServer.get_name()=="headless":return
 await create_timer(.45).timeout
 await RenderingServer.frame_post_draw
 var im:=root.get_texture().get_image()
 check(im.save_png(farm.save_dir.path_join(id+".png"))==OK,"capture "+id)

func run() -> void:
 farm=root.get_node("Farm")
 var args:=Array(OS.get_cmdline_user_args())
 if not farm.test_mode or not args.any(func(x):return x.begins_with("--save-dir=")) or FileAccess.file_exists(farm.save_dir.path_join("farm.json")) or FileAccess.file_exists(farm.save_dir.path_join("farm.backup.json")):
  push_error("Requires --test and an empty --save-dir.")
  quit(2)
  return
 print("MEADOW_SKILLS_PID ",OS.get_process_id())
 farm.construction.data().levels.warehouse=1
 check(change_scene_to_file("res://scenes/main.tscn")==OK,"load farm")
 await scene_changed
 game=current_scene
 while not game._world_ready:await process_frame
 lab=game.hud.lab_ui
 await gather()
 await assay()
 await moon_sample()
 print("MEADOW_SKILLS ",checks," checks, ",failures," failures")
 quit(1 if failures else 0)

func approach(source: String) -> void:
 var field=game.field_control
 var target: Vector3=game.world.homestead.point(source)
 field.velocity=Vector2.ZERO
 field.airborne=false
 for i in 8:
  field.position=target+Vector3(.83,0,.34).rotated(Vector3.UP,i*TAU/8.)
  field._face(target)
  var pick: Dictionary=field._nearest_interaction()
  if pick.get("kind")=="material" and pick.id==source:
   field.interact()
   return
 check(false,"Cannot approach "+source)

func gather() -> void:
 var field=game.field_control
 var skill=field.resource_work
 var rules=farm.construction
 for source in rules.GATHER_NODES:
  var spec: Dictionary=rules.GATHER_NODES[source]
  var start: int=rules.stock(spec.material)
  approach(source)
  check(skill.active() and skill._source==source,"field action opens "+source)
  if skill._source!=source:
   print("Unexpected interaction: ",field._nearest_interaction()," active ",field.active," paused ",farm.paused," modal ",game.hud.modal_open())
   skill.cancel()
   continue
  check(skill.rail.stone==(spec.material=="stone") and skill._remaining==spec.hits,"matching material and strike count")
  check(rules.gather_amount(source,0)==spec.units+1,"warehouse bonus in estimate")
  for i in spec.hits:
   skill.step(.45)
   skill._clock=0. if i==0 else skill._mark*.5
   skill.step(0.)
   check(skill.rail.can_score==(i!=0),"visible scoring zone")
   field.interact()
   if i==0:
    field.interact()
    check(skill._remaining==spec.hits-1 and skill._precision==0,"no second strike during recovery")
    if source=="wood":
     game.hud.show_toast("田边有新消息")
     check(not game.hud.toast.get_rect().intersects(skill.panel.get_rect()),"a new notice does not hide the timing meter")
     game.hud.toast.hide()
   if source=="wood" and i==1:await snap("gather")
  check(not skill.active() and not skill.panel.visible and rules.stock(spec.material)==start+spec.units+spec.hits,"actual payout includes all but the first precise strike")
  check(rules.ready_in(source)>0.,"independent resource cooldown")
 rules.data().ready_at.wood=0.
 rules.data().materials.wood=9998
 check(rules.gather_amount("wood",3)==1,"capacity caps the visible estimate")
 rules.data().materials.wood=9999
 approach("wood")
 for i in 3:
  skill.step(.45)
  skill._clock=skill._mark*.5
  field.interact()
 check(skill.active() and skill._remaining==1 and skill._precision==2 and skill.note.text.contains("已满"),"full storage keeps the last step pending")
 skill.step(10.5)
 check(skill.note.text.contains("退出"),"idle warning")
 skill.step(3.)
 check(not skill.active() and rules.ready_in("wood")==0.,"idle cancellation does not consume a site")

func run_machine(id: String,strong: bool=false) -> void:
 check(tap("LabMachine_"+id),"select "+id)
 lab.fine.button_pressed=strong
 if lab.sample_station!="machine":check(tap("LabSlot_machine"),"dock for "+id)
 check(tap("LabRunMachine") and lab.operation.disabled,"start and lock "+id)
 lab._process(.7)

func assay() -> void:
 game.hud.set_management(true)
 check(tap("OpenValleyLab"),"open lab from management")
 check(tap("LabLoadSample"),"load the tutorial sample")
 lab._process(.7)
 check(lab.guide.text.begins_with("1 / 7"),"starter guidance")
 await run_machine("grind")
 check(tap("LabSlot_tray") and tap("LabSolvent"),"extract into liquid")
 check(tap("LabSlot_sensor") and tap("LabScan"),"scan the sample")
 var total:=0.
 for bar in lab._bars.values():total+=bar.value
 check(absf(total-100.)<.05 and not lab._values.active.text.contains("mL"),"five displayed proportions, no precision tool")
 await snap("assay")
 await run_machine("heat")
 check(lab._meter_note.text.contains("读数待更新") and lab.purity_line.text.contains("上次"),"prior scan is stale")
 check(tap("LabSlot_tray") and tap("LabBase") and tap("LabAlcohol"),"balance and precipitate")
 await run_machine("filter",true)
 for i in 5:
  if lab.guide.text.begins_with("7 / 7"):break
  await run_machine("evaporate")
 farm.progress_data.valley_lab.stock.sensor=1
 check(tap("LabSlot_sensor") and tap("LabScan") and lab._values.active.text.contains("mL"),"advanced scan reveals volumes")
 check(lab._meter_note.text.contains("可以压制"),"detector verifies the entire formula")
 var compare: String=lab._comparison.text
 check(compare.contains("36.6%") and tap("LabScan") and lab._comparison.text==compare,"repeat scan keeps the previous distinct result")
 var sample: Dictionary=lab.detected.duplicate()
 sample.active=27.
 sample.solvent=1.
 check(lab._guide_step(sample).contains("无法压制"),"high purity cannot mask active loss")
 await run_machine("press")
 check(not lab._spectrum.visible and lab._previous_purity<0. and farm.progress_data.valley_lab.made.get("lunar",0)==1,"press once and clear readings")
 game.hud.close_modals()

func moon_sample() -> void:
 var moon=farm.moon_story
 farm.progress_data.moon_story.stage=moon.Stage.STUDY
 farm.lots.add("wheat",2)
 farm.lots.add("carrot",2)
 lab.open_moon_sample()
 check(lab.page==4 and not tap("MoonFilter") and not tap("MoonRouteSample"),"moon puzzle ordering")
 check(tap("MoonGrind") and lab._moon_trace.stage==1 and not lab.moon_readout.text.contains("饕影"),"grinding reveals only the fork")
 game.hud.close_modals()
 check(not lab._moon_trace.is_processing(),"hidden scope is idle")
 lab.open_moon_sample()
 check(tap("MoonFilter") and lab._moon_trace.stage==2 and lab.moon_readout.text.contains("饕影"),"reopen and reveal endpoints")
 await snap("moon")
 var before: Dictionary=farm.inventory.duplicate()
 check(tap("MoonDarkBranch") and farm.inventory==before and moon.sample_step(farm)==2,"blocked channel costs nothing")
 check(tap("MoonRouteSample") and moon.stage(farm)==moon.Stage.PIE and lab._moon_trace.stage==3,"route to the Moon")
 check(not tap("MoonRouteSample") and lab.moon_objective.text.contains("归档"),"settle the sample only once")
 game.hud.close_modals()
