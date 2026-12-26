extends SceneTree
## Native, uncapped A/B. Same harness/inputs for both revisions; do not call headless FPS a result.
## Launch ONLY in an authorized background desktop and a tagged D: QA profile.
const Layout=preload("res://scripts/ranch_layout.gd")
const SIZE:=Vector2i(1440,900)
const WARMUP:=120
const SAMPLES:=360
const STAMP:=760.
var farm:Node
var game:Node3D
var field:Node3D
var cam:Camera3D
var results:Array[Dictionary]=[]
var bad:Array[String]=[]
var profile_dir:=""
var source:=""
var has_capture_counters:=false

func _initialize()->void:
 create_timer(360.).timeout.connect(func():quit(90))
 call_deferred("run")

static func norm_path(path:String)->String:return path.replace("\\","/").simplify_path().to_lower()
static func qa_root()->String:
 var home:=OS.get_environment("DESKTOP_FARM_QA_RUN").replace("\\","/").simplify_path()
 if not norm_path(home).begins_with("d:/") or not FileAccess.file_exists(home.path_join("qa-owner.txt")):return ""
 if norm_path(OS.get_user_data_dir())!=norm_path(home.path_join("AppData/Roaming/DesktopFarm")) or norm_path(OS.get_cache_dir())!=norm_path(home.path_join("AppData/Local")) or norm_path(OS.get_temp_dir())!=norm_path(home.path_join("Temp")):return ""
 return home

func fail(msg:String)->void:
 if msg not in bad:bad.append(msg);push_error("J20_PROFILE "+msg)

func synthetic_field()->void:
 # Same developed synthetic world on both revisions. Never ingest or edit the official save.
 seed(209105)
 preload("res://tests/established_farm.gd").prepare(farm)
 for key in farm.construction.ORDER:farm.construction.data().levels[key]=farm.construction.max_level(key)
 while farm.plots.size()<Layout.MAX_PLOTS:
  var empty:Dictionary={"crop":"","progress":0.,"watered":false}
  farm.cultivation.upgrade(empty,farm.plots.size());farm.plots.append(empty)
 for i:int in farm.plots.size():
  var crop:String=["wheat","carrot","cabbage","tomato","corn","strawberry"][i%6]
  var bed:Dictionary=farm.plots[i]
  bed["crop"]=crop;farm.cultivation.upgrade(bed,i);farm.cultivation.plant(bed,i,0,"quality" if i/6%2==0 else "giant")
  bed["progress"]=[.35,.58,.80][i%3];bed["watered"]=true;bed["moisture"]=100.
 farm._upgrade_garden() # Includes the legacy care-mask keys for the 24 added beds.
 for i:int in 6:
  farm.fields.state().upgrades[str(i)]={"level":5,"specialty":"quality" if i%2==0 else "giant"}
  farm.gates[Layout.field_gate(i)]=true
 farm.coins=15000;farm.quality=1;farm.muted=true;farm.weather="sun";farm.weather_mode="sun";farm.minute=STAMP

func set_eye(at:Vector2,degrees:float,tilt:float)->void:
 field.position=Vector3(at.x,field.floor_height(at),at.y)
 field.velocity=Vector2.ZERO;field.airborne=false;field.avatar.reset_feet()
 field.step(Vector2.ZERO,.001)
 game._camera_yaw=degrees;field.first_person.pitch=tilt;game._update_camera()
 # Release OS pointer; only change benchmark camera through this deterministic fixture.
 field.first_person.release_pointer()

static func quant(sorted:PackedFloat64Array,q:float)->float:
 return sorted[clampi(ceili(sorted.size()*q)-1,0,sorted.size()-1)]

func run()->void:
 farm=root.get_node("Farm")
 var home:=qa_root();var args:=OS.get_cmdline_user_args()
 if home.is_empty() or not farm.test_mode or not args.has("--save-dir="+farm.save_dir) or norm_path(farm.save_dir)!=norm_path(home.path_join("save")):
  push_error("J20 benchmark requires isolated D: data/cache/temp and --test --save-dir");quit(2);return
 if DisplayServer.get_name()=="headless" or FileAccess.file_exists(farm.save_dir.path_join("farm.json")):
  push_error("J20 benchmark requires native renderer and a fresh synthetic slot");quit(2);return
 for arg in args:
  if arg.begins_with("--bench-revision="):source=arg.trim_prefix("--bench-revision=")
 if source.is_empty():push_error("provide --bench-revision=<identified checkout>");quit(2);return
 profile_dir=home.path_join("reports")
 if not DirAccess.dir_exists_absolute(profile_dir):quit(2);return
 root.mode=Window.MODE_WINDOWED;root.size=SIZE
 synthetic_field();farm.frame_limit=0;Engine.max_fps=0
 DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_DISABLED)
 change_scene_to_file("res://scenes/main.tscn");await scene_changed;game=current_scene
 while not game._world_ready:await process_frame
 field=game.field_control;cam=game.world.camera
 game.hud.field_toggle.item_selected.emit(game.PlayView.FIRST)
 await process_frame;field.first_person.release_pointer()
 root.size=SIZE;game._apply_quality()
 DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_DISABLED)
 RenderingServer.viewport_set_measure_render_time(root.get_viewport_rid(),true)
 for p in game.weather_fx.pond_reflection.get_property_list():
  if p.name=="captures":has_capture_counters=true;break
 # In the first two cases the wet/dry garden road & field are seen from real standing eye
 # heights. The third is a positive control: wet pond/mirrored objects must remain visible.
 await sample("garden_sun",Vector2(2.8,4.4),0.,11.,false)
 await sample("fields_rain",Vector2(8.,-.50),-90.,9.,true)
 await sample("pond_rain",Vector2(-8.4,4.05),90.,12.,true)
 var report={"source":source,"settings":{"synthetic_seed":209105,"plots":farm.plots.size(),"actors":game.residents.get_child_count(),"warmup":WARMUP,"frames":SAMPLES,"vsync":DisplayServer.window_get_vsync_mode(),"max_fps":Engine.max_fps,"quality":farm.quality,"size":str(root.size),"scale":root.scaling_3d_scale,"taa":root.use_taa,"msaa3d":int(root.msaa_3d),"backend":RenderingServer.get_current_rendering_driver_name(),"renderer":RenderingServer.get_current_rendering_method(),"gpu":RenderingServer.get_video_adapter_name(),"cpu":OS.get_processor_name(),"engine":Engine.get_version_info().string,"pid":OS.get_process_id()},"views":results,"errors":bad}
 var f:=FileAccess.open(profile_dir.path_join("j20-frame-profile.json"),FileAccess.WRITE)
 if not f:fail("could not write report")
 else:f.store_string(JSON.stringify(report,"  ")+"\n");f.close()
 print("J20_FRAME_DONE ",JSON.stringify(report));quit(int(not bad.is_empty()))

func sample(label:String,at:Vector2,degrees:float,tilt:float,wet:bool)->void:
 farm.weather="rain" if wet else "sun";farm.weather_mode=farm.weather;farm.minute=STAMP
 # Set stable weather before rendering, but keep the real rain/water/animal simulation active.
 game.weather_fx.wetness=1. if wet else 0.;game.world._cloud_cover=1. if wet else 0.
 set_eye(at,degrees,tilt)
 var fx:Node=game.weather_fx
 var wall:=PackedFloat64Array();var draws:=PackedFloat64Array();var objects:=PackedFloat64Array();var triangles:=PackedFloat64Array()
 var cpu:=PackedFloat64Array();var gpu:=PackedFloat64Array()
 var visible_draws:=PackedFloat64Array();var visible_objects:=PackedFloat64Array()
 var stats:RID=root.get_viewport_rid();var now:=0;var last:=0;var span:=0.;var mirrors:=Vector2i.ZERO
 for i in range(-WARMUP,SAMPLES):
  farm.minute=STAMP
  await RenderingServer.frame_post_draw
  now=Time.get_ticks_usec()
  if i==-1 and has_capture_counters:mirrors=Vector2i(fx.pond_reflection.captures,fx.reflection.captures)
  if i>=0:
   var interval:float=(now-last)*.001;span+=interval;wall.append(interval)
   draws.append(RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME))
   objects.append(Performance.get_monitor(Performance.RENDER_TOTAL_OBJECTS_IN_FRAME))
   triangles.append(Performance.get_monitor(Performance.RENDER_TOTAL_PRIMITIVES_IN_FRAME))
   visible_draws.append(RenderingServer.viewport_get_render_info(stats,RenderingServer.VIEWPORT_RENDER_INFO_TYPE_VISIBLE,RenderingServer.VIEWPORT_RENDER_INFO_DRAW_CALLS_IN_FRAME))
   visible_objects.append(RenderingServer.viewport_get_render_info(stats,RenderingServer.VIEWPORT_RENDER_INFO_TYPE_VISIBLE,RenderingServer.VIEWPORT_RENDER_INFO_OBJECTS_IN_FRAME))
   cpu.append(RenderingServer.viewport_get_measured_render_time_cpu(stats));gpu.append(RenderingServer.viewport_get_measured_render_time_gpu(stats))
  last=now
 wall.sort();draws.sort();objects.sort();triangles.sort();cpu.sort();gpu.sort();visible_draws.sort();visible_objects.sort()
 var slow_sum:=0.;var slow_count:=maxi(1,ceili(SAMPLES*.01))
 for i in slow_count:slow_sum+=wall[SAMPLES-1-i]
 if (root.size!=SIZE or root.mode!=Window.MODE_WINDOWED or not root.use_taa or root.scaling_3d_scale!=1. or farm.quality!=1 or Engine.max_fps!=0 or DisplayServer.window_get_vsync_mode()!=DisplayServer.VSYNC_DISABLED or not field.first_person.active or cam!=root.get_camera_3d() or quant(visible_draws,.5)<=0. or quant(visible_objects,.5)<=0. or span<=0. or slow_sum<=0.):fail("invalid, capped or non-native sample: "+label)
 var row:Dictionary={"view":label,"weather":farm.weather,"clock":STAMP,"eye":str(cam.global_position),"direction":str(-cam.global_basis.z),"fov":cam.fov,"avg_fps":1000.*SAMPLES/maxf(.001,span),"slowest_1pct_fps":1000.*slow_count/maxf(.001,slow_sum),"frame_p50_ms":quant(wall,.5),"frame_p95_ms":quant(wall,.95),"frame_p99_ms":quant(wall,.99),"draw_calls_all_p50":quant(draws,.5),"draw_calls_all_p95":quant(draws,.95),"objects_all_p50":quant(objects,.5),"triangles_all_p50":quant(triangles,.5),"main_visible_draw_calls_p50":quant(visible_draws,.5),"main_visible_objects_p50":quant(visible_objects,.5),"main_render_cpu_p50_ms":quant(cpu,.5) if quant(cpu,.5)>0. else null,"main_render_gpu_p50_ms":quant(gpu,.5) if quant(gpu,.5)>0. else null}
 if has_capture_counters:row["mirror_updates"]={"pond":fx.pond_reflection.captures-mirrors.x,"puddles":fx.reflection.captures-mirrors.y}
 results.append(row)
 print("J20_FRAME_VIEW ",JSON.stringify(row))
