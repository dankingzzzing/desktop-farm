extends "res://tests/field_shore_walk.gd"
## Real swimming camera + isolated material controls. No physics or shader asset
## is edited by this fixture; optional historical ShaderMaterials live in memory.
const SHOT_SIZE := Vector2i(1360,900)
const T_LATE := 611.30
const WIND_CALM := 1.0
const WIND_RAIN := 1.4
const CONTROL_FROM := "lake-before.gdshader"
const CONTROL_PHASE := "lake-phase-only.gdshader"
const OLD_TERM := "t*(.31+wind_strength*.22)"
const STABLE_TERM := "t*.53"
var lake_mesh: MeshInstance3D
var live_material: ShaderMaterial
var frozen_lens: Transform3D

func _initialize()->void:
 print("R13_LENS_PID ",OS.get_process_id())
 create_timer(165.).timeout.connect(func():quit(90))
 call_deferred("run")

func _verify_model()->void:
 var old_step:=angle_difference(-T_LATE*(.31+WIND_CALM*.22),-T_LATE*(.31+WIND_RAIN*.22))
 var stable_step:=angle_difference(-T_LATE*.53,-T_LATE*.53)
 var normal_step:=angle_difference(-T_LATE*.53,-(T_LATE+1./60.)*.53)
 check(absf(old_step)>2.4 and absf(old_step)<PI,"large old phase shift at chosen late time")
 check(is_zero_approx(stable_step) and absf(normal_step)>.008 and absf(normal_step)<.010,"fixed-rate model crosses weather continuously and keeps moving")
 print("R13_LENS_PHASE t=",T_LATE," rad old=",old_step," fixed=",stable_step," normal_frame=",normal_step)

func _anchor(from:Vector2,dest:Vector2,mode:int,pitch:float)->bool:
 stand(from)
 face(from.direction_to(dest))
 if not drive(dest,60.) or water.mode!=mode:return false
 walker.first_person.pitch=pitch
 walker.first_person.sync_camera()
 return camera.is_current() and camera.global_position.y>water.state_at(flat()).get("surface",INF)+.23

func _material(source:String)->ShaderMaterial:
 var code:Shader=Shader.new()
 code.code=source
 var m:=ShaderMaterial.new()
 m.shader=code
 return m

func _uniforms(target:ShaderMaterial)->void:
 if target==live_material:return
 for entry:Dictionary in target.shader.get_shader_uniform_list():
  var label:String=entry.get("name","")
  if not label.is_empty():
   var v:Variant=live_material.get_shader_parameter(label)
   if v!=null:target.set_shader_parameter(label,v)

func _weather(at_time:float,raining:bool)->bool:
 f.weather="rain" if raining else "sun"
 f.weather_mode=f.weather
 game.world._clock=at_time
 game.world.tick(0.)
 # This comparison isolates the water response, not stochastic rain streaks
 # passing over the optical window on different render frames.
 if is_instance_valid(game.world.rain):game.world.rain.emitting=false;game.world.rain.speed_scale=0.
 var strength:=WIND_RAIN if raining else WIND_CALM
 return absf(float(live_material.get_shader_parameter("breeze_time"))-at_time)<.001 and is_equal_approx(float(live_material.get_shader_parameter("wind_strength")),strength)

func _frame(name:String,m:ShaderMaterial,at_time:float,raining:bool)->Image:
 check(_weather(at_time,raining),"native material receives exact fixture clock/wind: "+name)
 _uniforms(m)
 lake_mesh.material_override=m
 for i in 4:await process_frame
 await RenderingServer.frame_post_draw
 var im:=root.get_texture().get_image()
 if im==null or im.is_empty() or im.get_width()<1000 or im.get_height()<620:
  check(false,"valid native waterfront pixels: "+name)
  return null
 check(im.save_jpg(folder.path_join("r13-"+name+".jpg"),.94)==OK,"native waterfront pixels: "+name)
 return im

# Aggregate only a centered water-dominant crop. Brightness is indirect:
# the exact control pair (same rainy uniforms, one shader expression changed)
# isolates effect, not metre-scale water displacement or physical wave speed.
func _compare(a:Image,b:Image)->Vector2:
 if a==null or b==null or a.get_size()!=b.get_size():return Vector2(-1.,-1.)
 var total:=0.
 var hits:=0
 var count:=0
 for y in range(int(a.get_height()*.49),int(a.get_height()*.73),4):
  for x in range(int(a.get_width()*.28),int(a.get_width()*.72),4):
   var diff:=absf(a.get_pixel(x,y).get_luminance()-b.get_pixel(x,y).get_luminance())
   total+=diff
   if diff>.018:hits+=1
   count+=1
 return Vector2(total/float(maxi(1,count)),float(hits)/float(maxi(1,count)))

## A simple display-space micro-contrast sample, not an angular power spectrum.
func _grain(im:Image,y_min:float,y_max:float)->float:
 if im==null:return -1.
 var count:=0
 var mean:=0.
 for y in range(int(im.get_height()*y_min),int(im.get_height()*y_max),2):
  for x in range(int(im.get_width()*.28),int(im.get_width()*.71),3):
   var c:=im.get_pixel(x,y).get_luminance()
   var sides:=im.get_pixel(x-2,y).get_luminance()+im.get_pixel(x+2,y).get_luminance()+im.get_pixel(x,y-2).get_luminance()+im.get_pixel(x,y+2).get_luminance()
   mean+=absf(c-sides*.25)
   count+=1
 return mean/float(maxi(1,count))

func _controls(path:String)->Array[ShaderMaterial]:
 var out:Array[ShaderMaterial]=[]
 if not path.is_absolute_path():return out
 var old:=FileAccess.get_file_as_string(path.path_join(CONTROL_FROM)).replace("\r\n","\n").strip_edges()
 var one:=FileAccess.get_file_as_string(path.path_join(CONTROL_PHASE)).replace("\r\n","\n").strip_edges()
 if old.count(OLD_TERM)!=1 or old.replace(OLD_TERM,STABLE_TERM)!=one:return out
 out.append(_material(old))
 out.append(_material(one))
 return out

func run()->void:
 f=root.get_node("Farm")
 folder=f.save_dir
 var flags:=Array(OS.get_cmdline_user_args())
 if not f.test_mode or not folder.is_absolute_path() or folder==OS.get_user_data_dir() or not flags.has("--save-dir="+folder) or not DirAccess.dir_exists_absolute(folder) or not DirAccess.get_files_at(folder).is_empty() or not DirAccess.get_directories_at(folder).is_empty():
  quit(2);return
 capture=flags.has("--r13-shots")
 if capture and DisplayServer.get_name()=="headless":quit(3);return
 var controls:=""
 for flag:String in flags:
  if flag.begins_with("--r13-controls="):controls=flag.trim_prefix("--r13-controls=")
 root.mode=Window.MODE_WINDOWED
 root.size=SHOT_SIZE if capture else Vector2i(900,620)
 f.weather="sun";f.weather_mode="sun";f.minute=690.
 change_scene_to_file("res://scenes/main.tscn")
 await scene_changed
 game=current_scene
 # A missing locally licensed model should exit instead of waiting indefinitely.
 var frames:=0
 while not game._world_ready and frames<2500:
  frames+=1
  await process_frame
 if not game._world_ready:quit(4);return
 game.set_process(false)
 walker=game.field_control
 camera=game.world.camera
 water=walker.shore
 lake_mesh=game.world.get_node_or_null("WildsLake") as MeshInstance3D
 live_material=game.world.lake_water_material
 check(is_instance_valid(lake_mesh) and lake_mesh.material_override==live_material,"production WildsLake and material")
 if not is_instance_valid(lake_mesh) or not is_instance_valid(live_material):quit(4);return
 _verify_model()
 var creek_material:ShaderMaterial=game.world.water_material
 check(creek_material!=live_material,"keep creek/pond separate from the lake material")
 if not walker.active:game.toggle_field_mode()
 key(KEY_C)
 check(walker.first_person.active and _anchor(B_DRY,B_FLOAT,water.SWIM,6.5),"real dry-to-float controller reaches low-angle water, 6.5 degrees")
 frozen_lens=camera.global_transform
 print("R13_LENS_VIEW afloat camera=",camera.global_position," lake_y=",water.state_at(flat()).get("surface",INF)," fov=",camera.fov)
 check(_weather(T_LATE,false) and _weather(T_LATE,true),"same absolute time at both real weather uniform values")
 if capture:
  # UI is frozen with the clock; render only the real 3D scene in this proof.
  game.hud.root.hide()
  var phase_rain:Image
  if not controls.is_empty():
   var historical:=_controls(controls)
   check(historical.size()==2,"historical control inputs differ by only one phase expression")
   if historical.size()!=2:quit(5);return
   var old_sun:=await _frame("old-sun",historical[0],T_LATE,false)
   var one_sun:=await _frame("phase-sun",historical[1],T_LATE,false)
   var old_rain:=await _frame("old-rain",historical[0],T_LATE,true)
   phase_rain=await _frame("phase-rain",historical[1],T_LATE,true)
   var same_sun:=_compare(old_sun,one_sun)
   var shifted_rain:=_compare(old_rain,phase_rain)
   check(same_sun.x>=0. and same_sun.x<.012 and shifted_rain.x>maxf(.001,same_sun.x*1.7+.00025),"native sunny negative control and same-wind rain phase isolates changed visible patterns")
   print("R13_LENS_CONTROL same_sun_mean/fraction=",same_sun," shifted_rain_mean/fraction=",shifted_rain)
  var prod_sun:=await _frame("final-sun",live_material,T_LATE,false)
  var prod_rain:=await _frame("final-rain",live_material,T_LATE,true)
  if phase_rain!=null:
   print("R13_LENS_DETAIL near phase/final=",_grain(phase_rain,.54,.70),"/",_grain(prod_rain,.54,.70)," far phase/final=",_grain(phase_rain,.422,.454),"/",_grain(prod_rain,.422,.454))
  var motion_a:=await _frame("final-rain-next-a",live_material,T_LATE+.28,true)
  var motion_b:=await _frame("final-rain-next-b",live_material,T_LATE+.56,true)
  var switch:=_compare(prod_sun,prod_rain)
  var motion0:=_compare(prod_rain,motion_a)
  var motion1:=_compare(motion_a,motion_b)
  check(switch.x>.001 and motion0.x>.001 and motion1.x>.001,"water still visibly responds and moves in successive native frames")
  print("R13_LENS_NATIVE switch_mean/fraction=",switch," motion0=",motion0," motion1=",motion1)
  check(camera.global_transform.is_equal_approx(frozen_lens),"all phase frames use identical real camera transform")
  check(_anchor(B_DRY,B_WADE,water.WADE,14.),"same lake visual is reachable from original route without swim cheat")
  await _frame("lake-wade",live_material,T_LATE+.56,false)
  check(_anchor(C_DRY,C_WADE,water.WADE,26.),"production creek wet entry still physically walkable")
  face(flat().direction_to(Vector2(-17.72,-6.3)))
  walker.first_person.pitch=21.
  walker.first_person.sync_camera()
  await _frame("creek-wade",live_material,T_LATE+.56,false)
 else:
  check(camera.global_transform.is_equal_approx(frozen_lens),"real weather change does not move camera")
 check(lake_mesh.material_override==live_material and game.world.water_material==creek_material,"end restores actual lake and leaves creek material untouched")
 print("R13_LENS_RESULT ",checks-failures,"/",checks)
 game.queue_free()
 await process_frame
 await process_frame
 quit(int(failures>0))
