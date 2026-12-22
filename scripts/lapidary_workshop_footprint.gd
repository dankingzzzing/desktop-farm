extends RefCounted

## Shared local dimensions for the original counter and the new walk-under
## gallery. Footprint uses Vector2(x,z), not the viewport plane. The original
## Original plots face world -Z; the opposite-forge plot faces +X. Keep
## both the custom character collision and the map reservation in this frame.
const COUNTER:=Rect2(-1.97,-.92,3.94,1.36)
const RESERVE_M:=Vector2(4.34,3.10)
const RESERVE_WORLD_OFFSET:=Vector2(2.17,1.96)
const FRONT_LOCAL:=Vector2(0.,1.48)
const VISIT_LOCAL:=Vector2(0.,.94)

static func reservation(at:Vector2,yaw:float=PI)->Rect2:
 if posmod(roundi(yaw/(PI*.5)),4)==2:return Rect2(at-RESERVE_WORLD_OFFSET,RESERVE_M)
 return aligned_rect(at,Rect2(RESERVE_WORLD_OFFSET-RESERVE_M,RESERVE_M),yaw)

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

## Every supported site uses a quarter turn; rotate fully, without floating
## bounding-box drift into adjacent build slots. Radius expansion remains owned
## by the field character so both signs of a rotated doorway behave identically.
static func aligned_rect(at:Vector2,r:Rect2,yaw:float)->Rect2:
 match posmod(roundi(yaw/(PI*.5)),4):
  0:return Rect2(at+r.position,r.size)
  1:return Rect2(at+Vector2(r.position.y,-r.end.x),Vector2(r.size.y,r.size.x))
  3:return Rect2(at+Vector2(-r.end.y,r.position.x),Vector2(r.size.y,r.size.x))
  _:return Rect2(at-r.end,r.size)

static func world_rects(at:Vector2,tier:int,yaw:float=PI)->Array[Rect2]:
 var result:Array[Rect2]=[]
 for local:Rect2 in solid_rects(tier):result.append(aligned_rect(at,local,yaw))
 return result
