extends RefCounted
## Six durable 3x2 groups share one symmetric field. Only the geometry changes;
## every internal path follows the group's actual F9 translation.
const WIDTH := .80
const LINK_WIDTH := 1.00
# Hydraulic cover is set by the old trench shoulder, not by painted lane width.
const PIPE_CROSSING_WIDTH := 1.24

static func lane_z(layout,section:int)->float:
 if section<0 or section>=layout.FIELD_SECTIONS.size():return INF
 var first:int=section*layout.PLOTS_PER_FIELD
 var a:Vector2=layout.plot_center(first)
 var b:Vector2=layout.plot_center(first+3)
 return (a.y+b.y)*.5

static func column_crossings(layout,section:int)->Array[float]:
 var columns:Array[float]=[]
 if section<0 or section>=layout.FIELD_SECTIONS.size():return columns
 var first:int=section*layout.PLOTS_PER_FIELD
 for c in 2:
  var left:Vector2=layout.plot_center(first+c)
  var right:Vector2=layout.plot_center(first+c+1)
  columns.append((left.x+right.x)*.5)
 return columns

# Flat caps terminate at the last bed pair, not in the service headland.
static func aisle_rect(line:Array,width:float)->Rect2:
 var a:Vector2=line[0];var b:Vector2=line[1]
 return Rect2(minf(a.x,b.x),a.y-width*.5,absf(b.x-a.x),width)

static func sections(layout,offsets:Dictionary={},built_sections:Array=[0,1])->Array:
 var out:Array=[]
 for section in layout.FIELD_SECTIONS.size():
  if section not in built_sections:continue
  var first:int=section*layout.PLOTS_PER_FIELD
  var last:Vector2=layout.plot_center(first+2)
  var offset:Vector2=offsets.get(layout.field_building(section),Vector2.ZERO)
  var gate:Vector2=layout.field_gate_point(section)
  out.append([[gate+offset,Vector2(last.x+.32,gate.y)+offset],WIDTH,true])
 return out
