extends "res://tests/first_person_water.gd"
## Real production first-person input and water, with an OFF/ON/OFF optical
## diagnostic rendered without advancing either the game or renderer clock.
## The on image is unmodified. Other frames explicitly suppress the contact only.
const DT := 1./60.
var baseline := false
var shots := false
var information := {}
var weather_key := "sun"

func draw_png(name_tag: String) -> void:
 if not shots:return
 RenderingServer.force_draw(true,0.)
 RenderingServer.force_draw(true,0.)
 var im:=root.get_texture().get_image()
 check(im!=null and im.get_size()==Vector2i(1920,1080),"actual 1920x1080 viewport "+name_tag)
 if im!=null:check(im.save_png(farm.save_dir.path_join(name_tag+".png"))==OK,"save "+name_tag)

func frames(n:int)->void:
 for i in n:await process_frame

func projected(p:Vector3)->Array:
 var xy:=camera.unproject_position(p)
 return [xy.x,xy.y]

func xyz(v:Vector3)->Array:return [v.x,v.y,v.z]

func candidate_material(kind:String)->ShaderMaterial:
 return game.world.lake_water_material if kind=="lake" else game.world.water_material

func record_contact(kind:String,ph:String)->void:
 if not shots:return
 rod.update_framing()
 await frames(3)
 var at:Vector3=rod.cast_wake.global_position
 var r:float=rod.cast_wake.surface_radius
 var e:=.2
 var px:=Vector2(at.x,at.z)
 var g:=Vector2(rod._water_height(kind,px+Vector2(e,0.))-rod._water_height(kind,px-Vector2(e,0.)),rod._water_height(kind,px+Vector2(0.,e))-rod._water_height(kind,px-Vector2(0.,e)))/(2.*e)
 var k:=kind+"_"+ph
 var meta:Dictionary={"kind":kind,"phase":ph,"age":float(rod.cast_wake.age),"radius":r,"centre":projected(at),"bobber":projected(rod.bobber.global_position),"rod_tip":projected(field.avatar.rod_tip.global_position),"world":xyz(at),"cam":xyz(camera.global_position),"fov":camera.fov,"frame":Engine.get_process_frames(),"weather":weather_key,"minute":farm.minute,"wet_samples":[]}
 for offset in [Vector2(-1,-1),Vector2(1,-1),Vector2(1,1),Vector2(-1,1)]:
  var delta:Vector2=offset*maxf(.5,r)
  meta.wet_samples.append(projected(at+Vector3(delta.x,g.dot(delta),delta.y)))
 meta.square_half=maxf(.5,r)
 # No simulation advance, no material/lighting change except the documented
 # single variable. Negative control (off B) detects jitter/history artifacts.
 var old:bool=rod.cast_wake.visible
 var mat:ShaderMaterial=candidate_material(kind)
 var old_param:Variant=null
 if baseline:rod.cast_wake.hide()
 else:
  old_param=mat.get_shader_parameter("fishing_contact")
  check(old_param is Vector4 and old_param.w>0.,"actual surface receipt "+kind)
  mat.set_shader_parameter("fishing_contact",Vector4.ZERO)
 draw_png(k+"_off")
 if baseline:rod.cast_wake.visible=old
 else:mat.set_shader_parameter("fishing_contact",old_param)
 draw_png(k+"_on")
 if baseline:rod.cast_wake.hide()
 else:mat.set_shader_parameter("fishing_contact",Vector4.ZERO)
 draw_png(k+"_off_again")
 if baseline:rod.cast_wake.visible=old
 else:mat.set_shader_parameter("fishing_contact",old_param)
 information[k]=meta

func settled(kind:String,tag:String)->void:
 if not shots:return
 rod.update_framing()
 await frames(3)
 draw_png(kind+"_"+tag)

func cast_test(kind:String)->void:
 check(rod.stage==rod.Stage.PREP and rod.first_person,"actual first-person prep "+kind)
 if rod.stage!=rod.Stage.PREP:return
 rod.rng.seed=339113
 rod.select_method("float")
 key(KEY_E);rod.cast_power=rod.target_power();key(KEY_E,false)
 check(rod.stage==rod.Stage.CAST,"real E cast "+kind)
 if rod.stage!=rod.Stage.CAST:return
 for i in 55:rod._step_line(DT)
 check(rod.stage==rod.Stage.CAST and not rod.cast_wake.visible,"airborne "+kind)
 await settled(kind,"airborne")
 for i in 12:
  if rod.stage!=rod.Stage.CAST:break
  rod._step_line(DT)
 check(rod.stage==rod.Stage.WAIT and rod.cast_wake.visible,"first contact "+kind)
 if not rod.cast_wake.visible:return
 for i in 17:rod._step_line(DT)
 var state:int=rod.rng.state
 var centre:Vector3=rod.cast_wake.global_position
 var radius:float=rod.cast_wake.surface_radius
 for i in 36:
  var edge:=Vector2(centre.x,centre.z)+Vector2.from_angle(TAU*float(i)/36.)*radius
  check(rod._shore(kind,edge)<0.,kind+" never reaches dry land "+str(i))
 print("K24_CONTACT ",kind," centre=",centre," radius=",radius," seedstate=",state)
 await record_contact(kind,"crest")
 for i in 68:rod._step_line(DT)
 check(rod.stage==rod.Stage.WAIT and not rod.cast_wake.visible and rod.rng.state==state,"settled without extra fish draws "+kind)
 if not baseline:
  var readback:Variant=candidate_material(kind).get_shader_parameter("fishing_contact")
  check(readback is Vector4 and readback.w==0.,"no residual active material "+kind)
 await settled(kind,"settled")
 if kind=="creek":
  for i in 1200:
   if rod.stage!=rod.Stage.WAIT:break
   rod._step_line(DT)
  check(rod.stage==rod.Stage.BITE,"real seeded bite without a forced wait")
  if rod.stage==rod.Stage.BITE:
   for i in 7:rod._step_line(DT)
   await settled(kind,"bite")
 key(KEY_ESCAPE)
 check(rod.stage==rod.Stage.IDLE,"leave without fish result "+kind)

func run()->void:
 farm=root.get_node("Farm")
 var args:=Array(OS.get_cmdline_user_args())
 if not farm.test_mode or not farm.save_dir.is_absolute_path() or not args.has("--save-dir="+farm.save_dir) or not DirAccess.get_files_at(farm.save_dir).is_empty() or not DirAccess.get_directories_at(farm.save_dir).is_empty():
  push_error("Supply empty isolated --save-dir and --test");quit(2);return
 baseline=args.has("--optics-k23")
 shots=args.has("--optics-shots") and DisplayServer.get_name()!="headless"
 if args.has("--overcast"):weather_key="rain"
 if shots:root.mode=Window.MODE_WINDOWED;root.size=Vector2i(1920,1080)
 print("K24_OPTICS_PID ",OS.get_process_id()," driver=",RenderingServer.get_current_rendering_method()," baseline=",baseline)
 preload("res://tests/established_farm.gd").prepare(farm)
 farm.minute=625.;farm.weather=weather_key;farm.weather_mode=weather_key;farm.muted=true
 if not farm.save_game():quit(3);return
 game=load("res://scenes/main.tscn").instantiate();root.add_child(game);current_scene=game
 while not game._world_ready:await process_frame
 game.set_process(false);game.set_process_input(false)
 await frames(4)
 if weather_key=="rain":
  # The scene startup can reload its save; set weather after construction and
  # run the real lighting, wind and wetness callbacks before freezing the camera.
  farm.weather="rain";farm.weather_mode="rain"
  for i in 72:
   game.world.tick(.1);game.weather_fx.tick(.1)
  var wind:float=game.world.water_material.get_shader_parameter("wind_strength")
  var cover:float=game.world._cloud_cover
  var wet:float=game.weather_fx.wetness
  check(is_equal_approx(wind,1.4) and cover>.95 and wet>.4 and game.weather_fx.rain.emitting,"native rain, cloud cover and wetness really applied")
  print("K24_WEATHER verified wind=",wind," cloud=",cover," wet=",wet," emitter=",game.weather_fx.rain.emitting)
 game.hud._fit_layout();game.hud._process(7.)
 field=game.field_control;harbor=game.world.lake_harbor;camera=game.world.camera;rod=game.fishing
 rod.simple_mode=false # This regression exercises the optional precision controls.
 for shore in [rod.spots[0],rod.spots.filter(func(p):return p.kind=="pond")[0]]:
  stand(shore.stand)
  if not field.first_person.active:game.hud.field_toggle.item_selected.emit(game.PlayView.FIRST)
  aim(shore.water);key(KEY_E)
  await cast_test(shore.kind)
  if rod.stage!=rod.Stage.IDLE:rod.stop()
 stand(harbor.board_point())
 if not field.first_person.active:game.hud.field_toggle.item_selected.emit(game.PlayView.FIRST)
 aim(harbor.boat.global_position+Vector3.UP*.23);key(KEY_E)
 if harbor.field==field:
  for i in 93:field.step(Vector2(0,1),DT)
  for i in 68:field.step(Vector2.ZERO,DT)
  check(field._interactable.get("kind")=="boat_fish","row and stop before boat fishing")
  key(KEY_E);await cast_test("lake")
  if rod.stage!=rod.Stage.IDLE:rod.stop()
  harbor.disembark(true)
 else:check(false,"board the lake boat by E")
 if shots:
  var f:=FileAccess.open(farm.save_dir.path_join("frames.json"),FileAccess.WRITE)
  f.store_string(JSON.stringify(information,"\t"));f.close()
 game.queue_free();await frames(3)
 print("K24_OPTICS ",checks-failures,"/",checks," PID ",OS.get_process_id())
 quit(int(failures>0))