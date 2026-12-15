extends RefCounted

const Gear=preload("res://scripts/fishing_progress.gd")
const REMEDIES := {
 "bloom":{"name":"花语繁育剂","effect":"尝试兔子配对，成年兔的饱腹与饮水要求从 65 降到 45。仍需留出幼兔位置。"},
 "sprout":{"name":"芽光催化剂","effect":"让一畦正在生长的作物前进 25% 成熟进度。"},
 "fortune":{"name":"四叶好运露","effect":"下一次成功钓获的鱼额外提升一星，上限五星。"}
}
const FORMULAS := {
 "lunar":{"name":"星露浮漂剂","cost":0,"purity":.72,"bias":-1.,"solvent":37.,"protein":14.,"solid":12.,"resin":10.,"ingredients":{"wheat":1}},
 "clear":{"name":"净沫饵","cost":96,"purity":.76,"bias":-2.,"solvent":42.,"protein":21.,"solid":14.,"resin":16.,"ingredients":{"corn":1,"wheat":1}},
 "focus":{"name":"河光浓缩丸","cost":158,"purity":.80,"bias":2.,"solvent":48.,"protein":23.,"solid":9.,"resin":19.,"ingredients":{"honey":1,"strawberry":1}},
 "bloom":{"name":"花语繁育剂","cost":115,"purity":.74,"bias":-1.,"solvent":28.,"protein":16.,"solid":12.,"resin":12.,"ingredients":{"carrot":1,"honey":1}},
 "sprout":{"name":"芽光催化剂","cost":125,"purity":.74,"bias":1.,"solvent":32.,"protein":16.,"solid":11.,"resin":13.,"ingredients":{"wheat":1,"corn":1}},
 "lure":{"name":"湖星诱鱼剂","cost":145,"purity":.76,"bias":-1.5,"solvent":28.,"protein":18.,"solid":12.,"resin":18.,"ingredients":{"fish":1,"corn":1}},
 "fortune":{"name":"四叶好运露","cost":180,"purity":.79,"bias":1.5,"solvent":31.,"protein":18.,"solid":13.,"resin":16.,"ingredients":{"strawberry":1,"honey":1}}
}
const SUPPLIES := {
 "solvent":{"name":"萃取溶剂","cost":12,"amount":4},
 "acid":{"name":"酸性试剂","cost":14,"amount":5},
 "base":{"name":"碱性试剂","cost":14,"amount":5},
 "alcohol":{"name":"酒精试剂","cost":22,"amount":4},
 "pipette":{"name":"胶头滴管","cost":46,"amount":1},
 "sensor":{"name":"精密成分检测仪","cost":78,"amount":1}
}
const COMPONENTS := {
 "active":"目标成分","solvent":"溶剂","protein":"蛋白杂质","solid":"物理颗粒","resin":"溶解性杂质"
}

static func state() -> Dictionary:
 var data: Variant=Farm.progress_data.get("valley_lab",{})
 if not data is Dictionary:data={}
 for key in ["stock","unlocked","batch","made","remedies"]:
  if not data.get(key,{}) is Dictionary or not data.has(key):data[key]={}
 data["unlocked"]["lunar"]=true
 Farm.progress_data["valley_lab"]=data
 return data

static func batch() -> Dictionary:
 var sample: Dictionary=state()["batch"]
 if not FORMULAS.has(sample.get("formula","")):return {}
 # Pre-extraction saves already carried their liquid phase.
 if not sample.has("extracted"):sample["extracted"]=bool(sample.get("ground",false))
 return sample

static func total(sample: Dictionary) -> float:
 var sum:=0.
 for key in COMPONENTS:sum+=float(sample.get(key,0.))
 return sum

static func purity(sample: Dictionary) -> float:
 return float(sample.get("active",0.))/maxf(.01,total(sample))

static func begin(id: String) -> String:
 if Farm.paused or not FORMULAS.has(id):return "操作台当前不可用。"
 var data:=state()
 if not batch().is_empty():return "请先完成或清空当前样品。"
 if not data["unlocked"].get(id,false):return "请先向试剂商人购买此配方。"
 var recipe: Dictionary=FORMULAS[id]
 var introductory: bool=id=="lunar" and not data.get("starter",false)
 if introductory:
  data["starter"]=true
  for key in ["acid","base","alcohol","solvent"]:data["stock"][key]=int(data["stock"].get(key,0))+3
 else:
  for key in recipe["ingredients"]:
   if Farm.lots.eligible(key)<int(recipe["ingredients"][key]):return "仓库里的配方原料不足。"
  for key in recipe["ingredients"]:Farm.lots.take(key,int(recipe["ingredients"][key]))
 data["batch"]={"formula":id,"active":48.,"solvent":recipe["solvent"],"protein":recipe["protein"],"solid":recipe["solid"],"resin":recipe["resin"],"bias":recipe["bias"],"ground":false,"extracted":false,"heated":false,"revision":1}
 _commit()
 return "样品已装入。先将样品送去研磨。"

static func run(machine: String,setting: int) -> String:
 if Farm.paused:return "牧场已暂停。"
 var sample:=batch()
 if sample.is_empty():return "输入槽是空的。先装入配方样品。"
 if machine!="grind" and not sample.get("extracted",false):return "请先研磨并在试剂台加入萃取溶剂。"
 var message: String
 match machine:
  "grind":
   if sample["ground"]:return "样品已研磨。反复搅碎只会产生更多细渣。"
   sample["ground"]=true
   sample["solid"]=float(sample["solid"])+2.
   message="样品已研磨。把瓶子移回托盘，加入萃取溶剂。"
  "heat":
   if not sample["ground"]:return "样品仍结块。先用搅碎机。"
   if setting==0:
    var precipitate:=float(sample["protein"])*.86
    sample["protein"]=float(sample["protein"])-precipitate
    sample["solid"]=float(sample["solid"])+precipitate
    sample["heated"]=true
    message="蛋白杂质已形成沉淀。用过滤器把颗粒分离。"
   else:
    sample["solvent"]=float(sample["solvent"])*.77
    sample["active"]=float(sample["active"])*.85
    message="强档带走了溶剂，也损失了一部分目标成分。"
  "filter":
   sample["filtered"]=true
   var efficiency: float=.95 if setting==1 else .79
   sample["solid"]=float(sample["solid"])*(1.-efficiency)
   if setting==1:sample["active"]=float(sample["active"])*.97
   message="颗粒进入滤渣盒。溶解性杂质仍在瓶中。"
  "evaporate":
   sample["concentrated"]=true
   sample["solvent"]=maxf(1.7,float(sample["solvent"])*(.47 if setting==1 else .64))
   if setting==1 and float(sample["solvent"])<7.:sample["active"]=float(sample["active"])*.93
   message="溶剂减少。检查杂质占比，避免一味浓缩。"
  "press":
   return _press(sample)
  _:
   return "设备没有这项功能。"
 sample["revision"]=int(sample["revision"])+1
 _commit()
 return message

static func dose_volume(key: String,precise: bool=false) -> float:
 match key:
  "solvent":return 8.
  "alcohol":return 2.
 return .5 if precise and int(state()["stock"].get("pipette",0))>0 else 1.

static func drop(key: String,precise: bool=false) -> String:
 if Farm.paused:return "牧场已暂停。"
 var data:=state()
 var sample:=batch()
 if sample.is_empty():return "先装入样品。"
 if key not in ["acid","base","alcohol","solvent"] or int(data["stock"].get(key,0))<1:return "试剂不足。可以在商人处补充。"
 if not sample["ground"]:return "样品仍结块。先用搅碎机。"
 if key=="solvent" and sample["extracted"]:return "样品已经萃取过。浓缩阶段请用蒸发器移除多余溶剂。"
 if key!="solvent" and not sample["extracted"]:return "样品需要先加入萃取溶剂。"
 if key=="alcohol" and (not sample["heated"] or absf(float(sample["bias"]))>.51):
  return "溶解性杂质仍稳定。先温和加热，并把偏移调回中心。"
 var volume:=dose_volume(key,precise)
 var result: String
 match key:
  "solvent":
   sample["extracted"]=true
   result="加入 8 mL 萃取溶剂，目标成分进入液相。送检后可以加热。"
  "alcohol":
   var bound:=float(sample["resin"])*.89
   sample["resin"]=float(sample["resin"])-bound
   sample["solid"]=float(sample["solid"])+bound
   result="加入 2 mL 酒精，%.1f mL 杂质转为细颗粒。用细滤网分离。"%bound
  _:
   var before:=float(sample["bias"])
   var sign_value:=1. if key=="base" else -1.
   sample["bias"]=clampf(before+volume*sign_value,-4.,4.)
   result="滴加 %s mL %s，酸碱偏移由 %+.1f 变为 %+.1f。"%[str(volume),"碱" if key=="base" else "酸",before,sample["bias"]]
 sample["solvent"]=float(sample["solvent"])+volume
 sample["dosed_ml"]=float(sample.get("dosed_ml",0.))+volume
 data["stock"][key]=int(data["stock"][key])-1
 sample["revision"]=int(sample["revision"])+1
 _commit()
 return result

# Shared by the detector, the guidance strip and the actual press. A high
# percentage alone does not mean the batch can still become a product.
static func press_gate(sample: Dictionary) -> String:
 if not sample.get("ground",false):return "grind"
 if not sample.get("extracted",false):return "extract"
 if float(sample["active"])<28.:return "lost"
 if float(sample["protein"])>3.5:return "heat"
 if absf(float(sample["bias"]))>.51:return "balance"
 if float(sample["solid"])+float(sample["resin"])>3.5:
  return "precipitate" if float(sample["resin"])>2. else "filter"
 if purity(sample)<float(FORMULAS[sample["formula"]]["purity"]):return "concentrate"
 return "ready"

static func _press(sample: Dictionary) -> String:
 var id: String=sample["formula"]
 var wanted: float=FORMULAS[id]["purity"]
 match press_gate(sample):
  "ready":pass
  "lost":return "有效成分损失过多，无法成型。"
  "heat","precipitate","filter":return "杂质指标超标。请检测后分离剩余颗粒、蛋白与溶解杂质。"
  _:return "压缩未达标。需要纯度 %.0f%%，并把酸碱偏移调到中心。"%[wanted*100.]
 var amount:=2 if purity(sample)>=wanted+.11 else 1
 var data:=state()
 data["made"][id]=int(data["made"].get(id,0))+amount
 data["batch"]={}
 if REMEDIES.has(id):
  data["remedies"][id]=int(data["remedies"].get(id,0))+amount
 else:
  Gear.add_bait(id,amount)
 _commit()
 return "%s ×%d 已制成。可在%s使用。"%[FORMULAS[id]["name"],amount,"成品柜" if REMEDIES.has(id) else "渔具商人处"]

static func discard() -> void:
 if Farm.paused:return
 state()["batch"]={}
 _commit()

static func buy(key: String) -> bool:
 if Farm.paused:return false
 var data:=state()
 if FORMULAS.has(key):
  if data["unlocked"].get(key,false):return false
  var price: int=FORMULAS[key]["cost"]
  if Farm.coins<price:return false
  Farm.coins-=price
  data["unlocked"][key]=true
 elif SUPPLIES.has(key):
  var supply: Dictionary=SUPPLIES[key]
  if Farm.coins<int(supply["cost"]) or (key in ["sensor","pipette"] and data["stock"].get(key,0)>0):return false
  Farm.coins-=int(supply["cost"])
  data["stock"][key]=int(data["stock"].get(key,0))+int(supply["amount"])
 else:
  return false
 _commit()
 return true

static func use_remedy(key: String,plot_index: int=-1) -> String:
 var data:=state()
 var stock:=int(data["remedies"].get(key,0))
 if Farm.paused or stock<1:return "没有可使用的药剂。"
 if key=="sprout":
  if plot_index<0 or plot_index>=Farm.plots.size():return "请选择一块生长中的田。"
  var plot: Dictionary=Farm.plots[plot_index]
  if plot["crop"]=="" or float(plot["progress"])>=1.:return "请选择一块生长中的田。"
  plot["progress"]=minf(1.,float(plot["progress"])+.25)
  Farm.farm_action.emit("water",plot_index)
 elif key=="fortune":
  if data.get("fortune_armed",false):return "好运露已生效，等下一次成功钓获。"
  data["fortune_armed"]=true
 elif key!="bloom":
  return "没有可使用的药剂。"
 data["remedies"][key]=stock-1
 if key=="bloom" and not Farm.breed_rabbits(45.):
  data["remedies"][key]=stock
  return "未能配对。请检查成年兔的照料、今日配对记录和空位。"
 _commit()
 return "%s已使用。"%REMEDIES[key]["name"]

static func take_fishing_luck() -> bool:
 var data:=state()
 if not data.get("fortune_armed",false):return false
 data["fortune_armed"]=false
 return true

static func _commit() -> void:
 Farm.changed.emit()
 Farm.save_game()
