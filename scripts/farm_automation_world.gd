extends Node3D
## Bridges committed farm operations to strictly cosmetic, bounded world actors.
## It does not own a timer, economy, setting, input, or movement obstacle.
const Layout := preload("res://scripts/ranch_layout.gd")
const Machinery := preload("res://scripts/farm_automation_machinery.gd")
const Bee := preload("res://scripts/farm_automation_bee.gd")
const Pipe := preload("res://scripts/farm_irrigation_pipes.gd")
const Flow := preload("res://scripts/farm_irrigation_flow.gd")
const IrrigationLayout := preload("res://scripts/farm_irrigation_layout.gd")
const LaidPipe := preload("res://scripts/farm_pipe_network_scene.gd")
const PipeGrid := preload("res://scripts/farm_pipe_grid.gd")
const VALVE_REACH := 2.2
const CareStand := preload("res://scripts/farm_care_stand.gd")
const CareBee := preload("res://scripts/farm_field_care_bee.gd")
const HarvestBee := preload("res://scripts/farm_field_harvest_bee.gd")
const KINDS := ["water","harvest","sow","care"]
const NAMES := {"water":"RowIrrigator","harvest":"RowHarvester","sow":"SowingBee","care":"FieldCareStand"}
const MODEL_KINDS := {"water":"irrigation","harvest":"harvest"}

var _garden: Node3D
var _farm: Node
var _world: Node3D
var _workers: Dictionary = {}
var _care_bees: Dictionary = {}
var _pipes: Dictionary = {}
var _parking: Dictionary = {}
var _pending: Dictionary = {}
var _queued := false
var _standby: Dictionary = {}
var _farm_paused := false
var _save_blocked := false

func _ready() -> void:
 set_process(false)

func setup(garden:Node3D,farm:Node) -> void:
 _garden=garden
 _farm=farm
 _world=garden.world
 _farm.connect("automation_action",_queue_action)
 _farm.connect("save_status_changed",_on_save_status_changed)
 sync()

func _process(_delta:float) -> void:
 # HUD, forge and building editor directly assign Farm.paused. Check that
 # single boolean only while at least one physical worker exists.
 if _farm.paused==_farm_paused:return
 _farm_paused=_farm.paused
 _refresh_standby()

func _on_save_status_changed() -> void:
 var blocked:bool=_farm.save_blocked()
 if blocked==_save_blocked:return
 _save_blocked=blocked
 _refresh_standby()

func _show_standby(key:Vector2i,actor:Node3D,blocked:bool) -> void:
 if _standby.get(key)==blocked:return
 _standby[key]=blocked
 # Cosmetic only. Workers defer the latch until any committed cue finishes.
 actor.set_standby_blocked(blocked)
 match KINDS[key.y]:
  "care":
   var bee:=care_bee(key.x)
   if is_instance_valid(bee):bee.set_standby_blocked(blocked)
  "harvest":
   var bee:=harvest_bee(key.x)
   if is_instance_valid(bee):bee.set_standby_blocked(blocked)

func _refresh_standby() -> void:
 for key:Vector2i in _workers:
  var actor:=_workers[key] as Node3D
  if is_instance_valid(actor):
   _show_standby(key,actor,_farm_paused or _save_blocked or _farm.automation.manual_hold(key.x))

# East fence-side aprons: outside the crop crowns and gate lanes. North
# expansion bays use their southern row to give the old reservoir room.
static func berth(section:int,kind:String) -> Vector2:
 if section<0 or section>=Layout.FIELD_SECTIONS.size() or kind not in KINDS:return Vector2.INF
 var far_a:=Layout.plot_center(section*Layout.PLOTS_PER_FIELD+2)
 var far_b:=Layout.plot_center(section*Layout.PLOTS_PER_FIELD+5)
 # The original home field has a raised water race on its east edge. Use
 # the outer headland; keep the walking gate and player-laid pipes clear.
 if kind=="care":
  var rect:Rect2=Layout.FARM_RECT if section<2 else Layout.FIELD_SECTIONS[section].rect
  var middle:=Layout.plot_center(section*Layout.PLOTS_PER_FIELD+1)
  var rack_x:=middle.x if section<2 else middle.x-1.20
  var rack_z:=rect.position.y+.240 if section%2==0 else rect.end.y-.250
  return Vector2(rack_x,rack_z)
 var z:float
 if section==0:
  z=far_a.y-.04 if kind=="water" else (far_a.y+.68 if kind=="harvest" else far_b.y+.32)
 elif section>=2 and section%2==0:
  z=far_b.y-.39 if kind=="water" else (far_b.y+.35 if kind=="harvest" else far_a.y+.15)
 else:
  z=far_a.y-.52 if kind=="water" else (far_a.y+.22 if kind=="harvest" else far_b.y-.43)
 return Vector2(far_a.x+1.16,z)

static func service_lane_z(section:int) -> float:
 if section<0 or section>=Layout.FIELD_SECTIONS.size():return INF
 if section<2:return Layout.FARM_LANES[section*2][0].y
 return float(Layout.FIELD_SECTIONS[section].gate_z)

func _key(section:int,kind:String) -> Vector2i:
 return Vector2i(section,KINDS.find(kind))

func worker(section:int,kind:String) -> Node3D:
 return _workers.get(_key(section,kind)) as Node3D

func care_bee(section:int) -> Node3D:
 return _care_bees.get(section) as Node3D

func harvest_bee(section:int) -> Node3D:
 var machine:=worker(section,"harvest")
 return machine.get_node_or_null("MachineryBody/FieldHarvestBee") as Node3D if is_instance_valid(machine) else null

func irrigation_pipe(section:int) -> Node3D:
 return _pipes.get(section,{}).get("actor") as Node3D

func irrigation_flow(section:int,row:int) -> Node3D:
 var flows:Dictionary=_pipes.get(section,{}).get("flows",{})
 if _pipes.get(section,{}).get("laid",false):return null
 return flows.get(row) as Node3D

## A player-laid outlet replays independently, not once per prefab row.
func irrigation_target_flow(section:int,plot_index:int) -> Node3D:
 var live:Dictionary=_pipes.get(section,{})
 return live.get("flows",{}).get(plot_index) as Node3D if live.get("laid",false) else null

func pump_switch_position(section:int)->Vector3:
 var p:=irrigation_pipe(section)
 if not is_instance_valid(p) or not _pipes[section].get("laid",false) or not is_instance_valid(p.station):return Vector3.INF
 return p.station.power_point()

func irrigation_valve_position(section:int) -> Vector3:
 var pipe:=irrigation_pipe(section)
 if not is_instance_valid(pipe):return Vector3.INF
 return pipe.to_global(pipe.valve_target())

func irrigation_valve_hit(origin:Vector3,direction:Vector3,from:Vector3=Vector3.INF) -> int:
 return int(irrigation_valve_trace(origin,direction,from).get("section",-1))

func irrigation_valve_trace(origin:Vector3,direction:Vector3,from:Vector3=Vector3.INF) -> Dictionary:
 if not origin.is_finite() or not direction.is_finite() or direction.length_squared()<.000001:return {}
 var winner:Dictionary={}
 var ray:=direction.normalized()
 for section:int in _pipes:
  var pipe:=irrigation_pipe(section)
  if not is_instance_valid(pipe):continue
  var point:=irrigation_valve_position(section)
  if from.is_finite() and Vector2(from.x-point.x,from.z-point.z).length_squared()>VALVE_REACH*VALVE_REACH:continue
  var half:Vector3=pipe.valve_hit_half_extents()
  var hit:Variant=AABB(point-half,half*2.).intersects_ray(origin,ray)
  if hit==null:continue
  var distance:=origin.distance_to(hit)
  if winner.is_empty() or distance<float(winner.distance):
   winner={"section":section,"point":point,"distance":distance}
 return winner

func _remove_pipe(section:int) -> void:
 var actor:=irrigation_pipe(section)
 if is_instance_valid(actor):
  for flow:Node3D in _pipes[section].flows.values():flow.cancel()
  remove_child(actor)
  actor.queue_free()
 _pipes.erase(section)

func _sync_laid(section:int,state:Dictionary) -> void:
 var source_point:=PipeGrid.point(_world,section,PipeGrid.SOURCE)
 if not source_point.is_finite():
  _remove_pipe(section)
  return
 var live:Dictionary=_pipes.get(section,{})
 # Farm.changed also fires on unrelated crop/economy updates. Meshes are
 # cached until the actual topology, or its world survey position, changes.
 var s:Dictionary=state.get("supply",{})
 var fittings:Array=[s.get("pump",0),s.get("drip",false),s.get("gates",{})]
 if not live.get("laid",false) or live.get("fittings")!=fittings or live.get("pieces")!=state.pipes or live.get("heads")!=state.nozzles or live.get("anchor")!=source_point:
  if not live.is_empty():
   _remove_pipe(section)
   _pending.erase(_key(section,"water"))
  var actor:=LaidPipe.new()
  actor.name="LaidIrrigation%d"%section
  actor.set_meta("farm_field",section)
  actor.set_meta("farm_automation_kind","laid_water")
  add_child(actor)
  actor.global_transform=Transform3D(Basis.IDENTITY,source_point)
  actor.assemble(_world,section,state)
  live={"actor":actor,"laid":true,"pieces":state.pipes.duplicate(),"heads":state.nozzles.duplicate(),"flows":{},"opened":null,"anchor":source_point,"fittings":fittings}
  _pipes[section]=live
 live.actor.fit_roots(section,bool(s.get("drip",false)),_garden)
 if is_instance_valid(live.actor.station):
  live.actor.station.sync(float(s.tank),not s.get("stopped",false),not s.get("cistern_only",false))
  if s.get("stopped",false):
   for flow:Node3D in live.flows.values():flow.cancel()
   _pending.erase(_key(section,"water"))
 live["paths"]=state.paths
 var opened:=bool(state.open)
 if live.opened!=opened:
  live.opened=opened
  live.actor.set_valve_open(opened)
  if not opened:
   for flow:Node3D in live.flows.values():flow.cancel()
   _pending.erase(_key(section,"water"))

func _sync_pipe(section:int,installed:bool,opened:bool) -> void:
 if _pipes.get(section,{}).get("laid",false):
  _remove_pipe(section)
  _pending.erase(_key(section,"water"))
 if not installed:
  if _pipes.has(section):_remove_pipe(section)
  return
 var open_beds:=PackedInt32Array()
 for index:int in Layout.field_plots(section):
  if _farm.construction.plot_open(index):open_beds.append(index)
 if open_beds.is_empty():
  if _pipes.has(section):_remove_pipe(section)
  return
 if not _pipes.has(section) or _pipes[section].beds!=open_beds:
  if _pipes.has(section):_remove_pipe(section)
  var design:=IrrigationLayout.draw(_world,section,berth(section,"water"),service_lane_z(section),open_beds)
  var actor:=Pipe.build(design.trunk,design.branches,int(design.valve_index),design.nozzles)
  if not is_instance_valid(actor):return
  actor.name="InstalledIrrigation%d"%section
  actor.set_meta("farm_field",section)
  actor.set_meta("farm_automation_kind","installed_water")
  add_child(actor)
  var flows:Dictionary={}
  for row in 2:
   if design.nozzles[row].is_empty():continue
   var playback:=Flow.new()
   playback.name="IrrigationRowFlow%d"%row
   actor.add_child(playback)
   flows[row]=playback
  _pipes[section]={"actor":actor,"flows":flows,"beds":open_beds,"anchor":design.anchor,"columns":design.columns,"opened":null}
 var live:Dictionary=_pipes[section]
 var worker_node:=live.actor as Node3D
 var offset:Vector3=_world.buildings.displacement(Layout.field_building(section))
 var at:Vector3=_world.to_global(live.anchor+offset)
 if not worker_node.global_position.is_equal_approx(at):
  for flow:Node3D in live.flows.values():flow.cancel()
  worker_node.global_position=at
 if live.opened!=opened:
  live.opened=opened
  worker_node.set_valve_open(opened)
  if not opened:
   for flow:Node3D in live.flows.values():flow.cancel()

func sync() -> void:
 if not is_instance_valid(_farm) or not is_instance_valid(_world):return
 # Inspect only deployed settings, not each bed's simulation / eligibility.
 _farm_paused=_farm.paused
 _save_blocked=_farm.save_blocked()
 var selected:Dictionary=_farm.automation_settings().get("rows",{})
 for section in Layout.FIELD_SECTIONS.size():
  var usable:bool=_farm.fields.is_open(section)
  var settings:Dictionary=selected.get(str(section),{}) if usable else {}
  var irrigation:Dictionary=_farm.irrigation_status(section) if usable else {}
  var network:Dictionary=_farm.irrigation_network_state(section) if usable and _farm.has_method("irrigation_network_state") else {}
  var custom:=bool(network.get("active",false))
  var fitted:=custom or bool(irrigation.get("installed",false))
  var level:int=_farm.automation.level(section) if usable else 0
  if _garden.has_method("display_reservoir"):
   _garden.display_reservoir(section,custom and not network.get("supply",{}).is_empty())
  if custom:_sync_laid(section,network)
  else:_sync_pipe(section,fitted,bool(irrigation.get("open",false)))
  var pipe:=irrigation_pipe(section)
  if is_instance_valid(pipe):pipe.set_automation_level(level)
  var blocked:bool=not settings.is_empty() and (_farm_paused or _save_blocked or _farm.automation.manual_hold(section))
  for kind:String in KINDS:
   var key:=_key(section,kind)
   var actor:=_workers.get(key) as Node3D
   if not bool(settings.get(kind,false)) or (kind=="care" and level!=2) or (kind=="water" and fitted):
    if is_instance_valid(actor):
     remove_child(actor)
     actor.queue_free()
    if kind=="care":
     var retired:=care_bee(section)
     if is_instance_valid(retired):
      remove_child(retired)
      retired.queue_free()
     _care_bees.erase(section)
    _workers.erase(key)
    _parking.erase(key)
    _standby.erase(key)
    if kind!="water" or not fitted:_pending.erase(key)
    continue
   if not is_instance_valid(actor):
    if kind=="care":
     actor=CareStand.new()
     actor.rotation.y=PI*.5 if section%2==0 else -PI*.5
    elif kind=="sow":actor=Bee.new()
    else:actor=Machinery.build(MODEL_KINDS[kind],Vector3.LEFT)
    actor.name=NAMES[kind]+str(section)
    if kind in MODEL_KINDS:actor.scale=Vector3.ONE*.62 # chassis fits the narrow headland
    actor.set_meta("farm_field",section)
    actor.set_meta("farm_automation_kind",kind)
    add_child(actor)
    _workers[key]=actor
    _parking.erase(key)
    _standby.erase(key)
    if kind=="harvest":
     var mount:=actor.get_node("MachineryBody") as Node3D
     var courier:=HarvestBee.new()
     courier.name="FieldHarvestBee"
     courier.set_meta("farm_field",section)
     courier.position=Vector3(-.19,1.07,.25)
     courier.scale=Vector3.ONE/.62 # maintain same scale as the other worker bees
     mount.add_child(courier)
   var bee:Node3D
   if kind!="care":
    actor.set_automation_level(level)
    if kind=="harvest" and _farm.automation_receipt(section,"harvest").is_empty():
     var courier:=harvest_bee(section)
     if is_instance_valid(courier) and courier.clear_receipt():
      actor.stop()
      if actor.has_meta("last_work_indices"):actor.remove_meta("last_work_indices")
   else:
    bee=care_bee(section)
    if not is_instance_valid(bee):
     bee=CareBee.new()
     bee.name="FieldCareBee"+str(section)
     bee.set_meta("farm_field",section)
     add_child(bee)
     _care_bees[section]=bee
     _standby.erase(key)
    if _farm.automation_receipt(section,"care").is_empty():
     actor.clear_receipt()
     bee.clear_receipt()
   _show_standby(key,actor,blocked)
   var p:Vector2=berth(section,kind)
   var shift:Vector3=_world.buildings.displacement(Layout.field_building(section))
   var at:Vector3=_world.to_global(_world.ground_position(p)+shift)
   if _parking.get(key,Vector3.INF)!=at:
    _parking[key]=at
    if kind=="sow":actor.park(at)
    else:
     actor.stop()
     actor.global_position=at
   if is_instance_valid(bee):bee.park(at)
 set_process(not _workers.is_empty())

func _queue_action(kind:String,index:int) -> void:
 if index<0 or index>=_farm.plots.size() or index>=Layout.MAX_PLOTS or kind not in KINDS:return
 var section:=Layout.field_for_plot(index)
 var key:=_key(section,kind)
 if not _pending.has(key):_pending[key]=[]
 var indices:Array=_pending[key]
 if index not in indices:indices.append(index)
 if not _queued:
  _queued=true
  _flush_actions.call_deferred()

func _soil_point(index:int) -> Vector3:
 return _world.to_global(_world.plot_position(index)+Vector3.UP*float(_garden.surface_height(0.,0.)))

func _tractor_aisle(actor:Node3D,section:int) -> float:
 var point:=Vector2(berth(section,"harvest").x,service_lane_z(section))
 var shift:Vector3=_world.buildings.displacement(Layout.field_building(section))
 return actor.to_local(_world.to_global(_world.ground_position(point)+shift)).z

func _play_laid(live:Dictionary,indices:Array) -> void:
 var actor:=live.actor as Node3D
 var delivered:=PackedInt32Array()
 for i:int in indices:
  var route:Array=live.paths.get(i,[])
  if route.is_empty():continue
  var points:Array[Vector3]=[]
  for local:Vector3 in actor.route_for(route):points.append(actor.to_global(local))
  if points.size()<2:continue
  var playback:Node3D=live.flows.get(i)
  if not is_instance_valid(playback):
   playback=Flow.new()
   playback.name="CommittedOutlet%d"%i
   actor.add_child(playback)
   live.flows[i]=playback
  var report:Dictionary=_farm.irrigation.last_dose.get(int(actor.get_meta("farm_field")),{})
  var pressure:float=float(report.get("pressures",{}).get(i,1.))
  var drip:=bool(report.get("drip",false))
  var ground:Vector3=actor.drip_soil(str(route[-1])) if drip else _soil_point(i)
  if not ground.is_finite():continue
  if playback.present_laid_water(points,points[-1],ground,drip,pressure):
   delivered.append(i)
   if report.get("leak",false) and is_instance_valid(actor.station):actor.station.leak_receipt()
 if not delivered.is_empty():
  delivered.sort()
  actor.set_meta("last_work_indices",delivered)

func _play_installed(section:int,indices:Array) -> void:
 var live:Dictionary=_pipes.get(section,{})
 if live.is_empty() or not bool(live.opened):return
 if live.get("laid",false):
  _play_laid(live,indices)
  return
 var actor:=live.actor as Node3D
 var rows:Array=[[],[]]
 for i:int in indices:
  if live.columns.has(i):rows[live.columns[i].x].append(i)
 var delivered:=PackedInt32Array()
 for row in 2:
  var playback:=irrigation_flow(section,row)
  if not is_instance_valid(playback) or rows[row].is_empty():continue
  var droplets:Array[Dictionary]=[]
  var farthest:=0
  for i:int in rows[row]:
   var column:int=live.columns[i].y
   var mouth:Vector3=actor.to_global(actor.nozzle(row,column))
   droplets.append({"nozzle":mouth,"plot":_soil_point(i)})
   farthest=maxi(farthest,column)
  var points:Array[Vector3]=[]
  for local:Vector3 in actor.flow_path(row,farthest):points.append(actor.to_global(local))
  if playback.present_water(points,droplets):
   for i:int in rows[row]:delivered.append(i)
 if not delivered.is_empty():
  delivered.sort()
  actor.set_meta("last_work_indices",delivered)

func _flush_actions() -> void:
 _queued=false
 sync()
 var batch:=_pending
 _pending={}
 for key:Vector2i in batch:
  var indices:Array=batch[key]
  indices.sort()
  if indices.is_empty():continue
  if KINDS[key.y]=="water" and _pipes.has(key.x):
   _play_installed(key.x,indices)
   continue
  var actor:=_workers.get(key) as Node3D
  if not is_instance_valid(actor):continue
  if KINDS[key.y]=="care":
   # One field may receive several ticks before idle flush. Show only the
   # matching latest committed receipt, not the union or predicted hazards.
   var receipt:Dictionary=_farm.automation_receipt(key.x,"care")
   for index:int in indices:
    if actor.play_receipt(receipt,index):
     var bee:=care_bee(key.x)
     if is_instance_valid(bee):bee.play_receipt(receipt,index,_soil_point(index))
     break
   continue
  if KINDS[key.y]=="harvest":
   # One and the same persisted batch for the chassis and its courier.
   # If two updates share this deferred flush, the latest whole order wins.
   var receipt:Dictionary=_farm.automation_receipt(key.x,"harvest")
   var committed:Array[int]=[]
   for i:int in receipt.get("plots",[]):
    if indices.has(i):committed.append(i)
   if committed.is_empty() or committed.size()!=int(receipt.get("count",0)):continue
   committed.sort()
   actor.set_meta("last_work_indices",PackedInt32Array(committed))
   var bed_points:Array[Vector3]=[]
   var chassis_points:Array[Vector3]=[]
   for i:int in committed:
    var point:=_soil_point(i)
    bed_points.append(point)
    chassis_points.append(actor.to_local(point))
   actor.play(chassis_points,_tractor_aisle(actor,key.x))
   var courier:=harvest_bee(key.x)
   if is_instance_valid(courier):
    courier.play_receipt(receipt,committed,bed_points,_farm.automation.level(key.x))
   continue
  actor.set_meta("last_work_indices",PackedInt32Array(indices))
  var targets:Array[Vector3]=[]
  if KINDS[key.y]=="sow":
   # The one bee uses only beds from this committed action batch. Its pouch
   # and replay length are cosmetic; it cannot request a second bed.
   for i:int in indices:targets.append(_soil_point(i))
   actor.show_sow_batch(targets)
  else:
   for i:int in indices:targets.append(actor.to_local(_soil_point(i)))
   actor.play(targets)
