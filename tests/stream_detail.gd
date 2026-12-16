extends SceneTree

# Run with -- --test --save-dir=<empty dir>. Set STREAM_REVIEW=1 for full-size renders.
const Stream=preload("res://scripts/valley_stream.gd")
var game: Node3D
var farm: Node
var field: Node3D
var world: Node3D
var review:=false
var checks:=0
var failures:=0

func _initialize() -> void:
 create_timer(90.).timeout.connect(func():quit(90))
 call_deferred("_run")

func check(ok: bool,label: String) -> void:
 checks+=1
 if ok:return
 failures+=1
 push_error("STREAM "+label)

func _key(code: Key) -> void:
 var event:=InputEventKey.new()
 event.keycode=code
 event.pressed=true
 game._input(event)

func _stand(row: int,margin: float) -> void:
 var at:=Stream.bank_point(row,margin)
 check(field._clear(at,Vector2.ZERO),"walkable bank %s"%row)
 field.position=Vector3(at.x,field.floor_height(at),at.y)
 field.velocity=Vector2.ZERO
 field.step(Vector2.ZERO,.02)

func _aim(index: int,pitch: float) -> void:
 var to: Dictionary=Stream.data().samples[index]
 var delta:=Vector3(to.x,to.y,to.z)-field.position
 game._camera_yaw=rad_to_deg(atan2(-delta.x,-delta.z))
 field.first_person.pitch=pitch
 game._update_camera()
 check(field.first_person.active and world.camera.global_position.distance_to(field.position+Vector3.UP*field.first_person.EYE_HEIGHT)<.0001 and world.camera.fov==field.first_person.FOV,"stream camera at walking height")

func _photo(label: String) -> Image:
 if not review:return null
 for i in 3:await RenderingServer.frame_post_draw
 var image:=root.get_texture().get_image()
 check(image.save_png(farm.save_dir.path_join(label+".png"))==OK,"capture "+label)
 print("FRAME ",label," ",image.get_size()," calls ",RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME))

 return image

# Reject a future planar re-UV of the main scene: winding water needs its
# longitudinal coordinate in downstream metres, not global X or Z.
func _channel() -> void:
 var mesh: Mesh=world.pond_surface.mesh
 check(mesh.get_surface_count()==1 and world.pond_surface.material_override==world.water_material,"single stream surface")
 var arrays:=mesh.surface_get_arrays(0)
 var points: PackedVector3Array=arrays[Mesh.ARRAY_VERTEX]
 var uv: PackedVector2Array=arrays[Mesh.ARRAY_TEX_UV]
 for row in [40,75,104,119,148]:
  var p: Dictionary=Stream.data().samples[row]
  var target:=Vector3(p.x,p.y,p.z)
  var nearest:=INF
  var at:=-1
  for i in points.size():
   var d:=target.distance_squared_to(points[i])
   if d<nearest:
    nearest=d
    at=i
  check(at>=0 and nearest<.25 and at<uv.size() and absf(uv[at].x-.5)<.36 and absf(uv[at].y-p.along)<.5,"stream UV at %s"%row)
 check(world.container_water_material.get_shader_parameter("container_mode")==1. and world.lake_water_material.shader!=world.water_material.shader,"independent container and lake")

func _timing() -> void:
 var water: ShaderMaterial=world.water_material
 var start: float=water.get_shader_parameter("breeze_time")
 farm.paused=true
 world.tick(.65)
 check(water.get_shader_parameter("breeze_time")==start,"pause freezes the stream clock")
 farm.paused=false
 world.tick(.65)
 check(is_equal_approx(water.get_shader_parameter("breeze_time"),start+.65),"resume advances the stream clock")
 farm.weather="rain"
 farm.minute=1320.
 world.tick(.25)
 check(water.get_shader_parameter("daylight")<.1 and water.get_shader_parameter("wind_strength")>1.,"night and rain bind to the surface")
 await _photo("rain-night")

func _run() -> void:
 farm=root.get_node("Farm")
 if not farm.test_mode or not Array(OS.get_cmdline_user_args()).any(func(s):return s.begins_with("--save-dir=")) or FileAccess.file_exists(farm.save_dir.path_join("farm.json")) or FileAccess.file_exists(farm.save_dir.path_join("farm.backup.json")):
  quit(2)
  return
 print("STREAM_PID ",OS.get_process_id())
 farm.minute=627.
 farm.weather="sun"
 review=OS.get_environment("STREAM_REVIEW")=="1" and DisplayServer.get_name()!="headless"
 change_scene_to_file("res://scenes/main.tscn")
 await scene_changed
 game=current_scene
 while not game._world_ready:await process_frame
 if review:
  root.mode=Window.MODE_WINDOWED
  root.size=Vector2i(1200,750)
  for i in 8:await process_frame
 game.set_process(false)
 field=game.field_control
 world=game.world
 game.decorating.set_process(false)
 game._update_camera()
 _key(KEY_C)
 game.hud.root.hide()
 world._clock=5.
 world.tick(0.)
 _channel()
 for point in [[49,40,23.],[84,75,20.],[115,104,20.],[127,119,24.],[148,157,22.],[100,113,18.]]:
  _stand(point[0],.39)
  _aim(point[1],point[2])
  await _photo("walk-%s"%point[0])
 _key(KEY_C)
 _stand(82,.46)
 game._camera_target=field.position+Vector3.UP*.34
 game._camera_pitch=39.
 game._camera_yaw=32.
 game._camera_size=5.8
 game._update_camera()
 check(not field.first_person.active,"back to third person")
 var first:=await _photo("third")
 if review:
  # Only move the water clock, leaving fish, grass and camera in place.
  world.water_material.set_shader_parameter("breeze_time",5.7)
  var next:=await _photo("third-moving")
  var changes:=0
  for y in range(100,650,3):
   for x in range(300,520,3):
    if absf(next.get_pixel(x,y).get_luminance()-first.get_pixel(x,y).get_luminance())>.045:changes+=1
  print("STREAM_MOTION ",changes)
  check(changes>120,"moving glints across the channel")
  world.water_material.set_shader_parameter("breeze_time",5.)
 await _timing()
 print("STREAM_DETAIL ",checks-failures,"/",checks)
 quit(int(failures>0))
