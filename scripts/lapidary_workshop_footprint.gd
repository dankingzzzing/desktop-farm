extends RefCounted

## Shared local dimensions for the original counter and the new walk-under
## gallery. Footprint uses Vector2(x,z), not the viewport plane. The original
## shop deliberately faces world -Z (rotation PI); do not translate the
## local Rect2 directly without preserving that rotation and the save siting.
const COUNTER:=Rect2(-1.97,-.92,3.94,1.36)
const RESERVE_M:=Vector2(4.34,3.10)
const RESERVE_WORLD_OFFSET:=Vector2(2.17,1.96)
const FRONT_LOCAL:=Vector2(0.,1.48)
const VISIT_LOCAL:=Vector2(0.,.94)

static func reservation(at:Vector2)->Rect2:
 return Rect2(at-RESERVE_WORLD_OFFSET,RESERVE_M)

## Used directly to size/seat the visible posts as well as movement. Left to
## right as viewed in station-local space. Covered galleries IV/V only.
static func front_post_rects(tier:int)->Array[Rect2]:
 var result:Array[Rect2]=[]
 if tier!=4 and tier!=5:return result
 var width:=.14 if tier==4 else .18
 var center_z:=.88 if tier==4 else 1.04
 var half:=Vector2.ONE*width*.5
 for x:float in [-1.88,1.88]:
  result.append(Rect2(Vector2(x,center_z)-half,half*2.))
 return result

static func solid_rects(tier:int)->Array[Rect2]:
 var result:Array[Rect2]=[COUNTER]
 result.append_array(front_post_rects(tier))
 return result

## Axis-aligned result of exactly rotating station-local shape 180° about Y.
## FieldControl owns the player's radius expansion; do not grow the box here.
static func world_rects(at:Vector2,tier:int)->Array[Rect2]:
 var result:Array[Rect2]=[]
 for local:Rect2 in solid_rects(tier):
  result.append(Rect2(at-local.end,local.size))
 return result