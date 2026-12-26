extends SceneTree

# --headless --script res://tests/fishing_p1.gd -- --test --save-dir=<empty>
# Add --p1-shots on a rendered run to capture the real HUD.
var farm: Node
var game: Node3D
var rod: Node3D
var checks:=0
var failures:=0
var held: Key=KEY_NONE
var capture:=false
const DT:=1./60.

func _initialize() -> void:
 create_timer(120.).timeout.connect(func():quit(90))
 call_deferred("run")

func check(ok: bool,note: String) -> bool:
 checks+=1
 if not ok:
  failures+=1
  push_error("Fishing "+note)
 return ok

func key(code: Key) -> void:
 var event:=InputEventKey.new()
 event.keycode=code
 event.pressed=true
 game._input(event)

func steer(code: Key) -> void:
 if held==code:return
 if held!=KEY_NONE:
  var release:=InputEventKey.new()
  release.keycode=held
  Input.parse_input_event(release)
 held=code
 if code!=KEY_NONE:
  var press:=InputEventKey.new()
  press.keycode=code
  press.pressed=true
  Input.parse_input_event(press)
 Input.flush_buffered_events()

func picture(tag: String) -> void:
 game.hud.refresh()
 game._update_camera()
 rod.update_framing()
 rod.ui.queue_redraw()
 # The gameplay clock stays fixed while we inspect a cast. Let the production
 # lighting, particles and local schools follow the chosen time and weather.
 if capture:
  for i in 12:
   game.world.tick(.04)
   game.weather_fx.tick(.04)
   if rod.stage==rod.Stage.PREP:rod._school_pulse(.04)
   await process_frame
 for i in 4:await process_frame
 var bounds:=Rect2(Vector2.ZERO,rod.ui.size)
 for panel in [rod.ui.tackle,rod.ui.banner,rod.ui.result]:
  if panel.visible:check(bounds.encloses(panel.get_rect()),tag+" fits "+str(panel.get_rect()))
 if rod.stage==rod.Stage.FIGHT:check(bounds.encloses(rod.ui.fight_bounds()),"counter card fits")
 if capture:
  await RenderingServer.frame_post_draw
  check(root.get_texture().get_image().save_png(farm.save_dir.path_join(tag+".png"))==OK,"capture "+tag)

func prepare(tag: String) -> bool:
 farm=root.get_node("Farm")
 if not farm.test_mode or not farm.save_dir.is_absolute_path() or "--save-dir="+farm.save_dir not in OS.get_cmdline_user_args() or not DirAccess.get_files_at(farm.save_dir).is_empty():
  push_error("Pass --test and a fresh absolute --save-dir")
  quit(2)
  return false
 capture=DisplayServer.get_name()!="headless" and "--"+tag+"-shots" in OS.get_cmdline_user_args()
 if capture:
  root.mode=Window.MODE_WINDOWED
  root.size=Vector2i(900,600) if "--compact" in OS.get_cmdline_user_args() else Vector2i(1280,800)
 print(tag.to_upper(),"_PID ",OS.get_process_id())
 farm.minute=625.;farm.weather="sun";farm.weather_mode="sun";farm.muted=true
 game=load("res://scenes/main.tscn").instantiate()
 root.add_child(game)
 current_scene=game
 while not game._world_ready:await process_frame
 game.selected_view=game.PlayView.FIRST if tag=="p2" else game.PlayView.THIRD
 game._apply_play_view()
 game.set_process(false)
 game.set_process_input(false)
 for i in 4:await process_frame
 game.hud._fit_layout()
 game.hud._process(7.)
 rod=game.fishing
 rod.simple_mode=false # This regression exercises the optional precision controls.
 rod.rng.seed=30571
 return true

func run() -> void:
 if not await prepare("p1"):return
 var field: Node3D=game.field_control
 var creek: Dictionary=rod.spots[0]
 field.position=creek.stand
 field.avatar.reset_feet()
 field.interact()
 check(rod.stage==rod.Stage.PREP,"creek session")
 var state: int=rod.rng.state
 var patch_id: String=rod.school_id
 rod._choose_school()
 check(rod.school_id==patch_id and rod.rng.state==state,"stable school and no catch RNG spent")
 var day_rate: float=rod.Ecology.activity("shore")
 var original_day: int=farm.day
 farm.minute=1420.
 farm.progress_data[rod.Ecology.PATCH_KEY]={"id":rod.spot.id,"bait":"worm","until":rod.Ecology.clock()+90}
 farm.day+=1
 farm.minute=30.
 check(rod.Ecology.chum_at(rod.spot)=="worm","patch survives midnight")
 farm.minute=70.
 check(rod.Ecology.patch().is_empty(),"midnight expiry uses day and minute")
 farm.progress_data.erase(rod.Ecology.PATCH_KEY)
 farm.day=original_day
 farm.minute=425.
 rod.ui.update_goal(1.)
 check(rod.Ecology.activity("shore")>day_rate and "清晨" in rod.ui.fishing_forecast.text,"dawn")
 var dry: Dictionary=rod.forecast()
 farm.weather="rain"
 rod.ui.update_goal(1.)
 var rainy: Dictionary=rod.forecast()
 check(not dry.has("moon") and rainy.has("moon") and rainy.has("carp"),"rain unlocks fish")
 check(not rainy.has("king") and rod.rng.state==state,"habitat not bypassed")
 key(KEY_G)
 check(rod.Ecology.patch().is_empty(),"base bait cannot make groundbait")
 rod.begin_charge()
 rod.cast_power=rod.target_power()
 rod.ui.update_cast_strength()
 check(rod.preview_ring.visible and "精准" in rod.ui.power_label.text,"precision sweet spot")
 await picture("01-creek")
 rod.ui._cancel_input()
 check(not rod.preview_ring.visible and rod.stage==rod.Stage.PREP,"cancel hides projection")
 var school=game.world.details.stream_school
 var near: Dictionary=school.fish[0]
 var prior: Vector2=near.p
 school.react(prior,false)
 check(near.p==prior and near.get("surge",0.)>0.,"startle steers rather than teleporting")
 school.react(prior,true)
 check(near.get("surge",1.)==0. and near.p==prior,"feeding calms the shoal")
 rod.begin_charge()
 rod.cast_power=rod.target_power()
 rod.release_cast()
 for i in 63:rod._step_line(DT)
 rod.nudge_bait()
 check(rod.wait_time>=rod.FIRST_BITE,"early twitch keeps two full taps after settling")
 rod.stop()
 game.selected_view=game.PlayView.FIRST
 game._apply_play_view()
 var harbor: Node3D=game.world.lake_harbor
 harbor.board(field)
 var center: Vector2=rod.Wilds.LAKE_CENTRE
 harbor.boat.position.x=center.x
 harbor.boat.position.z=center.y
 harbor.float_during_fishing(.01)
 field.first_person.sync_camera()
 field._update_prompt()
 field.interact()
 if check(rod.stage==rod.Stage.PREP and rod.spot.kind=="lake","lake session"):
  await lake()
 steer(KEY_NONE)
 if rod.stage!=rod.Stage.IDLE:rod.stop()
 harbor.disembark(true)
 game.queue_free()
 for i in 4:await process_frame
 print("FISHING_P1 ",checks-failures,"/",checks)
 quit(int(failures>0))

func lake() -> void:
 var places: Array=rod.cast_points.filter(func(p):return p.zone=="deep")
 if not check(not places.is_empty(),"lake has deep cast"):return
 var deep: Dictionary=places[0]
 farm.minute=1210.
 rod.Gear.data().rods.deep=true
 rod.Gear.equip_rod("deep")
 farm.lots.add("corn",2)
 farm.lots.add("wheat",1)
 check(rod.Gear.cook_bait("mash") and rod.Gear.data().bait.mash==5,"craft five portions in kitchen")
 rod.select_point(deep)
 rod.select_method("bottom")
 rod.bait_choice="mash"
 rod.ui.update_tackle()
 check(rod.first_person,"session inherits first-person camera")
 var old_status: int=farm._save_slot.status
 farm._save_slot.status=farm.SaveSlot.Status.CHANGED
 key(KEY_G)
 check(rod.Gear.data().bait.mash==5 and rod.Ecology.patch().is_empty(),"failed write rolls back patch and bait")
 farm._save_slot.status=old_status
 key(KEY_G)
 check(rod.Gear.data().bait.mash==4 and rod.Ecology.chum_at(deep)=="mash" and rod.school_id==deep.id,"one real bait pins school")
 key(KEY_G)
 check(rod.Gear.data().bait.mash==4,"no duplicate spend")
 check(farm.load_game(false,false) and rod.Ecology.chum_at(deep)=="mash","patch survives reload")
 check(rod.Ecology.chum_at(rod.cast_points[0])=="","patch is local")
 var now: float=farm.minute
 farm.minute+=90.
 check(rod.Ecology.patch().is_empty(),"patch expires")
 farm.minute=now
 farm.weather="sun"
 var fed: Dictionary=rod._catch_table(deep,.85)
 var active_patch: Dictionary=rod.Ecology.patch()
 farm.progress_data.erase(rod.Ecology.PATCH_KEY)
 var unfed: Dictionary=rod._catch_table(deep,.85)
 farm.progress_data[rod.Ecology.PATCH_KEY]=active_patch
 # The same weather, rig, stock and school; only the patch has expired.
 check(fed.carp/unfed.carp>fed.trout/unfed.trout,"chum favors matching species")
 check(not rod.Ecology.royal_ready(deep,"bottom"),"day gate")
 farm.minute=1260.
 check(rod.Ecology.royal_ready(deep,"bottom") and not rod.Ecology.royal_ready(deep,"float"),"night gate and method")
 farm.minute=now
 farm.weather="rain"
 rod.ui.update_goal(1.)
 check(rod.forecast()=={"king":1.} and rod._catch_table(deep,.90).size()>1,"gold-only challenge")
 check(rod.ui.chum_button.disabled and "鱼王就绪" in rod.ui.method_help.text,"conditions readable")
 rod.begin_charge()
 rod.cast_power=.02
 rod.ui.update_cast_strength()
 check(not rod.preview_ring.visible and "离船太近" in rod.ui.power_label.text,"hull preview")
 rod.release_cast()
 check(rod.stage==rod.Stage.PREP and rod.Gear.data().bait.mash==4,"no bait spent on invalid cast")
 rod.begin_charge()
 rod.cast_power=rod.target_power()
 rod.ui.update_cast_strength()
 var projected: Vector3=rod.preview_ring.position-Vector3.UP*.032
 await picture("02-king-cast")
 rod.release_cast()
 if not check(rod.stage==rod.Stage.CAST and rod.king_fight and rod.fish=="king" and rod.length_cm>=76.,"hook a trophy"):return
 check(projected.distance_to(rod.spot.water)<.001 and not rod.preview_ring.visible,"preview is actual landing")
 check(rod.Gear.data().bait.mash==3,"cast consumes separate bait")
 rod.stop()
 check(not rod.Creel.king_today(),"cancel awards no crown")
 rod.start(rod.game.world.lake_harbor.fishing_spot())
 rod.select_point(deep)
 rod.select_method("bottom")
 check(rod.first_person,"session inherits first-person camera")
 rod.begin_charge()
 rod.cast_power=rod.target_power()
 rod.release_cast()
 for i in 750:
  if rod.stage==rod.Stage.BITE:break
  rod._step_line(DT)
 if not check(rod.stage==rod.Stage.BITE and rod.king_fight,"retry with same chum"):return
 rod.handle_mouse(true)
 var missed:=false
 var horizontal:=false
 var stalled:=false
 for i in 2200:
  if rod.stage!=rod.Stage.FIGHT:break
  rod.handle_mouse(rod.tension<rod.target)
  var direction: Vector2=rod.pull_direction
  if rod.progress>=rod.REEL_LIMIT and rod.fish_energy<=rod.ENERGY_GATE:stalled=true
  if direction==Vector2.DOWN and not missed:
   if rod.elapsed>rod._run_start+.15:
    missed=true
    await picture("03-dive")
  if direction==Vector2.ZERO or not stalled:steer(KEY_NONE)
  elif direction==Vector2.DOWN:steer(KEY_UP)
  elif direction.x!=0.:
   if not horizontal:await picture("04-dash")
   horizontal=true
   steer(KEY_LEFT if direction.x>0 else KEY_RIGHT)
  rod._step_line(DT)
 steer(KEY_NONE)
 check(stalled and missed,"ordinary winding alone cannot skip counters")
 if not check(rod.stage==rod.Stage.LAND and horizontal and rod.king_counters==2,"recover from missed runs, counter both"):return
 for i in 80:
  if rod.stage==rod.Stage.RESULT:break
  rod._step_line(DT)
 if not check(rod.stage==rod.Stage.RESULT and rod.catch_data.get("crown",false),"crown on real catch"):return
 await picture("05-crown")
 var xp: int=rod.Gear.data().xp
 var stock: int=rod.Creel.available(deep)
 farm._save_slot.status=farm.SaveSlot.Status.CHANGED
 check(not rod.decide(false) and not rod.Creel.king_today() and rod.Gear.data().xp==xp,"receipt rollback")
 farm._save_slot.status=old_status
 check(rod.decide(false) and rod.Creel.king_today() and rod.catch_data.crown_xp==25,"release earns crown")
 var after: int=rod.Gear.data().xp
 check(rod.decide(true) and rod.Gear.data().xp==after and rod.Creel.available(deep)==stock,"no double receipt")
 check(farm.load_game(false,false) and rod.Creel.record_for("king").crowns==1,"crown persisted")
 check(not rod.Ecology.royal_ready(deep,"bottom"),"daily cap")
 var ordinary: Dictionary=rod.Creel.landed("king",55.)
 check(rod.Creel.settle(ordinary,deep,true,Vector3.ZERO) and rod.Creel.king_today(),"normal carp preserves crown")
 farm.day+=1
 check(not rod.Creel.king_today(),"new day reopens challenge")
 var second: Dictionary=rod.Creel.landed("king",79.)
 second.crown=true
 check(rod.Creel.settle(second,deep,true,Vector3.ZERO) and second.crown_xp==25 and rod.Creel.record_for("king").crowns==2,"keeping also earns crown")
 rod.stop()
 rod.ui.open_book()
 var king: Button=rod.ui.book.find_child("FishWater_king",true,false)
 king.button_pressed=true
 king.pressed.emit()
 check(rod.ui.rows.columns==1 and "累计 2 尾" in rod.ui.book_summary.text,"book lists actual trophies")
 await picture("06-book")
 check(rod.ui.rows.get_child(0).size.x>=rod.ui.rows.size.x*.95,"challenge uses full book width")
 var all: Button=rod.ui.book.find_child("FishWater_all",true,false)
 all.pressed.emit()
 check(rod.ui.rows.columns==2 and rod.ui.rows.get_child_count()==rod.Catalog.SPECIES.size(),"return to ordinary collection")
