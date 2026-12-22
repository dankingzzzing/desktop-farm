extends "res://tests/lapidary_j7_native_route.gd"
## Test the complete existing custody/processing lifecycle on the redistributed
## work benches; stage photographs never stand in for real raw input.
func camera_witness(marker:String,p:Vector3,t:Vector3,f:float,performance_:bool=false)->void:
 await super.camera_witness(marker,p,t,f,performance_)
 if marker=="00-workshop":
  await super.camera_witness("j85-front-door",Vector3(-.25,1.52,4.13),Vector3(0,1.42,.3),83.)
  await super.camera_witness("j85-window",Vector3(2.38,1.40,2.91),Vector3(2.23,1.03,1.87),54.)
  await super.camera_witness("j86-rear-bays",Vector3(.16,1.55,-.79),Vector3(-.03,.98,-3.1),94.)
  await super.camera_witness("j86-intake-overview",Vector3(-2.76,1.68,1.01),Vector3(.16,.98,-1.23),75.)

func open_finish()->bool:
 if bench.large_hall:
  if not checked(aisle_walk(Vector2(1.30,-1.73)),"physical walk to real rear passage"):return false
  await aim_world(bench.finish_entry_point());await record("j86-walk-rear-first-person")
 var opened:=await super.open_finish()
 if opened and bench.large_hall:
  var tool:Node3D=bench.finishing.rig
  var lap:=bench.to_local(tool.get_node("LapRotor").global_position)
  var loupe:=bench.to_local(tool.get_node("InspectionTurntable").global_position)
  check(absf(lap.x-1.17)<.004 and absf(loupe.x-1.988)<.004,"different physical grinding and appraisal pads, 81.8cm apart")
  check(absf(bench.to_local(tool.global_position).y-.815)<.002,"active tool is seated on real .815m deck")
  var h:=bench.to_local(root.get_camera_3d().global_position).y
  check(h>=1.28 and h<=1.45,"working eye stays below 1.45m, not above the farmer by half a metre")
 return opened
