extends "res://tests/j18_view_lock.gd"
## New, native first-person verification: current shipping main scene and HUD.
## -- --test --save-dir=<existing empty D: sandbox> --j20-wind-shots
## The native test writes calm, six successive wind samples and a calm repeat.
## No screenshot, FPS or P95 is inferred from a headless run.
const Plan=preload("res://scripts/j19_homestead_plan.gd")
const WindShader=preload("res://shaders/j20_garden_wind.gdshader")
var slot:=""
var court:Node3D
var book:RefCounted

func _probe_batches()->void:
 var radius:=0.
 var counts:=0
 var anchored:=0
 var flexible:=0
 var rigid:=0
 for obj:MeshInstance3D in court.find_children("*","MeshInstance3D",true,false):
  if obj.name!=&"BreezeFlowers":
   if obj.material_override is StandardMaterial3D:rigid+=1
   continue
  counts+=1
  var paint:=obj.material_override as ShaderMaterial
  check(obj.mesh.get_surface_count()==1 and paint!=null and paint.shader==WindShader,"one live flower batch per bed")
  var arrays:=obj.mesh.surface_get_arrays(0)
  var v:PackedVector3Array=arrays[Mesh.ARRAY_VERTEX]
  var h:PackedVector2Array=arrays[Mesh.ARRAY_TEX_UV]
  var xz:PackedVector2Array=arrays[Mesh.ARRAY_TEX_UV2]
  for i in v.size():
   var y:=v[i].y-h[i].x
   if absf(y)<.002:anchored+=1
   if y>.24:flexible+=1
   radius=maxf(radius,Vector2(v[i].x,v[i].z).distance_to(xz[i]))
 check(counts==2 and rigid>0,"both planted beds share batched geometry, garden masonry stays rigid")
 check(anchored>30 and flexible>30 and radius<.45,"actual rooted stems and elevated tips; no anchor from neighbouring plant")
 var scenic:=0
 var preserved:=0
 for batch:MultiMeshInstance3D in court.find_children("*","MultiMeshInstance3D",true,false):
  if batch.material_override is ShaderMaterial and batch.material_override.shader==WindShader:
   scenic+=1
   var mm:=batch.multimesh
   if mm.use_custom_data and is_instance_valid(mm.mesh) and mm.instance_count>0:preserved+=1
 check(scenic>0 and preserved==scenic,"ornamental beds retain imported instanced meshes with real per-piece roots")
 var woodland:=game.world.find_child("WoodlandGrass",true,false) as MultiMeshInstance3D
 if check(is_instance_valid(woodland),"woodland border present"):
  var shape:=woodland.multimesh.mesh
  var data:=shape.surface_get_arrays(0)
  var weights:PackedVector2Array=data[Mesh.ARRAY_TEX_UV]
  var root_count:=0;var tip_count:=0;var fixed:=true
  for uv:Vector2 in weights:
   if uv.x>.999:root_count+=1;fixed=fixed and uv.y<=.001
   if uv.x<.001:tip_count+=1;fixed=fixed and uv.y>=.999
  check(root_count>=8 and tip_count>=8 and fixed,"each native blade foot is pinned and its own tip free under wind and contact")

func _shot(label:String)->Image:
 for i in 5:await RenderingServer.frame_post_draw
 var image:=root.get_texture().get_image()
 if OS.get_cmdline_user_args().has("--j20-wind-shots"):
  check(image.save_png(slot.path_join(label+".png"))==OK,"save native frame "+label)
 return image

func _signal(a:Image,b:Image,region:Rect2i)->float:
 var roi:=region.intersection(Rect2i(Vector2i.ZERO,a.get_size()))
 var distance:=0.;var count:=0
 for y in range(roi.position.y,roi.end.y,2):
  for x in range(roi.position.x,roi.end.x,2):
   var d:=a.get_pixel(x,y)-b.get_pixel(x,y)
   distance+=absf(d.r)+absf(d.g)+absf(d.b);count+=1
 return distance/maxi(1,count)

func _native()->void:
 choose(game.PlayView.FIRST);await settle()
 var p:Vector2=Plan.flower_slots(2)
 var at:=Plan.CENTER+Vector2(.05,-.38)
 stand(Vector3(at.x,0.,at.y));aim(Vector3(p.x,game.world.height_at(p.x,p.y)+.48,p.y))
 first("native standing eye owns the view")
 check(game.hud.root.is_visible_in_tree(),"normal HUD remains visible")
 var scene_pose:=camera.global_transform
 var point:=camera.unproject_position(Vector3(p.x,game.world.height_at(p.x,p.y)+.42,p.y))
 var view_size:=Vector2(camera.get_viewport().get_visible_rect().size)
 var native_size:=Vector2(root.get_texture().get_size())
 point*=native_size/view_size
 var half:=Vector2(native_size.y*.27,native_size.y*.24)
 var roi:=Rect2i(Vector2i(point-half),Vector2i(half*2.))
 check(roi.has_point(Vector2i(native_size*.5)) or Rect2i(Vector2i.ZERO,Vector2i(native_size)).encloses(roi),"plant ROI overlaps the normal first-person screen")
 # Freeze simulation/lighting/HUD for an A-B-A. Only the production
 # global uniform changes; no cameras, geometry or textures are substituted.
 farm.paused=true
 game.process_mode=Node.PROCESS_MODE_DISABLED
 var flow:Vector4=game.world._published_breeze
 var off:=Vector4(flow.x,flow.y,0.,0.)
 RenderingServer.global_shader_parameter_set(&"valley_flow",off)
 var a:=await _shot("j20-garden-wind-off")
 var hold:=await _shot("j20-garden-wind-hold")
 var peak:=0.
 for i in 6:
  var drift:=Vector2(flow.x,flow.y)+Vector2(-.92,.36)*(.8*i*2.35)
  RenderingServer.global_shader_parameter_set(&"valley_flow",Vector4(drift.x,drift.y,-.92,.36))
  var b:=await _shot("j20-garden-wind-%02d"%i)
  peak=maxf(peak,_signal(a,b,roi))
 RenderingServer.global_shader_parameter_set(&"valley_flow",off)
 var restored:=await _shot("j20-garden-wind-restored")
 var noise:=maxf(_signal(a,hold,roi),_signal(a,restored,roi))
 print("J20_WIND_VIEW eye=",scene_pose," native=",native_size," roi=",roi," motion=",peak," hold/restore=",noise,
  " calls=",RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME))
 check(camera.global_transform.is_equal_approx(scene_pose) and peak>maxf(.0025,noise*1.75+.001),"repeatable change local to actual flower framing, above temporal variation")
 RenderingServer.global_shader_parameter_set(&"valley_flow",flow)

func run()->void:
 farm=root.get_node("Farm");slot=farm.save_dir
 if not farm.test_mode or not slot.is_absolute_path() or slot==OS.get_user_data_dir() or not OS.get_cmdline_user_args().has("--save-dir="+slot) or not DirAccess.dir_exists_absolute(slot) or not DirAccess.get_files_at(slot).is_empty() or not DirAccess.get_directories_at(slot).is_empty():
  quit(2);return
 preload("res://tests/established_farm.gd").prepare(farm)
 farm.muted=true;farm.coins=2500;farm.seeds=100;farm.minute=720.;farm.weather="sun"
 book=farm.yard.courtyard
 check(book.upgrade()=="" and book.sow(2,"poppy")=="" and book.sow(3,"daisy")=="","real courtyard upgrade/sow in disposable slot")
 farm.active_seconds+=180.;book.tick()
 check(book.phase(2)==3 and book.phase(3)==3,"two varieties actually in bloom")
 var original:Dictionary=book.state().duplicate(true)
 change_scene_to_file("res://scenes/main.tscn");await scene_changed;game=current_scene
 while not game._world_ready:await process_frame
 field=game.field_control;walk=field.first_person;camera=game.world.camera
 court=game.world.find_child("FlowerCourt",true,false)
 if check(is_instance_valid(court),"shipping garden found"):
  _probe_batches()
  if DisplayServer.get_name()!="headless":await _native()
  check(original==book.state(),"wind sampling cannot alter species, phase, tiers or displays")
 print("J20_WIND ",n-fail,"/",n)
 game.queue_free();await process_frame;await process_frame;quit(int(fail>0))
