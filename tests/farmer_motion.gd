extends SceneTree

# Pose-level fixture: no gameplay inputs, save writes, or claims about rough terrain.
const Avatar:=preload("res://scripts/field_avatar.gd")
const DT:=1./60.
var checks:=0
var failures:=0

class Ground extends Node3D:
 var lake_harbor: Node3D
 func floor_height(_point: Vector2) -> float:return 0.

class Boat extends Node3D:
 var field: Node3D

func _initialize() -> void:
 call_deferred("_run")

func check(ok: bool,label: String) -> void:
 checks+=1
 if not ok:
  failures+=1
  push_error(label)

func ankle(a: Avatar,leg: int) -> Vector3:
 return a.skeleton.get_bone_global_pose(a.leg_bones[leg]+2).origin

func gait(field: Ground,hz: int,speed: float) -> void:
 var a:=Avatar.new()
 field.add_child(a)
 field.position=Vector3.ZERO
 a.build()
 var dt:=1./hz
 var motion:=Vector3.BACK*speed*dt
 var last: Array[Vector3]=[Vector3.INF,Vector3.INF]
 var drift:=0.
 var planted_travel:=0.
 var peak_speed:=0.
 var lift:=0.
 var label:=" %d Hz, %.2f"%[hz,speed]
 for frame in hz*3:
  field.position+=motion
  a.animate(dt,motion,false,"",0.,field)
  for leg in 2:
   var foot:=a.to_global(ankle(a,leg))
   if frame>hz:
    var shifted:=last[leg].distance_to(foot)
    # Only count consecutive ground samples, never the free swing.
    if last[leg].y<=.0611 and foot.y<=.0611:
     drift+=shifted
     planted_travel+=motion.length()
    peak_speed=maxf(peak_speed,shifted/dt)
    lift=maxf(lift,foot.y-.061)
   last[leg]=foot
 print("MOTION",label," planted drift / travel ",drift," / ",planted_travel)
 check(planted_travel>1. and drift<planted_travel*.005,"planted foot stability"+label)
 check(peak_speed<9.2,"swing must not reset midway"+label)
 check(lift>(.06 if speed>3. else .035),"legible lift"+label)
 var frozen_phase:=a.phase
 var stopping:=field.position
 for i in ceili(hz*.25):a.animate(dt,Vector3.ZERO,false,"",0.,field)
 check(a.weight==0. and a.phase==frozen_phase and field.position==stopping,"no continued running"+label)
 for leg in 2:
  check(ankle(a,leg).distance_to(Vector3((leg*2-1)*.106,.061,.016))<.001,"foot returned"+label)
 a.free()

func transitions(field: Ground) -> void:
 field.position=Vector3.ZERO
 var a:=Avatar.new()
 field.add_child(a)
 a.build()
 var valid:=true
 var bank:=0.
 for direction: Vector3 in [Vector3.BACK,Vector3.RIGHT,Vector3.LEFT,Vector3.FORWARD]:
  var motion:=direction*2.48*DT
  for frame in 16:
   field.position+=motion
   field.rotation.y=rotate_toward(field.rotation.y,atan2(direction.x,direction.z),DT*15.)
   var origin:=field.transform
   a.animate(DT,motion,false,"",0.,field)
   bank=maxf(bank,absf(a.turn_bank))
   valid=valid and origin==field.transform and a.trunk.transform.is_finite()
   for leg in 2:
    valid=valid and ankle(a,leg).is_finite() and absf(ankle(a,leg).z)<.18
 check(valid and bank>.15,"turn and reversal stay finite, bounded and visual-only")
 for frame in 24:a.animate(DT,Vector3.ZERO,false,"",0.,field)
 check(absf(a.turn_bank)<.01,"turn anticipation eases out")
 var standing:=a.pelvis_height
 a.reset_feet()
 a.animate(DT,Vector3.ZERO,false,"jump",1.,field)
 check(minf(ankle(a,0).y,ankle(a,1).y)>.14,"both feet tuck")
 a.reset_feet()
 field.position.y=.31
 for frame in 6:a.animate(DT,Vector3.ZERO,false,"",0.,field,.31)
 check(a.pelvis_height<standing-.015 and absf(ankle(a,0).y-.061)<.001,"landing compresses on raised support")
 for frame in 20:a.animate(DT,Vector3.ZERO,false,"",0.,field,.31)
 check(absf(a.pelvis_height-standing)<.01,"landing relaxes")
 field.position.y=0.
 a.reset_feet()
 for frame in 20:a.animate(DT,Vector3.ZERO,false,"harvest",frame*.03,field)
 var low:=a.hands[1].global_position.y
 check(a.trunk.rotation.x>.3,"lean at gather callback")
 a.animate(DT,Vector3.ZERO,false,"harvest",.73,field)
 check(a.hands[1].global_position.y>low+.03,"lift after picking")
 a.animate(DT,Vector3.ZERO,true,"",0.,field)
 check(is_equal_approx(a.arms[0].rotation.x,a.arms[1].rotation.x),"balanced carrying")
 var boat:=Boat.new()
 field.add_child(boat)
 field.lake_harbor=boat
 for i in 12:
  field.position+=Vector3.FORWARD*.07
  a.animate(DT,Vector3.FORWARD*.07,false,"",0.,field)
 a.animate(DT,Vector3.ZERO,false,"fish_wait",.08,field)
 check(a.rod.visible and a.weight==0. and a.rod_tip.global_position.is_finite(),"shore fishing overrides running")
 boat.field=field
 a.reset_feet()
 a.animate(DT,Vector3.ZERO,false,"rowboat",.4,field)
 check(not a.rod.visible and ankle(a,0).y>.10 and a.weight==0.,"rowing replaces shore stance")
 a.animate(DT,Vector3.ZERO,false,"fish_wait",.08,field)
 check(a.rod.visible and ankle(a,1).y>.10,"seated fishing")
 boat.field=null
 a.reset_feet()
 a.animate(DT,Vector3.ZERO,false,"ride",.8,field)
 check(not a.rod.visible and a.weight==0. and a.hands[0].position.is_equal_approx(Vector3.DOWN*.166),"riding resets grip")
 a.reset_feet()
 for frame in 12:a.animate(DT,Vector3.ZERO,false,"",0.,field)
 check(absf(ankle(a,1).y-.061)<.001 and not a.rod.visible,"return to ground")

func _run() -> void:
 var field:=Ground.new()
 root.add_child(field)
 for hz in [30,60,120]:
  for speed in [2.48,4.22]:gait(field,hz,speed)
 transitions(field)
 field.free()
 print("FARMER MOTION checks=",checks," failures=",failures)
 quit(0 if failures==0 else 1)
