extends RefCounted
## One surveyed plan shared by traversable paths, terrain, working assets and previews.
## Coordinates are X/Z in metres. Circles and flower beds are geometry, not ground decals.
const KITCHEN := Vector2(-5.55,5.15)
const YAW := PI*.5
const KITCHEN_LIMITS := Rect2(-8.08,2.53,5.36,5.75)
const CENTER := Vector2(2.8,-2.70)
const RADIUS := 2.85
# Stone is an intentional household courtyard finish, not the farm default.
# Bounds align with the world .75m setts; outer lanes use compacted earth.
const STONE_COURT := Rect2(-1.875,-8.625,9.00,9.75)
# The old post (.86,-7.36) stood inside the companion pen. Keep the mailbox
# just outside the porch through-lane, reachable without stepping into either.
const MAIL_POST := Vector2(1.64,-6.98)
const MAIL_STANCE := Vector2(2.80,-6.375)
const RING_STEPS := 32
const HIVE_POSITIONS := [CENTER+Vector2(2.15,3.75),CENTER+Vector2(3.12,3.25)]
const HIVE_YAW := [-2.60,-2.39]
const ANGLES := [[150.,210.],[-30.,30.],[-147.,-120.],[-60.,-33.],[120.,147.],[33.,60.]]
const INNER := .95
const OUTER := 1.97
const ARC_STEPS := 10

static func ring_points()->Array[Vector2]:
 var pts:Array[Vector2]=[]
 for i in RING_STEPS:pts.append(CENTER+Vector2.from_angle(TAU*i/RING_STEPS)*RADIUS)
 pts.append(pts[0])
 return pts

static func petal_point(i:int,u:float,v:float)->Vector2:
 var angle:=deg_to_rad(lerpf(float(ANGLES[i][0]),float(ANGLES[i][1]),u))
 var inner:=maxf(INNER,.91/absf(cos(angle)))
 return CENTER+Vector2.from_angle(angle)*lerpf(inner,OUTER,v)

static func outline(i:int)->Array[Vector2]:
 var result:Array[Vector2]=[]
 for n in ARC_STEPS+1:result.append(petal_point(i,float(n)/ARC_STEPS,1.))
 for n in range(ARC_STEPS,-1,-1):result.append(petal_point(i,float(n)/ARC_STEPS,0.))
 return result

static func bounds(i:int)->Rect2:
 var rim:=outline(i);var r:=Rect2(rim[0],Vector2.ZERO)
 for p:Vector2 in rim:r=r.expand(p)
 return r

static func flower_slots(i:int)->Vector2:
 return CENTER+Vector2(-1.44 if i%2==0 else 1.44,(floorf(float(i)*.5)-1.)*.49)

static func vase(i:int)->Vector2:
 return CENTER+Vector2(-1.03 if i==0 else 1.03,.34)

static func seed_desk(i:int)->Vector2:
 return CENTER+Vector2(-1.03 if i==0 else 1.03,-.34)
