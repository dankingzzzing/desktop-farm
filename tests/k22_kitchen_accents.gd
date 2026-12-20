extends SceneTree

const Accents=preload("res://scripts/kitchen_accents.gd")
const Methods=preload("res://scripts/cooking_methods.gd")
const Storage=preload("res://scripts/farm_storage.gd")
const MARKS={"done":94,"handling":94,"flavor":94,"plate":94}
var farm:Node
var k
var checks:=0
var failed:=0

func _initialize() -> void:
 call_deferred("run")

func check(value:bool,why:String) -> void:
 checks+=1
 if not value:
  failed+=1
  push_error(why)

func start_bowl(food:Dictionary,amount:=1):
 return k.begin_experiment(farm,food,amount,"mix")

func ledger() -> Array:
 return [farm.inventory,farm.inventory_lots,farm.recipe_book,farm.recipe_mastery,farm.cooking_trials,farm.progress_data.get("xp",0),farm.coins,farm.seeds].duplicate(true)

func run() -> void:
 farm=root.get_node("Farm")
 var args:=Array(OS.get_cmdline_user_args())
 if not farm.test_mode or not args.any(func(v):return v.begins_with("--save-dir=") and v.length()>11) or not DirAccess.get_files_at(farm.save_dir).is_empty() or not DirAccess.get_directories_at(farm.save_dir).is_empty():
  push_error("Use --test with a new isolated --save-dir.")
  quit(2)
  return
 print("QA_PID ",OS.get_process_id())
 k=farm.kitchen
 farm.set_process(false)
 farm.construction.data().levels.kitchen=1
 for key in Accents.NOTES:
  var base: Dictionary=k.RECIPES[key].ingredients
  var method:=Methods.preferred(key)
  check(k.match_recipe(base,method)==key,key+" classic")
  for id in Accents.NOTES[key]:
   var food:=base.duplicate()
   food[id]=1
   check(k.match_recipe(food,method)==key,key+" accepts "+id)
   check(k.accent_for(key,food)==id,key+" identifies "+id)
   check(k.match_recipe(food)=="hodgepodge",key+" no automatic variant")
   check(k.match_recipe(food,"steam")=="hodgepodge",key+" wrong cookware")
   food[id]=2
   check(k.match_recipe(food,method)=="hodgepodge",key+" excessive accent")
   food[id]=1
   food.erase(base.keys()[0])
   check(k.accent_for(key,food).is_empty(),key+" no substitution")
 var classic:Dictionary=k.RECIPES.veggie_salad.ingredients.duplicate()
 var carrot:=classic.merged({"carrot":1})
 var egg:=classic.merged({"egg":1})
 check(k.match_recipe(egg.merged({"carrot":1}),"mix")=="hodgepodge","no stacked bonus")
 for id in classic:farm.lots.add(id,15)
 farm.inventory.erase("carrot")
 farm.inventory_lots.erase("carrot")
 var before:=ledger()
 check(start_bowl(carrot)==null and ledger()==before,"missing extra: no allocation or mutation")
 var practice=k.begin_practice(farm,carrot,"mix")
 check(practice!=null,"practice requires no stock")
 check(not k.submit_manual_result(farm,practice,MARKS).accepted and ledger()==before,"practice cannot earn a note")
 k.cancel_manual(practice)
 farm.lots.add("egg",5)
 farm.lots.add("carrot",5)
 before=ledger()
 var session=start_bowl(carrot,2)
 check(session!=null and ledger()==before,"preparing a batch does not consume stock")
 var old_status:int=farm._save_slot.status
 farm._save_slot.status=Storage.Status.CHANGED
 var result:Dictionary=k.submit_manual_result(farm,session,MARKS)
 check(not result.accepted and ledger()==before and farm.kitchen_data.is_empty(),"reservation write failure refunds exact lots")
 farm._save_slot.status=old_status
 session=start_bowl(carrot,2)
 check(k.submit_manual_result(farm,session,MARKS).accepted,"two plates committed")
 check(farm.inventory.carrot==int(before[0].carrot)-2 and farm.inventory.cabbage==int(before[0].cabbage)-4,"each extra and base paid per portion")
 check(not k.submit_manual_result(farm,session,MARKS).accepted,"no duplicate submit")
 check(farm.kitchen_data.accent=="carrot" and k.recorded_accents(farm,"veggie_salad").is_empty(),"wait for completion to record")
 check(farm.load_game(false) and farm.kitchen_data.get("accent")=="carrot","pending flavor survives reload")
 before=ledger()
 old_status=farm._save_slot.status
 farm._save_slot.status=Storage.Status.CHANGED
 k.tick(farm,100.)
 var after_failure:=ledger()
 check(after_failure==before and farm.kitchen_data.get("accent")=="carrot","settlement failure rolls back notes, counts, lots, xp and mastery")
 farm._save_slot.status=old_status
 k.tick(farm,100.)
 check(int(farm.inventory.get("veggie_salad",0))==int(before[0].get("veggie_salad",0))+2,"two salads once")
 check(farm.coins==before[6] and farm.progress_data.xp==before[5]+6,"same base XP, no kickback")
 check(farm.cooking_trials.back().get("new_accent",false) and farm.cooking_trials.back().get("accent")=="carrot","first flavor in receipt")
 check(k.recorded_accents(farm,"veggie_salad").size()==1 and farm.recipe_book.veggie_salad.ingredients==classic,"discovered book keeps classic quantities")
 for index in 2:
  session=start_bowl(egg)
  check(k.submit_manual_result(farm,session,MARKS).accepted,"egg reservation")
  k.tick(farm,100.)
  check(farm.cooking_trials.back().accent=="egg" and bool(farm.cooking_trials.back().new_accent)==(index==0),"second flavor remembers only its first success")
 before=ledger()
 k.tick(farm,200.)
 check(ledger()==before,"idle cannot reward twice")
 check(farm.load_game(false) and k.recorded_accents(farm,"veggie_salad").size()==2 and int(farm.inventory.veggie_salad)==int(before[0].veggie_salad),"finished notes and outputs survive reopening")
 session=start_bowl(egg)
 check(k.submit_manual_result(farm,session,{"done":0,"flavor":20,"handling":50,"plate":20}).accepted,"failed cooking still costs real materials")
 k.tick(farm,100.)
 check(farm.cooking_trials.back().result=="hodgepodge" and farm.cooking_trials.back().accent=="" and not farm.cooking_trials.back().new_accent,"a failed dish cannot claim a note")
 var old:Dictionary={"day":1,"ingredients":classic}
 farm.recipe_book["veggie_salad"]=old.duplicate(true)
 check(k.recorded_accents(farm,"veggie_salad").is_empty() and farm.recipe_book.veggie_salad==old,"pre-feature book remains untouched on read")
 session=k.begin_manual(farm,"veggie_salad",1)
 check(k.submit_manual_score(farm,session,100).accepted,"old recipe ticket still works")
 k.tick(farm,100.)
 check(k.recorded_accents(farm,"veggie_salad").is_empty() and farm.cooking_trials.back().accent=="","original recipe remains original")
 print("K22_KITCHEN_ACCENTS ",checks-failed,"/",checks)
 quit(int(failed>0))
