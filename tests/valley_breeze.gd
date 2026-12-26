extends SceneTree
# --script res://tests/valley_breeze.gd -- --test --save-dir=<empty directory>
# Set BREEZE_SHOTS to an existing directory to retain native comparison frames.
var game: Node3D
var farm: Node
var world: Node3D
var checks:=0
var failed:=0

func _initialize() -> void:
 print("BREEZE_PID ",OS.get_process_id())
 create_timer(95.).timeout.connect(func():quit(90))
 call_deferred("_run")

func check(ok: bool,label: String) -> void:
 checks+=1
 if not ok:
  failed+=1
  push_error("BREEZE "+label)

func _shared() -> bool:
 var sample:Vector4=world._published_breeze
 if not sample.is_finite() or not ProjectSettings.has_setting("shader_globals/valley_flow"):return false
 # RendererRD forbids reading global parameters outside editor mode. Audit the
 # exact published vector and real shader paths; native motion is verified by A/B frames.
 var expected:=Vector4(world._wind_drift.x,world._wind_drift.y,world._wind_force.x,world._wind_force.y)
 if sample!=expected:return false
 var materials:Array=[world.grass_material,world.forest_grass_material]
 materials.append_array(world._pond_plant_materials)
 materials.append_array(world._foliage_materials)
 materials.append_array(world.garden.plant_materials.values())
 for mat in materials:
  if not is_instance_valid(mat) or not is_instance_valid(mat.shader):return false
  if not FileAccess.get_file_as_string(mat.shader.resource_path).contains("valley_breeze.gdshaderinc"):return false
 return true

func _capture(label: String) -> Image:
 # Only advection changes between samples: camera, light, sky and pond clock hold.
 for i in 3:await RenderingServer.frame_post_draw
 var frame:=root.get_texture().get_image()
 var dest:=OS.get_environment("BREEZE_SHOTS")
 if dest!="":check(frame.save_png(dest.path_join(label+".png"))==OK,label+" image")
 return frame

func _moving_pixels(a: Image,b: Image) -> int:
 var count:=0
 for y in range(a.get_height()/2,a.get_height(),4):
  for x in range(0,a.get_width(),4):
   var d:=a.get_pixel(x,y)-b.get_pixel(x,y)
   if absf(d.r)+absf(d.g)+absf(d.b)>.045:count+=1
 return count

func _frames(weather: String) -> void:
 farm.weather=weather
 farm.rain_direction=-32.
 farm.paused=false
 for i in 32:world.tick(.125)
 game.weather_fx.tick(.05)
 for i in 6:await RenderingServer.frame_post_draw
 farm.paused=true
 game.weather_fx.tick(0.)
 world.tick(0.)
 var clock: float=world._clock
 var a:=await _capture(weather+"-0")
 var hold:=await _capture(weather+"-hold")
 for i in range(1,4):
  farm.paused=false
  world._valley_flow(.6,weather=="rain")
  farm.paused=true
  world.tick(0.)
  var b:=await _capture(weather+"-"+str(i))
  var count:=_moving_pixels(a,b)
  var noise:=_moving_pixels(a,hold)
  print("BREEZE_FRAME ",weather," t=",i*.6," delta=",count," hold=",noise," size=",a.get_size()," calls=",RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME))
  check(count>noise+80,"wind moves lower half of "+weather+" frame "+str(i))
 check(clock==world._clock,"no world time change during vegetation sampling")

func _run() -> void:
 farm=root.get_node("Farm")
 if not farm.test_mode or not Array(OS.get_cmdline_user_args()).any(func(s):return s.begins_with("--save-dir=")) or FileAccess.file_exists(farm.save_dir.path_join("farm.json")) or FileAccess.file_exists(farm.save_dir.path_join("farm.backup.json")):
  quit(2)
  return
 farm.minute=705.
 farm.weather="sun"
 farm.plots[2]={"crop":"wheat","progress":1.,"watered":true}
 change_scene_to_file("res://scenes/main.tscn")
 await scene_changed
 game=current_scene
 while not game._world_ready:await process_frame
 world=game.world
 game.set_process(false)
 world.tick(.125)
 check(world._pond_plant_materials.size()>0 and world._foliage_materials.size()>0 and not world.garden.plant_materials.is_empty(),"native plant channels available")
 check(_shared(),"sward, woodland, pond, crowns and crop materials share the same frame")
 var chunks: int=world.grass_chunks.size()
 var original:Vector4=world._published_breeze
 check(original.is_finite() and original.z<0. and original.w>0.,"dry prevailing breeze")
 farm.paused=true
 farm.weather="rain"
 farm.rain_direction=55.
 world.tick(.5)
 check(world._published_breeze==original and _shared(),"pause freezes flow even during weather changes")
 farm.paused=false
 world.tick(.01)
 check(world._wind_force.x<0.,"changing rain slant does not snap direction")
 for i in 24:world.tick(.125)
 check(world._wind_force.x>1. and world._wind_force.length()<=1.581 and _shared(),"east rain gust is stronger and bounded")
 farm.rain_direction=-55.
 for i in 24:world.tick(.125)
 check(world._wind_force.x< -1. and _shared(),"reverse rain slant turns the wind west")
 game.weather_fx.tick(1.)
 var wet: float=world.grass_material.get_shader_parameter("wetness")
 check(wet>0. and wet==world.forest_grass_material.get_shader_parameter("wetness"),"rain dampens both sides of the seam")
 farm.weather="sun"
 game.weather_fx.tick(1.)
 var drying: float=world.grass_material.get_shader_parameter("wetness")
 check(drying<wet and drying==world.forest_grass_material.get_shader_parameter("wetness"),"woodland and lawn dry together")
 var drift: Vector2=world._wind_drift
 var force: Vector2=world._wind_force
 var big: Vector4=world._valley_flow(2.,false)
 world._wind_drift=drift
 world._wind_force=force
 var split:=Vector4.ZERO
 for i in 100:split=world._valley_flow(.02,false)
 check((big-split).length()<.001,"integrated travel is independent of update frequency")
 var durable: Vector4=world._valley_flow(86400.,false)
 check(durable.is_finite() and durable.x>=0. and durable.y>=0. and durable.x<TAU*32. and durable.y<TAU*32.,"one day keeps the phase bounded")
 farm.weather="sun"
 world.camera.size=26.
 world.tick(.1)
 check(world._distant_grass and _shared(),"far LOD")
 world.camera.size=7.
 world.tick(.1)
 check(not world._distant_grass and _shared(),"near LOD")
 farm.paused=true
 game.toggle_desktop()
 world.tick(.1)
 check(game.desktop_mode and not world.background_land.visible and not world._forest_chunks[0].visible and _shared(),"F8 hides woodland without breaking wind")
 game.toggle_desktop()
 world.tick(.1)
 check(world.background_land.visible and world._forest_chunks[0].visible and _shared(),"restore background")
 check(world.grass_chunks.size()==chunks,"no extra grass batches")
 print("BREEZE_GEOMETRY chunks=",chunks," plant_materials=",world.garden.plant_materials.size()," foliage=",world._foliage_materials.size()," pond=",world._pond_plant_materials.size())
 if DisplayServer.get_name()!="headless":
  game.hud.root.hide()
  game.process_mode=Node.PROCESS_MODE_DISABLED
  root.mode=Window.MODE_WINDOWED
  root.size=Vector2i(1080,720)
  var camera: Camera3D=world.camera
  camera.set_perspective(63.,.045,150.)
  # The old observer now lives inside the enlarged forge. Use the lake
  # trail just south of the established NorthLaneMeadow drift (-1.39,-14.68).
  var eye:Vector3=world.walk_position(Vector2(-2.78,-13.96))+Vector3.UP*1.12
  var target:Vector3=world.ground_position(Vector2(-.75,-15.05))+Vector3.UP*.22
  camera.look_at_from_position(eye,target)
  print("BREEZE_CAMERA ",camera.global_transform)
  await _frames("sun")
  await _frames("rain")
 print("BREEZE ",checks-failed,"/",checks)
 game.queue_free()
 await process_frame
 await process_frame
 quit(int(failed>0))
