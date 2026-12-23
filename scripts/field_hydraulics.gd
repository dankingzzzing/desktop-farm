extends RefCounted
## Bounded, deterministic game model. Pressure is a relative index, not kPa.
## Water units share the soil-moisture scale. No RNG, frame clock or save writes here.
const Graph=preload("res://scripts/farm_pipe_network.gd")
const Grid=preload("res://scripts/farm_pipe_grid.gd")
const INSTALL=45
const UPGRADE=55
const SERVICE=5
const CAP=160.
const SEAL_LIFE=16
const COSTS={"install":INSTALL,"upgrade":UPGRADE,"service":SERVICE,"mode":0,"power":0,"intake":0}
const DIR:=[Vector2i.RIGHT,Vector2i.DOWN,Vector2i.LEFT,Vector2i.UP]

static func fresh()->Dictionary:
 return {"v":1,"pump":1,"wear":0,"tank":0.,"drip":false,"gates":{}}

static func _number(v:Variant,fallback:float,lo:float,hi:float)->float:
 if typeof(v) not in [TYPE_FLOAT,TYPE_INT] or not is_finite(float(v)):return fallback
 return clampf(float(v),lo,hi)

static func clean(raw:Variant,pipes:Array)->Dictionary:
 if not raw is Dictionary or _number(raw.get("v"),0.,0.,999.)!=1.:return {}
 var s:=fresh()
 s.pump=int(_number(raw.get("pump"),1.,1.,3.))
 s.wear=int(_number(raw.get("wear"),0.,0.,SEAL_LIFE))
 s.tank=_number(raw.get("tank"),0.,0.,CAP)
 s.drip=raw.get("drip") is bool and raw.get("drip")
 # Optional controls: old saves omit both keys, preserving spring-assisted service.
 for key:String in ["stopped","cistern_only"]:
  if raw.get(key) is bool and raw.get(key):s[key]=true
 var gates:Variant=raw.get("gates")
 if gates is Dictionary:
  for cell:String in pipes:
   var v:float=_number(gates.get(cell),-1.,-1.,4.)
   if v==floorf(v) and v>=0 and v<4:s.gates[cell]=int(v)
 return s

static func measured_length(section:int,path:Array)->float:
 var metres:=0.
 for i in range(1,path.size()):
  var a:=Grid._xz(section,Graph.position(path[i-1]))
  var b:=Grid._xz(section,Graph.position(path[i]))
  metres+=a.distance_to(b)
 return metres

static func plan(section:int,state:Dictionary,graph:Dictionary,indices:Array,plots:Array)->Dictionary:
 # Equal allocation before pressure correction; sorting prevents insertion-order bias.
 var ordered:Array=indices.duplicate()
 ordered.sort()
 if ordered.is_empty() or state.get("stopped",false):return {}
 var grams:Dictionary={}
 var pressures:Dictionary={}
 var draw:=0.
 var wear:=int(state.wear)
 var pump:=int(state.pump)
 var drip:=bool(state.drip)
 var filter:=1.-.22*float(wear)/SEAL_LIFE
 var leaking:=wear>=SEAL_LIFE
 var available:=float([0,105,153,210][pump])
 var boost:=minf(float(state.tank),48.)
 # Default unchanged. Isolating the spring makes the remaining stored volume a hard budget.
 var restricted:=bool(state.get("cistern_only",false))
 var total:=minf(float(state.tank),available+boost) if restricted else available+boost
 if total<.0001:return {}
 var loss:=.26 if leaking else 0.
 var share:=total*(1.-loss)/float(ordered.size())
 var efficiency:=.98 if drip else .80
 for index:int in ordered:
  if index<0 or index>=plots.size() or not graph.paths.has(index):return {}
  var route:Array=graph.paths[index]
  var common_load:=0.
  # More simultaneous endpoints sharing upstream segments -> larger head loss.
  for peer:int in ordered:
   if peer==index:continue
   if not graph.paths.has(peer):return {}
   var other:Array=graph.paths[peer]
   for j in range(1,mini(route.size(),other.size())):
    if route[j]!=other[j]:break
    common_load+=1.
  var p:=clampf((.94+.13*(pump-1)-.038*measured_length(section,route)-.008*common_load)*filter*(1.-loss),.12,1.)
  if restricted:p*=lerpf(.45,1.,smoothstep(0.,available,total))
  pressures[index]=p
  var moisture:=clampf(float(plots[index].get("moisture",0.)),0.,100.)
  var amount:=minf(100.-moisture,share*efficiency*p)
  if amount<=0.:return {}
  grams[index]=amount
  draw+=amount/efficiency
 # Rainwater is used first. Actual water draw includes seepage / spray waste.
 var withdrawn:=minf(total,draw/(1.-loss))
 var rain_used:=minf(float(state.tank),withdrawn)
 var after:=state.duplicate(true)
 after.tank=maxf(0.,float(state.tank)-rain_used)
 after.wear=mini(SEAL_LIFE,wear+1)
 return {"after":after,"doses":grams,"pressures":pressures,"rain":rain_used,
  "source":withdrawn-rain_used,"lost":withdrawn-draw*efficiency,"drip":drip,"leak":leaking}
