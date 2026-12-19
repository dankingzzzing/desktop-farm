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

static func topology(section: int,pipes: Array,nozzles: Array) -> Dictionary:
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
