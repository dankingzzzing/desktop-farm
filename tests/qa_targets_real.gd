extends SceneTree
# Actual kitchen_round process, with valid manual tickets for accepted-input tests.
var Round
const Week=preload("res://scripts/kitchen_week.gd")
var farm
var checks:=0
var fails:=0
func _initialize():
 create_timer(100.).timeout.connect(func():quit(99))
 call_deferred("run")
func ck(ok:bool,label:String):
 checks+=1
 if not ok:fails+=1
 print(("PASS " if ok else "FAIL ")+label)
func approx(a:float,b:float,epsilon:=.0000001) -> bool:
 return absf(a-b)<epsilon
func instance(key:String,kind:String,challenge:bool,valid_ticket:bool=false):
 var g=Round.new()
 g.dish=key
 g.items=farm.kitchen.RECIPES[key].ingredients.keys()
 g.period=Week.week(farm) if challenge else -1
 if valid_ticket:
  farm.kitchen.cancel_manual()
  var food:Dictionary=farm.kitchen.RECIPES[key].ingredients
  var method:String=farm.kitchen.Methods.preferred(key)
  g.round_ticket=farm.kitchen.begin_round(farm,key,food,1,method,g.period)
  assert(g.round_ticket!=null)
  g.route=farm.kitchen.routes_for(key,food,method,challenge)
  g.step=g.route.find(kind)
  assert(g.step>=0)
  for j in g.step:assert(farm.kitchen.record_round_stage(g.round_ticket,g.route[j],100))
 else:
  # Dynamics-only test for all 42 configured recipes, including those whose normal route has no heat.
  g.route=[kind]
 root.add_child(g)
 g.action=Button.new()
 g.add_child(g.action)
 g.set_process(false)
 g._reset()
 return g

func heat_all(key:String,challenge:bool)->float:
 var g=instance(key,"heat",challenge)
 var center:float=g._heat_center()
 var band:PackedFloat64Array=g._heat_band()
 var label=key+(" challenge" if challenge else " normal")
 ck(approx((band[0]+band[1])*.5,center) and approx(band[1]-band[0],.23 if challenge else .29),label+" exact center & original width")
 ck(band[0]>.23 and band[1]<1.,label+" band reachable from cold")
 var seconds:=2.9 if challenge else 2.6
 for t in [band[0]-.001,band[0]+.001,center,band[1]-.001,band[1]+.001]:
  g._reset()
  g.started=true
  g.value=t+.0035
  g._process(.01)
  ck(approx(g.value,t) and approx(g.progress,.01/seconds if t>=band[0] and t<=band[1] else 0.),label+" boundary actual cooling "+str(t))
 g._reset()
 ck(g._heat_band()==band,label+" same center after reset")
 for i in range(300):
  if g.value<center:g.press()
  else:g.release()
  g._process(.025)
  if g.progress>=1.:break
 ck(g.progress>=1. and g.elapsed>=seconds and g.elapsed<5.,label+" actual heat dynamics reachable in "+str(g.elapsed)+" s")
 ck(g._heat_band()==band,label+" stable after real hold/release")
 g.free()
 return center

func salt_geometry(g,target:float,label:String):
 ck(approx(g._salt_ring_radius(target),148.-(50./.69)*target) and approx(g._salt_track_y(target),330.-145.*target),label+" same numerical target in ring and track")
 ck(g._salt_ring_radius(target)>72. and g._salt_track_y(target)>185. and g._salt_track_y(target)<330.,label+" visible within ring and track")
func click_at(g,t:float):
 g._process(g._salt_crossing_delay(t,g.lock_time+.00001))
 g.press()
 g.release()
func salt_real(key:String,challenge:bool):
 var label=key+(" challenge" if challenge else " normal")
 var g=instance(key,"salt",challenge,true)
 var initial:float=g.salt_target
 ck(approx(initial,g._salt_initial_target()),label+" per-recipe initial point")
 g._process(g._cycle()*3.)
 ck(approx(initial,g.salt_target) and g.beat==0,label+" idle processing no movement")
 var quota:int=g._quota()
 for i in quota:
  var target:float=g.salt_target
  salt_geometry(g,target,label+" click "+str(i+1))
  click_at(g,target)
  ck(g.beat==i+1 and g.scores.back()==100,label+" genuine click judges OLD target "+str(target))
  var next_target:float=g.salt_target
  if i+1<quota:
   ck(absf(target-next_target)+.000001>=g.SALT_FALLBACK_SHIFT and next_target>=.27 and next_target<=.79 and g.salt_deadline>=g._salt_required_time(next_target)-.000001,label+" new clearly different point "+str(next_target))
   g.press();g.release()
   ck(g.beat==i+1 and approx(next_target,g.salt_target),label+" cooldown rejects duplicate")
   farm.paused=true
   g._process(.4);g.press();g.release()
   farm.paused=false
   ck(g.beat==i+1 and approx(next_target,g.salt_target),label+" pause rejects input")
  else:
   ck(approx(next_target,target) and g.stage_done and g.ratings.get("salt")==100,label+" final actual stage score & exact quota")
 ck(approx(initial,g._salt_initial_target()),label+" stable recipe start")
 g.free()
 g=instance(key,"salt",challenge,true)
 var old:float=g.salt_target
 click_at(g,.02 if old>=.5 else .96)
 ck(g.scores==[10] and absf(g.salt_target-old)+.000001>=g.SALT_FALLBACK_SHIFT and g.salt_deadline>=g._salt_required_time(g.salt_target)-.000001,label+" wrong actual click scores 10 AND next target changes")
 var unchanged:float=g.salt_target
 g._process(g.salt_deadline+.01)
 ck(g.beat==2 and g.scores.back()==0 and approx(unchanged,g.salt_target),label+" automatic timeout does not consume new target")
 # A stale detached ticket cannot change the target (even after an accepted-looking press).
 farm.kitchen.cancel_manual()
 var old_beat:int=g.beat
 click_at(g,g.salt_target)
 ck(old_beat==g.beat and approx(unchanged,g.salt_target),label+" stale ticket cannot advance")
 g.free()
 g=instance(key,"salt",challenge,true)
 ck(approx(g.salt_target,initial),label+" new round resets to recipe start")
 g.free()
 farm.kitchen.cancel_manual()
func run():
 farm=root.get_node("Farm")
 if not farm.test_mode or not DirAccess.get_files_at(farm.save_dir).is_empty() or not DirAccess.get_directories_at(farm.save_dir).is_empty():quit(8);return
 Round=load("res://scripts/kitchen_round.gd")
 if Round==null or not Round.can_instantiate():quit(7);return
 farm.muted=true
 farm.paused=false
 farm.construction.data().levels["kitchen"]=1
 for item in farm.kitchen.INGREDIENTS:farm.lots.add(item,150,{"stars":3,"variant":"plain"})
 var centers:Dictionary={}
 var salt_starts:Dictionary={}
 var ids:Array=farm.kitchen.RECIPES.keys()
 ck(ids.size()==42 and Round.HEAT_CENTERS.size()==42 and ids.all(func(id):return Round.HEAT_CENTERS.has(id)),"exactly 42 real recipe IDs configured")
 for key in ids:
  var normal:=heat_all(key,false)
  var challenge:=heat_all(key,true)
  ck(approx(normal,challenge),"same dish normal/challenge center "+key)
  centers[normal]=key
  var g=instance(key,"salt",false)
  salt_starts[g.salt_target]=key
  g.free()
 ck(centers.size()==42,"all 42 heat centers unique")
 ck(salt_starts.size()==42,"all 42 initial salt points unique")
 ck(float(Round.HEAT_CENTERS.honey_milk)<float(Round.HEAT_CENTERS.beef_stew) and float(Round.HEAT_CENTERS.beef_stew)<float(Round.HEAT_CENTERS.pepper_steak),"gentle warming vs stew vs fry clear separation")
 salt_real("veggie_buns",false)
 salt_real(Week.menu(farm,Week.week(farm))[6],true)
 print("TARGET_RESULT checks=",checks," failures=",fails)
 quit(1 if fails else 0)
