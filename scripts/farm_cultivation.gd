extends RefCounted

const MODES=[{"name":"稳产","cost":0,"tip":"普通种子 · 产量稳定"},{"name":"精品","cost":1,"tip":"多用 1 颗种子 · 更容易得到高星与异色"},{"name":"巨果试验","cost":2,"tip":"多用 2 颗种子 · 南瓜、草莓、番茄、玉米有机会变大"}]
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
 "moonpumpkin":{"water":120.,"bonus":.42,"care":.018,"range":Vector2i(4,7)}}
const GIANT_CROPS=["pumpkin","strawberry","tomato","corn","moonpumpkin"]
var farm: Node
func setup(owner_farm: Node) -> void:
 farm=owner_farm
 for i in farm.plots.size():upgrade(farm.plots[i],i)
func profile(p: Dictionary) -> Dictionary:return PROFILES.get(p.get("crop",""),PROFILES["carrot"])
func seed_cost(key: String,mode: int=-1) -> int:
 return int(farm.CROP_DATA[key].get("seed_cost",1))+int(MODES[clampi(farm.planting_mode if mode<0 else mode,0,2)]["cost"])
func upgrade(p: Dictionary,index: int) -> void:
 var defaults={"moisture":100. if p.get("watered",false) else 0.,"hydrated":0.,"growing_time":0.,"waters":0,"care_bonus":0.,"style":0,"seed_roll":farm.market_seed+index*719+farm.day*1709,"weed_wave":1 if p.get("weed_done",false) or p.get("weeds",false) else 0,"pest_wave":1 if p.get("pest_done",false) or p.get("pests",false) else 0,"form_locked":false,"giant":false,"variant":"plain","stars":1}
 for key in defaults:
  if not p.has(key):p[key]=defaults[key]
func plant(p: Dictionary,index: int) -> void:
 farm.plant_serial+=1
 for key in ["moisture","hydrated","growing_time","waters","care_bonus","weed_wave","pest_wave"]:p[key]=0.
 p["style"]=farm.planting_mode;p["seed_roll"]=farm.market_seed+farm.plant_serial*7919+index*103
 p["form_locked"]=false;p["giant"]=false;p["variant"]="plain";p["stars"]=1;p.erase("result")
func water(p: Dictionary) -> bool:
 if p.get("crop","")=="" or float(p["progress"])>=1. or float(p.get("moisture",0.))>82.:return false
 p["moisture"]=100.;p["watered"]=true;p["waters"]=int(p.get("waters",0))+1;return true
func care(p: Dictionary) -> void:
 var bonus:=minf(float(profile(p)["care"]),.15-float(p.get("care_bonus",0.)))
 if bonus<=0. or float(p["progress"])>=1.:return
 p["care_bonus"]=float(p.get("care_bonus",0.))+bonus;p["progress"]=minf(.999,float(p["progress"])+bonus)
func tick(p: Dictionary,delta: float,weather: String="sun") -> void:
 if p.get("crop","")=="" or float(p["progress"])>=1.:return
 var cfg:=profile(p);var moisture:=float(p.get("moisture",0.));var drain: float=100./(float(cfg["water"])*farm.campaign.irrigation())*(1.08 if weather=="sun" else 1.)
 if weather=="rain":moisture=100.
 var wet_seconds:=delta if weather=="rain" else minf(delta,moisture/drain)
 p["moisture"]=100. if weather=="rain" else maxf(0.,moisture-drain*delta);p["watered"]=float(p["moisture"])>8.
 p["hydrated"]=float(p.get("hydrated",0.))+wet_seconds;p["growing_time"]=float(p.get("growing_time",0.))+delta
 var rate_time:=wet_seconds*(1.+float(cfg["bonus"]))+(delta-wet_seconds)*.58
 if p.get("weeds",false):rate_time*=.72
 if p.get("pests",false):rate_time*=.68
 var seconds: float=farm.CROP_DATA[p["crop"]]["grow_seconds"]
 p["progress"]=minf(1.,float(p["progress"])+rate_time/seconds);p["care_clock"]=float(p.get("care_clock",0.))+delta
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
 p["giant"]=p["crop"] in GIANT_CROPS and rng.randf()<giant_chance
 p["variant"]=["gold","ivory","violet"][rng.randi_range(0,2)] if rng.randf()<(.20 if int(p["style"])==1 else .055) else "plain"
 p["form_locked"]=true
func result(p: Dictionary) -> Dictionary:
 if not p.has("seed_roll"):upgrade(p,maxi(0,farm.plots.find(p)))
 if p.has("result"):return p["result"].duplicate(true)
 if not p.get("form_locked",false):_form(p)
 var rng:=RandomNumberGenerator.new();rng.seed=int(p["seed_roll"])+3471
 var ratio:=float(p.get("hydrated",0.))/maxf(1.,float(p.get("growing_time",0.)))
 if float(p.get("growing_time",0.))<1.:ratio=.65 if p.get("watered",false) else .25
 var score:=ratio*2.2+float(p.get("care_bonus",0.))*8.+(.65 if int(p.get("style",0))==1 else 0.)+rng.randf_range(.1,.8)
 if p.get("weeds",false):score-=.55
 if p.get("pests",false):score-=.70
 var stars:=clampi(1+floori(score),1,5);p["stars"]=stars
 var span: Vector2i=profile(p)["range"];var amount:=rng.randi_range(span.x,span.y)
 if int(p.get("style",0))==1:amount=maxi(span.x,amount-1)
 if p.get("pests",false):amount=maxi(1,amount-2)
 if p.get("giant",false):amount=roundi(amount*rng.randf_range(2.1,3.2))
 return {"amount":amount,"stars":stars,"variant":p.get("variant","plain"),"giant":p.get("giant",false)}
func animal_result(a: Dictionary,meat: bool=false) -> Dictionary:
 var rng:=RandomNumberGenerator.new();rng.seed=int(a["id"])*7919+int(a.get("production_day",farm.day))*1237+int(a.get("last_produced",0.))*71+(37 if meat else 0)
 var condition:=minf(float(a["hunger"]),float(a["thirst"]))/100.
 var stars:=clampi(1+floori(condition*2.+float(a.get("bond",0))*.012+rng.randf()*.6),1,5)
 var spans: Dictionary={"pig":Vector2i(12,20),"rabbit":Vector2i(4,7),"chicken":Vector2i(3,6),"duck":Vector2i(4,7),"cow":Vector2i(24,38)} if meat else {"cow":Vector2i(2,4),"sheep":Vector2i(2,5),"alpaca":Vector2i(3,6)}
 var span: Vector2i=spans.get(a["type"],Vector2i(1,1))
 return {"amount":rng.randi_range(span.x,span.y),"stars":stars,"variant":"plain","giant":false}
