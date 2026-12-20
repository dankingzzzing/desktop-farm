extends Node3D
## Scenic trip-only controls and rider. The farm's delivery carrier is never moved.
const Pickup := preload("res://scripts/pickup_visual.gd")
const Rider := preload("res://scripts/casino_cycle_rider.gd")
const DEPART := Vector3(-.24,-Pickup.GROUND+.024,28.4)
const BERTH := Vector3(3.0,-Pickup.GROUND+.024,13.25)
const WALK := Vector3(1.85,.025,12.5)
const LEN := 5.15
const DISMOUNT := .93

var bike: Node3D
var rider: Node3D
var _distance:=0.
var _relative_wheel:=0.
var _lock: StaticBody3D

func setup(paint:Dictionary)->void:
 bike=Pickup.new()
 bike.name="ArrivalBicycle"
 bike.cinematic_cycle=true
 add_child(bike)
 bike.configure(paint,0,0,0)
 rider=Rider.new()
 rider.name="Cyclist"
 bike.cycle_shell().add_child(rider)
 rider.build()
 bike.position=DEPART
 bike.rotation.y=PI
 rider.pose_trip(bike,0.)

func mark(t:float,side:float)->Vector3:
 var glide:=smoothstep(0.,1.,t)
 # Stay inside the already modeled carriage lane. The short swerve into the
 # outer bay happens only after the rider has passed the front court markers.
 var bay:=smoothstep(.50,1.,t)
 var point:=DEPART.lerp(BERTH,glide)
 point.x=lerpf(DEPART.x,BERTH.x,bay)+side*sin(t*PI)
 return point

func roll(t:float,side:float,steer:float,delta:float)->void:
 var next:=mark(t,side)
 _distance+=bike.position.distance_to(next)
 var look:=mark(minf(t+.014,1.),side*.90)-mark(maxf(t-.014,0.),side*.90)
 var heading:=PI if t>=.993 or look.length_squared()<.000001 else atan2(look.x,look.z)
 bike.rotation.y=lerp_angle(bike.rotation.y,heading,clampf(delta*10.,0.,1.))
 bike.position=next
 _relative_wheel=move_toward(_relative_wheel,steer*.21*sin(t*PI),delta*1.8)
 bike.pose_cinematic_cycle(_distance,_relative_wheel,clampf(angle_difference(heading,PI)*.15,-.17,.17)*sin(t*PI))
 rider.pose_trip(bike,0.)

func drive_camera(t:float)->Vector3:
 var w:=smoothstep(0.,1.,t)
 return bike.position+Vector3(lerpf(2.85,2.31,w),lerpf(.75,.35,w),lerpf(4.35,3.05,w))

func stop(blend:float)->void:
 bike.position=BERTH
 bike.rotation.y=PI
 bike.pose_cinematic_cycle(_distance,0.,-.055*blend,smoothstep(.34,.85,blend))
 rider.pose_trip(bike,blend)

func settle()->void:
 stop(1.)
 rider.hide()
 if _lock!=null:return
 _lock=StaticBody3D.new()
 _lock.name="ParkedCycleCollision"
 bike.add_child(_lock)
 var contact:=CollisionShape3D.new()
 var hull:=BoxShape3D.new()
 hull.size=Vector3(.56,.78,1.97)
 contact.shape=hull
 contact.position=Vector3(0,Pickup.GROUND+.39,0)
 _lock.add_child(contact)
