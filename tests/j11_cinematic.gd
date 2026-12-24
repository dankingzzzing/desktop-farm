extends SceneTree
## Run with --test --intro-test --save-dir=<NEW disposable directory>.
## No save file or input synthesis outside the explicitly isolated fixture.
var checks:=0
var fails:=0
var game:Node3D
func check(ok:bool,reason:String)->void:
 checks+=1
 if not ok:fails+=1;print("FAIL ",reason)
func _initialize()->void:call_deferred("_run")
func _run()->void:
 var path:="";var args:=OS.get_cmdline_user_args()
 for a in args:
  if a.begins_with("--save-dir="):path=a.trim_prefix("--save-dir=")
 if path=="" or path==OS.get_user_data_dir() or not "--test" in args or not "--intro-test" in args:quit(8);return
 var profile=root.get_node("Farm")
 if not FileAccess.file_exists(path.path_join("farm.json")):profile.save_game()
 var scene=load("res://scenes/main.tscn")
 game=scene.instantiate();root.add_child(game)
 var cap:=Time.get_ticks_msec()+60000
 while not game._world_ready and Time.get_ticks_msec()<cap:await process_frame
 if not is_instance_valid(game.intro):print("FAIL no intro");quit(3);return
 var intro=game.intro;var film=intro.film;var farm=root.get_node("Farm")
 var ledger:=FileAccess.get_file_as_bytes(path.path_join("farm.json"))
 var restored_taa:bool=intro._saved_taa
 var restored_msaa:int=intro._saved_msaa
 var film_override:bool=intro._film_aa
 if film_override:check(root.use_taa and root.msaa_3d==Viewport.MSAA_DISABLED,"isolated cinematic temporal AA")
 var budget:int=farm.coins;var clock:int=farm.minute
 check(ledger.size()>100,"nonempty saved fixture exists")
 var shoot:=DisplayServer.get_name()!="headless"
 var dir:=OS.get_environment("FARM_QA_IMAGE_DIR")
 check(farm.paused,"farm simulation paused")
 check(film.cam.current and game.world.visible and game.residents.visible,"real world visible under current Camera3D")
 check(film.axles.size()==4,"four physical tyre pivots")
 print("CIN_ANIMAL cow head=",film.head_index," hooves=",film.graze_hooves," house=",film.home," door=",film.door," walkStart=",film.walk_start," field=",film.field_at)
 var frames:=[1.,5.8,6.8,8.8,9.6,10.80,11.3,11.8,12.3,12.9,14.2,16.30,17.16,17.77,18.9,21.6,22.]
 var muzzle:Array[float]=[]
 var accumulated:=0.
 intro.set_process(false)
 for time:float in frames:
  while accumulated<time-.00001:
   var dt:=minf(.03333333,time-accumulated);accumulated+=dt
   intro._process(dt)
  check(film.cam.global_position.is_finite(),"finite camera")
  check(film.cam.near>=.0649 and film.cam.far<=190. and film.cam.far>film.cam.near,"shot lens depth range")
  check(intro._dawn_fade.modulate.a<.001,"optical fade cleared after .72s")
  check(film.cam.global_position.y>film.world.height_at(film.cam.position.x,film.cam.position.z)+.06,"lens clears terrain")
  if time>=13. and time<18.:check(film.rolling_distance>0. and absf(film.axles[0].rotation.x)>0.001,"truck positive travel and axle rotation")
  if is_equal_approx(time,5.8):check(intro.enter_button.modulate.a<.02 and intro.sound_button.modulate.a<.02,"cinema chrome recedes without input")
  if time>=10.75 and time<13.:
   var head:Vector3=film.bone_at(film.head_index)
   muzzle.append(film.muzzle_at().y-film.graze_base.y)
   check(film.grazer.visible and film.graze_clip!=&"" and film.cam.is_position_in_frustum(head),"native grazing cow head framed")
   for idx in film.graze_hooves:
    var hoof:Vector3=film.bone_at(idx)
    check(absf(hoof.y-film.world.height_at(hoof.x,hoof.z))<.13,"grazing hoof contacts actual terrain")
  if is_equal_approx(time,21.6):
   check(intro.start_button.visible and intro.start_button.modulate.a>.99,"actual start button visible before recording ends")
  if shoot and dir!="":
   for j in 3:await process_frame
   await RenderingServer.frame_post_draw
   var im:=root.get_texture().get_image()
   check(im.save_webp(dir.path_join("opening-%04d.webp"%roundi(time*100)),false,.92)==OK,"native capture")
  print("CIN_AT ",time," camera=",film.cam.position," target=",-film.cam.basis.z," truck=",film.truck.position," feet=",film.passenger.position," wheel=",film.rolling_distance)
 intro._process(.001)
 check(intro.menu_ready and intro.start_button.visible,"22-second start menu")
 check(not FileAccess.file_exists(path.path_join("arrival-j9-seen")),"first visit not marked before entry")
 check(farm.coins==budget and int(farm.minute)==clock,"clock and economy paused throughout")
 check(film.demo_plot.moisture>12. and film.demo_dose.pressures[0]>0.,"isolated working water supply")
 print("GRAZE_WITNESS muzzle_y=",muzzle," hooves=",film.graze_hooves.size()," clip=",film.graze_clip)
 check(film.graze_hooves.size()==4 and muzzle.size()>=5 and float(muzzle.max())-float(muzzle.min())>.05,"source grazing clip moves head at least 5 cm on four planted feet")
 var expected_eye:Vector3=film.cam.position
 intro.start_button.pressed.emit()
 var handoff_deadline:=Time.get_ticks_msec()+2000
 while is_instance_valid(intro) and intro.active and Time.get_ticks_msec()<handoff_deadline:await process_frame
 check(not is_instance_valid(intro) or not intro.active,"visible start button actually hands off to gameplay")
 check(game.field_control.first_person.active,"first person entered")
 check(game.world.camera.position.distance_to(expected_eye)<.1,"cinematic camera matches real gameplay eye")
 check(FileAccess.file_exists(path.path_join("arrival-j9-seen")),"local presentation marker")
 check(FileAccess.get_file_as_bytes(path.path_join("farm.json"))==ledger,"farm save byte unchanged")
 check(not farm.paused and not is_instance_valid(game.get_node_or_null("ArrivalFilmStage")),"cleanup and state restoration")
 if film_override:check(root.use_taa==restored_taa and root.msaa_3d==restored_msaa,"cinematic-only AA restored after entry")
 game.queue_free();await process_frame;await process_frame
 game=scene.instantiate();root.add_child(game)
 while not game._world_ready:await process_frame
 check(not is_instance_valid(game.intro),"second launch direct gameplay")
 game.play_prologue()
 await process_frame
 var esc:=InputEventKey.new();esc.keycode=KEY_ESCAPE;esc.pressed=true
 game.intro._input(esc);check(game.intro.menu_ready,"replay Esc skip")
 game.intro.finish();await process_frame
 check(not game.field_control.first_person.active,"manual replay restores original camera mode")
 print("J11_CINEMATIC ",checks-fails,"/",checks," PID=",OS.get_process_id())
 game.queue_free();await process_frame;await process_frame;quit(1 if fails else 0)
