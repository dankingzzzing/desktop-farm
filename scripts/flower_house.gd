extends RefCounted

# A single movable building. Licence upgrades and the harvest album stay with
# the farm even if the owner packs up an idle house for its foundation cost.
const STAGES:=["育苗花台","玻璃暖房","蔷薇花房"]
const COSTS:=[145,220,410]
const NEED:=[0,2,8]
const FLOWERS:={
 "daisy":{"name":"雏菊","tier":1,"seconds":90,"seeds":1,"coins":16,"color":Color("fff5c9")},
 "poppy":{"name":"虞美人","tier":2,"seconds":160,"seeds":2,"coins":34,"color":Color("f26a5b")},
 "iris":{"name":"鸢尾","tier":3,"seconds":260,"seeds":3,"coins":68,"color":Color("a698fa")}
}
var farm: Node
var _last_phase:=0

func setup(owner: Node,saved: Variant) -> void:
 farm=owner
 var raw: Dictionary=saved if saved is Dictionary else {}
 var tier:=maxi(1,farm.yard._count(raw.get("level"),STAGES.size()))
 var album: Dictionary={}
 for id in FLOWERS:
  album[id]=farm.yard._count(raw.album.get(id),10000000) if raw.get("album") is Dictionary else 0
 var id:=str(raw.get("flower",""))
 var end: Variant=raw.get("ready")
 if not FLOWERS.has(id) or FLOWERS[id].tier>tier or not farm.yard._number(end) or parcel().is_empty():id=""
 farm.yard.state().nursery={"level":tier,"album":album,"flower":id,
  "ready":0. if id=="" else clampf(float(end),0.,farm.active_seconds+FLOWERS[id].seconds)}
 _last_phase=phase()

func state() -> Dictionary:
 return farm.yard.state().nursery

func parcel() -> Dictionary:
 for row in farm.progress_data.decor:
  if row.key=="glasshouse":return row
 return {}

func total() -> int:
 var album: Dictionary=state().album
 return int(album.daisy)+int(album.poppy)+int(album.iris)

func remaining() -> int:
 return ceili(maxf(0.,state().ready-farm.active_seconds))

# Restore just the planted batch. No repeat sowing, automatic sales or changes
# to the global active-time clock while the game is closed.
func resume_after(elapsed: float) -> void:
 if elapsed<=0. or not is_finite(elapsed) or state().flower=="" or phase()==3:return
 state().ready=maxf(farm.active_seconds,state().ready-elapsed)
 _last_phase=phase()

func phase() -> int:
 var id: String=state().flower
 if id=="":return 0
 if remaining()==0:return 3
 return 1 if remaining()>FLOWERS[id].seconds*.5 else 2

func tick() -> void:
 if state().flower=="":return
 var current:=phase()
 if _last_phase==current:return
 _last_phase=current
 farm.changed.emit()
 if current==3:farm.message.emit("花房里的%s开了 · 按 G 在花房收花"%FLOWERS[state().flower].name)

func _commit(next: Dictionary,cost: int,seeds: int=0) -> String:
 var previous:=state()
 farm.yard.state().nursery=next
 farm.coins-=cost
 farm.seeds-=seeds
 if not farm.save_game():
  farm.yard.state().nursery=previous
  farm.coins+=cost
  farm.seeds+=seeds
  return "存档写入失败，花房与物资已还原"
 _last_phase=phase()
 farm.changed.emit()
 return ""

func upgrade_reason() -> String:
 var tier: int=state().level
 if parcel().is_empty():return "请先选择空地搭建育苗花台"
 if tier==STAGES.size():return "花房已满级"
 if state().flower!="":return "收花后可以升级"
 if total()<NEED[tier]:return "还要收获 %d 束花"%(NEED[tier]-total())
 if farm.coins<COSTS[tier]:return "还差 %d 金币"%(COSTS[tier]-farm.coins)
 return ""

func upgrade() -> String:
 var why:=upgrade_reason()
 if why!="":return why
 var next:=state().duplicate(true)
 var cost: int=COSTS[next.level]
 next.level+=1
 return _commit(next,cost)

func sow(id: String) -> String:
 if parcel().is_empty():return "请先搭建花台"
 if state().flower!="":return "还有一批花在花房里"
 if not FLOWERS.has(id) or state().level<FLOWERS[id].tier:return "升级花房后解锁"
 var spec: Dictionary=FLOWERS[id]
 if farm.seeds<spec.seeds:return "种子不足，请到商店补给"
 var next:=state().duplicate(true)
 next.flower=id
 next.ready=farm.active_seconds+spec.seconds
 return _commit(next,0,spec.seeds)

func harvest() -> String:
 if phase()!=3 or parcel().is_empty():return "花还没开"
 var next:=state().duplicate(true)
 var price: int=FLOWERS[next.flower].coins
 next.album[next.flower]+=int(next.level)
 next.flower=""
 next.ready=0.
 return _commit(next,-price*int(next.level))
