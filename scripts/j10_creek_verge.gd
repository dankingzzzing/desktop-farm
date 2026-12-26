extends RefCounted
## One oriented stitch between the native watercourse and the mason's crossing.
## Boundaries are derived from its actual stream samples. Keep foliage on the
## banks instead of painting over props or suppressing the whole riparian strip.
const Stream=preload("res://scripts/valley_stream.gd")
const SAMPLE:=116
const REACH:=2.25
const WIDTH:=1.38
const LANDING_MARGIN:=.24
const SHOULDER_MARGIN:=.17
const SEAT_MARGIN:=.20
# Inland side of the eastern landing; no spur or leftover triangular grass.
const SEAT_POINT:=Vector2(-16.45,-12.05)
static var along:=Vector2.ZERO
static var axis:=Vector2.ZERO
static var centre:=Vector2.ZERO
static func _axes()->void:
 if along!=Vector2.ZERO:return
 var rows:Array=Stream.data().samples;var a:Dictionary=rows[SAMPLE];var b:Dictionary=rows[SAMPLE+1]
 centre=Vector2(a.x,a.z);along=centre.direction_to(Vector2(b.x,b.z));axis=Vector2(along.y,-along.x)
static func nearby(p:Vector2)->bool:
 # World-space broad phase also keeps this out of the pasture grass hot path.
 return p.x > -24. and p.x < -13. and p.y > -14. and p.y < -4.
static func clears_grass(p:Vector2)->bool:
 if not nearby(p):return false
 _axes();var d:=p-centre
 if p.distance_squared_to(SEAT_POINT)<1.15 and seat_gap(p)<.08:return true
 return absf(d.dot(axis))<REACH+LANDING_MARGIN and absf(d.dot(along))<WIDTH*.5+SHOULDER_MARGIN
static func bank_landing(p:Vector2,box:AABB)->Vector2:
 _axes()
 var offs:=Vector2(box.get_center().x,box.get_center().z)-centre
 var half:=Vector2(box.size.x,box.size.z)*.5
 if absf(offs.dot(axis))>REACH+.16+half.dot(axis.abs()):return p
 var side:=offs.dot(along)
 var clear:=WIDTH*.5+.17+half.dot(along.abs())
 if absf(side)>=clear:return p
 # A clipped clump joins the nearer shoulder. Preserve species, scale, RNG
 # consumption and bank side; no flowers are created in the middle of the river.
 return p+along*((1. if side>=0. else -1.)*clear-side)


# The old 7.7×4.5 world-axis rectangle was a broad visual reservation, not
# the occupied masonry. Protect the actual oriented deck/landings and the
# independent bench, including the same margins used to clear bank grass.
static func deck_polygon()->PackedVector2Array:
 _axes()
 var u:=axis*(REACH+LANDING_MARGIN);var v:=along*(WIDTH*.5+SHOULDER_MARGIN)
 return PackedVector2Array([centre-u-v,centre+u-v,centre+u+v,centre-u+v])

static func seat_point()->Vector2:return SEAT_POINT

static func seat_yaw()->float:
 _axes();var view:=SEAT_POINT.direction_to(centre)
 return atan2(view.x,view.y)

# Signed distance to the actual oriented model rather than its larger world AABB.
static func seat_gap(p:Vector2)->float:
 var q:=(p-SEAT_POINT).rotated(seat_yaw())-Vector2(0.,-.0175*.85)
 var h:=q.abs()-Vector2(.925,.2975)*.85
 return h.max(Vector2.ZERO).length()+minf(maxf(h.x,h.y),0.)

static func seat_reservation()->Rect2:
 # bench.glb local geometry spans x [-.925,.925], z [-.315,.28];
 # the actual assembly is scaled .85 and faces the bridge crest.
 var yaw:=seat_yaw()
 var p:=seat_point()
 var area:=Rect2(p,Vector2.ZERO)
 for x:float in [-.925,.925]:
  for z:float in [-.315,.28]:
   area=area.expand(p+(Vector2(x,z)*.85).rotated(-yaw))
 return area.grow(SEAT_MARGIN+.005)

static func protects(rect:Rect2,actual_seat:Rect2=Rect2())->bool:
 if not rect.has_area():return false
 var bench:=actual_seat if actual_seat.has_area() else seat_reservation()
 return rect.intersects(bench) or deck_intersects(rect)

static func deck_intersects(rect:Rect2)->bool:
 if not rect.has_area():return false
 var corners:=PackedVector2Array([rect.position,Vector2(rect.end.x,rect.position.y),rect.end,Vector2(rect.position.x,rect.end.y)])
 return not Geometry2D.intersect_polygons(deck_polygon(),corners).is_empty()
