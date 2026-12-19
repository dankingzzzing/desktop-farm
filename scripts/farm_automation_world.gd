extends Node3D
## Bridges committed farm operations to strictly cosmetic, bounded world actors.
## It does not own a timer, economy, setting, input, or movement obstacle.
const Layout := preload("res://scripts/ranch_layout.gd")
const Machinery := preload("res://scripts/farm_automation_machinery.gd")
const Bee := preload("res://scripts/farm_automation_bee.gd")
const KINDS := ["water","harvest","sow"]
const NAMES := {"water":"RowIrrigator","harvest":"RowHarvester","sow":"SowingBee"}
const MODEL_KINDS := {"water":"irrigation","harvest":"harvest"}

var _garden: Node3D
var _farm: Node
var _world: Node3D
var _workers: Dictionary = {}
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

func sync() -> void:
 if not is_instance_valid(_farm) or not is_instance_valid(_world):return
 # Inspect only deployed settings, not each bed's simulation / eligibility.
 _farm_paused=_farm.paused
 _save_blocked=_farm.save_blocked()
 var selected:Dictionary=_farm.automation_settings().get("rows",{})
 for section in Layout.FIELD_SECTIONS.size():
  var settings:Dictionary=selected.get(str(section),{}) if _farm.fields.is_open(section) else {}
  var blocked:bool=not settings.is_empty() and (_farm_paused or _save_blocked or _farm.automation.manual_hold(section))
  for kind:String in KINDS:
   var key:=_key(section,kind)
   var actor:=_workers.get(key) as Node3D
   if not bool(settings.get(kind,false)):
    if is_instance_valid(actor):
     remove_child(actor)
     actor.queue_free()
    _workers.erase(key)
    _parking.erase(key)
    _standby.erase(key)
    _pending.erase(key)
    continue
   if not is_instance_valid(actor):
    actor=Bee.new() if kind=="sow" else Machinery.build(MODEL_KINDS[kind],Vector3.LEFT)
    actor.name=NAMES[kind]+str(section)
    if kind!="sow":actor.scale=Vector3.ONE*.62 # chassis fits the narrow headland
    actor.set_meta("farm_field",section)
    actor.set_meta("farm_automation_kind",kind)
    add_child(actor)
    _workers[key]=actor
    _parking.erase(key)
    _standby.erase(key)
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

func _flush_actions() -> void:
 _queued=false
 sync()
 var batch:=_pending
 _pending={}
 for key:Vector2i in batch:
  var actor:=_workers.get(key) as Node3D
  if not is_instance_valid(actor):continue
  var indices:Array=batch[key]
  indices.sort()
  if indices.is_empty():continue
  actor.set_meta("last_work_indices",PackedInt32Array(indices))
  if KINDS[key.y]=="sow":
   # A single worker represents the completed sowing tick. No lingering
   # process or one-bee-per-bed effect; newest tick replaces old playback.
   actor.show_sow(_soil_point(indices[0]))
  else:
   var targets:Array[Vector3]=[]
   for i:int in indices:targets.append(actor.to_local(_soil_point(i)))
   if KINDS[key.y]=="harvest":actor.play(targets,_tractor_aisle(actor,key.x))
   else:actor.play(targets)
