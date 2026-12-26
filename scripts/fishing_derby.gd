extends RefCounted

# A day's standings are the top three different species, regardless of disposition.
const Catalog=preload("res://scripts/fish_catalog.gd")
const KEY:="fishing_derby"
const WATERS:=["creek","pond","lake"]
const MEDALS:=["参赛","铜牌","银牌","金牌"]
const GOALS:=[0,60,155,270]
const PRIZES:=[0,12,23,40]

static func water() -> String:
 return WATERS[posmod(Farm.day-1,WATERS.size())]

static func today() -> Dictionary:
 var old: Variant=Farm.progress_data.get(KEY)
 if not old is Dictionary:old={}
 var current: bool=int(old.get("day",-1))==Farm.day
 var rows: Array=[]
 if current and old.get("rows") is Array:
  for row in old.rows:
   if row is Dictionary and Catalog.SPECIES.has(row.get("id")) and row.has_all(["score","length","water"]) and row.water in WATERS:
    # JSON returns numeric scores as floats. Restore the same field types
    # as live catches so a reload does not change standings or comparisons.
    rows.append({"id":row.id,"length":float(row.length),"score":int(row.score),"water":row.water})
    if rows.size()==3:break
 return {"day":Farm.day,"rows":rows,"tier":clampi(int(old.get("tier",0)),0,3) if current else 0,
  "best":int(old.get("best",0)),"wins":int(old.get("wins",0))}

static func total(data: Dictionary) -> int:
 var result:=0
 for row in data.rows:result+=int(row.score)
 return result

static func score(fish: Dictionary,kind: String) -> int:
 return 25+roundi(Catalog.size_ratio(fish.species,fish.length)*60.)+int(fish.stars)*8+(15 if kind==water() else 0)

# Project on a detached list. The caller commits standings, coins and the fish together.
static func enter(fish: Dictionary,kind: String) -> Dictionary:
 var data:=today()
 var before:=total(data)
 var rows: Array=data.rows
 var points:=score(fish,kind)
 var candidate:={"id":fish.species,"length":fish.length,"score":points,"water":kind}
 for i in rows.size():
  if rows[i].id!=candidate.id:continue
  if rows[i].score>=points:return {"data":data,"gain":0,"coins":0}
  rows.remove_at(i)
  break
 rows.append(candidate)
 rows.sort_custom(func(a,b):return a.score>b.score)
 if rows.size()>3:rows.pop_back()
 var value:=total(data)
 var coins:=0
 while data.tier<rows.size() and value>=GOALS[data.tier+1]:
  data.tier+=1
  coins+=PRIZES[data.tier]
  if data.tier==3:data.wins+=1
 data.best=maxi(data.best,value)
 return {"data":data,"gain":value-before,"coins":coins}

static func result_line(entry: Dictionary) -> String:
 var data: Dictionary=entry.data
 var change: String=" +%d"%entry.gain if entry.gain else " · 未刷新"
 var award: String=" · 奖励 %d 金币"%entry.coins if entry.coins else ""
 return "溪谷钓鱼赛%s · %d 分 · %s%s"%[change,total(data),MEDALS[data.tier],award]
