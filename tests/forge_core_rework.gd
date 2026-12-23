extends SceneTree
# Real Farm autoload + independent save, no project fixture mutation.
var checks:=0
var fails:=0
const TARGETS:Dictionary={0:[200,750,50,0],3:[175,700,120,5],6:[150,650,180,20],9:[125,600,235,40],12:[100,550,280,70],15:[85,500,315,100],18:[70,450,330,150],21:[55,400,345,200],24:[40,350,360,250],27:[30,300,370,300],29:[20,280,350,350]}
const KEYS:Array[String]=["crit","steady","chip","shatter"]
var farm:Node
var forge:RefCounted
func _initialize()->void:
 call_deferred("_run")
func ck(ok:bool,label:String)->void:
 checks+=1
 if not ok:
  fails+=1
  push_error(label)
func reload_phase(phase:String)->void:
 ck(farm.save_game() and farm.load_game(false),"save/load: "+phase)
 ck(forge.draft(farm).get("phase")==phase,"persist phase: "+phase)
func phase_step(mode:String,phase:String)->void:
 ck(forge.complete_treatment(farm,mode),"complete: "+mode)
 ck(forge.draft(farm).get("phase")==phase,"transition to "+phase)
 ck(not forge.complete_treatment(farm,mode),"repeated "+mode+" blocked")
 reload_phase(phase)
func _roll_into(outcome:String)->bool:
 var chart:Dictionary=forge.odds(forge.draft(farm))
 for s in range(1,4000):
  forge.rng.seed=s
  var state:int=forge.rng.state
  var roll:int=forge.rng.randi_range(1,1000)
  forge.rng.state=state
  if forge.choose_outcome(chart,roll)==outcome:return true
 return false
func _run()->void:
 farm=root.get_node("Farm")
 var args:=Array(OS.get_cmdline_user_args())
 if not farm.test_mode or not args.any(func(s):return s.begins_with("--save-dir=")) or not DirAccess.get_files_at(farm.save_dir).is_empty():
  push_error("Requires independent empty --test --save-dir")
  quit(2)
  return
 farm.new_farm()
 farm.coins=99999
 farm.seeds=20
 forge=farm.smithy
 # Verify *every* integer draw against the displayed integer distribution.
 for level in range(30):
  var sample:Dictionary=forge._new_job("streamfish_blade")
  sample.hits=level
  sample.phase="forge"
  var chart:Dictionary=forge.odds(sample)
  ck(chart.size()==4,"four outcomes at "+str(level))
  var sum:=0
  for key in KEYS:sum+=int(chart.get(key,-1000))
  ck(sum==1000,"probability sum at "+str(level))
  if TARGETS.has(level):
   for i in range(4):ck(int(chart.get(KEYS[i],-1))==TARGETS[level][i],"anchor "+str(level)+" "+KEYS[i])
  var counts:Dictionary={"crit":0,"steady":0,"chip":0,"shatter":0}
  for roll in range(1,1001):
   var outcome:String=forge.choose_outcome(chart,roll)
   if counts.has(outcome):counts[outcome]+=1
  ck(counts==chart,"exact draw distribution at "+str(level))
  sample.frenzy=3.0
  var rush:Dictionary=forge.odds(sample)
  ck(int(rush.get("shatter",-1))==0 and int(rush.get("crit",0))>int(chart.get("crit",0)),"frenzy modifiers at "+str(level))
  var total:=0
  for key in KEYS:total+=int(rush.get(key,-1000))
  ck(total==1000,"frenzy sum at "+str(level))
 # Price is strictly monotonic and ignores retired per-item stats and strike count.
 for family in forge.FORMAL_SERIES:
  var previous:=-1
  for lv in range(9 if forge.is_branch(family) else 0,10 if family=="iron" else 31):
   var item:Dictionary=forge._new_job(family)
   item.hits=lv
   var valuation:int=forge.price(item)
   ck(valuation>previous,"monotonic price "+family+" +"+str(lv))
   item.merge({"sharp":99,"body":85,"tone":72,"grade":4,"heat":93,"strain":80,"strikes":900},true)
   ck(forge.price(item)==valuation,"retired stats do not affect price")
   previous=valuation
 var coins:int=farm.coins
 var wood:int=farm.construction.data().materials.wood
 ck(forge.begin(farm,"iron"),"purchase cold iron")
 ck(farm.coins==coins-24,"single purchase cost")
 ck(not forge.begin(farm,"iron"),"duplicate purchase blocked")
 ck(not forge.can_strike(forge.draft(farm)),"cold cannot strike")
 ck(not forge.complete_treatment(farm,"quench"),"cold cannot quench")
 reload_phase("cold")
 phase_step("heat","heated")
 ck(not forge.can_strike(forge.draft(farm)),"heated cannot strike")
 phase_step("normalize","forge")
 ck(farm.construction.data().materials.wood==wood,"heating consumes no wood")
 var original:Dictionary=forge.draft(farm).duplicate(true)
 ck(not forge.complete_treatment(farm,"heat"),"extra heat while forging blocked")
 ck(not forge.complete_treatment(farm,"quench"),"early quench blocked")
 ck(forge.draft(farm)==original,"illegal treatments have no effects")
 var held:Dictionary=forge.preview(original,"chip")
 ck(int(held.hits)==int(original.hits) and forge.price(held)==forge.price(original),"hold no level/value increase")
 ck(int(held.strikes)==int(original.strikes)+1,"held strike counted separately")
 var steady:Dictionary=forge.preview(original,"steady")
 var great:Dictionary=forge.preview(original,"crit")
 ck(int(steady.hits)==1 and int(great.hits)==2,"success +1 / great +2")
 ck(forge.price(great)>forge.price(steady) and forge.price(steady)>forge.price(original),"price increases by level")
 for i in range(10):
  if forge.at_cap(forge.draft(farm)):break
  ck(_roll_into("crit"),"locate legal deterministic great draw")
  var hit:Dictionary=forge.strike_result(farm)
  ck(not hit.is_empty() and hit.get("last")=="crit","real draw uses same odds")
 ck(int(forge.draft(farm).hits)==9 and forge.at_cap(forge.draft(farm)),"basic capped at +9")
 ck(not forge.can_strike(forge.draft(farm)),"cannot strike after cap")
 ck(not forge.store_finished(farm),"unfinished cannot bank")
 ck(forge.request_finish(farm),"request finish")
 reload_phase("finishing")
 ck(not forge.request_finish(farm),"finish cannot repeat")
 ck(not forge.can_strike(forge.draft(farm)),"finish closes strikes")
 phase_step("heat","final_heated")
 phase_step("quench","finished")
 ck(forge.finished(forge.draft(farm)),"finished eligible")
 ck(forge.store_finished(farm),"store complete iron")
 ck(forge.draft(farm).is_empty(),"settle clears draft")
 ck(not forge.store_finished(farm),"duplicate settle blocked")
 ck(forge.owned_weapons(farm).size()==1,"one owned item")
 ck(farm.save_game() and farm.load_game(false) and forge.owned_weapons(farm).size()==1,"owned durable")
 ck(farm.construction.data().materials.wood==wood,"both heats free")
 var seeds:int=farm.seeds
 coins=farm.coins
 ck(forge.begin(farm,"world_tree_blade"),"independent fusion")
 ck(farm.coins==coins-25 and farm.seeds==seeds-1,"approved existing cost only")
 ck(forge.can_strike(forge.draft(farm)),"independent direct strike")
 var hold_before:Dictionary=forge.draft(farm).duplicate(true)
 ck(_roll_into("chip"),"locate actual holding draw")
 var held_actual:Dictionary=forge.strike_result(farm)
 ck(held_actual.get("last")=="chip" and held_actual.hits==hold_before.hits and held_actual.strikes==hold_before.strikes+1 and forge.price(held_actual)==forge.price(hold_before),"actual hold retains level/value and counts strike")
 ck(farm.load_game(false) and forge.draft(farm).hits==hold_before.hits and forge.draft(farm).strikes==hold_before.strikes+1,"actual hold persists without duplicate progression")
 ck(_roll_into("steady") and forge.strike_result(farm).get("hits")==1,"actual success progresses +1")
 ck(not forge.complete_treatment(farm,"heat"),"independent rejects furnace")
 for i in range(24):
  if forge.at_cap(forge.draft(farm)):break
  ck(_roll_into("crit") and not forge.strike_result(farm).is_empty(),"world tree actual strike")
 ck(forge.draft(farm).hits==30 and forge.unlocked_levels(farm,"world_tree_blade").size()==11,"all world tree forms unlocked")
 ck(forge.request_finish(farm) and forge.finished(forge.draft(farm)),"independent finish direct")
 ck(forge.store_finished(farm),"independent settle")
 # Forge and reserve an actual owned base for every branch, preserving UID and charging one material.
 for family in forge.FORMAL_SERIES:
  if not forge.is_branch(family):continue
  var owned:Array=forge.eligible_bases(farm)
  if owned.is_empty():
   ck(forge.begin(farm,"iron") and forge.complete_treatment(farm,"heat") and forge.complete_treatment(farm,"normalize"),"fresh branch base purchase")
   for strike_index in range(12):
    if forge.at_cap(forge.draft(farm)):break
    if not _roll_into("crit"):
     ck(false,"no permitted crit draw")
     break
    ck(not forge.strike_result(farm).is_empty(),"base strike")
   ck(forge.at_cap(forge.draft(farm)),"reached +9 for branch")
   ck(forge.request_finish(farm) and forge.complete_treatment(farm,"heat") and forge.complete_treatment(farm,"quench") and forge.store_finished(farm),"base completes and enters armory")
   owned=forge.eligible_bases(farm)
  if owned.is_empty():
   ck(false,"missing actual base")
   break
  var uid:String=owned[0].uid
  var item:String=forge.STOCK[family].item
  farm.lots.add(item,2,{"stars":2})
  var count:int=farm.inventory.get(item,0)
  coins=farm.coins
  ck(forge.begin_branch(farm,family,uid),"convert "+family)
  ck(forge.draft(farm).get("uid")==uid and forge.draft(farm).hits==9,"conversion preserves UID and +9")
  ck(forge.can_strike(forge.draft(farm)),"branch direct forge")
  ck(farm.inventory.get(item,0)==count-1 and farm.coins==coins,"one material and no extra coins")
  ck(not forge.begin_branch(farm,family,uid),"double conversion blocked")
  reload_phase("forge")
  ck(forge.draft(farm).get("uid")==uid and farm.inventory.get(item,0)==count-1,"reserved UID and cost durable")
  for strike_index in range(24):
   if forge.at_cap(forge.draft(farm)):break
   if not _roll_into("crit"):
    ck(false,"no permitted branch crit draw")
    break
   ck(not forge.strike_result(farm).is_empty(),"branch strike")
  ck(forge.draft(farm).hits==30,"branch cap +30")
  ck(forge.unlocked_levels(farm,family).size()==8,"all branch milestones unlocked")
  ck(forge.request_finish(farm) and forge.complete_treatment(farm,"heat") and forge.complete_treatment(farm,"quench") and forge.store_finished(farm),"branch finish and bank")
  var matched:Array=forge.owned_weapons(farm).filter(func(row):return row.uid==uid)
  ck(matched.size()==1 and matched[0].id==family,"exactly one persistent converted weapon")
 # Genuine shatter roll at a legal reachable level, no coins/materials or draft recovery.
 farm.lots.add("fish",3,{"stars":2})
 ck(forge.begin(farm,"streamfish_blade"),"streamfish fusion")
 for i in range(24):
  if forge.at_cap(forge.draft(farm)):break
  ck(_roll_into("crit") and not forge.strike_result(farm).is_empty(),"streamfish actual strike")
 ck(forge.draft(farm).hits==30 and forge.unlocked_levels(farm,"streamfish_blade").size()==11,"all streamfish forms unlocked")
 ck(forge.request_finish(farm) and forge.store_finished(farm),"streamfish finish direct")
 ck(forge.begin(farm,"streamfish_blade"),"second streamfish fusion for real loss")
 var fish_cost:int=farm.inventory.get("fish",0)
 ck(forge.can_strike(forge.draft(farm)),"streamfish direct strike")
 for i in range(3):
  ck(_roll_into("crit") and not forge.strike_result(farm).is_empty(),"streamfish strike")
 forge.draft(farm).frenzy=0.0
 coins=farm.coins
 ck(_roll_into("shatter"),"legal shatter draw located")
 var broken:Dictionary=forge.strike_result(farm)
 ck(broken.get("last")=="shatter" and forge.draft(farm).is_empty(),"actual shatter destroys draft")
 ck(farm.coins==coins and farm.inventory.get("fish",0)==fish_cost,"shatter has no payout")
 ck(not forge.scrap_draft(farm),"no shatter recycling")
 ck(farm.load_game(false) and forge.draft(farm).is_empty(),"shatter loss persists on reload")
 print("FORGE_CORE_REWORK checks=",checks," failures=",fails)
 quit(0 if fails==0 else 1)
