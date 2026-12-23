extends "res://tests/lapidary_j8_hall_native.gd"
## Native player camera only. No witness camera, presentation UI or diagram.
## Input uses normal viewport hit tests and the actual financial ledger.
func camera_witness(_marker:String,_p:Vector3,_t:Vector3,_f:float,_perf:bool=false)->void:
 return
func record(marker:String)->void:
 var key_markers:=["01-intake","03-loupe","04-mid-feed","04-paused","05-after-cut","05b-second-cut","06-coarse","06-fine","06-polish","07-certificate","08-reload"]
 if marker in key_markers:
  await super.record(marker)
  print("J10_MOVIE_MARK ",Engine.get_frames_drawn()," ",marker)
  await settle(11)
 if marker=="05-after-cut":
  var saddle:=saw.rig.get_node_or_null("SplitReceivingSaddles") as Node3D
  check(is_instance_valid(saddle) and saddle.get_meta("contact_points",[]).size()==6,"the actual V5 reveal mounts both three-pin receiving saddles")
  var head:=saw.rig.get_node("BladeHead") as Node3D
  for body:MeshInstance3D in [saw.piece,saw.rig.get_node("CompanionCut")]:
   var bounds:AABB=body.transform*body.get_aabb()
   var nearest:=head.position.clamp(bounds.position,bounds.end)
   var clear:float=head.position.distance_to(nearest)-preload("res://scripts/lapidary_free_saw_rig.gd").BLADE_RADIUS
   print("J10_PARK_MARGIN_MM ",clear*1000.)
   check(clear>.002,"parked visible blade clears each displayed piece even using its enclosing sphere")
  key(KEY_Q);await settle(12);await super.record("05c-player-saw-left");key(KEY_R);await settle(8)
 if marker in ["06-coarse","06-fine","06-polish"]:
  var lamp_before:bool=bench_finish.lamp
  if not lamp_before:
   if not await finish_click("Lamp"):return
  var specimen:=bench_finish.piece as MeshInstance3D
  var camera:=root.get_camera_3d() as Camera3D
  var xy:=camera.unproject_position(specimen.to_global(specimen.get_aabb().get_center()))
  var btn:=InputEventMouseButton.new();btn.button_index=MOUSE_BUTTON_RIGHT;btn.position=xy;btn.pressed=true
  root.push_input(btn,true);await settle(5)
  check(bench_finish._study,"real RMB on the current specimen opens its normal observation lens")
  await super.record("study-"+marker)
  var energy_was:bool=bench_finish.lamp
  for i in 16:
   var motion:=InputEventMouseMotion.new();motion.position=xy;motion.button_mask=MOUSE_BUTTON_MASK_RIGHT;motion.relative=Vector2(7.,-.5)
   root.push_input(motion,true);await settle(2)
  if marker=="06-polish":
   key(KEY_F);await settle(12);check(bench_finish.lamp!=energy_was,"real F toggles the bench lamp off in the look-around")
   key(KEY_F);await settle(12);check(bench_finish.lamp==energy_was,"real F toggles the bench lamp back on")
  await super.record("study-angle-"+marker)
  btn=InputEventMouseButton.new();btn.button_index=MOUSE_BUTTON_RIGHT;btn.position=xy;btn.pressed=false
  root.push_input(btn,true);await settle(5)
  check(not bench_finish._study,"RMB release restores physical workstation controls")
  if not lamp_before:await finish_click("Lamp")
func finish()->void:
 print("J10_NATIVE_MOVIE_VERDICT ",checks-failures,"/",checks)
 await super.finish()
