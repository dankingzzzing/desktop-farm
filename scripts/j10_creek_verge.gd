extends RefCounted
## One oriented stitch between the native watercourse and the mason's crossing.
## Boundaries are derived from its actual stream samples. Keep foliage on the
## banks instead of painting over props or suppressing the whole riparian strip.
const Stream=preload("res://scripts/valley_stream.gd")
const SAMPLE:=116
const REACH:=2.25
const WIDTH:=1.38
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
 return absf(d.dot(axis))<REACH+.24 and absf(d.dot(along))<WIDTH*.5+.17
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
