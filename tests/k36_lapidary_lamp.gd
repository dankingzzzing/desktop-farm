extends SceneTree
## Use the real desk toggle and its single camera. The A/B differs only in
## the fixture's light visibility, not camera, material, exposure or stage.
var errors:=0
var count:=0
var out:String

func _initialize()->void:
 print("K36_LAMP_PID ",OS.get_process_id())
 create_timer(110.).timeout.connect(func():quit(90))
 call_deferred("run")

func check(ok:bool,msg:String)->void:
 count+=1
 if not ok:
  errors+=1
  push_error("LAMP_FAIL "+msg)

func settle(frames:int)->void:
 for i in frames:await process_frame

func capture(path:String)->Image:
 await settle(6)
 await RenderingServer.frame_post_draw
 var image:=root.get_texture().get_image()
 check(not image.is_empty() and image.save_png(out.path_join(path+".png"))==OK,"snapshot "+path)
 return image

func run()->void:
 var farm:Node=root.get_node("Farm")
 if not farm.test_mode or farm.save_dir==OS.get_user_data_dir() or not DirAccess.get_files_at(farm.save_dir).is_empty():quit(2);return
 var native:=DisplayServer.get_name()!="headless"
 out=OS.get_environment("FARM_QA_IMAGE_DIR")
 if native and (out.is_empty() or not DirAccess.dir_exists_absolute(out)):quit(3);return
 preload("res://tests/established_farm.gd").prepare(farm)
 farm.weather="sun";farm.weather_mode="sun";farm.minute=730.;farm.coins=300
 change_scene_to_file("res://scenes/main.tscn");await scene_changed
 var game:Node3D=current_scene
 while not game._world_ready:await process_frame
 game.set_process(false)
 if not game.field_control.active:game.toggle_field_mode()
 var station:Node3D=game.world.lapidary_workshop
 var walk:Node3D=game.field_control
 var desk:CanvasLayer=walk.lapidary_desk
 var key:=station.get_node("RakingLampFixture/InspectionSideLight") as SpotLight3D
 if not key:check(false,"mounted source missing");quit(4);return
 check(not key.visible and not key.shadow_enabled and key.spot_range<1.2,"off in world, bounded source")
 var pad:Vector3=station.to_global(Vector3(.98,1.08,.265))
 check((-key.global_basis.z).dot(key.global_position.direction_to(pad))>.998,"emitter faces real stone pad")
 walk.position=station.approach_point();walk.avatar.reset_feet();walk.step(Vector2.ZERO,1./60.)
 walk.interact()
 check(desk.is_open() and not key.visible,"desk opens without light")
 station.set_inspect_focus(true);check(not key.visible,"unbought inspection cannot light")
 check(farm.lapidary.buy("dew"),"buy test lot once");desk._refresh()
 station.set_inspect_focus(true);check(not key.visible,"unopened stock cannot light")
 check(farm.lapidary.cut("along"),"saved cut");desk._refresh()
 check(not key.visible,"cut alone does not switch on lamp")
 var ledger:Dictionary=farm.lapidary.snapshot()
 var balance:int=farm.coins
 var cam:Camera3D=root.get_camera_3d()
 desk._inspect.pressed.emit()
 check(key.visible and station.has_inspect_focus() and cam==root.get_camera_3d(),"one click activates opt-in loupe + local lamp")
 if native:
  var pose:=cam.global_transform
  key.hide();var dark:Image=await capture("inspection-side-light-off")
  key.show();var lit:Image=await capture("inspection-side-light-on")
  check(cam.global_transform.is_equal_approx(pose),"no camera reposition A/B")
  var ext:=Vector2(lit.get_size())/root.get_visible_rect().size
  var mid:=cam.unproject_position(pad)*ext
  var r:=maxi(5,roundi((cam.unproject_position(station.to_global(station.to_local(pad)+Vector3.RIGHT*.065))*ext-mid).length()))
  var delta:=0.;var n:=0;var blown:=0;var changed:=0
  for y in range(-r,r+1):
   for x in range(-r,r+1):
    if x*x+y*y>r*r:continue
    var at:=Vector2i(mid)+Vector2i(x,y)
    if not Rect2i(Vector2i.ZERO,lit.get_size()).has_point(at):continue
    var a:=dark.get_pixelv(at);var b:=lit.get_pixelv(at);n+=1
    var d:=b.get_luminance()-a.get_luminance()
    delta+=d
    if d>.01:changed+=1
    if minf(b.r,minf(b.g,b.b))>.99:blown+=1
  print("K36_LAMP_ROI size=",lit.get_size()," center=",mid," radius=",r," samples=",n," mean_luma_delta=",delta/maxi(n,1)," changed_over_.01=",changed," clipped_white=",blown)
  check(n>50 and delta/n>.006 and float(changed)/n>.25,"raking light changes actual stone pixels")
  check(float(blown)/maxi(n,1)<.01,"no blown-white disc")
 desk._inspect.pressed.emit();check(not key.visible,"toggle returns whole bench, off")
 desk._inspect.pressed.emit();desk.close()
 check(not key.visible,"closing mid-zoom releases lamp")
 walk.interact();check(desk.is_open() and not key.visible,"revisit doesn't auto-enable light")
 check(farm.coins==balance and farm.lapidary.snapshot()==ledger,"looking does not change receipt or coins")
 desk._inspect.pressed.emit();desk._identify.pressed.emit()
 check(not key.visible and not station.has_inspect_focus(),"certificate switches source off")
 desk.close()
 print("K36_LAMP_RESULT ",count-errors,"/",count)
 quit(1 if errors else 0)
