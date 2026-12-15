extends RefCounted

const RESOLUTION := 16
const TESTS := 7
const EMPTY := Vector2(INF,-INF)

# Record the lowest and highest surface resolved at each point on the footprint.
static func height_field(points: PackedVector3Array,pose: Basis,box: AABB) -> PackedVector2Array:
 var field:=PackedVector2Array()
 field.resize(RESOLUTION*RESOLUTION)
 field.fill(EMPTY)
 if box.size.x<=.0001 or box.size.z<=.0001:return field
 var origin:=Vector2(box.position.x,box.position.z)
 var cells:=Vector2(box.size.x,box.size.z)/float(RESOLUTION)
 for start in range(0,points.size(),3):
  var a:=pose*points[start]
  var b:=pose*points[start+1]
  var c:=pose*points[start+2]
  var corner:=Vector2(a.x,a.z)
  var ab:=Vector2(b.x,b.z)-corner
  var ac:=Vector2(c.x,c.z)-corner
  var area:=ab.cross(ac)
  if absf(area)<.0000001:continue
  var lo:=(corner+Vector2.ZERO.min(ab).min(ac)-origin)/cells-Vector2.ONE*.5
  var hi:=(corner+Vector2.ZERO.max(ab).max(ac)-origin)/cells-Vector2.ONE*.5
  for row in range(maxi(0,ceili(lo.y)),mini(RESOLUTION-1,floori(hi.y))+1):
   for column in range(maxi(0,ceili(lo.x)),mini(RESOLUTION-1,floori(hi.x))+1):
    var at:=origin+(Vector2(column,row)+Vector2.ONE*.5)*cells-corner
    var u:=at.cross(ac)/area
    var v:=ab.cross(at)/area
    if u<-.0001 or v<-.0001 or u+v>1.0001:continue
    var y:=a.y+(b.y-a.y)*u+(c.y-a.y)*v
    var index:=row*RESOLUTION+column
    field[index]=Vector2(minf(field[index].x,y),maxf(field[index].y,y))
 return field

static func _height_at(field: PackedVector2Array,rect: Rect2,point: Vector2) -> Vector2:
 var grid:=(point-rect.position)/rect.size*float(RESOLUTION)-Vector2.ONE*.5
 var column:=clampi(roundi(grid.x),0,RESOLUTION-1)
 var row:=clampi(roundi(grid.y),0,RESOLUTION-1)
 var nearest:=field[row*RESOLUTION+column]
 if not nearest.is_finite():return EMPTY
 var base:=Vector2i(floori(grid.x),floori(grid.y))
 if base.x<0 or base.y<0 or base.x>=RESOLUTION-1 or base.y>=RESOLUTION-1:return nearest
 var top:=base.y*RESOLUTION+base.x
 var bottom:=top+RESOLUTION
 if not field[top].is_finite() or not field[top+1].is_finite() or not field[bottom].is_finite() or not field[bottom+1].is_finite():return nearest
 var blend:=grid-Vector2(base)
 return field[top].lerp(field[top+1],blend.x).lerp(field[bottom].lerp(field[bottom+1],blend.x),blend.y)

static func support_height(upper: PackedVector2Array,upper_rect: Rect2,lower: PackedVector2Array,lower_rect: Rect2,lower_y: float) -> float:
 var shared:=upper_rect.intersection(lower_rect)
 if not shared.has_area():return -INF
 var lift:=-INF
 for row in TESTS:
  for column in TESTS:
   var at:=shared.position+(Vector2(column,row)+Vector2.ONE*.5)/float(TESTS)*shared.size
   var base:=_height_at(upper,upper_rect,at)
   var cover:=_height_at(lower,lower_rect,at)
   if base.is_finite() and cover.is_finite():lift=maxf(lift,lower_y+cover.y-base.x)
 return lift
