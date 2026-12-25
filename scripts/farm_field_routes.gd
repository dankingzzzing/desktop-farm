extends RefCounted
## Six durable 3x2 groups share one symmetric field. Only the geometry changes;
## every internal path follows the group's actual F9 translation.
const WIDTH := 1.24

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

static func _add(out:Array,offset:Vector2,start:Vector2,end:Vector2)->void:
 out.append([[start+offset,end+offset],WIDTH])

static func sections(layout,offsets:Dictionary={},built_sections:Array=[0,1])->Array:
 var out:Array=[]
 for section in layout.FIELD_SECTIONS.size():
  if section not in built_sections:continue
  var first:int=section*layout.PLOTS_PER_FIELD
  var a:Vector2=layout.plot_center(first)
  var far:Vector2=layout.plot_center(first+2)
  var b:Vector2=layout.plot_center(first+3)
  var offset:Vector2=offsets.get(layout.field_building(section),Vector2.ZERO)
  var rect:Rect2=layout.field_rect(section)
  var z:=lane_z(layout,section)
  # Section 1 is inside the home enclosure, and has no west gate of its own.
  # Its row lane starts inside the fence; the linked vertical lane gives
  # real access from the home gate and the shared east door.
  var west:float=rect.position.x+(.70 if section==1 else 0.)
  _add(out,offset,Vector2(west,z),Vector2(far.x+.16,z))
  # Stop picking lanes before the protected equipment pockets. One complete
  # north/south connection reaches the central home crossing; the other
  # stays clear of the pump, care equipment and planted bed corners.
  var index:=0
  for x:float in column_crossings(layout,section):
   var north:=a.y+.40
   var south:=b.y-.40
   if index==0 and section==0 and 1 in built_sections:south=layout.FIELD_LINK_Z
   if index==0 and section==1 and 0 in built_sections:north=layout.FIELD_LINK_Z
   _add(out,offset,Vector2(x,north),Vector2(x,south))
   index+=1
  if section==0 and 1 in built_sections:
   _add(out,offset,Vector2(rect.position.x+.70,layout.FIELD_LINK_Z),Vector2(rect.end.x,layout.FIELD_LINK_Z))
 return out
