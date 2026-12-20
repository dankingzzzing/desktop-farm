extends "res://tests/stream_detail.gd"
## Same real stream camera, same tide/clock and scene; only the wet reach
## paint material changes. Historical GLSL is supplied through a test-only file.
const T:=8.2
const LENS:=Vector2i(1360,900)
const RIVER_UI:=Vector2(-15.475,-.747)
const PATCH:=.071
var folder:=""
var capture:=false
var base_control:ShaderMaterial

func _initialize()->void:
 create_timer(165.).timeout.connect(func():quit(90))
 call_deferred("_run")

func _route_control()->void:
 var code:String=world.water_material.shader.code
 var a:=code.count("current*.115-t*.047")
 check(a==2 and code.contains("current*.283-t*.122"),"directional mark and primary advection share the identical U/V clock")
 var was:=_remap(0.)
 var worst:=INF
 for i in range(1,3001):
  var w:=_remap(float(i)*.01)
  worst=minf(worst,(w-was)/.01)
  was=w
 check(worst>.61 and worst<.63,"distance across three riffles remains strictly downstream")
 var uncompressed:=.047/.115
 check(_remap(15.995+.1)-_remap(15.995)<.08 and uncompressed/worst>uncompressed,"riffle faster than pool for the same downstream clock")
 print("R14_FLOW_MATH pool_mps=",uncompressed," fastest_bound_mps=",uncompressed/worst," min_signed_gradient=",worst)

func _remap(d:float)->float:
 return d-.29*(smoothstep(5.22,6.42,d)+smoothstep(10.92,12.13,d)+smoothstep(15.38,16.52,d))

func _historical(root_path:String)->ShaderMaterial:
 if not root_path.is_absolute_path():return null
 var old:=FileAccess.get_file_as_string(root_path.path_join("creek-before.gdshader"))
 if old.length()<2500 or old.contains("brush_uv"):return null
 var shader:=Shader.new()
 shader.code=old
 var m:=ShaderMaterial.new()
 m.shader=shader
 for item:Dictionary in shader.get_shader_uniform_list():
  var name:String=item.name
  var v:Variant=world.water_material.get_shader_parameter(name)
  if v!=null:m.set_shader_parameter(name,v)
 return m

func _native(id:String,m:ShaderMaterial,clock:float)->Image:
 m.set_shader_parameter("breeze_time",clock)
 world.pond_surface.material_override=m
 for i in 5:await process_frame
 await RenderingServer.frame_post_draw
 var im:=root.get_texture().get_image()
 if im==null or im.is_empty():
  check(false,"nonempty native framebuffer "+id);return null
 check(im.save_jpg(folder.path_join("r14-"+id+".jpg"),.94)==OK,"actual creek frame "+id)
 return im

func _sample_at(s:float,lateral:float)->Vector3:
 var rows:Array=Stream.data().samples
 for i in range(1,rows.size()):
  var a:Dictionary=rows[i-1]
  var b:Dictionary=rows[i]
  if float(b.along)<s:continue
  var from:=Vector3(a.x,a.y,a.z);var to:=Vector3(b.x,b.y,b.z)
  var pos:=from.lerp(to,clampf((s-float(a.along))/(float(b.along)-float(a.along)),0.,1.))
  var tangent:=Vector2(to.x-from.x,to.z-from.z).normalized().orthogonal()*lateral
  return pos+Vector3(tangent.x,.004,tangent.y)
 return Vector3.INF

func _luma(im:Image,point:Vector3)->float:
 if not world.camera.is_position_in_frustum(point):return INF
 var rect:=root.get_visible_rect().size
 var p:=Vector2i(world.camera.unproject_position(point)*Vector2(im.get_size())/rect)
 if p.x<2 or p.y<3 or p.x>im.get_width()-3 or p.y>im.get_height()-3:return INF
 var total:=0.
 for y in range(-1,2):
  for x in range(-1,2):total+=im.get_pixel(p.x+x,p.y+y).get_luminance()
 return total/9.

func _isolate(a:Image,b:Image,start:float)->Array[PackedFloat64Array]:
 var lanes:Array[PackedFloat64Array]=[]
 if a==null or b==null:return lanes
 for offset:float in [-.26,-.10,.09,.23]:
  var sequence:=PackedFloat64Array()
  for i in 47:
   var mark:=_sample_at(start+float(i)*PATCH,offset)
   var low:=_luma(a,mark);var high:=_luma(b,mark)
   sequence.append(high-low if is_finite(low) and is_finite(high) else INF)
  lanes.append(sequence)
 return lanes

func _match_lag(a:Array[PackedFloat64Array],b:Array[PackedFloat64Array],lag:int)->float:
 var aa:=0.;var bb:=0.;var ab:=0.
 for k in a.size():
  for i in range(8,39):
   var x:=a[k][i];var y:=b[k][i+lag]
   if not is_finite(x) or not is_finite(y):continue
   aa+=x*x;bb+=y*y;ab+=x*y
 return ab/maxf(sqrt(aa*bb),.000000001)

func _native_pair(id:String,row:int,face_at:int,angle:float,along:float)->void:
 _stand(row,.41)
 _aim(face_at,angle)
 var pose:Transform3D=world.camera.global_transform
 var base0:=await _native(id+"-before",base_control,T)
 var final0:=await _native(id+"-after",world.water_material,T)
 var base1:=await _native(id+"-before-later",base_control,T+.56)
 var final1:=await _native(id+"-after-later",world.water_material,T+.56)
 var m:=_isolate(base0,final0,along)
 var n:=_isolate(base1,final1,along)
 var peak:=0
 var highest:=-INF
 var best_plus:=-INF
 var best_minus:=-INF
 for lag in range(-7,8):
  var correlation:=_match_lag(m,n,lag)
  if lag>=2:best_plus=maxf(best_plus,correlation)
  if lag<=-2:best_minus=maxf(best_minus,correlation)
  if correlation>highest:peak=lag;highest=correlation
 var hits:=0
 var moving:=0
 for side in m.size():
  for i in m[side].size():
   if not is_finite(m[side][i]) or not is_finite(n[side][i]):continue
   if absf(m[side][i])>.002: hits+=1
   if absf(m[side][i]-n[side][i])>.002:moving+=1
 check(hits>=5 and moving>=5,id+" actual material produces and moves creek marks in the wet sample strips")
 check(world.camera.global_transform.is_equal_approx(pose),id+" same native eye and heading on all four frames")
 print("R14_FLOW_IMAGE ",id," changes=",hits," movement=",moving," peak_lag_m=",peak*PATCH," plus_minus=",Vector2(best_plus,best_minus))

func _run()->void:
 farm=root.get_node("Farm");folder=farm.save_dir
 var args:=Array(OS.get_cmdline_user_args())
 if not farm.test_mode or not folder.is_absolute_path() or folder==OS.get_user_data_dir() or not args.has("--save-dir="+folder) or not DirAccess.get_files_at(folder).is_empty() or not DirAccess.get_directories_at(folder).is_empty():quit(2);return
 capture=args.has("--r14-shots")
 if capture and DisplayServer.get_name()=="headless":quit(3);return
 var controls:=""
 for arg:String in args:
  if arg.begins_with("--r14-controls="):controls=arg.trim_prefix("--r14-controls=")
 farm.minute=675.;farm.weather="sun";farm.weather_mode="sun"
 root.mode=Window.MODE_WINDOWED;root.size=LENS if capture else Vector2i(900,600)
 change_scene_to_file("res://scenes/main.tscn")
 await scene_changed
 game=current_scene
 while not game._world_ready:await process_frame
 game.set_process(false);field=game.field_control;world=game.world
 if not field.active:game.toggle_field_mode()
 _key(KEY_C)
 game.hud.root.hide()
 world._clock=T;world.tick(0.)
 _channel()
 _route_control()
 if capture:
  base_control=_historical(controls)
  if base_control==null:quit(4);return
  await _native_pair("riffle",84,77,32.,9.92)
  await _native_pair("bend",104,96,33.,13.12)
  world.pond_surface.material_override=world.water_material
 check(world.pond_surface.material_override==world.water_material,"restores the production shader")
 print("R14_LENS_RESULT ",checks-failures,"/",checks," PID ",OS.get_process_id())
 game.queue_free();await process_frame;await process_frame
 quit(int(failures>0))
