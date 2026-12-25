extends RefCounted
## Pedestrian lanes use the same unrotated, translated field coordinate frame
## as the six immutable groups of plot IDs. Layout passed in to avoid a preload
## cycle with the global road query. Width includes the road's full shoulders.
const WIDTH := .78

static func lane_z(layout,section:int)->float:
 if section<0 or section>=layout.FIELD_SECTIONS.size():return INF
 if section<2:return layout.FARM_LANES[section*2][0].y
 return float(layout.FIELD_SECTIONS[section].gate_z)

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
  var rect:Rect2=layout.FARM_RECT if section<2 else layout.FIELD_SECTIONS[section].rect
  var z:=lane_z(layout,section)
  _add(out,offset,Vector2(rect.position.x if section!=1 else rect.position.x+.20,z),Vector2(far.x+.62,z))
  # Join both home field groups through the original east-gate passage; the
  # other four fenced parcels each have their own two-column picking lanes.
  var north:=a.y-.40
  var south:=b.y+.40
  if section==0 and 1 in built_sections:south=layout.FIELD_LINK_Z
  if section==1 and 0 in built_sections:north=layout.FIELD_LINK_Z
  for x:float in column_crossings(layout,section):
   _add(out,offset,Vector2(x,north),Vector2(x,south))
  if section==0 and 1 in built_sections:
   _add(out,offset,Vector2(rect.position.x+.20,layout.FIELD_LINK_Z),Vector2(rect.end.x,layout.FIELD_LINK_Z))
 return out
