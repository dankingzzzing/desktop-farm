extends SceneTree
## Deterministic exhaustive game-balance checks; no rendered scene, no user saves.
const Supply=preload("res://scripts/field_hydraulics.gd")
const Net=preload("res://scripts/farm_pipe_network.gd")
var checks:=0
var failures:=0

func ensure(ok:bool,claim:String)->void:
 checks+=1
 if not ok:
  failures+=1
  if failures<12:push_error(claim)

func _initialize()->void:
 call_deferred("run")

func run()->void:
 var f:Node=root.get_node("Farm")
 if not f.test_mode or not Array(OS.get_cmdline_user_args()).has("--save-dir="+f.save_dir):quit(2);return
 var pipes:Array[String]=[]
 var nozzles:Array[String]=[]
 for x in 7:
  for y in 5:
   var id:="%d:%d"%[x,y]
   if Net.buildable(id):pipes.append(id)
   if Net.outlet_plot(0,id)>=0:nozzles.append(id)
 var g:=Net.topology(0,pipes,nozzles)
 var plots:Array=[]
 for x in 6:plots.append({"moisture":5.*x})
 var bad:Dictionary=Supply.clean({"v":1,"pump":-9,"wear":INF,"tank":-80,"drip":"true","gates":{"5:0":"west","6:0":2,"0:2":INF,"4:4":99}},pipes)
 ensure(bad.pump==1 and bad.wear==0 and bad.tank==0. and not bad.drip and bad.gates=={"6:0":2},"invalid saved fields safely sanitized")
 ensure(Supply.clean({"v":99},pipes).is_empty(),"unknown schema not interpreted as installed pump")
 for mask in range(1,64):
  var ids:Array[int]=[]
  for i in 6:
   if mask&(1<<i):ids.append(i)
  for tier:int in [1,2,3]:
   for wear:int in [0,9,16]:
    for stored:float in [0.,30.,160.]:
     for drip:bool in [true,false]:
      var s:Dictionary=Supply.fresh()
      s.merge({"pump":tier,"wear":wear,"tank":stored,"drip":drip},true)
      var saved:=s.duplicate(true)
      var p:=Supply.plan(0,s,g,ids,plots)
      var reversed:=ids.duplicate();reversed.reverse()
      var again:=Supply.plan(0,s,g,reversed,plots)
      ensure(p==again and s==saved,"same output regardless of order, inputs immutable")
      var sum:=0.
      for i:int in ids:
       sum+=float(p.doses[i])
       ensure(p.doses[i]>0 and p.doses[i]<=100.-float(plots[i].moisture) and p.pressures[i]>0. and p.pressures[i]<=1.,"bounded soil and pressure")
      ensure(absf(float(p.source)+float(p.rain)-sum-float(p.lost))<.0001 and p.lost>=-.000001,"no created/lost unaccounted water")
      ensure(p.after.tank>=0. and absf(stored-float(p.after.tank)-float(p.rain))<.000001 and p.after.wear==mini(16,wear+1),"reservoir and wear accounting")
 print("J84_WATER_BALANCE_RESULT ",checks-failures,"/",checks," PID ",OS.get_process_id())
 quit(int(failures>0))
