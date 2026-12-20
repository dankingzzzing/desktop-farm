extends SceneTree

var farm: Node
var game: Node3D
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
 await gather()
 retirement()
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


func retirement() -> void:
 check(game.world.get_node_or_null("WarehouseLabHatch")==null,"no laboratory building entrance")
 check(game.hud.root.find_child("OpenValleyLab",true,false)==null,"no laboratory management entry")
 check(is_instance_valid(game.hud.kitchen_ui.panel),"the manual kitchen remains available")
 var creel=load("res://scripts/fishing_creel.gd")
 var gear=load("res://scripts/fishing_progress.gd")
 farm.progress_data["valley_lab"]={"fortune_armed":true,"stock":{"sensor":1}}
 gear.add_bait("lure",3)
 check(farm.save_game() and farm.load_game(false),"legacy laboratory record remains loadable")
 var catch_row: Dictionary=creel.landed("minnow",8.)
 check(catch_row.luck,"legacy activated lure bonus remains valid")
 check(creel.settle(catch_row,{"id":"legacy-test"},false,Vector3.ZERO),"legacy fishing bonus settles normally")
 check(farm.load_game(false),"legacy fishing settlement persists")
 var usual: Dictionary=creel.landed("minnow",8.)
 check(not usual.luck and usual.stars==catch_row.stars-1,"one-shot legacy bonus does not reset after reload")
 check(gear.data().bait.get("lure",0)==3 and farm.progress_data.valley_lab.stock.sensor==1,"owned bait and inactive laboratory stock are not destroyed")
