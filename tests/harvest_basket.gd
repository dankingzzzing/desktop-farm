extends SceneTree

var farm: Node
var failed:=0
var total:=0
var receipts: Array[Dictionary]=[]
var plucks: Array[int]=[]
var saves:=0

func _initialize() -> void:
 create_timer(25.).timeout.connect(func():quit(90))
 call_deferred("run")

func check(ok: bool,label: String) -> void:
 total+=1
 if not ok:
  failed+=1
  push_error(label)

func run() -> void:
 farm=root.get_node("Farm")
 if not farm.test_mode or not Array(OS.get_cmdline_user_args()).has("--save-dir="+farm.save_dir) or not DirAccess.get_files_at(farm.save_dir).is_empty():
  quit(2)
  return
 farm.new_farm()
 farm.paused=true
 preload("res://tests/established_farm.gd").prepare(farm)
 farm.harvested.connect(func(item):receipts.append(item))
 farm.farm_action.connect(func(kind,index):
  if kind=="pluck":plucks.append(index))
 farm.save_status_changed.connect(func():saves+=1)
 for index in 2:farm.apiary.state(farm,index).ready=index+2
 var hen: Dictionary=farm.animals.filter(func(a):return a.type=="chicken")[0]
 var cow: Dictionary=farm.animals.filter(func(a):return a.type=="cow")[0]
 var hen_position: float=.62
 hen.ready=0
 hen.progress=hen_position
 check(farm.collect_nest("chicken")==0 and hen.progress==hen_position,"empty nest cannot erase ongoing egg progress")
 hen.ready=2
 cow.yield_ready={"amount":3,"stars":4}
 farm.plots[0].watered=true
 farm.plots[0].weeds=false
 farm.plots[0].pests=false
 farm.progress_data.cared_harvests=4
 farm.progress_data.xp=44
 farm.tasks={"feed":true,"water":true,"harvest":false,"reward":false}
 var expected: int=farm.ready_count()
 var dir: String=farm.save_dir
 var before: Dictionary=farm.save_snapshot()
 farm.save_dir=dir.path_join("missing")
 check(farm.collect()==0 and farm.ready_count()==expected,"disk failure leaves all sources ready")
 check(farm.collect_nest("chicken")==0 and hen.ready==2,"nest rollback")
 check(farm.apiary.collect(farm,1)==0 and farm.apiary.state(farm,1).ready==3,"hive rollback")
 check(not farm.harvest_plot(0) and farm.plots[0].crop=="carrot","single crop rollback")
 check(receipts.is_empty() and plucks.is_empty(),"no effects for failed saves")
 var after: Dictionary=farm.save_snapshot()
 for key in ["inventory","inventory_lots","coins","seeds","tasks","animals","progress_data","plots","apiary_data","harvest_records","discovered_crops"]:
  check(before[key]==after[key],"rollback "+key)
 farm.save_dir=dir
 saves=0
 var qty: int=farm.collect()
 check(qty==expected and farm.ready_count()==0 and saves==1,"one save for the displayed amount")
 check(farm.coins==before.coins+80 and farm.seeds>=before.seeds+4 and farm.tasks.reward,"first day reward, level bonus and care reward")
 check(farm.inventory.honey==before.inventory.get("honey",0)+5 and farm.inventory_lots.honey.back().stars==2,"both hives with honey quality")
 check(farm.inventory.egg==before.inventory.get("egg",0)+2 and farm.inventory_lots.milk.back().stars==4,"stored poultry count and cow quality")
 var sum:=0
 for item in receipts:sum+=item.amount
 check(sum==expected and 0 in plucks and receipts.filter(func(item):return item.source=="apiary").size()==2,"effects match saved goods")
 check(farm.collect()==0 and saves==1,"no double collection")
 check(farm.load_game(false) and farm.ready_count()==0 and farm.apiary.state(farm,0).harvests==2,"harvest survives reload")
 farm.apiary.state(farm,1).ready=1
 check(farm.ready_count()==1 and farm.collect()==1 and farm.ready_count()==0,"only honey ready")
 print("HARVEST BASKET ",total-failed,"/",total)
 quit(int(failed>0))
