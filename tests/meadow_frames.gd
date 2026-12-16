extends SceneTree

# 启动桌面农场.cmd --rendering-driver vulkan --script res://tests/meadow_frames.gd -- --test --save-dir=<new empty directory>
# Run alone; leave the window visible and do not move or click during sampling.
# Day-one farm, default third-person spawn → F1 yaw sweep ±38° → F3 field.
# Native frame_post_draw wall intervals; 90 warm-up + 240 samples per view.
# Median totals include all render passes. TIME_PROCESS and engine FPS are
# coarse monitors, not a CPU/GPU split. 120 is a test cap, not unlimited.
# Optional --frame-preview saves HUD-free PNGs AFTER all three timed sections.
# The additional F6 valley capture reports a single frame, not a timing sample.
var game: Node3D
var farm: Node
var failed:=false
const WARMUP:=90
const SAMPLES:=240
const SIZE:=Vector2i(1440,900)

func _initialize() -> void:
 print("FRAME_PID ",OS.get_process_id())
 create_timer(120.).timeout.connect(func():quit(90))
 call_deferred("run")

func quantile(a: Array,q: float) -> float:
 return a[ceili(a.size()*q)-1]

func sample(label: String,moving: bool) -> void:
 var frames: Array=[]
 var calls: Array=[]
 var primitives: Array=[]
 var proc: Array=[]
 var last:=0
 var mode: int=root.mode
 for i in range(-WARMUP,SAMPLES):
  if moving:
   game._camera_yaw=sin(float(i)*TAU/SAMPLES)*38.
   game._update_camera()
  await RenderingServer.frame_post_draw
  var now:=Time.get_ticks_usec()
  if i>=0:
   frames.append((now-last)*.001)
   calls.append(Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME))
   primitives.append(Performance.get_monitor(Performance.RENDER_TOTAL_PRIMITIVES_IN_FRAME))
   proc.append(Performance.get_monitor(Performance.TIME_PROCESS)*1000.)
   if root.mode!=mode or root.size!=SIZE or Engine.max_fps!=120:failed=true
  last=now
 for a in [frames,calls,primitives,proc]:a.sort()
 print("FRAME ",label," n=",SAMPLES," ms=",quantile(frames,.5),"/",quantile(frames,.95),"/",quantile(frames,.99),
  " calls50=",quantile(calls,.5)," prim50=",quantile(primitives,.5)," process50=",quantile(proc,.5),
  " hz=",Engine.max_fps," mode=",mode," fps=",Engine.get_frames_per_second(),
  " over16.67=",SAMPLES-frames.bsearch(1000./60.,false))
 print("FRAME_VIEW ",label," target=",game._camera_target," pitch=",game._camera_pitch," size=",game._camera_size,
  " visible=",root.get_visible_rect().size," texture=",root.get_texture().get_size(),
  " day=",farm.day," minute=",farm.minute," weather=",farm.weather," taa=",root.use_taa," scale=",root.scaling_3d_scale)
 if mode!=Window.MODE_WINDOWED or farm.quality!=1 or farm.day!=1 or farm.weather!="sun" or calls[0]<=0:
  failed=true
 if DisplayServer.window_get_vsync_mode()!=DisplayServer.VSYNC_DISABLED or not root.use_taa or root.scaling_3d_scale!=1.:
  failed=true

func capture(label: String) -> void:
 for i in WARMUP:
  farm.minute=620.
  await RenderingServer.frame_post_draw
 var image:=root.get_texture().get_image()
 if image.is_empty() or image.save_png(farm.save_dir.path_join(label+".png"))!=OK:
  push_error("Could not capture "+label)
  failed=true
 print("FRAME_CAPTURE ",label," camera=",game.world.camera.global_position," output=",image.get_size(),
  " draws=",Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME),
  " prim=",Performance.get_monitor(Performance.RENDER_TOTAL_PRIMITIVES_IN_FRAME))

func run() -> void:
 farm=root.get_node("Farm")
 var args:=OS.get_cmdline_user_args()
 if (DisplayServer.get_name()=="headless" or not farm.test_mode or not args.has("--save-dir="+farm.save_dir)
  or not farm.save_dir.is_absolute_path() or not DirAccess.dir_exists_absolute(farm.save_dir)
  or not DirAccess.get_files_at(farm.save_dir).is_empty() or not DirAccess.get_directories_at(farm.save_dir).is_empty()):
  push_error("Native display, --test and absolute empty --save-dir required")
  quit(2)
  return
 seed(529075)
 root.mode=Window.MODE_WINDOWED
 root.size=SIZE
 farm.frame_limit=120
 farm.muted=true
 DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_DISABLED)
 change_scene_to_file("res://scenes/main.tscn")
 await scene_changed
 game=current_scene
 while not game._world_ready:await process_frame
 print("FRAME_HW ",OS.get_processor_name()," / ",RenderingServer.get_video_adapter_name()," size=",root.size," quality=",farm.quality," vsync=",DisplayServer.window_get_vsync_mode())
 await sample("lane",false)
 game.set_view(0)
 await sample("orbit",true)
 game.set_view(2)
 await sample("garden",false)
 if not failed and args.has("--frame-preview"):
  game.hud.hide()
  game.set_view(0)
  await capture("overview")
  game.set_view(2)
  await capture("garden")
  game.set_view(0)
  game.toggle_field_mode()
  game._update_camera()
  await capture("lane")
  game.set_view(4)
  await capture("valley")
 print("FRAME_DONE ",not failed)
 quit(int(failed))
