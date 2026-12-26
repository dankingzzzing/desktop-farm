extends SceneTree
# Real kitchen_round input/process tests; no fake scores or main-scene changes.
var farm
var mini
var checks:=0
var failures:=0
func _initialize():
 call_deferred("run")
func verify(label:String,ok:bool,detail="") -> void:
 checks+=1
 if not ok:failures+=1
 print("PASS " if ok else "FAIL ", label," ",detail)
func approx(a:float,b:float) -> bool:
 return absf(a-b)<0.0000001
func make_round(kind:String,challenge:bool):
 var game=mini.new()
 farm.kitchen.cancel_manual()
 var key:String=preload("res://scripts/kitchen_week.gd").menu(farm,0)[6] if challenge else ""
 if key=="":
  for id in farm.kitchen.RECIPES:
   if kind in farm.kitchen.routes_for(id):
    key=id
    break
 assert(key!="")
 var food:Dictionary=farm.kitchen.RECIPES[key].ingredients
 var method:String=farm.kitchen.Methods.preferred(key)
 game.period=0 if challenge else -1
 game.round_ticket=farm.kitchen.begin_round(farm,key,food,1,method,game.period)
 assert(game.round_ticket!=null)
 game.dish=key
 game.items=food.keys()
 game.route=farm.kitchen.routes_for(key,food,method,challenge)
 game.step=game.route.find(kind)
 assert(game.step>=0)
 # Only prefix receipts are test setup; all under-test stage points are earned
 # below through the real input handlers, quotas, timers and ticket recorder.
 for j in game.step:assert(farm.kitchen.record_round_stage(game.round_ticket,game.route[j],100))
 root.add_child(game)
 game.action=Button.new()
 game.add_child(game.action)
 game.set_process(false)
 game._reset()
 return game
func timed(kind:String,challenge:bool,quota:int) -> void:
 var game=make_round(kind,challenge)
 var label=kind+" challenge="+str(challenge)
 verify(label+" quota",game._quota()==quota,str(game._quota()))
 var multiplier=.95 if challenge else 1.0
 var timing_ok:=true
 var no_early_finish:=true
 game._process(game._cycle()*2.0)
 verify(label+" not started, no forced miss",game.beat==0 and game.scores.is_empty())
 game.clock=0.0
 for n in quota:
  var expected_cycle=(1.32 if kind=="salt" else maxf(.81,1.45-n*.095))*multiplier
  timing_ok=timing_ok and approx(game._cycle(),expected_cycle)
  var target:float=game.salt_target if kind=="salt" else .50
  game._process(game._salt_crossing_delay(target,game.lock_time+.00001) if kind=="salt" else game._cycle()*target)
  no_early_finish=no_early_finish and not game.stage_done
  game.press()
  game.release()
 verify(label+" real cycles",timing_ok)
 verify(label+" exact quota, each correct input",no_early_finish and game.beat==quota and game.stage_done and game.ratings.get(kind)==100,str(game.scores))
 game.free()
 game=make_round(kind,challenge)
 var target:float=game.salt_target if kind=="salt" else .50
 game._process(game._salt_crossing_delay(target+.1) if kind=="salt" else game._cycle()*(target+.1))
 game.press()
 verify(label+" existing good-hit score retained",game.scores==[85],str(game.scores))
 game.free()
func flip(challenge:bool,quota:int) -> void:
 var game=make_round("flip",challenge)
 var label="flip challenge="+str(challenge)
 verify(label+" quota and generated pattern",game._quota()==quota and game.pattern.size()==quota,str(game.pattern.size()))
 game._process(5.0)
 verify(label+" before first move no misses",game.beat==0)
 var no_early:=true
 for n in quota:
  no_early=no_early and not game.stage_done
  game.arrow_key(game.KEYS[game.pattern[game.beat]])
  if n+1<quota:game._process(.25)
 verify(label+" correct directional input count",no_early and game.stage_done and game.ratings.get("flip")==100,str(game.scores))
 game.free()
 game=make_round("flip",challenge)
 game.direction(game.pattern[0])
 game._process(1.50)
 verify(label+" deadline at 1.5 s",game.beat==(2 if challenge else 1),str(game.scores))
 if not challenge:
  game._process(.11)
  verify(label+" ordinary deadline beyond 1.6s",game.beat==2 and game.scores.back()==0)
 game.free()
func mince(challenge:bool,quota:int) -> void:
 var game=make_round("mince",challenge)
 var label="mince challenge="+str(challenge)
 var expected=.092 if challenge else .102
 game.press()
 verify(label+" first hit only",approx(game.progress,expected),str(game.progress))
 game.press()
 game.release()
 game.press()
 verify(label+" held/cooldown duplicate blocked",approx(game.progress,expected),str(game.progress))
 var no_early:=true
 for n in range(1,quota):
  game._process(.09)
  no_early=no_early and not game.stage_done
  game.press()
  game.release()
 verify(label+" full progress on %d taps"%quota,no_early and game.stage_done and game.beat==1 and game.ratings.get("mince")==100,str(game.progress))
 game.free()
 game=make_round("mince",challenge)
 game.press()
 game.release()
 game._process(.2)
 verify(label+" original rebound decay intact",approx(game.progress,expected-.2*.105),str(game.progress))
 game.free()
func heat(challenge:bool) -> void:
 var game=make_round("heat",challenge)
 var label="heat challenge="+str(challenge)
 var center:float=game._heat_center()
 var expected_low:=center-(.115 if challenge else .145)
 var expected_high:=center+(.115 if challenge else .145)
 var seconds=2.9 if challenge else 2.6
 var band=game._heat_band()
 verify(label+" exact low bound",approx(band[0],expected_low),str(band[0]))
 verify(label+" exact high bound",approx(band[1],expected_high),str(band[1]))
 for target in [expected_low-.03,expected_low+.01,center,expected_high-.01,expected_high+.03]:
  game._reset()
  game.started=true
  game.held=false
  game.value=target+.1*.35
  game._process(.1)
  var inside=target>=expected_low and target<=expected_high
  verify(label+" after cooling to "+str(target),approx(game.value,target) and approx(game.progress,.1/seconds if inside else 0.0),"progress="+str(game.progress))
 game._reset()
 var done_at:=0.0
 for n in 400:
  if game.value<center:game.press()
  else:game.release()
  game._process(.025)
  if game.stage_done:
   done_at=game.elapsed
   break
 verify(label+" real press/release reaches target",game.stage_done and game.ratings.get("heat",0)>=95,"elapsed="+str(done_at)+" score="+str(game.ratings))
 verify(label+" honest elapsed at least in-band target",done_at>=seconds)
 game.free()
 game=make_round("heat",challenge)
 game.press()
 var state=[game.value,game.progress,game.elapsed]
 farm.paused=true
 game._process(2.0)
 verify(label+" pause freezes values",state==[game.value,game.progress,game.elapsed])
 farm.paused=false
 game.free()
func run() -> void:
 farm=root.get_node("Farm")
 if not farm.test_mode or not Array(OS.get_cmdline_user_args()).any(func(arg):return arg.begins_with("--save-dir=") and arg.length()>11) or not DirAccess.get_files_at(farm.save_dir).is_empty() or not DirAccess.get_directories_at(farm.save_dir).is_empty():
  push_error("Difficulty QA requires --test and new empty --save-dir.")
  quit(2)
  return
 farm.muted=true
 farm.paused=false
 farm.construction.data().levels["kitchen"]=1
 for id in farm.kitchen.INGREDIENTS:farm.lots.add(id,30,{"stars":3,"variant":"plain"})
 mini=load("res://scripts/kitchen_round.gd")
 if mini==null or not mini.can_instantiate():
  push_error("Cannot instantiate actual kitchen_round.gd")
  quit(3)
  return
 print("ENGINE ",Engine.get_version_info().string," SAVE ",farm.save_dir," PID ",OS.get_process_id())
 timed("salt",false,3)
 timed("salt",true,4)
 timed("cut",false,5)
 timed("cut",true,6)
 flip(false,6)
 flip(true,7)
 mince(false,10)
 mince(true,11)
 heat(false)
 heat(true)
 farm.kitchen.cancel_manual()
 print("DIFFICULTY REAL SCRIPT QA checked=",checks," fail=",failures)
 quit(1 if failures else 0)
