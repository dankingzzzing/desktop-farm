extends SceneTree

# godot --headless --audio-driver Dummy --script res://tests/meadow_music.gd -- --test --save-dir=<new-empty-directory>
const Layout=preload("res://scripts/ranch_layout.gd")
const Stream=preload("res://scripts/valley_stream.gd")
const Wilds=preload("res://scripts/wilds_terrain.gd")
var passed:=0
var total:=0
var capture:=AudioEffectCapture.new()

func _initialize() -> void:
 print("GAME_PID ",OS.get_process_id())
 call_deferred("run")

func check(label: String,condition: bool) -> void:
 total+=1
 passed+=int(condition)
 print("SOUND_CHECK ",condition," ",label)

func peak() -> float:
 await create_timer(.18).timeout
 capture.clear_buffer()
 await create_timer(.25).timeout
 var frames:=capture.get_frames_available()
 var largest:=0.
 if frames==0:return -1.
 for sample in capture.get_buffer(frames):largest=maxf(largest,maxf(absf(sample.x),absf(sample.y)))
 print("SOUND_CAPTURE ",frames," peak=",largest)
 return largest

func run() -> void:
 var farm=root.get_node("Farm")
 var opts:=Array(OS.get_cmdline_user_args())
 if not farm.test_mode or not opts.any(func(value):return value.begins_with("--save-dir=")) or not DirAccess.get_files_at(farm.save_dir).is_empty():
  push_error("Use --test with a fresh --save-dir.")
  quit(2)
  return
 create_timer(100.).timeout.connect(func():quit(90))
 farm.new_farm()
 farm.weather="sun"
 farm.weather_mode="sun"
 farm.minute=720.
 farm.muted=true
 change_scene_to_file("res://scenes/main.tscn")
 await scene_changed
 var game=current_scene
 while not game._world_ready:await process_frame
 var music=game.music
 var bank=music.brook
 var voice=music.call_voice
 var rain=game.weather_fx.rain_audio
 var bus:=AudioServer.bus_count
 AudioServer.add_bus()
 AudioServer.set_bus_name(bus,"SoundCheck")
 AudioServer.add_bus_effect(bus,capture)
 for player in [music,bank,voice]:player.bus="SoundCheck"
 check("muted launch",music.stream_paused and music.volume_db<=-79. and not bank.playing and not voice.playing)
 farm.muted=false
 game.hud.audio_changed.emit()
 music._next_call=90.
 music._process(.1)
 check("soft start",music.playing and music.volume_db<-18. and not music.stream_paused)
 var score_peak: float=await peak()
 check("real meadow PCM",score_peak>0. and score_peak<1.)
 music._process(6.)
 check("dry inland baseline",absf(music.volume_db+15.)<.02 and not bank.playing and not rain.playing)
 var score=music.get_stream_playback()
 game.field_control.position=Vector3(Layout.POND_CENTRE.x,.3,7.91)
 music._process(.1)
 var onset: float=bank.volume_linear
 music._process(3.)
 check("actual foot on pond deck",onset>0. and onset<bank.volume_linear and bank.playing and music.volume_db<-15.7)
 game.toggle_field_mode()
 game._camera_target=Vector3.ZERO
 var shore:=Stream.bank_point(9)
 game._pan=Vector3(shore.x,0.,shore.y)
 music._process(3.)
 check("observation pan to stream",bank.pitch_scale>1. and bank.volume_db>-25.)
 game._pan=Vector3.ZERO
 game._camera_target=Vector3(Wilds.LAKE_CENTRE.x,0.,Wilds.LAKE_CENTRE.y)
 music._process(3.)
 check("quiet lake water",bank.playing and bank.pitch_scale<.82)
 # Make sure actual creek audio reaches the server, independent of the score.
 music.bus="Master"
 var water_peak: float=await peak()
 check("shore PCM",water_peak>.0001 and water_peak<.2)
 music._next_call=0.
 music._process(.01)
 check("day phrase",voice.playing and voice.stream in music.birds)
 var water_playback=bank.get_stream_playback()
 var phrase=voice.get_stream_playback()
 farm.paused=true
 music._process(.1)
 var remaining: float=music._next_call
 music._process(2.)
 check("pause every layer and timer",music.stream_paused and bank.stream_paused and voice.stream_paused and music._next_call==remaining)
 farm.paused=false
 music._process(.01)
 check("resume same voices",music.playing and bank.playing and voice.playing and water_playback==bank.get_stream_playback() and phrase==voice.get_stream_playback())
 farm.muted=true
 game.hud.audio_changed.emit()
 check("mute immediately",music.stream_paused and not bank.playing and not voice.playing)
 music.bus="SoundCheck"
 check("mute captures silence",await peak()==0.)
 farm.muted=false
 game.hud.audio_changed.emit()
 farm.minute=1350.
 music._next_call=0.
 music._process(2.)
 check("night insects replace birds",voice.stream==music.crickets and voice.playing and bank.playing and music.volume_db<-18.)
 bank.bus="Master"
 music.bus="Master"
 var night_peak: float=await peak()
 check("insect PCM",night_peak>0.0001 and night_peak<.1)
 voice.stop()
 music._next_call=60.
 music._process(3.)
 var dry: float=music.volume_db
 farm.weather="rain"
 game.weather_fx.tick(.1)
 music._next_call=0.
 music._process(.1)
 var drizzle: float=music.volume_db
 game.weather_fx.tick(2.)
 music._process(3.)
 check("existing rain loop takes the foreground",rain.playing and drizzle<=dry+.01 and music.volume_db<drizzle-3. and not voice.playing)
 print("RAIN_LEVELS ",dry," / ",drizzle," / ",music.volume_db)
 var rain_track=rain.get_stream_playback()
 farm.paused=true
 game.weather_fx.tick(.02)
 music._process(.02)
 farm.paused=false
 game.weather_fx.tick(.02)
 music._process(.02)
 check("rain resumes without restart",rain.playing and rain.get_stream_playback()==rain_track)
 check("workshop opens from panorama",game.forge_station.enter(true))
 music._process(.1)
 check("workshop keeps only the score",music.playing and not bank.has_stream_playback() and rain.stream_paused)
 game.forge_station.leave()
 music._process(.1)
 check("back at lake",not music.stream_paused and not bank.stream_paused and not rain.stream_paused)
 farm.progress_data.moon_story.stage=farm.moon_story.Stage.BRIDGE
 check("enter moon mission",game.moon_expedition.enter("bridge"))
 music._process(.1)
 check("mission suppresses farm sounds",music.playing and not bank.has_stream_playback() and not voice.has_stream_playback() and rain.stream_paused)
 game.moon_expedition.leave()
 music._process(.1)
 check("mission restores existing score and rain",bank.playing and score==music.get_stream_playback() and rain_track==rain.get_stream_playback() and rain.playing)
 game.play_prologue()
 music._process(.1)
 check("replayed prologue owns score",music.stream_paused and not bank.playing and rain.stream_paused)
 game.intro.finish()
 game.weather_fx.tick(.01)
 music._process(.01)
 check("prologue returns to ambient mix",not music.stream_paused and bank.playing and not rain.stream_paused)
 farm.weather="sun"
 game.weather_fx.tick(.04)
 music._process(.04)
 check("rain tail does not cut",rain.playing)
 game.weather_fx.tick(3.)
 game.toggle_desktop()
 music._next_call=0.
 music._process(6.)
 check("desktop softens score, no chirps",game.desktop_mode and not bank.playing and not rain.playing and not voice.playing and music.volume_db<-21.)
 game.toggle_desktop()
 music._process(.02)
 check("desktop return restores position, not a restarted score",bank.playing and score==music.get_stream_playback())
 game._camera_target=Vector3.ZERO
 music._process(.1)
 check("bank fades on departure",bank.playing)
 music._process(5.)
 check("unused bank voice released",not bank.playing)
 game.queue_free()
 await process_frame
 await process_frame
 check("scene releases all players",not is_instance_valid(music) and not is_instance_valid(voice) and not is_instance_valid(bank))
 AudioServer.remove_bus(bus)
 print("SOUND_RESULT ",passed,"/",total)
 quit(int(passed!=total))
