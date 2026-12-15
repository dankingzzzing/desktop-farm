extends SceneTree

# Godot --headless --audio-driver Dummy --script res://tests/meadow_footfalls.gd -- --test --save-dir=<empty>
const Layout:=preload("res://scripts/ranch_layout.gd")
const DT:=1./60.
var farm: Node
var game: Node3D
var field: Node3D
var sounds: RefCounted
var capture:=AudioEffectCapture.new()
var passed:=0
var total:=0

func _initialize() -> void:
 print("FOOTFALL_PID ",OS.get_process_id())
 call_deferred("run")

func check(ok: bool,label: String) -> void:
 total+=1
 passed+=int(ok)
 print("STEP_CHECK ",ok," ",label)

func quiet() -> bool:
 return not sounds.voices[0].has_stream_playback() and not sounds.voices[1].has_stream_playback()

func stand(p: Vector2) -> void:
 field.position=Vector3(p.x,field.floor_height(p),p.y)
 field.velocity=Vector2.ZERO
 field.avatar.phase=0.
 field.avatar.reset_feet()
 field.step(Vector2.ZERO,DT)
 game.music._process(DT)
 sounds.stop()

func walk(axis: Vector2,count: int,sprint: bool=false) -> Array:
 var contacts: Array=[]
 for i in count:
  field.step(axis,DT,sprint)
  game.music._process(DT)
  if not quiet():
   var foot:=int(field.avatar.phase>=.5)
   var voice: AudioStreamPlayer=sounds.voices[foot]
   if voice.has_stream_playback():contacts.append(foot)
   else:contacts.append(-1)
   sounds.stop()
 return contacts

func wet_patch() -> Vector2:
 # Use the actual wetness map. The spawn lane has a post and its first
 # foot may land just outside the water, depending on the last heading.
 for i in 22:
  var at:=Vector2(-.5,6.07+i*.11)
  if game.weather_fx.is_puddle(game.world.ground_position(at)):return at
 return Vector2.INF

func samples_ok() -> bool:
 var hashes: Dictionary={}
 for key in sounds.samples:
  if key=="wet":continue
  for wav: AudioStreamWAV in sounds.samples[key]:
   var bytes:=wav.data
   if bytes.decode_s16(0)!=0 or bytes.decode_s16(bytes.size()-2)!=0:return false
   var peak:=0
   for i in range(0,bytes.size(),2):peak=maxi(peak,absi(bytes.decode_s16(i)))
   if peak<1800 or peak>=32767:return false
   hashes[hash(bytes)]=true
 return hashes.size()==10

func measure() -> float:
 for i in 32:
  if capture.get_frames_available()>=.21*AudioServer.get_mix_rate():break
  await create_timer(.025).timeout
 var count:=capture.get_frames_available()
 if count==0:return -1.
 var peak:=0.
 for frame in capture.get_buffer(count):peak=maxf(peak,maxf(absf(frame.x),absf(frame.y)))
 print("STEP_PCM ",count," peak=",peak)
 return peak

func run() -> void:
 farm=root.get_node("Farm")
 if (not farm.test_mode or not Array(OS.get_cmdline_user_args()).any(func(s):return s.begins_with("--save-dir="))
  or not DirAccess.get_files_at(farm.save_dir).is_empty()):
  push_error("Use --test with a fresh --save-dir.")
  quit(2)
  return
 create_timer(100.).timeout.connect(func():quit(90))
 farm.new_farm()
 farm.muted=false
 farm.weather="sun"
 farm.weather_mode="sun"
 change_scene_to_file("res://scenes/main.tscn")
 await scene_changed
 game=current_scene
 while not game._world_ready:await process_frame
 field=game.field_control
 sounds=game.music.footfalls
 # Freeze automatic movement while exercising its real step and mixer in order.
 game.set_process(false)
 game.music.set_process(false)
 var bus:=AudioServer.bus_count
 AudioServer.add_bus()
 AudioServer.set_bus_name(bus,"FootfallCheck")
 capture.buffer_length=1.
 AudioServer.add_bus_effect(bus,capture)
 for voice in sounds.voices:voice.bus="FootfallCheck"
 var world: Node3D=game.world
 var spawn: Vector2=field.SPAWN
 stand(spawn)
 check(quiet() and samples_ok(),"two seamless, distinct, bounded clips per dry material")
 check(sounds.surface(game,field.position)=="dirt","farm entrance lane")
 check(sounds.surface(game,world.ground_position(Vector2(-14.,11.)))=="grass","meadow")
 check(sounds.surface(game,Vector3(Layout.POND_CENTRE.x,0,8.3))=="timber","pond fishing planks")
 check(sounds.surface(game,world.lake_harbor.board_point())=="timber","lake pier")
 check(sounds.surface(game,world.ground_position(Vector2(20.,4.98)))=="dirt","expanded plots")
 check(sounds.surface(game,world.ground_position(Vector2(17.04,-5.)))=="dirt","outpost route")
 check(sounds.surface(game,world.ground_position(Vector2(-2.28,-10.)))=="dirt","forest trail")
 var lane:=Vector2(3.2,.9)
 stand(lane)
 var steps:=walk(Vector2.LEFT,60)
 print("CONTACTS ",steps)
 check(steps==[1,0,1,0,1],"alternating planted feet on a one-second walk")
 stand(lane)
 var fast:=walk(Vector2.LEFT,60,true)
 print("FAST ",fast)
 check(fast.size()>steps.size() and -1 not in fast,"sprinting tracks gait")
 stand(spawn)
 walk(Vector2.RIGHT,42)
 var stuck: Vector3=field.position
 check(walk(Vector2.RIGHT,26).is_empty() and field.position==stuck,"pressing into a closed fence is silent")
 check(walk(Vector2.ZERO,26).is_empty(),"idle and braking are silent when blocked")
 stand(spawn)
 field.first_person.toggle()
 check(field.first_person.active and not field.avatar.visible,"C hidden avatar")
 await process_frame
 await process_frame
 capture.clear_buffer()
 for i in 26:
  field.step(Vector2(0,1),DT)
  game.music._process(DT)
  if not quiet():break
 check(not quiet(),"voice starts on first-person contact")
 var peak:=await measure()
 check(peak>.0001 and peak<.12,"first-person steps reach isolated audio bus")
 field.first_person.leave()
 stand(spawn)
 field.jump()
 var airborne_quiet: bool=field.airborne
 for i in 65:
  field.step(Vector2.ZERO,DT)
  game.music._process(DT)
  if not field.airborne:break
  airborne_quiet=airborne_quiet and quiet()
 check(airborne_quiet and not field.airborne and not quiet(),"one landing, not a step at takeoff or in air")
 farm.muted=true
 game.hud.audio_changed.emit()
 check(quiet(),"mute cuts both feet immediately")
 await create_timer(.12).timeout
 capture.clear_buffer()
 game.weather_fx.wetness=1.
 var wet:=wet_patch()
 check(wet.is_finite(),"locate a real patch on the lane")
 if wet.is_finite():
  stand(wet)
  var previous: int=game.weather_fx.foot_emissions
  var index: int=game.weather_fx._sound_index
  field.jump()
  check(walk(Vector2.ZERO,58).is_empty() and await measure()==0.,"muted landing stays silent")
  check(game.weather_fx.foot_emissions==previous+1 and game.weather_fx._sound_index==index,"one puddle splash without a second animal voice")
 farm.muted=false
 game.hud.audio_changed.emit()
 check(walk(Vector2.ZERO,16).is_empty() and quiet(),"no backlog on unmute")
 if wet.is_finite():
  field.jump()
  for i in 58:
   field.step(Vector2.ZERO,DT)
   game.music._process(DT)
   if not field.airborne:break
  check(not quiet() and sounds.voices[0].stream==sounds.WET,"unmuted puddle uses splash clip")
  check(sounds.surface(game,field.position+Vector3.UP)!="wet","dry support above a puddle")
  # A synthetic overlap isolates the precedence rule even in cells
  # which today's yard editor will not allow the player to modify.
  var cell: Vector2i=farm.yard.cell(wet)
  farm.yard.cells[cell]="brick"
  var emitted: int=game.weather_fx.foot_emissions
  field.jump()
  for i in 58:
   field.step(Vector2.ZERO,DT)
   game.music._process(DT)
   if not field.airborne:break
  check(sounds.voices[0].stream in sounds.samples.brick and emitted==game.weather_fx.foot_emissions,"paving on wet soil blocks splash")
  farm.yard.cells.erase(cell)
  check(sounds.surface(game,field.position)=="wet","uncovered soil is wet again")
 game.weather_fx.wetness=0.
 stand(spawn)
 game.hud.settings.show()
 check(walk(Vector2(0,1),30).is_empty(),"modal owns input even if motion is injected")
 game.hud.settings.hide()
 farm.paused=true
 game.music._process(DT)
 check(quiet(),"pause")
 farm.paused=false
 game.toggle_field_mode()
 game.music._process(DT)
 check(not field.active and quiet(),"observer mode")
 game.toggle_desktop()
 game.music._process(DT)
 check(game.desktop_mode and quiet(),"desktop mode")
 game.toggle_desktop()
 game.toggle_field_mode()
 var at:=Vector2i(-1,21)
 for x in 20:
  var candidate:=Vector2i(x-5,21)
  if farm.yard.road_error(candidate)=="":at=candidate;break
 var p: Vector2=farm.yard.center(at)
 var base: String=sounds.surface(game,world.ground_position(p))
 for style in ["stone","brick","timber",""]:
  var receipt: Dictionary=farm.yard.pave({at:style})
  var expected: String=base if style=="" else style
  check(not receipt.has("error") and sounds.surface(game,world.ground_position(p))==expected,"actual yard resurface "+style+str(receipt))
 var fishing: Node3D=game.fishing
 field.position=fishing.spots[0].stand
 fishing.start(fishing.spots[0])
 game.music._process(DT)
 check(fishing.stage==fishing.Stage.PREP and quiet(),"shore fishing owns the mix")
 fishing.stop()
 field.position=world.lake_harbor.board_point()
 field.interact()
 check(world.lake_harbor.field==field and walk(Vector2(0,1),26).is_empty(),"oars are not feet")
 world.lake_harbor.disembark(true)
 var left: AudioStreamPlayer=sounds.voices[0]
 game.queue_free()
 await process_frame
 await process_frame
 check(not is_instance_valid(left),"release players on scene close")
 AudioServer.remove_bus(bus)
 print("FOOTFALL_RESULT ",passed,"/",total)
 quit(int(passed!=total))
