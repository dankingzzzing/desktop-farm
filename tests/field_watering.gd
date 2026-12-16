extends SceneTree

# Actual field input on a disposable farm. --capture also saves both views.
var farm: Node
var game: Node3D
var field: Node3D
var camera: Camera3D
var checks:=0
var failures:=0

func _initialize() -> void:
 create_timer(70.).timeout.connect(func():quit(90))
 call_deferred("run")

func check(ok: bool,label: String) -> void:
 checks+=1
 if not ok:
  failures+=1
  push_error(label)

func press(code: Key) -> void:
 var key:=InputEventKey.new()
 key.keycode=code
 key.pressed=true
 game._input(key)

func advance(frames: int) -> void:
 for i in frames:field.step(Vector2.ZERO,1./60.)

func aim(bed: Vector3) -> void:
 var ray:=camera.global_position.direction_to(bed+Vector3.UP*.21)
 game._camera_yaw=rad_to_deg(atan2(-ray.x,-ray.z))
 field.first_person.pitch=-rad_to_deg(asin(ray.y))
 game._update_camera()
 field._update_prompt()

func capture(label: String) -> void:
 if not OS.get_cmdline_user_args().has("--capture"):return
 await RenderingServer.frame_post_draw
 check(root.get_texture().get_image().save_png(farm.save_dir.path_join(label+".png"))==OK,label)

func dry() -> void:
 farm.plots[1].watered=false
 farm.plots[1].moisture=0.
 field._update_prompt()

func run() -> void:
 print("WATER_PID ",OS.get_process_id())
 farm=root.get_node("Farm")
 if not farm.test_mode or not Array(OS.get_cmdline_user_args()).has("--save-dir="+farm.save_dir) or not DirAccess.get_files_at(farm.save_dir).is_empty():
  quit(2)
  return
 var scene:=load("res://scenes/main.tscn") as PackedScene
 game=scene.instantiate()
 root.add_child(game)
 current_scene=game
 while not game._world_ready:await process_frame
 game.set_process(false)
 # Ignore physical mouse motion during scripted input and captures.
 game.set_process_input(false)
 root.mode=Window.MODE_WINDOWED
 root.size=Vector2i(1440,900)
 await process_frame
 await process_frame
 field=game.field_control
 camera=game.world.camera
 var bed: Vector3=game.world.plot_position(1)
 # At seedling stage the rose and the soil are both visible between leaves.
 farm.plots[1].progress=.11
 farm.changed.emit()
 var at:=Vector2(11.19,-2.16)
 field.position=Vector3(at.x,field.floor_height(at),at.y)
 field.velocity=Vector2.ZERO
 field.avatar.reset_feet()
 field._follow_y=field.position.y
 advance(2)
 game._camera_size=3.2
 game._camera_yaw=8.
 game._camera_pitch=21.
 game._update_camera()
 var feedback: Node3D=game.action_feedback
 var gestures=field.avatar.gestures
 press(KEY_C)
 dry()
 aim(bed)
 var lens:=camera.global_transform
 check(field.first_person.active and field._interactable.get("id")==1,"first-person tomato target")
 press(KEY_E)
 check(farm.plots[1].watered and gestures.kind=="water" and field.hand_water_plot==-1,"one successful watering")
 check(feedback.effects.is_empty() and feedback.launched.get("water",0)==1,"no extra rain, one signal")
 if not is_instance_valid(gestures.watering):
  quit(3)
  return
 var can=gestures.watering
 var beads: MultiMesh=can.shower.multimesh
 advance(11)
 check(can.is_visible_in_tree() and can.get_parent()==camera and beads.visible_instance_count==0,"lift before water")
 advance(15)
 check(beads.visible_instance_count>12 and camera.global_transform.is_equal_approx(lens),"one stable camera, live shower")
 check(can.mesh.get_surface_count()==1 and can.get_child_count()==1,"single prop surface and spray batch")
 for i in 2:
  check(gestures._gloves[i].global_position.distance_to(can.to_global(can._grip(1-i)))<.001,"mitten meets first-person grip")
 var start: Vector3=can._from[9]
 await capture("eyes")
 check(field.first_person.active and can.visible,"eye-level pose survives capture")
 game._camera_yaw+=7.
 game._update_camera()
 advance(2)
 check(can._from[9].is_equal_approx(start),"turning does not drag a launched droplet")
 advance(21)
 check(not can.visible and gestures.kind.is_empty(),"stow at original gesture end")
 check(not field.tend(1,"water") and not can.visible and feedback.launched.water==1,"already wet: no ghost pour")
 if field.first_person.active:press(KEY_C)
 dry()
 game._update_camera()
 check(not field.first_person.active and field._interactable.get("id")==1,"third-person tomato target")
 press(KEY_E)
 advance(26)
 check(gestures.watering==can and can.get_parent()==field.avatar and can.is_visible_in_tree(),"reuse the same can on the farmer")
 check(farm.plots[1].watered and feedback.launched.water==2 and feedback.effects.is_empty(),"one full-body pour")
 for i in 2:
  check(field.avatar.hands[i].global_position.distance_to(can.to_global(can._grip(i)))<.001,"full-body grip")
 check("水分充足" in field.prompt_text.text and not field.prompt_text.text.begins_with("E"),"wet soil no longer offers E")
 await process_frame
 check(not field.prompt.visible,"the wet caption stays out of the water arc")
 await capture("farmer")
 advance(11)
 var inside: bool=can._next==can.DROPS
 for p in can._to:
  inside=inside and absf(p.y-bed.y-can.SOIL_HEIGHT)<.001 and p.distance_to(bed)<.51
 check(inside and beads.visible_instance_count>0,"landing and rebound stay on the chosen bed")
 advance(11)
 check(field.prompt.visible and not can.visible,"wet caption resumes after stowing")
 var receipt: Control=game.hud.toast
 var old_position:=receipt.position
 var natural: Vector2=field.prompt.position
 receipt.show()
 receipt.position=natural
 field._update_prompt()
 check(not field.prompt.get_rect().intersects(receipt.get_rect()) and absf(field.prompt.get_rect().end.y-receipt.position.y+9.)<.01,"receipt and projected caption do not overlap")
 receipt.position=old_position
 field._update_prompt()
 check(field.prompt.position.is_equal_approx(natural),"caption returns to its natural projection")
 farm.plots[1].moisture=82.
 field._update_prompt()
 check(field.prompt_text.text.begins_with("E") and "浇水" in field.prompt_text.text,"82 percent still accepts water")
 press(KEY_E)
 advance(22)
 check(can.visible and farm.plots[1].watered and feedback.launched.water==3,"second pour uses same rig")
 press(KEY_C)
 check(not can.visible and gestures.kind.is_empty(),"switching views cancels cleanly")
 dry()
 check(farm.tend_plot(1,"water") and not can.visible and feedback.effects.size()==18,"off-hand watering keeps the original feedback")
 game.queue_free()
 await process_frame
 await process_frame
 check(not is_instance_valid(can),"dispose the prop with the scene")
 print("WATER checks=",checks," failures=",failures)
 quit(0 if failures==0 else 1)
