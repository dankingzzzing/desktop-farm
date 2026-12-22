extends RefCounted
## The persisted design is only paid pieces. Connectivity is derived, never saved.
const Layout := preload("res://scripts/ranch_layout.gd")
const SOURCE := "6:2"
const PIPE_COST := 6
const NOZZLE_COST := 8
const GRID := Vector2i(7,5)
const STEPS := [Vector2i.LEFT,Vector2i.UP,Vector2i.DOWN,Vector2i.RIGHT]

static func position(cell: String) -> Vector2i:
 # Strict single-digit ASCII "x:z". Do not parse aliases such as "01:0" or "x:0".
 if cell.length()!=3 or cell.unicode_at(1)!=58:return Vector2i(-1,-1)
 var x:=cell.unicode_at(0)-48
 var z:=cell.unicode_at(2)-48
 return Vector2i(x,z) if x>=0 and z>=0 and x<GRID.x and z<GRID.y else Vector2i(-1,-1)

static func buildable(cell: String) -> bool:
 var p:=position(cell)
 return p.x>=0 and cell!=SOURCE and not (p.x%2==1 and p.y%2==1)

static func outlet_plot(section: int,cell: String) -> int:
 var p:=position(cell)
 if section<0 or section>=Layout.FIELD_SECTIONS.size() or p.x<0 or p.x%2!=1 or p.y not in [0,4]:return -1
 return section*Layout.PLOTS_PER_FIELD+floori(p.x/2.)+(3 if p.y==4 else 0)

static func clean_cells(raw: Variant) -> Array[String]:
 var cells:Array[String]=[]
 if raw is Array:
  # A valid save needs at most 28 entries; bound work on corrupt saves.
  for i in mini(raw.size(),GRID.x*GRID.y*2):
   var v:Variant=raw[i]
   if v is String and buildable(v) and v not in cells:cells.append(v)
 cells.sort()
 return cells

static func clean_nozzles(raw: Variant,pipes: Array[String],section: int,farm: Node) -> Array[String]:
 var nozzles:Array[String]=[]
 for cell:String in clean_cells(raw):
  var plot:=outlet_plot(section,cell)
  if plot>=0 and plot<farm.plots.size() and cell in pipes and farm.construction.plot_open(plot):nozzles.append(cell)
 return nozzles

static func topology(section: int,pipes: Array,nozzles: Array,gates: Dictionary={}) -> Dictionary:
 var connected:Array[String]=[SOURCE]
 var parent:Dictionary={}
 parent[SOURCE]=""
 var segments:Dictionary={}
 for cell:String in pipes:segments[cell]=true
 var i:=0
 while i<connected.size():
  var from_cell:=connected[i]
  var p:=position(from_cell)
  i+=1
  for step:Vector2i in STEPS:
   if gates.has(from_cell) and step!=[Vector2i.RIGHT,Vector2i.DOWN,Vector2i.LEFT,Vector2i.UP][int(gates[from_cell])]:continue
   var n:=p+step
   var next:="%d:%d"%[n.x,n.y]
   if segments.has(next) and not parent.has(next):
    parent[next]=from_cell
    connected.append(next)
 var paths:Dictionary={}
 var wet:Array[int]=[]
 for cell:String in nozzles:
  var index:=outlet_plot(section,cell)
  if index<0 or not parent.has(cell):continue
  var path:Array[String]=[]
  var cursor:=cell
  while not cursor.is_empty():
   path.append(cursor)
   cursor=parent[cursor]
  path.reverse()
  paths[index]=path
  wet.append(index)
 wet.sort()
 return {"connected":connected,"paths":paths,"wet":wet}

# Read-only survey result. "before"/"after" are topological reach, not running
# jets, a watering forecast, or the coverage of a legacy fixed pipe / cart.
# Authority for affordability, field locks, save state and permissions remains
# the exact quote passed by the caller. No purchases, Farm calls or save writes.
static func diagnose_edit(network: Dictionary,cell: Vector2i,action: String,section: int,quote: Dictionary) -> Dictionary:
 var custom:=bool(network.get("active",false))
 var opened:=bool(network.get("open",false))
 var pipes:Array[String]=[]
 var nozzles:Array[String]=[]
 var before:Array[int]=[]
 var paths:Dictionary={}
 if custom:
  pipes.assign(network.get("pipes",[]))
  nozzles.assign(network.get("nozzles",[]))
  before.assign(network.get("wet",[]))
  before.sort()
  paths=network.get("paths",{})
 var stranded:=_unreached_heads(section,nozzles,paths)
 var report:Dictionary={"preview":false,"custom_before":custom,"custom_after":custom,
  "valve_open_before":opened,"valve_open_after":opened,"before":before,"after":before.duplicate(),
  "gained":[],"lost":[],"rerouted":[],"disconnected_before":stranded,"disconnected_after":stranded.duplicate(),
  "paths_before":paths.duplicate(true),"paths_after":paths.duplicate(true)}
 var key:="%d:%d"%[cell.x,cell.y]
 if not quote.get("ok",false) or not network.get("editable",false) or not buildable(key):return report
 if section<0 or section>=Layout.FIELD_SECTIONS.size():return report
 # Operate only on private arrays, precisely mirroring the accepted change.
 var gates:Dictionary=network.get("supply",{}).get("gates",{}).duplicate()
 match action:
  "branch":
   var direction:int=int(gates.get(key,-1))+1
   if direction>=4:gates.erase(key)
   else:gates[key]=direction
  "pipe":
   if key in pipes:return report
   pipes.append(key)
  "nozzle":
   if key not in pipes or key in nozzles or outlet_plot(section,key)<0:return report
   nozzles.append(key)
  "remove":
   if key not in pipes:return report
   pipes.erase(key)
   nozzles.erase(key)
  _:return report
 var planned:=topology(section,pipes,nozzles,gates)
 report.preview=true
 report.custom_after=true
 report.valve_open_after=opened if custom else false
 report.after=planned.wet
 report.paths_after=planned.paths.duplicate(true)
 report.disconnected_after=_unreached_heads(section,nozzles,planned.paths)
 for index:int in before:
  if not planned.paths.has(index):report.lost.append(index)
  elif paths.get(index,[])!=planned.paths[index]:report.rerouted.append(index)
 for index:int in planned.wet:
  if not paths.has(index):report.gained.append(index)
 return report

static func _unreached_heads(section: int,nozzles: Array[String],paths: Dictionary) -> Array[int]:
 var result:Array[int]=[]
 for cell:String in nozzles:
  var index:=outlet_plot(section,cell)
  if index>=0 and not paths.has(index):result.append(index)
 result.sort()
 return result
