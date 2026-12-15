extends SceneTree

# --headless --script res://tests/valley_sky.gd -- --test --save-dir=<empty folder>
var checks:=0
var failed:=0
var farm: Node
var world: Node3D
var mat: ShaderMaterial

func _initialize() -> void:
 print("VALLEY_SKY_PID ",OS.get_process_id())
 create_timer(30.).timeout.connect(func():quit(3))
 call_deferred("run")

func check(ok: bool,label: String) -> void:
 checks+=1
 if not ok:
  push_error(label)
  failed+=1

func sample(hour: float,raining: bool=false,delta: float=0.) -> Vector4:
 farm.minute=hour*60.
 world._update_lighting(hour,world.Art.daylight(hour),raining,delta)
 return mat.get_shader_parameter("phase")

func run() -> void:
 farm=root.get_node("Farm")
 if not farm.test_mode or FileAccess.file_exists(farm.save_dir.path_join("farm.json")):
  push_error("Requires --test and empty save directory")
  quit(2)
  return
 world=load("res://scripts/world_builder.gd").new()
 root.add_child(world)
 world._lighting()
 world.window_material=ShaderMaterial.new()
 world.window_material.shader=load("res://shaders/window.gdshader")
 var env: Environment=world.environment
 check(env.background_mode==Environment.BG_SKY and env.sky!=null,"world uses a directional sky")
 check(env.ambient_light_source==Environment.AMBIENT_SOURCE_COLOR,"preserve the farm light rig")
 check(env.reflected_light_source==Environment.REFLECTION_SOURCE_DISABLED and env.sky.radiance_size==Sky.RADIANCE_SIZE_32,"no added sky reflections and small fallback map")
 mat=env.sky.sky_material
 check(sample(14.,true)==Vector4(1.,1.,0.,0.),"saved rain starts overcast")
 check(is_equal_approx(sample(14.,false,4.).y,.5),"cloud bank clears gradually")
 farm.paused=true
 check(is_equal_approx(sample(14.,false,8.).y,.5),"pause holds cloud cover")
 farm.paused=false
 check(is_zero_approx(sample(14.,false,4.).y),"clear after eight seconds")
 check(sample(6.85).z>.99 and sample(18.25).z>.99,"warm light on either side of day")
 check(sample(19.8).w>.99,"blue hour")
 check(sample(22.)==Vector4.ZERO,"night opens the clear star field")
 var midnight:=sample(0.)
 var moon: Vector3=mat.get_shader_parameter("moon_dir")
 var sun: Vector3=mat.get_shader_parameter("sun_dir")
 check(moon.y>0. and sun.y<0.,"only moon above horizon at midnight")
 check(sample(24.)==midnight and moon.is_equal_approx(mat.get_shader_parameter("moon_dir")) and sun.is_equal_approx(mat.get_shader_parameter("sun_dir")),"no jump at midnight")
 var stable:=true
 for quarter_hour in range(96):
  var light:=sample(quarter_hour*.25)
  var sun_dir: Vector3=mat.get_shader_parameter("sun_dir")
  var moon_dir: Vector3=mat.get_shader_parameter("moon_dir")
  stable=stable and light.is_finite() and sun_dir.is_normalized() and moon_dir.is_normalized()
 check(stable,"finite day cycle and unit sky directions")
 sample(22.)
 var small: float=mat.get_shader_parameter("moon_radius")
 var story=farm.moon_story
 farm.paused=true
 farm.progress_data[story.SAVE_KEY]["stage"]=story.Stage.REPLY
 sample(22.)
 check(is_equal_approx(mat.get_shader_parameter("moon_radius"),small),"unread reply does not reveal the story")
 check(story.read_reply(farm),"read first reply while clock is paused")
 sample(22.)
 check(float(mat.get_shader_parameter("moon_radius"))>small*2.,"story moon grows without advancing time")
 farm.progress_data[story.SAVE_KEY]["stage"]=story.Stage.EPILOGUE
 sample(22.)
 check(is_equal_approx(mat.get_shader_parameter("moon_radius"),small),"epilogue restores ordinary moon")
 env.background_mode=Environment.BG_CLEAR_COLOR
 farm.paused=false
 sample(12.,true,4.)
 check(env.background_mode==Environment.BG_CLEAR_COLOR,"weather cannot override desktop transparency")
 print("VALLEY_SKY checks=",checks," failures=",failed)
 world.free()
 quit(0 if failed==0 else 1)
