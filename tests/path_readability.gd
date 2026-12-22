extends SceneTree

# 启动桌面农场.cmd --script res://tests/path_readability.gd -- --test --save-dir=<empty folder> --path-stills
const Layout=preload("res://scripts/ranch_layout.gd")
var farm: Node
var game: Node3D
var world: Node3D
var checks:=0
var failed:=0

func _initialize() -> void:
 print("PATH_PID ",OS.get_process_id())
 create_timer(90.).timeout.connect(func():quit(90))
 call_deferred("_run")

func check(ok: bool,label: String) -> void:
 checks+=1
 if not ok:
  failed+=1
  push_error("PATH "+label)

func _capture(label: String) -> Image:
 for i in 24:await RenderingServer.frame_post_draw
 var image:=root.get_texture().get_image()
 check(image.get_size()==root.size,"native image: "+label)
 if OS.get_cmdline_user_args().has("--path-stills"):
  check(image.save_png(farm.save_dir.path_join(label+".png"))==OK,"capture: "+label)
 print("PATH_STILL ",label," ",image.get_size()," camera=",world.camera.global_position," calls=",Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME))
 return image

func _check_routes() -> void:
 var lane: Vector4=world.ground_material.get_shader_parameter("cart_lane")
 var cross: Vector4=world.ground_material.get_shader_parameter("cross_lane")
 for pt in Layout.MAIN_ROAD:
  check(is_equal_approx(lane.x,pt.x) and pt.y>=lane.z and pt.y<=lane.w,"main axis "+str(pt))
 for pt in Layout.CROSS_ROAD:
  check(is_equal_approx(cross.x,pt.y) and pt.x>=cross.z and pt.x<=cross.w,"cross axis "+str(pt))
 check(is_equal_approx(lane.y*2.,Layout.ROAD_WIDTH) and is_equal_approx(cross.y*2.,Layout.CROSS_ROAD_WIDTH),"both widths follow layout")
 for route in [Layout.MAIN_ROAD,Layout.CROSS_ROAD]:
  var a: Vector2=route.front()
  var b: Vector2=route.back()
  for i in 180:
   var mid:=a.lerp(b,float(i)/179.)
   var cell:=Vector2i((mid/.16).floor())
   if not world._path_mask.has(cell):
    check(false,"missing centre "+str(mid))
    return
  check(true,"continuous walking centre "+str(route.front()))

func _mean_shift(before: Image,after: Image,region: Rect2) -> float:
 var shift:=0.
 for x in 9:
  for y in 23:
   var p:=region.position+region.size*Vector2((x+.5)/9.,(y+.5)/23.)
   var xy: Vector2=world.camera.unproject_position(world.walk_position(p))
   var pixel:=Vector2i(xy*Vector2(before.get_size())/root.get_visible_rect().size)
   if not Rect2i(Vector2i.ZERO,before.get_size()).has_point(pixel):
    check(false,"projection outside frame")
    return 0.
   var delta:=after.get_pixelv(pixel)-before.get_pixelv(pixel)
   shift+=delta.get_luminance()*255.
 return shift/(9*23)

func _band(lo:float,hi:float) -> Rect2:
 # Read the wheel grooves and their outer lips in lane-relative coordinates;
 # the shader measures these positions as fractions of the authored width.
 var r:=Layout.ROAD_WIDTH*.5
 var centre:Vector2=Layout.MAIN_ROAD[0]
 return Rect2(centre.x+lo*r,2.78,(hi-lo)*r,2.10)

func _grade() -> void:
 # Freeze the scene and remove only the road grade for the control frame.
 # Use broad patches so the result does not depend on individual TAA samples.
 var mat: ShaderMaterial=world.ground_material
 var main: Vector4=mat.get_shader_parameter("cart_lane")
 var side: Vector4=mat.get_shader_parameter("cross_lane")
 mat.set_shader_parameter("cart_lane",Vector4.ZERO)
 mat.set_shader_parameter("cross_lane",Vector4.ZERO)
 var before:=await _capture("untreated")
 mat.set_shader_parameter("cart_lane",main)
 mat.set_shader_parameter("cross_lane",side)
 var after:=await _capture("cross")
 var left:=_mean_shift(before,after,_band(-.625,-.425))
 var right:=_mean_shift(before,after,_band(.425,.625))
 var side_tone:=_mean_shift(before,after,Rect2(-4.5,.70,1.55,.34))
 var outside:=_mean_shift(before,after,Rect2(1.4,3.1,.8,1.5))
 # The rebuilt pressed clay runs are darker than the untreated surface.
 # Also require both shoulders to separate from the darker wheel grooves;
 # changing only the sign would allow a uniformly dark road to pass.
 var shoulder_l:=_mean_shift(before,after,_band(-.775,-.675))
 var shoulder_r:=_mean_shift(before,after,_band(.675,.775))
 var crown:=_mean_shift(before,after,_band(-.0875,.0875))
 print("PATH_LUMA left=",left," right=",right," left_shoulder=",shoulder_l," right_shoulder=",shoulder_r," central_camber=",crown," cross=",side_tone," grass=",outside)
 check(maxf(left,right)<-3.,"paired pressed clay tracks darken the main lane")
 check(shoulder_l-left>3. and shoulder_r-right>3.,"separate lighter shoulders on both sides, not whole-road darkening")
 check(side_tone< -2.,"quieter cross lane")
 check(absf(outside)<1.5,"untouched lawn")

func _run() -> void:
 farm=root.get_node("Farm")
 var args:=OS.get_cmdline_user_args()
 if (not farm.test_mode or not args.has("--save-dir="+farm.save_dir) or not farm.save_dir.is_absolute_path()
  or not DirAccess.dir_exists_absolute(farm.save_dir) or not DirAccess.get_files_at(farm.save_dir).is_empty()
  or not DirAccess.get_directories_at(farm.save_dir).is_empty()):
  quit(2)
  return
 seed(530725)
 farm.minute=680.
 farm.weather="sun"
 farm.muted=true
 root.mode=Window.MODE_WINDOWED
 root.size=Vector2i(1440,900)
 change_scene_to_file("res://scenes/main.tscn")
 await scene_changed
 game=current_scene
 while not game._world_ready:await process_frame
 world=game.world
 game.set_process(false)
 farm.minute=680.
 world.tick(.125)
 check(world.path_material==world.ground_material,"roads remain part of the terrain")
 _check_routes()
 if DisplayServer.get_name()!="headless":
  game.hud.hide()
  game.set_view(0)
  if args.has("--path-stills"):await _capture("farm")
  game._camera_target=Vector3(-.5,.35,.9)
  game._camera_pitch=60.
  game._camera_yaw=-22.
  game._camera_size=10.
  game._update_camera()
  await _grade()
  game.set_view(0)
  game.toggle_field_mode()
  game.field_control.first_person.toggle()
  game.hud.hide()
  game._update_camera()
  check(game.field_control.first_person.active,"first person on main road")
  if args.has("--path-stills"):await _capture("eyes")
 print("PATH_DONE ",checks-failed,"/",checks)
 quit(int(failed>0))
