extends SceneTree
var mini
const Week=preload("res://scripts/kitchen_week.gd")
var farm
var checks:=0
var failures:=0
func _initialize():
 create_timer(100.).timeout.connect(func():quit(99))
 call_deferred("run")
func ck(ok:bool,label:String):
 checks+=1
 if not ok:failures+=1
 print(("PASS " if ok else "FAIL ")+label)
func approx(a:float,b:float,eps:=.000001)->bool:
 return absf(a-b)<eps
func make(challenge:bool,ticket:bool):
 farm.kitchen.cancel_manual()
 var key:String=Week.menu(farm,Week.week(farm))[6] if challenge else "egg_custard"
 var g=mini.new()
 g.period=Week.week(farm) if challenge else -1
 g.dish=key
 g.items=farm.kitchen.RECIPES[key].ingredients.keys()
 if ticket:
  var foods:Dictionary=farm.kitchen.RECIPES[key].ingredients
  var method:String=farm.kitchen.Methods.preferred(key)
  g.round_ticket=farm.kitchen.begin_round(farm,key,foods,1,method,g.period)
  assert(g.round_ticket!=null)
  g.route=farm.kitchen.routes_for(key,foods,method,challenge)
  g.step=g.route.find("salt")
  for i in g.step:assert(farm.kitchen.record_round_stage(g.round_ticket,g.route[i],100))
 else:g.route=["salt"]
 root.add_child(g)
 g.action=Button.new()
 g.add_child(g.action)
 g.set_process(false)
 g._reset()
 return g

func motion(challenge:bool):
 var g=make(challenge,false)
 var c:float=g._cycle()
 var label="challenge="+str(challenge)
 ck(approx(c,1.32*(.95 if challenge else 1.)),label+" original single-leg duration")
 var prev:float=g.pointer
 var phases=[.25,.50,.98,1.0,1.02,1.50,1.98,2.0,2.02,2.25,3.0,4.0]
 var elapsed:=0.
 for phase in phases:
  var dt:float=(phase-elapsed)*c
  g._process(dt)
  var expected:float=1.-absf(fposmod(phase,2.)-1.)
  ck(approx(g.pointer,expected) and absf(g.pointer-prev)<=dt/c+.000001,label+" continuous phase "+str(phase)+" p="+str(g.pointer))
  elapsed=phase
  prev=g.pointer
 ck(g.beat==0 and g.scores.is_empty(),label+" idle complete cycles no miss")
 farm.paused=true
 var prior=[g.salt_phase,g.pointer,g.clock,g.salt_target]
 g._process(2.0);g.press();g.release()
 farm.paused=false
 ck(prior==[g.salt_phase,g.pointer,g.clock,g.salt_target],label+" paused pointer, target and clock frozen")
 g.free()

# Independent crossing reference for the exhaustive phase/target policy sweep.
func need_time(t:float,p:float,c:float)->float:
 var half:=.065*c
 var required:=INF
 for future in [t,2.-t,t+2.,4.-t,t+4.,6.-t]:
  var sec:float=(future-p)*c
  if sec+.0000001>=.19+half:required=minf(required,sec+half)
 return required
func policy(challenge:bool):
 var g=make(challenge,false)
 var c:float=g._cycle()
 g.salt_rng.seed=821
 var starts:Array=[]
 for key in farm.kitchen.RECIPES:
  g.dish=key
  starts.append(g._salt_initial_target())
 for target in g.SALT_POSITIONS:starts.append(target)
 var count:=0
 var original_far:=0
 var original_fallback:=0
 var extended:=0
 var perfect_extended:=0
 var max_extra:=0.
 var max_perfect_extra:=0.
 var valid:=true
 var min_shift:=1.
 for old in starts:
  for q in range(400):
   var p:=float(q)/200.
   g.salt_phase=p
   g.salt_target=old
   var full:Array=[]
   var farthest:=-1.
   var min_time:=INF
   for cand in g.SALT_POSITIONS:
    var gap:=absf(cand-old)
    if gap+.0000001<.12:continue
    var required:=need_time(cand,p,c)
    min_time=minf(min_time,required)
    if required<=c+.0000001:
     if gap+.0000001>=.22:full.append(cand)
     farthest=maxf(farthest,gap)
   g._advance_salt_target()
   var got:float=g.salt_target
   var shift:=absf(got-old)
   var required:=need_time(got,p,c)
   min_shift=minf(min_shift,shift)
   count+=1
   valid=valid and shift+.0000001>=.12 and got in g.SALT_POSITIONS and approx(g._salt_required_time(got),required)
   if not full.is_empty():
    original_far+=1
    valid=valid and got in full and required<=c+.000001
   elif farthest>=0.:
    original_fallback+=1
    valid=valid and approx(shift,farthest) and required<=c+.000001
   else:
    extended+=1
    valid=valid and approx(required,min_time)
    max_extra=maxf(max_extra,required-c)
    if absf((1.-absf(p-1.))-old)<.065:
     perfect_extended+=1
     max_perfect_extra=maxf(max_perfect_extra,required-c)
 ck(valid and count==(42+5)*400 and min_shift>=.119999,"exhaustive actual selection policy "+str(challenge))
 print("COVERAGE challenge=",challenge," count=",count," original_far=",original_far," original_fallback=",original_fallback," extended=",extended," max_extra_sec=",max_extra," perfect_extended=",perfect_extended," max_perfect_extra_sec=",max_perfect_extra," min_shift=",min_shift)
 g.free()

func score_both(challenge:bool):
 for downward in [false,true]:
  for offset in [0.,.10,.16,.25]:
   var g=make(challenge,true)
   var c:float=g._cycle()
   var old:float=g.salt_target
   var goal:float=old+offset if old<.5 else old-offset
   # Drive to a real rising or falling location, without manipulating pointer or scores.
   g._process(c*(2.-goal if downward else goal))
   var p:float=g.pointer
   var phase:float=g.salt_phase
   var expected:int=100 if offset<.065 else (85 if offset<.135 else (60 if offset<.20 else 10))
   g.press();g.release()
   var l="challenge="+str(challenge)+" downward="+str(downward)+" offset="+str(offset)
   ck(g.scores==[expected] and g.beat==1,l+" actual judge old marker "+str(g.scores))
   ck(approx(g.pointer,p) and approx(g.salt_phase,phase) and absf(g.salt_target-old)+.000001>=.12,l+" click changes target, never pointer")
   ck(g.salt_deadline>=c and g.salt_deadline>=g._salt_required_time(g.salt_target)-.000001,l+" reachable full perfect window")
   var next:float=g.salt_target
   g.press();g.release()
   ck(g.beat==1 and approx(g.salt_target,next),l+" lock does not change target")
   g._process(g._salt_crossing_delay(next,g.lock_time+.00001))
   g.press();g.release()
   ck(g.beat==2 and g.scores.back()==100,l+" next marker reachable using real input")
   g.free()

func timeout(challenge:bool):
 var g=make(challenge,true)
 g._process(g._cycle()*g.salt_target)
 g.press();g.release()
 var old:float=g.salt_target
 var phase:float=g.salt_phase
 var c:float=g._cycle()
 var deadline:float=g.salt_deadline
 g._process(deadline-.001)
 ck(g.beat==1 and approx(g.pointer,1.-absf(fposmod(phase+(deadline-.001)/c,2.)-1.)),"no premature timeout "+str(challenge))
 var before:float=g.pointer
 g._process(.002)
 ck(g.beat==2 and g.scores.back()==0 and approx(old,g.salt_target) and absf(g.pointer-before)<=.002/c+.000001,"timeout consumes old quota but no jump or target edit "+str(challenge))
 g.free()

func run():
 farm=root.get_node("Farm")
 if not farm.test_mode or not DirAccess.get_files_at(farm.save_dir).is_empty() or not DirAccess.get_directories_at(farm.save_dir).is_empty():quit(8);return
 mini=load("res://scripts/kitchen_round.gd")
 if mini==null or not mini.can_instantiate():quit(7);return
 farm.muted=true
 farm.paused=false
 farm.construction.data().levels["kitchen"]=1
 for item in farm.kitchen.INGREDIENTS:farm.lots.add(item,150,{"stars":3,"variant":"plain"})
 for challenge in [false,true]:
  motion(challenge)
  policy(challenge)
  score_both(challenge)
  timeout(challenge)
 farm.kitchen.cancel_manual()
 print("BOUNCE_RESULT checks=",checks," failures=",failures)
 quit(1 if failures else 0)
