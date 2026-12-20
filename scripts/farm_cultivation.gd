extends RefCounted

const Catalog:=preload("res://scripts/crop_catalog.gd")

const MODES=[{"name":"稳产","cost":0,"tip":"普通种子 · 产量稳定"},{"name":"精品","cost":1,"tip":"多用 1 颗种子 · 更容易得到高星与异色"},{"name":"巨果试验","cost":2,"tip":"多用 2 颗种子 · 南瓜、草莓、番茄、玉米、月牙南瓜有机会变大"}]
const PROFILES={
 "carrot":{"water":38.,"bonus":.40,"care":.045,"range":Vector2i(3,6)},
 "pumpkin":{"water":43.,"bonus":.48,"care":.055,"range":Vector2i(3,6)},
 "wheat":{"water":39.,"bonus":.32,"care":.045,"range":Vector2i(5,9)},
 "corn":{"water":42.,"bonus":.45,"care":.05,"range":Vector2i(4,8)},
 "tomato":{"water":35.,"bonus":.50,"care":.05,"range":Vector2i(4,8)},
 "cabbage":{"water":40.,"bonus":.35,"care":.045,"range":Vector2i(3,6)},
 "strawberry":{"water":32.,"bonus":.55,"care":.055,"range":Vector2i(4,9)},
 "milk_tea_tree":{"water":90.,"bonus":.35,"care":.018,"range":Vector2i(5,10)},
 "bread_tree":{"water":105.,"bonus":.30,"care":.018,"range":Vector2i(6,11)},
 "starberry":{"water":80.,"bonus":.50,"care":.018,"range":Vector2i(4,8)},
 "moonpumpkin":{"water":120.,"bonus":.42,"care":.018,"range":Vector2i(4,7)},
 "ember_pepper":{"water":44.,"bonus":.44,"care":.046,"range":Vector2i(2,5)},
 "dew_mint":{"water":48.,"bonus":.46,"care":.050,"range":Vector2i(2,5)},
 "wind_bell":{"water":46.,"bonus":.42,"care":.052,"range":Vector2i(2,5)}}
const GIANT_CROPS=["pumpkin","strawberry","tomato","corn","moonpumpkin"]
const RESERVE_EMPTY:=0
const RESERVE_READY:=1
const RESERVE_USED:=2
const RESERVE_THRESHOLD:=25.0
const QUALITY_BONUS:=.35
const GIANT_BONUS:=.03
var farm: Node
func setup(owner_farm: Node) -> void:
 farm=owner_farm
 for i in farm.plots.size():upgrade(farm.plots[i],i)
func profile(p: Dictionary) -> Dictionary:return PROFILES.get(p.get("crop",""),PROFILES["carrot"])
func seed_mode(key: String,mode: int) -> int:
 var chosen:=clampi(mode,0,MODES.size()-1)
 return 0 if chosen==2 and key not in GIANT_CROPS else chosen

func seed_cost(key: String,mode: int=-1) -> int:
 return int(farm.CROP_DATA[key].get("seed_cost",1))+int(MODES[seed_mode(key,farm.planting_mode if mode<0 else mode)]["cost"])

func gene_profile(crop: String,mode: int=-1,compost: bool=false) -> Dictionary:
 if not Catalog.GENES.has(crop):return {}
 var requested:=clampi(farm.planting_mode if mode<0 else mode,0,MODES.size()-1)
 var chosen:=seed_mode(crop,requested)
 return _gene_report(crop,requested,chosen,_new_gene(crop,chosen),compost)

func planted_gene_profile(plot: Dictionary) -> Dictionary:
 var crop:=str(plot.get("crop",""))
 if not Catalog.GENES.has(crop):return {}
 var requested:=clampi(int(plot.get("style",0)),0,MODES.size()-1)
 var chosen:=seed_mode(crop,requested)
 var gene:=_saved_gene(plot)
 var compost:bool=not gene.is_empty() and plot.get("gene_compost",false)==true
 var report:=_gene_report(crop,requested,chosen,gene,compost)
 var final:Variant=plot.get("result")
 report.locked=plot.get("form_locked",false)==true or final is Dictionary
 report.variant=str(final.get("variant",plot.get("variant","plain")) if final is Dictionary else plot.get("variant","plain"))
 return report

# Read-only draft. The farm transaction owns consuming compost, publishing the
# changed plot and saving; inspecting the eligible draft does none of these.
func compost_plan(plot: Dictionary) -> Dictionary:
 if not can_boost_gene(plot):return {}
 var next:=plot.duplicate(true)
 next["gene_compost"]=true
 return next

func can_boost_gene(plot: Dictionary) -> bool:
 return compost_block_reason(plot).is_empty()

func compost_block_reason(plot: Dictionary) -> String:
 if str(plot.get("crop","")).is_empty():return "空畦需先播种。"
 if plot.get("gene_compost",false)==true:return "这轮已经施过堆肥。"
 if float(plot.get("progress",0.))>=.65 or plot.get("form_locked",false)==true or plot.get("result") is Dictionary:
  return "外观已定型，本茬不能再用堆肥改变异色概率。"
 if _saved_gene(plot).is_empty():return "上轮播种按原规则成熟；下一轮可使用堆肥。"
 return ""

func _new_gene(crop: String,mode: int) -> Dictionary:
 var spec:Dictionary=Catalog.GENES.get(crop,{})
 if spec.is_empty():return {}
 var rates:Vector3i=spec.rates
 var weights:Vector3i=spec.weights
 return {"v":1,"base_bp":rates[mode],"compost_bp":int(spec.compost),
  "weights":[weights.x,weights.y,weights.z]}

func _saved_gene(plot: Dictionary) -> Dictionary:
 var g:Variant=plot.get("gene")
 if not g is Dictionary or _integer_range(g.get("v"),1,1)<1:return {}
 var base:=_integer_range(g.get("base_bp"),1,9000)
 var compost:=_integer_range(g.get("compost_bp"),0,1000)
 var weights:Variant=g.get("weights")
 if base<0 or compost<0 or not weights is Array or weights.size()!=3:return {}
 var a:=_integer_range(weights[0],1,98)
 var b:=_integer_range(weights[1],1,98)
 var c:=_integer_range(weights[2],1,98)
 if a<1 or b<1 or c<1 or a+b+c!=100:return {}
 return {"v":1,"base_bp":base,"compost_bp":compost,"weights":[a,b,c]}

func _integer_range(n: Variant,lo: int,hi: int) -> int:
 if not (n is int or n is float) or not is_finite(float(n)) or n<lo or n>hi or n!=int(n):return -1
 return int(n)

func _gene_bp(gene: Dictionary,compost: bool) -> int:
 return int(gene.base_bp)+(int(gene.compost_bp) if compost else 0)

func _variant_cutoffs(bp: int,weights: Array) -> Vector3i:
 return Vector3i(floori(float(bp*int(weights[0]))/100.),
  floori(float(bp*(int(weights[0])+int(weights[1])))/100.),bp)

func _gene_report(crop: String,requested: int,mode: int,gene: Dictionary,compost: bool) -> Dictionary:
 var spec:Dictionary=Catalog.GENES[crop]
 var legacy:=gene.is_empty()
 var base:= (2000 if mode==1 else 550) if legacy else int(gene.base_bp)
 var bp:=base if legacy else _gene_bp(gene,compost)
 # Before this feature the rare roll was float and choices were equal; use
 # an exact third of the legacy rate rather than integer-rounding its odds.
 var variant:Dictionary={"gold":float(bp)/3.,"ivory":float(bp)/3.,"violet":float(bp)/3.}
 if not legacy:
  var cuts:=_variant_cutoffs(bp,gene.weights)
  variant={"gold":cuts.x,"ivory":cuts.y-cuts.x,"violet":cuts.z-cuts.y}
 return {"crop":crop,"mode":mode,"requested_mode":requested,"role":spec.role,"title":spec.title,
  "mutation_bp":bp,"mutation_percent":float(bp)/100.,"base_bp":base,
  "compost_bp":0 if legacy else int(gene.compost_bp),"variant_bp_by_tag":variant,
  "supports_giant":crop in GIANT_CROPS,"compost":compost,"legacy":legacy}

func _roll_variant(rng: RandomNumberGenerator,gene: Dictionary,compost: bool) -> String:
 var cuts:=_variant_cutoffs(_gene_bp(gene,compost),gene.weights)
 var draw:=rng.randi_range(0,9999)
 if draw>=cuts.z:return "plain"
 if draw<cuts.x:return "gold"
 if draw<cuts.y:return "ivory"
 return "violet"

func upgrade(p: Dictionary,index: int) -> void:
 var defaults={"moisture":100. if p.get("watered",false) else 0.,"hydrated":0.,"growing_time":0.,"waters":0,"care_bonus":0.,"style":0,"seed_roll":farm.market_seed+index*719+farm.day*1709,"weed_wave":1 if p.get("weed_done",false) or p.get("weeds",false) else 0,"pest_wave":1 if p.get("pest_done",false) or p.get("pests",false) else 0,"form_locked":false,"giant":false,"variant":"plain","stars":1}
 for key in defaults:
  if not p.has(key):p[key]=defaults[key]
 if not p.has("last_crop"):p["last_crop"]=p["crop"]
 if not p.has("last_style"):p["last_style"]=int(p["style"])
 if not p.has("reserve"):p["reserve"]=RESERVE_EMPTY

func plant(p: Dictionary,index: int,mode: int,specialty: String) -> void:
 farm.plant_serial+=1
 for key in ["moisture","hydrated","growing_time","waters","care_bonus","weed_wave","pest_wave"]:p[key]=0.
 p["style"]=mode;p["seed_roll"]=farm.market_seed+farm.plant_serial*7919+index*103
 p["last_crop"]=p["crop"];p["last_style"]=mode
 p["gene"]=_new_gene(str(p["crop"]),mode)
 p.erase("gene_compost")
 p["field_specialty"]=specialty;p["reserve"]=RESERVE_EMPTY
 p["form_locked"]=false;p["giant"]=false;p["variant"]="plain";p["stars"]=1;p.erase("result")
func water(p: Dictionary,has_reservoir: bool=false) -> bool:
 if p.get("crop","")=="" or float(p["progress"])>=1. or float(p.get("moisture",0.))>82.:return false
 p["moisture"]=100.;p["watered"]=true;p["waters"]=int(p.get("waters",0))+1
 if has_reservoir and int(p.get("reserve",RESERVE_EMPTY))==RESERVE_EMPTY:p["reserve"]=RESERVE_READY
 return true
func care(p: Dictionary) -> void:
 var bonus:=minf(float(profile(p)["care"]),.15-float(p.get("care_bonus",0.)))
 if bonus<=0. or float(p["progress"])>=1.:return
 p["care_bonus"]=float(p.get("care_bonus",0.))+bonus;p["progress"]=minf(.999,float(p["progress"])+bonus)
func _drain(cfg: Dictionary,weather: String) -> float:
 return 100./(float(cfg.water)*farm.campaign.irrigation())*(1.08 if weather=="sun" else 1.)

func _growth_factor(p: Dictionary) -> float:
 var factor:=float(p.get("soil_growth",1.))
 if p.crop in ["wheat","corn"]:
  factor*=[1.,1.12,1.25,1.35][farm.construction.level("mill")]
 if p.get("weeds",false):factor*=.72
 if p.get("pests",false):factor*=.68
 return factor

# Assume the current weather and hazards continue. Spend any armed reserve
# at the same threshold as tick(), then account for slower dry growth.
func remaining_seconds(p: Dictionary,weather: String) -> float:
 if p.get("crop","")=="" or float(p.progress)>=1.:return 0.
 var cfg:=profile(p)
 var work: float=(1.-float(p.progress))*farm.CROP_DATA[p.crop].grow_seconds/_growth_factor(p)
 var wet_rate:=1.+float(cfg.bonus)
 if weather=="rain":return work/wet_rate
 var water:=float(p.get("moisture",0.))
 if int(p.get("reserve",RESERVE_EMPTY))==RESERVE_READY:
  water=maxf(0.,water-RESERVE_THRESHOLD)+100.
 var wet:=minf(work/wet_rate,water/_drain(cfg,weather))
 return wet+maxf(0.,work-wet*wet_rate)/.58

func tick(p: Dictionary,delta: float,weather: String="sun") -> void:
 if p.get("crop","")=="" or float(p["progress"])>=1.:return
 var cfg:=profile(p);var moisture:=float(p.get("moisture",0.))
 var drain:=_drain(cfg,weather)
 var wet_seconds:=minf(delta,moisture/drain)
 var remaining_moisture:=maxf(0.,moisture-drain*delta)
 if weather=="rain":
  wet_seconds=delta;remaining_moisture=100.
 elif int(p.get("reserve",RESERVE_EMPTY))==RESERVE_READY:
  # Split the interval at the refill so an offline tick and small play ticks
  # both spend at most one reserve and grow with the refilled water.
  var until_refill:=maxf(0.,(moisture-RESERVE_THRESHOLD)/drain)
  if delta>=until_refill:
   var after_refill:=delta-until_refill
   wet_seconds=until_refill+minf(after_refill,100./drain)
   remaining_moisture=maxf(0.,100.-after_refill*drain)
   p["reserve"]=RESERVE_USED
   p["waters"]=int(p.get("waters",0))+1
 p["moisture"]=remaining_moisture;p["watered"]=remaining_moisture>8.
 p["hydrated"]=float(p.get("hydrated",0.))+wet_seconds;p["growing_time"]=float(p.get("growing_time",0.))+delta
 var rate_time:=wet_seconds*(1.+float(cfg["bonus"]))+(delta-wet_seconds)*.58
 var seconds: float=farm.CROP_DATA[p["crop"]]["grow_seconds"]
 var growth:=_growth_factor(p)
 p["progress"]=minf(1.,float(p["progress"])+rate_time*growth/seconds);p["care_clock"]=float(p.get("care_clock",0.))+delta
 var waves:=3 if farm.CROP_DATA[p["crop"]].get("fantasy",false) else 1
 for kind in ["weed","pest"]:
  var wave:=int(p.get(kind+"_wave",0));var flag: String="weeds" if kind=="weed" else "pests"
  var threshold:=seconds*((.24 if kind=="weed" else .46)+wave*.34)
  if wave<waves and not p.get(flag,false) and float(p["care_clock"])>threshold and float(p["progress"])<.93:
   var rng:=RandomNumberGenerator.new();rng.seed=int(p.get("seed_roll",0))+wave*8311+(19 if kind=="weed" else 79)
   p[kind+"_wave"]=wave+1
   if rng.randf()<(.28 if kind=="weed" else .22):
    var mask=1<<rng.randi_range(0,2)
    if rng.randf()<.20:mask|=1<<rng.randi_range(0,2)
    p[flag]=true;p[kind+"_mask"]=mask;p[kind+"_done"]=false
 if float(p["progress"])>=.65 and not p.get("form_locked",false):_form(p)
 if float(p["progress"])>=1. and not p.has("result"):p["result"]=result(p)
func _form(p: Dictionary) -> void:
 var rng:=RandomNumberGenerator.new();rng.seed=int(p["seed_roll"])
 var care_ratio:=float(p.get("hydrated",0.))/maxf(1.,float(p.get("growing_time",0.)))
 var giant_chance: float=(.21 if int(p["style"])==2 else .035)*(.55+.45*care_ratio)
 if int(p["style"])==2 and p.get("field_specialty","")=="giant":giant_chance+=GIANT_BONUS
 p["giant"]=p["crop"] in GIANT_CROPS and rng.randf()<giant_chance
 var gene:=_saved_gene(p)
 if gene.is_empty():
  # Preserve every original draw and appearance for pre-feature crops.
  p["variant"]=["gold","ivory","violet"][rng.randi_range(0,2)] if rng.randf()<(.20 if int(p["style"])==1 else .055) else "plain"
 else:p["variant"]=_roll_variant(rng,gene,p.get("gene_compost",false)==true)
 p["form_locked"]=true
func result(p: Dictionary) -> Dictionary:
 if not p.has("seed_roll"):upgrade(p,maxi(0,farm.plots.find(p)))
 if p.has("result"):return p["result"].duplicate(true)
 if not p.get("form_locked",false):_form(p)
 var rng:=RandomNumberGenerator.new();rng.seed=int(p["seed_roll"])+3471
 var ratio:=float(p.get("hydrated",0.))/maxf(1.,float(p.get("growing_time",0.)))
 if float(p.get("growing_time",0.))<1.:ratio=.65 if p.get("watered",false) else .25
 var score:=ratio*2.2+float(p.get("care_bonus",0.))*8.+(.65 if int(p.get("style",0))==1 else 0.)+rng.randf_range(.1,.8)
 if p.get("field_specialty","")=="quality" and ratio>=.60 and not p.get("weeds",false) and not p.get("pests",false):score+=QUALITY_BONUS
 if p.get("weeds",false):score-=.55
 if p.get("pests",false):score-=.70
 var stars:=clampi(1+floori(score),1,5);p["stars"]=stars
 var span: Vector2i=profile(p)["range"];var amount:=rng.randi_range(span.x,span.y)
 if int(p.get("style",0))==1:amount=maxi(span.x,amount-1)
 if p.get("pests",false):amount=maxi(1,amount-2)
 if p.get("giant",false):amount=roundi(amount*rng.randf_range(2.1,3.2))
 amount+=int(p.get("element_yield",0))
 return {"amount":amount,"stars":stars,"variant":p.get("variant","plain"),"giant":p.get("giant",false)}
func animal_result(a: Dictionary,meat: bool=false) -> Dictionary:
 var rng:=RandomNumberGenerator.new();rng.seed=int(a["id"])*7919+int(a.get("production_day",farm.day))*1237+int(a.get("last_produced",0.))*71+(37 if meat else 0)
 var condition:=minf(float(a["hunger"]),float(a["thirst"]))/100.
 var stars:=clampi(1+floori(condition*2.+float(a.get("bond",0))*.012+rng.randf()*.6),1,5)
 var spans: Dictionary={"pig":Vector2i(12,20),"rabbit":Vector2i(4,7),"chicken":Vector2i(3,6),"duck":Vector2i(4,7),"cow":Vector2i(24,38)} if meat else {"cow":Vector2i(2,4),"milk_goat":Vector2i(2,3),"sheep":Vector2i(2,5),"alpaca":Vector2i(3,6)}
 var span: Vector2i=spans.get(a["type"],Vector2i(1,1))
 return {"amount":rng.randi_range(span.x,span.y),"stars":stars,"variant":"plain","giant":false}
