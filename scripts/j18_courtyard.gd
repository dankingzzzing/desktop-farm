extends RefCounted
## Outdoor cut flowers. Own six stable planting slots, no greenhouse payouts.
const Nursery=preload("res://scripts/flower_house.gd")
const FLOWERS=Nursery.FLOWERS
const COSTS:=[0,125,260]
const LEVELS:=["育苗庭院","陶盆花庭","繁花小园"]
const FRAMES:=["cedar","stone","terracotta"]
const FRAME_NAMES:={"cedar":"雪松木框","stone":"青灰叠石","terracotta":"暖陶花砖"}
const LIMIT:=999999
var farm:Node
var _phases:Array[int]=[]

func _empty()->Dictionary:return {"species":"","ready":0.}

func setup(owner:Node,saved:Variant)->void:
 farm=owner
 var raw:Dictionary=saved if saved is Dictionary else {}
 var tier:=clampi(farm.yard._count(raw.get("level"),3),1,3)
 var frame:=str(raw.get("frame","cedar"))
 if frame not in FRAMES or FRAMES.find(frame)>=tier:frame="cedar"
 var rows:Array[Dictionary]=[]
 var old:Array=raw.get("slots") if raw.get("slots") is Array else []
 for i in 6:
  var spec:=_empty()
  if i<tier*2 and i<old.size() and old[i] is Dictionary:
   var row:Dictionary=old[i]
   var species:=str(row.get("species",""))
   var end:Variant=row.get("ready")
   if FLOWERS.has(species) and FLOWERS[species].tier<=tier and farm.yard._number(end):
    spec={"species":species,"ready":clampf(float(end),0.,farm.active_seconds+FLOWERS[species].seconds)}
  rows.append(spec)
 var stems:Dictionary={}
 var prior:Dictionary=raw.get("stems") if raw.get("stems") is Dictionary else {}
 for id in FLOWERS:stems[id]=farm.yard._count(prior.get(id),LIMIT)
 var displays:Array[String]=[]
 var containers:Array=raw.get("displays") if raw.get("displays") is Array else []
 for i in 2:
  var id:=str(containers[i]) if i<containers.size() else ""
  displays.append(id if FLOWERS.has(id) and FLOWERS[id].tier<=tier else "")
 farm.yard.state()["courtyard_v1"]={"level":tier,"frame":frame,"slots":rows,"stems":stems,"displays":displays}
 _phases=_all_phases()

func state()->Dictionary:return farm.yard.state().courtyard_v1
func unlocked(i:int)->bool:return i>=0 and i<int(state().level)*2
func species(i:int)->String:return str(state().slots[i].species) if i>=0 and i<6 else ""
func remaining(i:int)->int:
 return ceili(maxf(0.,float(state().slots[i].ready)-farm.active_seconds)) if species(i)!="" else 0
func phase(i:int)->int:
 var id:=species(i)
 if id=="":return 0
 if remaining(i)==0:return 3
 return 1 if remaining(i)>FLOWERS[id].seconds*.5 else 2

func _all_phases()->Array[int]:
 var result:Array[int]=[]
 for i in 6:result.append(phase(i))
 return result

func tick()->void:
 var current:=_all_phases()
 if current==_phases:return
 _phases=current
 farm.changed.emit()

func resume_after(elapsed:float)->void:
 if elapsed<=0. or not is_finite(elapsed):return
 for i in 6:
  if species(i)!="" and phase(i)<3:
   state().slots[i].ready=maxf(farm.active_seconds,float(state().slots[i].ready)-elapsed)
 _phases=_all_phases()

func _commit(next:Dictionary,cost:=0,seeds:=0)->String:
 var previous:=state()
 var coins_before:int=farm.coins
 var seeds_before:int=farm.seeds
 farm.yard.state()["courtyard_v1"]=next
 farm.coins-=cost;farm.seeds-=seeds
 if not farm.save_game():
  farm.yard.state()["courtyard_v1"]=previous
  farm.coins=coins_before;farm.seeds=seeds_before
  return "存档写入失败，花园与物资已还原"
 _phases=_all_phases()
 farm.changed.emit()
 return ""

func upgrade_reason()->String:
 var tier:int=state().level
 if tier>=3:return "庭院已经是最高级"
 if farm.coins<COSTS[tier]:return "还差 %d 金币"%(COSTS[tier]-farm.coins)
 return ""
func upgrade()->String:
 var why:=upgrade_reason()
 if why!="":return why
 var next:=state().duplicate(true)
 var cost:int=COSTS[next.level]
 next.level+=1
 return _commit(next,cost)

func set_frame(id:String)->String:
 if id not in FRAMES or FRAMES.find(id)>=int(state().level):return "升级花园后解锁"
 if str(state().frame)==id:return ""
 var next:=state().duplicate(true);next.frame=id
 return _commit(next)

func sow(i:int,id:String)->String:
 if not unlocked(i):return "升级后开启此花位"
 if species(i)!="":return "已有花苗"
 if not FLOWERS.has(id) or FLOWERS[id].tier>int(state().level):return "升级后解锁此花种"
 var spec:Dictionary=FLOWERS[id]
 if farm.seeds<spec.seeds:return "种子不足，请到商店补给"
 var next:=state().duplicate(true)
 next.slots[i]={"species":id,"ready":farm.active_seconds+spec.seconds}
 return _commit(next,0,int(spec.seeds))

func pick(i:int)->String:
 if not unlocked(i) or phase(i)!=3:return "花还没有盛开"
 var id:=species(i)
 if int(state().stems[id])>=LIMIT:return "花材已满，请先用于陈列"
 var next:=state().duplicate(true)
 next.slots[i]=_empty()
 next.stems[id]+=1
 return _commit(next)

func arrange(i:int,id:String)->String:
 if i<0 or i>=2:return "没有这个花瓶"
 if id!="" and not FLOWERS.has(id):return "没有这类花材"
 var old:String=state().displays[i]
 if old==id:return ""
 if id!="" and int(state().stems[id])<=0:return "先剪取一枝花"
 if old!="" and int(state().stems[old])>=LIMIT:return "花材已满"
 var next:=state().duplicate(true)
 if old!="":next.stems[old]+=1
 if id!="":next.stems[id]-=1
 next.displays[i]=id
 return _commit(next)
