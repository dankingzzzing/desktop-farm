extends SceneTree
const Week=preload("res://scripts/kitchen_week.gd")
const Seq=preload("res://scripts/kitchen_sequences.gd")
var farm
var ui
var count:=0
var failures:=0
func _initialize():
 create_timer(175).timeout.connect(func():push_error("TIMEOUT");quit(90))
 call_deferred("run")
func check(ok:bool,name:String):
 count+=1
 if not ok:
  failures+=1
  push_error("FAIL "+name)
 print(("PASS " if ok else "FAIL ")+name)
func inventory_matches(a:Dictionary,b:Dictionary) -> bool:
 # JSON roundtrip may decode integral amounts as floats. Compare every key and count.
 var identical:=true
 for key in a.keys()+b.keys():
  if int(a.get(key,0))!=int(b.get(key,0)):
   identical=false
   print("INVENTORY_DIFF ",key," actual=",a.get(key,0)," wanted=",b.get(key,0))
 return identical
func event(code:int,down:bool):
 var e=InputEventKey.new()
 e.keycode=code
 e.pressed=down
 ui.steps.handle_key(e)
func driving(g,limit:=10000,fail_first:bool=false):
 # Real gameplay input/state progression at deterministic time increments.
 # fail_first is explicit injected invalid-score receipt in the first stage.
 g.set_process(false)
 if fail_first and g.step==0 and not g.stage_done:
  for _i in g._quota():g._hit(0,null)
 for i in limit:
  if g.ended:break
  var kind:String=g.route[g.step]
  if not g.stage_done:
   if kind=="heat":event(KEY_SPACE,g.value<g._heat_center())
   elif kind=="flip":
    event(g.KEYS[g.pattern[g.beat]],true)
   elif kind=="mince" or absf(g.pointer-(g.salt_target if kind=="salt" else .50))<.025:
    event(KEY_SPACE,true)
    event(KEY_SPACE,false)
  g._process(.02)
 g._process(.30)
 check(g.ended,"whole chain ended "+g.dish)
func settle_pot():
 farm.kitchen.tick(farm,200.)
 check(farm.kitchen_data.is_empty(),"pot served")
func launch(key:String,period:int=-1,practice:bool=false,repeat:bool=false,amount:int=1):
 var food:Dictionary=farm.kitchen.RECIPES[key].ingredients
 var method:String=farm.kitchen.Methods.preferred(key)
 check(ui.steps.play_round(key,amount,food,method,period,false,practice,repeat),"launch "+key+" / "+str(period))
 var g=ui.steps.supper
 assert(is_instance_valid(g))
 g.set_process(false)
 return g
func run():
 farm=root.get_node("Farm")
 var args=Array(OS.get_cmdline_user_args())
 var folder:String=farm.save_dir
 if not farm.test_mode or not args.any(func(arg):return arg.begins_with("--save-dir=")) or not DirAccess.get_files_at(folder).is_empty() or not DirAccess.get_directories_at(folder).is_empty():quit(91);return
 farm.muted=true
 farm.construction.data().levels["kitchen"]=1
 for id in farm.kitchen.INGREDIENTS:farm.lots.add(id,300,{"stars":3,"variant":"plain"})
 check(farm.save_game(),"initial isolated save")
 change_scene_to_file("res://scenes/main.tscn")
 await scene_changed
 while not current_scene._world_ready:await process_frame
 for _i in 5:await process_frame
 ui=current_scene.hud.kitchen_ui
 ui.open()
 var ids:Array=farm.kitchen.RECIPES.keys()
 check(ids.size()==42,"42 recipe definitions")
 check(Seq.NORMAL.keys()==ids and Seq.CHALLENGE.keys()==ids,"route keys match 42 recipes")
 var challenges:Dictionary={}
 var route2:=0
 var route3:=0
 for key in ids:
  var normal:Array=farm.kitchen.routes_for(key)
  var challenge_route:Array=farm.kitchen.routes_for(key,{},"",true)
  route2+=1 if normal.size()==2 else 0
  route3+=1 if normal.size()==3 else 0
  var kinds:=["salt","heat","mince","cut","flip"]
  check(normal.size() in [2,3] and normal.all(func(n):return n in kinds) and normal.all(func(n):return normal.find(n)==normal.rfind(n)),"normal distinct known operations "+key)
  check(challenge_route.size()==5 and kinds.all(func(k):return k in challenge_route),"challenge contains all operations "+key)
  var signature:=JSON.stringify(challenge_route)
  check(not challenges.has(signature),"unique challenge route "+key)
  challenges[signature]=key
 print("ROUTE COUNTS "+str(route2)+"/"+str(route3)+"; challenge "+str(challenges.size()))
 var key:String=ids[4]
 var before:Dictionary=farm.inventory.duplicate(true)
 var weekly_before:Dictionary=Week.ledger(farm).duplicate(true)
 var g=launch(key)
 var ticket:RefCounted=ui.steps.ticket
 var bad_stage:Dictionary={g.route[0]:100}
 check(not farm.kitchen.record_round_stage(ticket,g.route[1],100),"reject out of sequence")
 check(not farm.kitchen.submit_round(farm,ticket,bad_stage).accepted,"reject partial early direct receipt")
 check(not farm.kitchen.submit_manual_score(farm,ticket,100).accepted,"reject legacy score override")
 check(not farm.kitchen.submit_manual_result(farm,ticket,{"done":100,"handling":100,"flavor":100,"plate":100}).accepted,"reject legacy result override")
 g._submit()
 check(farm.inventory==before and farm.kitchen_data.is_empty(),"reject early visual submit")
 g._hit(0,null)
 ui.steps.cancel()
 check(farm.inventory==before and Week.ledger(farm)==weekly_before and not farm.kitchen.manual_active(ticket),"cancel no inventory or reward")
 g=launch(key)
 driving(g,10000,true)
 check(g._score()>=60 and not g._passed(),"failed stage cannot be offset by aggregate")
 g._submit()
 check(farm.inventory==before and farm.kitchen_data.is_empty(),"failed stage no output")
 event(KEY_SPACE,true)
 event(KEY_SPACE,false)
 check(g.step==0 and g.ratings.is_empty() and not g.ended,"retry restarts entire sequence")
 driving(g)
 check(g._passed(),"retry successful")
 check(farm.inventory==before and farm.kitchen_data.is_empty(),"all steps no consume until confirm")
 # Actual save failure on final confirmation, followed by retry.
 var save_dir:String=farm.save_dir
 farm.save_dir=save_dir.path_join("missing/path")
 g._submit()
 farm.save_dir=save_dir
 check(g.retry_save and farm.inventory==before and farm.kitchen_data.is_empty(),"failed reserve rolls back inventory and retains result")
 g._submit()
 check(not farm.kitchen_data.is_empty() and farm.kitchen_data.recipe==key,"retry confirms exactly one pot")
 var reserved:Dictionary=farm.inventory.duplicate(true)
 g._submit()
 check(farm.inventory==reserved,"repeat submit no second debit")
 check(farm.load_game(false),"restore submitted job")
 check(farm.kitchen_data.recipe==key and inventory_matches(farm.inventory,reserved),"submitted work persists")
 farm.save_dir=save_dir.path_join("missing/path")
 farm.kitchen.tick(farm,200.)
 farm.save_dir=save_dir
 check(not farm.kitchen_data.is_empty() and inventory_matches(farm.inventory,reserved) and not farm.recipe_book.has(key),"failed serving rollback retains pot")
 settle_pot()
 check(farm.inventory[key]==before.get(key,0)+1 and farm.recipe_book.has(key),"successful retry delivers once")
 farm.kitchen.tick(farm,200.)
 check(farm.inventory[key]==before.get(key,0)+1,"no repeat delivery")
 check(farm.load_game(false) and farm.kitchen_data.is_empty() and farm.inventory[key]==before.get(key,0)+1,"reload completed pot stable")
 # Every real recipe, actual game keys, score/settlement. Prior recipe repeats too.
 for dish in ids:
  var prior:Dictionary=farm.inventory.duplicate(true)
  g=launch(dish)
  driving(g)
  check(g._passed() and g.ratings.size()==Seq.NORMAL[dish].size(),"all required ratings "+dish)
  check(farm.inventory==prior,"no early debit "+dish)
  g._submit()
  check(farm.kitchen_data.get("recipe","")==dish,"recipe reserved "+dish)
  for item in farm.kitchen.RECIPES[dish].ingredients:
   check(farm.inventory[item]==prior[item]-farm.kitchen.RECIPES[dish].ingredients[item],"one ingredient debit "+dish+"/"+item)
  settle_pot()
  check(farm.recipe_book.has(dish) and farm.inventory[dish]==prior.get(dish,0)+1,"unlocked and delivered "+dish)
  await process_frame
 check(farm.recipe_book.size()==42,"42 dishes discovered")
 # Quick repeat remains known-only and batches require full mastery.
 var food:Dictionary=farm.kitchen.RECIPES[key].ingredients
 var method:String=farm.kitchen.Methods.preferred(key)
 farm.recipe_mastery[key]=25
 check(not ui.steps.play_round(key,2,food,method,-1,false,false,true),"below mastery no repeat batch")
 before=farm.inventory.duplicate(true)
 g=launch(key,-1,false,true)
 driving(g)
 g._submit()
 settle_pot()
 check(farm.inventory[key]==before[key]+1 and farm.recipe_mastery[key]==25,"repeat single chain no extra mastery")
 farm.recipe_mastery[key]=100
 before=farm.inventory.duplicate(true)
 g=launch(key,-1,false,true,3)
 driving(g)
 g._submit()
 settle_pot()
 check(farm.inventory[key]==before[key]+3,"one chain per three-portion batch")
 for item in food:check(farm.inventory[item]==before[item]-food[item]*3,"batch ingredient count "+item)
 # Formal recipe practice uses same chain, no goods/points/consumption.
 before=farm.inventory.duplicate(true)
 weekly_before=Week.ledger(farm).duplicate(true)
 g=launch(key,-1,true)
 driving(g)
 g._submit()
 check(farm.inventory==before and farm.kitchen_data.is_empty() and weekly_before==Week.ledger(farm),"practice no goods or rewards")
 # Unknown free recipe uses fallback route without id/score bypass.
 var selection:Dictionary={"carrot":1,"strawberry":1}
 var fallback:String=farm.kitchen.match_recipe(selection,"pot")
 check(fallback=="hodgepodge","known-invalid free recipe")
 check(ui.steps.play_round(fallback,1,selection,"pot",-1,true),"unknown fallback play")
 g=ui.steps.supper
 driving(g)
 check(g._passed() and g.route.size() in [2,3],"unknown fallback complete")
 g._submit()
 settle_pot()
 # All six currently scheduled recipes are challenged by successive weekly rotation.
 var distinct:Dictionary={}
 for i in 6:
  farm.day=i*7+1
  var p:int=Week.week(farm)
  var target:String=Week.menu(farm,p)[6]
  var route:Array=farm.kitchen.routes_for(target,{},"",true)
  check(not distinct.has(JSON.stringify(route)),"weekly challenge distinct "+str(p))
  distinct[JSON.stringify(route)]=target
  before=farm.inventory.duplicate(true)
  var points:int=int(Week.ledger(farm).get("points",0))
  g=launch(target,p)
  var ct:RefCounted=ui.steps.ticket
  check(not farm.kitchen.submit_challenge_round(farm,ct,{route[0]:100}).accepted,"no early challenge reward")
  if i==0:
   driving(g,10000,true)
   check(g._score()>=80 and not g._passed(),"challenge 80 average with failed stage rejected")
   g._submit()
   check(int(Week.ledger(farm).get("points",0))==points,"zero failed challenge reward")
   event(KEY_SPACE,true);event(KEY_SPACE,false)
  driving(g)
  check(g._passed() and g.ratings.size()==5,"all 5 weekly stages valid")
  if i==0:
   farm.save_dir=save_dir.path_join("missing/path")
   g._submit()
   farm.save_dir=save_dir
   check(g.retry_save and int(Week.ledger(farm).get("points",0))==points,"failed challenge save no reward/retry preserved")
  g._submit()
  check(farm.inventory==before and farm.kitchen_data.is_empty(),"challenge no goods/ingredients")
  check(int(Week.ledger(farm).get("points",0))==points+35,"exact 35 reward")
  g._submit()
  check(int(Week.ledger(farm).get("points",0))==points+35,"duplicate submit no extra reward")
  check(not ui.steps.play_round(target,1,farm.kitchen.RECIPES[target].ingredients,farm.kitchen.Methods.preferred(target),p),"weekly challenge already claimed")
  await process_frame
 check(farm.load_game(false),"weekly save reload")
 check(Week.current(farm).get("challenge",false),"last challenge receipt persists")
 print("CHAIN_RESULT checks="+str(count)+" failures="+str(failures))
 quit(0 if failures==0 else 1)
