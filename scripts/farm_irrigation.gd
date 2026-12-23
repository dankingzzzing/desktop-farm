extends RefCounted
## Optional field infrastructure, separate from livestock troughs and crop
## watering. Procurement and valve operation publish only after a slot write.
const Layout := preload("res://scripts/ranch_layout.gd")
const Supply=preload("res://scripts/field_hydraulics.gd")
const COST := 80
const Network := preload("res://scripts/farm_pipe_network.gd")

var farm: Node
var _sections: Dictionary = {}
var _graphs:Dictionary={}
var _writing:=false
var last_dose:Dictionary={}

func setup(owner: Node,saved: Variant=null) -> void:
 farm=owner
 last_dose.clear()
 _sections.clear()
 _graphs.clear()
 _writing=false
 var sections: Variant=saved.get("sections") if saved is Dictionary else null
 if not sections is Dictionary:return
 for section in Layout.FIELD_SECTIONS.size():
  if not farm.fields.is_open(section):continue
  var key:=str(section)
  var state: Variant=sections.get(key)
  if not state is Dictionary:continue
  var installed: Variant=state.get("installed",false)
  if not installed is bool or not installed:continue
  var opened: Variant=state.get("open",false)
  # An old/malformed flag never starts water. Do keep a valid installation.
  var data:Dictionary={"installed":true,"open":opened is bool and opened}
  if state.has("custom") or state.has("pipes") or state.has("nozzles"):
   # A damaged custom graph must not resurrect the whole-field legacy pipe.
   var marker:Variant=state.get("custom")
   if not (marker is bool and marker):data.open=false
   data.custom=true
   var pipes:=Network.clean_cells(state.get("pipes"))
   data.pipes=pipes
   data.nozzles=Network.clean_nozzles(state.get("nozzles"),pipes,section,farm)
   var supply:=Supply.clean(state.get("supply"),pipes)
   if not supply.is_empty():data.supply=supply
  _sections[key]=data

func settings() -> Dictionary:
 return {"sections":_sections.duplicate(true)}

func blocks_auto_water(section: int) -> bool:
 var state: Dictionary=_sections.get(str(section),{})
 return not state.is_empty() and not state.open


# No persisted connectivity, animations or open-state guesses. Derived routes
# are cached per topology and returned as snapshots, not writable aliases.
func network_state(section: int) -> Dictionary:
 var allowed:bool=farm!=null and farm.fields.is_open(section)
 var state:Dictionary=_sections.get(str(section),{}) if allowed else {}
 var active:=bool(state.get("custom",false))
 var pipes:Array[String]=[]
 var nozzles:Array[String]=[]
 var connected:Array[String]=[]
 var wet:Array[int]=[]
 var paths:Dictionary={}
 if active:
  pipes.assign(state.pipes)
  nozzles.assign(state.nozzles)
  var graph:=_topology(section)
  connected.assign(graph.connected)
  wet.assign(graph.wet)
  paths=graph.paths.duplicate(true)
 return {"active":active,"open":bool(state.get("open",false)),"editable":_operation_block(allowed).is_empty(),
  "source":Network.SOURCE,"pipes":pipes,"nozzles":nozzles,"connected":connected,"wet":wet,"paths":paths,
  "supply":state.get("supply",{}).duplicate(true),"pipe_cost":Network.PIPE_COST,"nozzle_cost":Network.NOZZLE_COST}

func _topology(section: int) -> Dictionary:
 if not _graphs.has(section):
  var state:Dictionary=_sections[str(section)]
  _graphs[section]=Network.topology(section,state.pipes,state.nozzles,state.get("supply",{}).get("gates",{}))
 return _graphs[section]

func supply_block(section:int)->String:
 var s:Dictionary=_sections.get(str(section),{}).get("supply",{})
 if s.get("stopped",false):return "pump_off"
 if s.get("cistern_only",false) and float(s.get("tank",0.))<.0001:return "source_dry"
 return ""

func custom_misses_plot(section: int,index: int) -> bool:
 var state:Dictionary=_sections.get(str(section),{})
 return bool(state.get("custom",false)) and not _topology(section).paths.has(index)

func quote(section: int,action: String,cell: String) -> Dictionary:
 var field_open:bool=farm!=null and farm.fields.is_open(section)
 var blocked:=_operation_block(field_open)
 var cost:int=Network.PIPE_COST if action=="pipe" else (Network.NOZZLE_COST if action=="nozzle" else 0)
 var reason:String={"field_locked":"先开垦这块田区。","paused":"先解除暂停。","busy":"正在保存管网。","save_blocked":"存档不可写，管网保持原样。"}.get(blocked,"")
 var state:Dictionary=_sections.get(str(section),{}) if field_open else {}
 var occupied:bool=cell in state.get("pipes",[])
 var nozzle:bool=cell in state.get("nozzles",[])
 if reason.is_empty():
  if action not in ["pipe","nozzle","remove","branch"]:reason="未知的铺管操作。"
  elif cell==Network.SOURCE:reason="这里是固定的水源，不需要铺管，也不能拆除。"
  elif not Network.buildable(cell):reason="只能在田区内的通道或畦边铺管。"
  elif action=="pipe" and occupied:reason="这里已经铺有水管。"
  elif action=="remove" and not occupied:reason="这里没有可以拆除的管件。"
  elif action=="branch" and (not state.has("supply") or not occupied):reason="请先安装泵站，然后在管段上设置分流方向。"
  elif action=="nozzle":
   var i:=Network.outlet_plot(section,cell)
   if i<0:reason="喷头只能装在田畦外缘的喷头位。"
   elif i>=farm.plots.size() or not farm.construction.plot_open(i):reason="先解锁相应的田畦。"
   elif not occupied:reason="先在这个喷头位铺一节水管。"
   elif nozzle:reason="这里已经装有喷头。"
 if reason.is_empty() and farm.coins<cost:reason="需要 %d 金币，余额不足。"%cost
 if not reason.is_empty():return {"ok":false,"cost":cost,"reason":reason}
 var tip:String={"pipe":"铺设一节水管","nozzle":"在这节水管上装喷头","branch":"依次向东、南、西、北送水，再点回到贯通；免费","remove":"拆除水管和附带喷头，不返还金币"}.get(action,"")
 return {"ok":true,"cost":cost,"reason":tip}

func edit(section: int,action: String,cell: String) -> bool:
 var offer:=quote(section,action,cell)
 if not offer.ok:return false
 var draft:=_sections.duplicate(true)
 var key:=str(section)
 var state:Dictionary=draft.get(key,{})
 if not state.get("custom",false):
  # Taking ownership of the layout is explicit; no legacy coverage is copied.
  state={"installed":true,"custom":true,"open":false,"pipes":[],"nozzles":[]}
 match action:
  "pipe":
   state.pipes.append(cell)
   state.pipes.sort()
  "nozzle":
   state.nozzles.append(cell)
   state.nozzles.sort()
  "branch":
   var direction:int=int(state.supply.gates.get(cell,-1))+1
   if direction>=4:state.supply.gates.erase(cell)
   else:state.supply.gates[cell]=direction
  "remove":
   if state.has("supply"):state.supply.gates.erase(cell)
   state.pipes.erase(cell)
   state.nozzles.erase(cell)
 draft[key]=state
 return _commit(section,draft,farm.coins-int(offer.cost))

# A retrofit is opt-in for an authored network. Old automatic watering is untouched.
func configure(section:int,action:String)->bool:
 var key:=str(section)
 var state:Dictionary=_sections.get(key,{})
 if not _operation_block(farm.fields.is_open(section)).is_empty() or not state.get("custom",false):return false
 var old:Dictionary=state.get("supply",{})
 var cost:int=Supply.COSTS.get(action,-1)
 if cost<0 or farm.coins<cost:return false
 if (action=="install")!=old.is_empty():return false
 var s:=Supply.fresh() if old.is_empty() else old.duplicate(true)
 match action:
  "upgrade":
   if int(s.pump)>=3:return false
   s.pump+=1
  "service":
   if int(s.wear)==0:return false
   s.wear=0
  "mode":s.drip=not bool(s.drip)
  "power","intake":
   var flag:="stopped" if action=="power" else "cistern_only"
   if s.get(flag,false):s.erase(flag)
   else:s[flag]=true
 var draft:=_sections.duplicate(true)
 draft[key].supply=s
 return _commit(section,draft,farm.coins-cost)

func catch_rain(delta:float,weather:String)->void:
 # Online simulation only; normal farm saves persist this just like soil and growth.
 if weather!="rain" or delta<=0. or not is_finite(delta) or farm.paused or _writing or farm.save_blocked():return
 for data:Dictionary in _sections.values():
  if data.has("supply"):data.supply.tank=minf(Supply.CAP,float(data.supply.tank)+delta*1.5)

func delivery(section:int,indices:Array)->Dictionary:
 var state:Dictionary=_sections.get(str(section),{})
 if not state.has("supply"):return {}
 if not state.open or farm.weather=="rain":return {"blocked":true}
 var plan:=Supply.plan(section,state.supply,_topology(section),indices,farm.plots)
 return {"blocked":true} if plan.is_empty() else plan

func draft_delivery(section:int,batch:Dictionary)->Dictionary:
 var draft:=settings()
 draft.sections[str(section)].supply=batch.after
 return draft

func publish_delivery(section:int,batch:Dictionary)->void:
 _sections[str(section)].supply=batch.after
 last_dose[section]={"pressures":batch.pressures.duplicate(),"doses":batch.doses.duplicate(),"drip":batch.drip,"leak":batch.leak}

func status(section: int) -> Dictionary:
 var field_open: bool=farm!=null and farm.fields.is_open(section)
 var state: Dictionary=_sections.get(str(section),{}) if field_open else {}
 var installed:=not state.is_empty()
 var opened:=installed and bool(state.open)
 var can_afford: bool=field_open and farm.coins>=COST
 var blocked:=_operation_block(field_open)
 var code:=blocked
 if code.is_empty():
  if installed:code="valve_open" if opened else "valve_closed"
  else:code="unbuilt" if can_afford else "afford"
 var reason: String={
  "field_locked":"先开垦这块田区",
  "paused":"已暂停，暂时不能操作灌溉支管",
  "save_blocked":"存档不可写 · 未更改灌溉支管",
  "busy":"正在保存支管",
  "afford":"安装支管需要 %d 金币"%COST,
  "unbuilt":"未安装支管 · 仍可用自动浇水车",
  "valve_open":"阀门已开 · 启用自动浇灌后按需供水",
  "valve_closed":"阀门已关 · 本区暂不自动浇灌",
 }.get(code,"")
 if state.get("custom",false) and code=="valve_open":
  var count:int=_topology(section).wet.size()
  reason="阀门已开 · %d 畦的喷头已接通水源"%count if count>0 else "阀门已开 · 暂无喷头与水源连通"
 return {"section":section,"field_open":field_open,"installed":installed,"open":opened,"cost":COST,
  "can_build":blocked.is_empty() and not installed and can_afford,
  "can_toggle":blocked.is_empty() and installed,"code":code,"reason":reason}

func _operation_block(field_open: bool) -> String:
 if not field_open:return "field_locked"
 if farm.paused:return "paused"
 if farm.save_blocked():return "save_blocked"
 if _writing:return "busy"
 return ""

func build(section: int) -> bool:
 if not status(section).can_build:return false
 var draft:=_sections.duplicate(true)
 # One explicit first open; installation alone never replaces a closed valve.
 draft[str(section)]={"installed":true,"open":false}
 return _commit(section,draft,farm.coins-COST)

func set_valve(section: int, opened: bool) -> bool:
 var current:=status(section)
 if not current.can_toggle:return false
 if current.open==opened:return true
 var draft:=_sections.duplicate(true)
 draft[str(section)]["open"]=opened
 return _commit(section,draft,farm.coins)

func _commit(section: int,next: Dictionary,next_coins: int) -> bool:
 _writing=true
 var saved: bool=farm._write_irrigation_settings({"sections":next},next_coins)
 if saved:
  _sections=next
  _graphs.erase(section)
  farm.coins=next_coins
 _writing=false
 farm.save_status_changed.emit()
 if saved:
  farm.irrigation_changed.emit(section)
  farm.changed.emit()
 return saved
