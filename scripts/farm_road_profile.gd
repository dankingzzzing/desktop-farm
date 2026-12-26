extends RefCounted
## Canonical shipping road envelope. Orthogonal lanes have square shoulders
## with the same 12cm softened corner instead of bulbous capsule caps.
## True curved segments retain their continuous offset from the centre line;
## the pickup's 3.2m steering envelope must not change.
const CORNER:=.12
const HALF_LIMIT:=1.125
static func square(span:Vector2,half:float)->bool:
 return half<=HALF_LIMIT+.00001 and span.length_squared()>.0000001 and (absf(span.x)<.00001 or absf(span.y)<.00001)

static func stone_edge(relative:Vector2,extent:Vector2)->float:
 var q:=relative.abs()-(extent-Vector2.ONE*CORNER)
 return q.max(Vector2.ZERO).length()+minf(maxf(q.x,q.y),0.)-CORNER

static func edge(p:Vector2,a:Vector2,b:Vector2,half:float)->float:
 var span:=b-a
 if square(span,half):return stone_edge(p-(a+b)*.5,span.abs()*.5+Vector2.ONE*half)
 return p.distance_to(Geometry2D.get_closest_point_to_segment(p,a,b))-half
