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

# The final straight approach is a graded contraction into the real .80 m
# field aisle. No full-width square cap pokes through the gate posts.
static func gate_edge(p:Vector2,a:Vector2,b:Vector2,half:float,inner:float,overlap:float=0.)->float:
 var delta:=b-a;var length:=delta.length()
 if length<.001:return edge(p,a,b,half)
 var f:=delta/length;var q:=p-a;var t:=q.dot(f)
 var shoulder:=lerpf(half,minf(half,inner),smoothstep(maxf(0.,length-.64),length,t))
 var side:=absf(q.dot(Vector2(-f.y,f.x)))-shoulder
 var end:=maxf(-t-half,t-length-overlap)
 var u:=Vector2(end,side)
 return u.max(Vector2.ZERO).length()+minf(maxf(end,side),0.)

static func edge(p:Vector2,a:Vector2,b:Vector2,half:float)->float:
 var span:=b-a
 if square(span,half):return stone_edge(p-(a+b)*.5,span.abs()*.5+Vector2.ONE*half)
 return p.distance_to(Geometry2D.get_closest_point_to_segment(p,a,b))-half
