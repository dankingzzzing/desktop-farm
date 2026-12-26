extends "res://tests/first_person_water.gd"

# Run the production shore and boat interaction/receipt sequence from the water
# suite. Freeze the existing WAIT scene and inspect exactly the same real float.
func picture(tag: String) -> void:
 await super.picture(tag)
 if tag.ends_with("_prep"):
  key(KEY_V)
  check(not rod.framing.observing_float,"inspection cannot reveal a catch in setup")
 if not tag.ends_with("_wait"):return
 var cam_transform:=camera.global_transform
 var start_fov:=camera.fov
 var mouse_mode:=Input.mouse_mode
 var starting_point: Dictionary=rod.spot.duplicate(true)
 var random_state:int=rod.rng.state
 var hook_time:float=rod.wait_time
 var length_cm:float=rod.length_cm
 var float_point:Vector3=rod.bobber.global_position
 var before:=camera.unproject_position(float_point).distance_to(camera.unproject_position(float_point+Vector3.UP*.13))
 check(rod.method=="float" and "V 看漂" in rod.ui.hint.text,tag+" discoverable float inspection")
 key(KEY_V)
 check(rod.framing.observing_float and "V 还原" in rod.ui.hint.text,tag+" toggle from active window")
 var last_fov:=start_fov
 for i in 32:
  await process_frame
  rod.update_framing()
  check(camera.fov<=last_fov+.001 and camera.fov>=rod.framing.FLOAT_FOV-.001,tag+" no zoom reversals or overshoot")
  last_fov=camera.fov
 var after:=camera.unproject_position(float_point).distance_to(camera.unproject_position(float_point+Vector3.UP*.13))
 check(is_equal_approx(camera.fov,rod.framing.FLOAT_FOV) and after>before*1.4,tag+" real float grows without a HUD replica")
 check(camera.global_transform.is_equal_approx(cam_transform) and rod.bobber.global_position==float_point,tag+" lens never moves the observer or float")
 check(rod.spot==starting_point and rod.rng.state==random_state and rod.wait_time==hook_time and rod.length_cm==length_cm,tag+" no reroll or change in odds/time")
 check(Input.mouse_mode==mouse_mode,tag+" no pointer capture")
 in_frame(float_point,tag+" magnified water")
 if "--water-stills" in OS.get_cmdline_user_args():await super.picture(tag+"_look")
 key(KEY_V)
 check(not rod.framing.observing_float and "V 看漂" in rod.ui.hint.text,tag+" return prompt")
 for i in 32:
  await process_frame
  rod.update_framing()
 check(is_equal_approx(camera.fov,start_fov),tag+" normal lens fully restored")
 for other in ["bottom","lure"]:
  rod.method=other
  key(KEY_V)
  check(not rod.framing.observing_float,tag+" no float view for "+other)
 rod.method="float"
 key(KEY_V)
 var hold_fov:=camera.fov
 var hold_pose:=camera.global_transform
 key(KEY_C)
 check(rod.first_person and rod.framing.observing_float and camera.fov==hold_fov and camera.global_transform==hold_pose,tag+" old C cannot change the rod or float inspection")
 key(KEY_V)
 for i in 32:
  await process_frame
  rod.update_framing()
 check(is_equal_approx(camera.fov,start_fov),tag+" dedicated float tool restores normal lens")
 key(KEY_V)
