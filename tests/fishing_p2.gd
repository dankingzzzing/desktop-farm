extends "res://tests/fishing_p1.gd"

# --headless --script res://tests/fishing_p2.gd -- --test --save-dir=<fresh absolute dir>
# Optional rendered proof with --p2-shots [--compact].
var derby: GDScript
const Catalog=preload("res://scripts/fish_catalog.gd")

func run() -> void:
 if not await prepare("p2"):return
 derby=rod.Creel.Derby
 var field: Node3D=game.field_control
 var gear: Dictionary=rod.Gear.data()
 gear.rods.spinner_rod=true
 rod.Gear.equip_rod("spinner_rod")
 gear.bait={"spinner":1,"fruit":3,"clear":3}
 check(Catalog.SPECIES.size()==19,"three new portraits")
 check(Catalog.pursuit("creek","open","lure","spinner",540.,false)=="","dawn boundary")
 check(Catalog.pursuit("pond","shore","float","fruit",600.,true)=="sunset","rain alternate")
 check(Catalog.pursuit("lake","open","lure","clear",359.,false)=="aurora","pre dawn")
 check(Catalog.pursuit("lake","open","lure","clear",360.,false)=="","night boundary")
 check(Catalog.pursuit("pond","shore","bottom","fruit",1100.,false)=="","wrong method")
 check(Catalog.pursuit("pond","shore","float","dough",1100.,false)=="","wrong bait")
 check(Catalog.pursuit("pond","deep","float","fruit",1100.,false)=="","wrong habitat")
 var school=game.world.pond_school
 var near: Dictionary=school.fish[0]
 var prior: Vector2=near.p
 school.follow(prior+Vector2(.34,0),true)
 check(near.get("pursuit",0.)>0. and near.sprint and near.p==prior,"schools pursue without snapping")
 school.react(prior,false)
 school.follow(prior+Vector2(.35,0),true)
 check(near.pursuit==0. and near.surge>0.,"fleeing has priority")
 var initial: int=farm.coins
 var harbor: Node3D=game.world.lake_harbor
 for id in ["jade","sunset","aurora"]:
  var spec: Dictionary=Catalog.SPECIES[id]
  var kind: String=spec.waters[0]
  farm.minute={"jade":432.,"sunset":1075.,"aurora":1250.}[id]
  var avatar_mesh: GeometryInstance3D=field.avatar.find_children("*","GeometryInstance3D",true,false).filter(func(part):return not field.avatar.rod.is_ancestor_of(part))[0]
  var layers:=avatar_mesh.layers
  var shadow:=avatar_mesh.cast_shadow
  if kind=="lake":
   harbor.board(field)
   var center: Vector2=rod.Wilds.LAKE_CENTRE
   harbor.boat.position.x=center.x
   harbor.boat.position.z=center.y
   harbor.float_during_fishing(.01)
   field.first_person.sync_camera()
   field._update_prompt()
   field.interact()
  else:
   var place: Dictionary=rod.spots.filter(func(p):return p.kind==kind)[0]
   field.position=place.stand
   field.avatar.reset_feet()
   # Simulated fast travel bypasses the walk from spawn. Let the renderer
   # retire the player's former light associations before hiding body meshes.
   if capture:
    for frame in 2:await RenderingServer.frame_post_draw
   rod.start(place)
  print("P2_WATER ",id)
  if check(rod.stage==rod.Stage.PREP,"start "+id):await visit(id)
  check(avatar_mesh.layers==layers and avatar_mesh.cast_shadow==GeometryInstance3D.SHADOW_CASTING_SETTING_SHADOWS_ONLY,"first person retains shadow and light layers")
  if rod.stage!=rod.Stage.IDLE:rod.stop()
  check(avatar_mesh.cast_shadow==shadow and avatar_mesh.layers==layers,"restore visibility on exit")
  if capture:
   for frame in 2:await RenderingServer.frame_post_draw
  if kind=="lake":harbor.disembark(true)
  check(not is_instance_valid(rod.follower) and not rod.cast_wake._trailing,"all effects cleared")
  check(field.avatar.tip_recoil==0. and rod._tip_load==0.,"rod at rest")
 check(rod.Gear.data().bait.spinner==1 and rod.Gear.data().bait.fruit==2 and rod.Gear.data().bait.clear==2,"bait consumed once")
 print("P2_STANDINGS")
 if capture:
  rod.ui.open_book()
  var event: Button=rod.ui.book.find_child("FishWater_derby",true,false)
  event.button_pressed=true
  event.pressed.emit()
  await picture("06-daily")
  game.hud.close_modals()
 var data: Dictionary=derby.today()
 check(data.rows.size()==3 and data.tier>=2,"three distinct species")
 var before: int=derby.total(data)
 var weak: Dictionary=derby.enter(rod.Creel.landed("minnow",7.),"creek")
 check(weak.gain==0 and derby.total(weak.data)==before,"fourth place below cutoff")
 for id in ["jade","sunset","aurora"]:
  var spec: Dictionary=Catalog.SPECIES[id]
  var receipt: Dictionary=rod.Creel.landed(id,spec.length.y)
  check(rod.Creel.settle(receipt,{"id":"extra","kind":spec.waters[0]},false,Vector3.ZERO),"record improvement")
 data=derby.today()
 check(data.tier==3 and data.wins==1 and data.rows.size()==3 and data.best>=before,"gold and personal best")
 check(farm.coins-initial==75,"each medal paid exactly once")
 print("P2_RELOAD")
 check(farm.load_game(false,false),"load save")
 check(derby.today()==data,"standings reloaded: %s vs %s"%[data,derby.today()])
 rod.ui.open_book()
 for tab in ["derby","rare","all"]:
  var button: Button=rod.ui.book.find_child("FishWater_"+tab,true,false)
  button.button_pressed=true
  button.pressed.emit()
  await picture("book-"+tab)
  var expected: int={"derby":1,"rare":3,"all":19}[tab]
  check(rod.ui.rows.get_child_count()==expected,tab+" entries")
  check(rod.ui.rows.size.x<=rod.ui.rows.get_parent().size.x+.5,"no clipped columns "+tab)
 game.hud.close_modals()
 var best: int=derby.today().best
 var paid: int=farm.coins
 var smaller: Dictionary=rod.Creel.landed("jade",25.)
 check(rod.Creel.settle(smaller,{"id":"stream","kind":"creek"},false,Vector3.ZERO),"smaller release")
 check(derby.total(derby.today())==best and farm.coins==paid and derby.today().wins==1,"no replay after loading")
 var prior_day: String=derby.water()
 farm.day+=1
 check(derby.today().rows.is_empty() and derby.water()!=prior_day and derby.today().tier==0,"new contest")
 check(derby.today().best==data.best and derby.today().wins==1,"hall of fame")
 if capture:
  print("P2_FINISH_RENDER")
  for i in 3:await RenderingServer.frame_post_draw
 print("P2_SHUTDOWN")
 game.queue_free()
 for i in 5:await process_frame
 print("FISHING_P2 ",checks-failures,"/",checks)
 quit(int(failures>0))

func visit(id: String) -> void:
 var spec: Dictionary=Catalog.SPECIES[id]
 var points: Array=rod.cast_points.filter(func(p):return p.zone==spec.zones[0])
 if not check(not points.is_empty(),"reachable "+id):return
 rod.select_point(points[0])
 if id=="sunset":
  check(rod._deck.has_area() and rod._shore("pond",rod._deck.get_center())>=0.,"planks cannot be fished")
  check(rod._shore("pond",Vector2(rod.spot.water.x,rod.spot.water.z))<-.30,"shore fish visible beyond boards")
 rod.select_method(spec.method)
 rod.bait_choice=spec.baits[0]
 rod.ui.update_tackle()
 check(rod.first_person,"session inherits first-person camera")
 check(not rod.forecast().has(id) and spec.name in rod.ui.method_help.text,"hunt only "+id)
 if id=="jade":
  for i in 30:rod._load_rod(DT,.86,.83)
  var avatar: Node3D=rod.farmer.avatar
  check(avatar.rod_load>.75 and absf(avatar.rod_side_load)>.1,"sustained load")
  for i in 4:rod._load_rod(DT,0.)
  check(avatar.tip_recoil>.03,"tip lags release")
  for i in 80:rod._load_rod(DT,0.)
  check(absf(avatar.tip_recoil)<.001,"damped settling")
  rod.begin_charge()
  rod.cast_power=rod.target_power()+.05
  rod.release_cast()
  check(rod.stage==rod.Stage.CAST and rod.cast_accuracy<1. and rod.pursuing=="","outside gold keeps ordinary fish")
  rod.stop()
  rod.start(rod.spots[0],true)
  rod.select_point(points[0])
  rod.select_method(spec.method)
  rod.bait_choice=spec.baits[0]
  rod.begin_charge()
  rod.cast_power=rod.target_power()
  rod.release_cast()
  var ordinary: String=rod.fish
  for i in 216:rod._step_line(DT)
  check(not rod.in_pursuit() and rod.fish==ordinary,"miss keeps ordinary draw")
  rod.stop()
  rod.start(rod.spots[0],true)
  rod.select_point(points[0])
  rod.select_method(spec.method)
  rod.bait_choice=spec.baits[0]
  rod.ui.update_tackle()
 rod.begin_charge()
 rod.cast_power=rod.target_power()
 rod.ui.update_cast_strength()
 if id=="sunset":await picture("01-tackle")
 rod.release_cast()
 if not check(rod.stage==rod.Stage.CAST and rod.pursuing==id,"rare attraction "+id):return
 var state: int=rod.rng.state
 for i in 82:rod._step_line(DT)
 key(KEY_Q)
 check(not rod.bait_nudged and rod.fish!=id,"early twitch ignored")
 var trail:=false
 for i in 56:
  rod._step_line(DT)
  trail=trail or rod.cast_wake._trailing
 check(trail,"water follows swimmer")
 if not check(rod.in_pursuit() and "追饵" in rod.ui.title.text and rod.follower.visible,"timed hint "+id):return
 if id=="sunset":await picture("02-pursuit")
 if id=="jade":await picture("creek-pursuit")
 var hooked: Node3D=rod.follower
 if id=="sunset":
  check(hooked.position.x<rod.bobber.position.x,"approach from open pond")
 key(KEY_Q)
 check(rod.fish==id and rod.rng.state==state and not rod.in_pursuit(),"earned upgrade without reroll")
 for i in 100:
  if rod.stage==rod.Stage.BITE:break
  rod._step_line(DT)
 if not check(rod.stage==rod.Stage.BITE and not rod.cast_wake._trailing,"actual hook window"):return
 rod.handle_mouse(true)
 check(rod.catch_model==hooked and rod.follower==null,"same fish from approach to fight")
 var splash:=false
 for i in 2100:
  if rod.stage!=rod.Stage.FIGHT:break
  rod.handle_mouse(rod.tension<rod.target)
  var direction: Vector2=rod.pull_direction
  if direction==Vector2.ZERO:steer(KEY_NONE)
  elif direction.x!=0.:steer(KEY_LEFT if direction.x>0 else KEY_RIGHT)
  else:steer(KEY_UP if direction.y>0 else KEY_DOWN)
  rod._step_line(DT)
  if not splash and rod._splash_age>.06 and rod._splash_age<.10:
   splash=true
   if id!="jade":await picture(id+"-splash")
 steer(KEY_NONE)
 if not check(rod.stage==rod.Stage.LAND,"land "+id):return
 for i in 80:
  if rod.stage==rod.Stage.RESULT:break
  rod._step_line(DT)
 if not check(rod.stage==rod.Stage.RESULT and rod.catch_data.species==id,"receipt "+id):return
 if id=="sunset":await picture("04-catch")
 var status: int=farm._save_slot.status
 var cash: int=farm.coins
 var standings: Dictionary=derby.today()
 farm._save_slot.status=farm.SaveSlot.Status.CHANGED
 check(not rod.decide(false) and farm.coins==cash and derby.today()==standings,"rollback "+id)
 farm._save_slot.status=status
 check(rod.decide(id=="sunset") and "钓鱼赛" in rod.ui.result_text.text,"post scores "+id)
 cash=farm.coins
 check(rod.decide(false) and farm.coins==cash,"no duplicate payment")
 if id=="sunset":await picture("05-points")
