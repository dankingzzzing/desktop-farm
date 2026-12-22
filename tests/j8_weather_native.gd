extends SceneTree
## Run only against an empty, explicitly isolated save. This fixture renders the
## production main scene. Paired "no drops" controls hide only rain streaks.
var f:Node
var game:Node
var w:Node
var fx:Node3D
var cam:Camera3D
var folder:String
var failures:=0
var checks:=0
var improved:=false
var diagnostic:=false
var gpu:=false
var slices:Dictionary={}
const POSES:=[
 ["street",Vector3(7.6,2.0,24.6),Vector3(7.4,1.7,12.0),40.],
 ["lake",Vector3(-14.3,4.9,-45.7),Vector3(-14.5,3.9,-36.0),-55.],
 ["east",Vector3(29.5,4.2,7.0),Vector3(40.0,3.7,10.),55.],
 ["west",Vector3(-38.,5.3,-6.5),Vector3(-49.,5.,-13.5),-35.],
 ["high",Vector3(12.,31.,32.),Vector3(-6.,.5,-17.),0.]]
func _initialize()->void:
 print("J8_WEATHER_PID ",OS.get_process_id())
 create_timer(240.).timeout.connect(func():quit(90))
 call_deferred("run")
func check(ok:bool,msg:String)->void:
 checks+=1
 if not ok:
  failures+=1
  print("FAIL ",msg)
func settle(n:int)->void:
 for i in n:await process_frame
func run()->void:
 f=root.get_node("Farm")
 var flags:=Array(OS.get_cmdline_user_args())
 folder=f.save_dir
 if not f.test_mode or not folder.is_absolute_path() or folder==OS.get_user_data_dir() or not flags.has("--save-dir="+folder) or not DirAccess.get_files_at(folder).is_empty():quit(2);return
 improved=flags.has("--j8-weather-upgraded")
 diagnostic=flags.has("--wx-diagnostic")
 gpu=DisplayServer.get_name()!="headless"
 root.size=Vector2i(1120,700)
 f.muted=true;f.minute=760.;f.weather="rain";f.weather_mode="rain"
 change_scene_to_file("res://scenes/main.tscn");await scene_changed
 game=current_scene
 for i in 3000:
  if game._world_ready:break
  await process_frame
 if not game._world_ready:quit(4);return
 w=game.world;fx=game.weather_fx
 game.set_process(false);game.hud.root.hide()
 cam=Camera3D.new();cam.cull_mask=w.camera.cull_mask;cam.near=.08;cam.far=170.;cam.fov=70.;game.add_child(cam);cam.make_current()
 RenderingServer.viewport_set_measure_render_time(root.get_viewport_rid(),true)
 f.weather="rain";f.weather_mode="rain";f.paused=false
 for i in 125:fx.tick(.1)
 check(fx.wetness>.75,"wet surface builds with persistent rain")
 if flags.has("--wx-surfaces"):
  await surfaces()
  print("J8_WEATHER_SURFACES ",checks-failures,"/",checks)
  game.queue_free();await settle(3);quit(int(failures>0));return
 if diagnostic:
  var n=POSES[2].duplicate()
  await capture_pose(n)
  for pr in fx.rain_field._processes:pr.collision_mode=ParticleProcessMaterial.COLLISION_DISABLED
  n[0]="east-no-heightfield"
  await capture_pose(n)
  for em in fx.rain_field.layers:em.local_coords=true
  n[0]="east-local"
  await capture_pose(n)
 else:
  for row:Array in POSES:await capture_pose(row)
  if improved:
   var wet_materials:Array=fx.roof_drips.workshop_runoff.coatings
   check(wet_materials.size()>=2,"dedicated forge and hall roof materials")
   if wet_materials.size():
    check(wet_materials[0].material.roughness<float(wet_materials[0].dry)*.72,"rain reduces roughness on real roof mesh")
   for role in ["j8_forge","j8_lapidary"]:
    var hits:int=0
    for edge in fx.roof_drips.edges:
     if edge.role==role and is_instance_valid(edge.anchor) and edge.local_a.distance_to(edge.local_b)>1.:hits+=1
    check(hits>=1,"live eave drains "+role)
   check(fx._outer_puddles.size()==3,"new road pools")
   w.camera.make_current()
   game.toggle_desktop()
   for j in 30:fx.tick(.0333);await process_frame
   check(w._miniature and w.camera.projection==Camera3D.PROJECTION_ORTHOGONAL and fx._miniature==1,"F8 uses live island camera")
   check(not fx._outer_puddles[0].visible,"F8 doesn't show wilderness puddles")
   if gpu:
    var mini:=await shot();check(mini.save_webp(folder.path_join("rain-desktop.webp"),false,.93)==OK,"F8 native screenshot")
   game.toggle_desktop()
   cam.make_current();fx.tick(.05)
   check(fx._miniature==0 and fx._outer_puddles[0].visible,"full world restored")
   # Secondary storm reads real cloud transitions; baseline L/C/R images retain
   # the exact baseline lighting. Neither of these touch the user's actual save.
   for j in 90:w._update_lighting(12.66,1.,true,.1)
   if gpu:
    for idx in [0,2]:
     var p:Array=POSES[idx]
     cam.look_at_from_position(p[1],p[2]);f.rain_direction=float(p[3])
     for j in 110:fx.tick(.016667);await process_frame
     var img:=await shot()
     check(img.save_webp(folder.path_join("storm-"+str(p[0])+".webp"),false,.94)==OK,"live storm photo")
   var frozen:float=fx.wetness;f.paused=true;fx.tick(3.)
   check(is_equal_approx(frozen,fx.wetness) and fx.rain.speed_scale==0.,"paused weather")
   f.paused=false
 var saved:float=fx.wetness
 f.weather="sun";f.weather_mode="sun"
 fx.tick(1.);check(fx.wetness<saved and fx.wetness>saved-.08,"gradual drying")
 for i in 70:fx.tick(1.)
 check(fx.wetness<.001,"dries fully")
 if improved and fx.roof_drips.workshop_runoff.coatings.size():
  var original=fx.roof_drips.workshop_runoff.coatings[0];check(is_equal_approx(original.material.roughness,original.dry),"roof dries to original material")
 var report=FileAccess.open(folder.path_join("weather-metrics.json"),FileAccess.WRITE)
 report.store_string(JSON.stringify(slices,"  "));report.close()
 print("J8_WEATHER ",checks-failures,"/",checks," gpu=",gpu," upgraded=",improved)
 game.queue_free();await settle(3);quit(int(failures>0))
func surfaces()->void:
 var origin:=Vector2i.ZERO
 var patch:Dictionary={}
 for z in range(14,37):
  for x in range(-14,22):
   var here:=Vector2i(x,z)
   var draft:Dictionary={}
   for j in 3:
    for i in 3:draft[here+Vector2i(i,j)]=["stone","bluestone","cobble"][i]
   if draft.keys().all(func(c:Vector2i):return not f.yard.cells.has(c) and String(f.yard.road_error(c)).is_empty()):
    origin=here;patch=draft;break
  if patch.size():break
 check(patch.size()==9,"found legal customer paving site")
 if not patch.size():return
 f.coins=300
 var receipt:Dictionary=f.yard.pave(patch)
 check(not receipt.has("error") and f.yard.cells.size()>=9,"bought genuine nine-tile paving for isolated test")
 if receipt.has("error"):return
 await settle(4)
 var money:int=f.coins
 var paving:Vector2=preload("res://scripts/farm_yard.gd").center(origin+Vector2i.ONE)
 var p:Vector3=w.ground_position(paving)
 var hall:Node3D=w.lapidary_workshop
 var place:Vector3=hall.to_global(Vector3(0,2.95,-.9))
 var places={"pavers":[p+Vector3(.54,1.28,2.31),p],"roof":[place+Vector3(5.65,2.3,4.15),place]}
 for label in ["dry","wet"]:
  f.weather="sun" if label=="dry" else "rain"
  f.weather_mode=f.weather
  for step in 65:fx.tick(1.)
  # Same sunlight/camera for material evaluation. Do not let a passing drop
  # account for a material difference.
  for streak in fx.rain_layers():streak.hide()
  fx.roof_drips.drops.hide();fx.splashes.hide()
  for key in places:
   var pair:Array=places[key]
   cam.look_at_from_position(pair[0],pair[1])
   await settle(15)
   if gpu:
    var img:=await shot()
    check(img.save_webp(folder.path_join(str(key)+"-"+label+".webp"),false,.94)==OK,"native material "+str(key)+label)
  check(is_equal_approx(fx.wetness,0. if label=="dry" else 1.) and f.coins==money,"weather preserves actual bought roads and balance "+label)
  for streak in fx.rain_layers():streak.show()
  fx.roof_drips.drops.show();fx.splashes.show()
 check(f.save_game() and f.load_game(false) and f.coins==money,"rain plus genuine paving reload keeps transaction")
 for c in patch:check(f.yard.cells.get(c,"")==patch[c],"paving persisted "+str(c))

func pair_energy(a:Image,b:Image)->Array:
 var mean:Array=[0.,0.,0.];var count:Array=[0,0,0]
 for y in range(int(a.get_height()*.13),int(a.get_height()*.87),2):
  for x in range(int(a.get_width()*.035),int(a.get_width()*.965),2):
   var k:=clampi(floori(x*3./a.get_width()),0,2)
   var v:=absf(a.get_pixel(x,y).get_luminance()-b.get_pixel(x,y).get_luminance())
   mean[k]+=v;count[k]+=1
 for k in 3:mean[k]/=maxi(1,count[k])
 return mean
func shot()->Image:
 await RenderingServer.frame_post_draw
 return root.get_texture().get_image()
func capture_pose(row:Array)->void:
 f.rain_direction=float(row[3])
 cam.look_at_from_position(row[1],row[2])
 var near:GPUParticles3D=fx.rain
 var renderers:Array[GeometryInstance3D]=[near]
 if fx.has_method("rain_layers"):
  renderers.clear()
  for n:GeometryInstance3D in fx.rain_layers():renderers.append(n)
 for i in (110 if gpu else 3):
  fx.tick(.01667)
  await process_frame
 var value:Dictionary={"eye":str(cam.global_position),"emitter":str(near.global_position),"height_field":str(fx.impact_field.global_position),"layers":renderers.size()}
 if improved:
  check(renderers.size()>=3,"near/middle/far "+row[0])
  var q:Vector3=fx.impact_field.global_position-cam.global_position
  check(Vector2(q.x,q.z).length()<float(fx.impact_field.size.x)*.52,"impact field covers actual camera "+row[0])
 if gpu:
  var ms:Array=[]
  for i in 15:
   ms.append(RenderingServer.viewport_get_measured_render_time_gpu(root.get_viewport_rid()))
   await process_frame
  ms.sort();value["gpu_ms"]=ms[7]
  var on:=await shot()
  check(not on.is_empty(),"real frame "+row[0])
  if not on.is_empty():check(on.save_webp(folder.path_join("rain-"+row[0]+".webp"),false,.91)==OK,"store image")
  for r in renderers:r.hide()
  await settle(12)
  var off:=await shot();await settle(1);var off2:=await shot()
  value["rain_delta_LCR"]=pair_energy(on,off)
  value["noise_LCR"]=pair_energy(off,off2)
  if improved and not diagnostic:
   for j in 3:check(value["rain_delta_LCR"][j]>value["noise_LCR"][j]+.000014,"visible drops in third %s:%d"%[row[0],j])
  for r in renderers:r.show()
 slices[row[0]]=value
 print("J8_WEATHER_POSE ",row[0]," ",value)
