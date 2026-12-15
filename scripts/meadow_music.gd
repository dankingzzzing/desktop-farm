extends AudioStreamPlayer

# One score, two quiet voices. Use the farm's own coastlines rather than
# distances from the 3D camera (the latter varies with the zoom level).
const Art=preload("res://scripts/art_direction.gd")
const Layout=preload("res://scripts/ranch_layout.gd")
const Stream=preload("res://scripts/valley_stream.gd")
const Wilds=preload("res://scripts/wilds_terrain.gd")
const RATE:=16000
const SILENCE:=.0001

var game: Node3D
var brook:=AudioStreamPlayer.new()
var call_voice:=AudioStreamPlayer.new()
var footfalls=preload("res://scripts/meadow_footfalls.gd").new()
var birds: Array[AudioStreamWAV]=[]
var crickets: AudioStreamWAV
var _rng:=RandomNumberGenerator.new()
var _next_call:=3.5

func _ready() -> void:
 game=get_parent()
 _rng.seed=91364
 name="MeadowMusic"
 stream=preload("res://assets/audio/meadow.ogg")
 stream.loop=true
 volume_db=-80.
 brook.name="BankWater"
 brook.stream=_water_loop()
 brook.volume_db=-80.
 add_child(brook)
 call_voice.name="MeadowCalls"
 add_child(call_voice)
 birds=[_phrase(false),_phrase(true)]
 crickets=_trill()
 footfalls.setup(self)
 play()
 sync_audio()

# The forge and expedition freeze simulation time but own separate active
# scenes. Leave them the original score without a sound from the last bank.
func sync_audio() -> bool:
 var prologue: bool=game.intro and game.intro.active
 var away: bool=game.forge_station.active or game.moon_expedition.active or game.hud.moonrise.visible
 var quiet: bool=Farm.muted or prologue
 var hold: bool=quiet or (Farm.paused and not away)
 if stream_paused!=hold:stream_paused=hold
 if hold or away:footfalls.stop()
 if quiet or away:
  if quiet:volume_db=-80.
  brook.volume_db=-80.
  if brook.has_stream_playback():brook.stop()
  if call_voice.has_stream_playback():call_voice.stop()
  _next_call=maxf(_next_call,2.)
  # Main skips weather.tick during cutscenes; resume is owned by weather.
  var rain: AudioStreamPlayer=game.weather_fx.rain_audio
  if (prologue or away) and rain.has_stream_playback():rain.stream_paused=true
 else:
  if brook.stream_paused!=hold:brook.stream_paused=hold
  if call_voice.stream_paused!=hold:call_voice.stream_paused=hold
 return away

func _process(delta: float) -> void:
 var away:=sync_audio()
 if not game._world_ready:return
 footfalls.tick(game,delta,away or (game.intro and game.intro.active))
 if stream_paused:return
 var weight:=1.-exp(-delta*1.65)
 if away:
  volume_linear=lerpf(volume_linear,db_to_linear(-15.),weight)
  return
 var focus: Vector3=game.field_control.position if game.field_control.active else game._camera_target+game._pan
 var p:=Vector2(focus.x,focus.z)
 var current:=1.-smoothstep(.1,1.9,minf(Stream.sample(p).x,Stream.inlet_distance(p)))
 var bank:=1.-smoothstep(.1,1.9,minf(Layout.pond_distance(p),Wilds.signed_shore(p)))
 var shore:=maxf(current,bank*.72)
 var hour: float=Farm.minute/60.
 var sun:=Art.daylight(hour)
 # Follow the actual rain fade, including the tail after the sky clears.
 var rain: AudioStreamPlayer=game.weather_fx.rain_audio
 var showers:=clampf(db_to_linear(rain.volume_db+18.),0.,1.) if rain.playing else 0.
 var fishing: bool=game.fishing.stage!=game.fishing.Stage.IDLE
 var focus_mode: bool=game.desktop_mode or fishing
 var gain:=-15.-(1.-sun)*3.-shore*1.75-showers*3.5-(4. if focus_mode else 0.)
 volume_linear=lerpf(volume_linear,db_to_linear(gain),weight)
 var water:=shore*db_to_linear(-23.-showers*5.-(6. if focus_mode else 0.))
 if water>SILENCE and not brook.playing:brook.play()
 if brook.playing:
  brook.pitch_scale=lerpf(brook.pitch_scale,.79+current*.25,weight)
  brook.volume_linear=maxf(SILENCE,lerpf(brook.volume_linear,water,weight))
  if water<=SILENCE and brook.volume_linear<=SILENCE*1.01:brook.stop()
 # Leave the bite cue and the workshop alone. Never queue up missed calls.
 if focus_mode or Farm.weather=="rain" or showers>.08:
  _next_call=maxf(_next_call,2.)
  return
 _next_call-=delta
 if _next_call>0. or call_voice.playing:return
 var day_call:=sun>.5
 var dawn: bool=hour>=6. and hour<9.
 call_voice.stream=birds[_rng.randi_range(0,1)] if day_call else crickets
 call_voice.pitch_scale=_rng.randf_range(.93,1.07)
 call_voice.volume_db=(-28. if day_call else -34.)+_rng.randf_range(-2.,1.)
 call_voice.play()
 _next_call=_rng.randf_range(12.,23.) if day_call and not dawn else _rng.randf_range(6.,12.)

func _exit_tree() -> void:
 footfalls.stop()
 brook.stop()
 call_voice.stop()

# Original, mono PCM made only at scene creation. Each note has a soft
# attack and release; the water filter is warmed up with its own tail.
func _wav(samples: PackedFloat32Array,looping: bool=false) -> AudioStreamWAV:
 var audio:=AudioStreamWAV.new()
 audio.mix_rate=RATE
 audio.format=AudioStreamWAV.FORMAT_16_BITS
 var data:=PackedByteArray()
 data.resize(samples.size()*2)
 for i in samples.size():data.encode_s16(i*2,roundi(clampf(samples[i],-1.,1.)*32767.))
 audio.data=data
 if looping:
  audio.loop_mode=AudioStreamWAV.LOOP_FORWARD
  audio.loop_end=samples.size()
 return audio

func _note(samples: PackedFloat32Array,start: float,length: float,hz: float,end_hz: float,bend: float,level: float) -> void:
 var phase:=0.
 var at:=roundi(start*RATE)
 var count:=roundi(length*RATE)
 for i in count:
  var t:=float(i)/(count-1)
  phase+=TAU*(lerpf(hz,end_hz,t)+bend*sin(t*PI))/RATE
  samples[at+i]+=level*sin(phase)*smoothstep(0.,.18,t)*(1.-smoothstep(.22,1.,t))

func _phrase(reply: bool) -> AudioStreamWAV:
 var notes:=PackedFloat32Array()
 notes.resize(RATE)
 if reply:
  _note(notes,.04,.18,1950.,1630.,270.,.34)
  _note(notes,.34,.26,1730.,1190.,380.,.27)
 else:
  _note(notes,.02,.11,1520.,2270.,160.,.28)
  _note(notes,.18,.15,1840.,2460.,220.,.35)
  _note(notes,.43,.24,2050.,1420.,470.,.25)
 return _wav(notes)

func _trill() -> AudioStreamWAV:
 var notes:=PackedFloat32Array()
 notes.resize(RATE)
 for start in [.03,.41,.72]:
  for i in 4:_note(notes,start+.041*i,.032,3050.,3140.,-45.,.32-i*.034)
 return _wav(notes)

func _water_loop() -> AudioStreamWAV:
 var water:=PackedFloat32Array()
 water.resize(3*RATE)
 for i in water.size():water[i]=_rng.randf_range(-1.,1.)
 var slow:=0.
 var fast:=0.
 var wash:=0.
 for i in range(-320,water.size()):
  slow=lerpf(slow,water[i],.025)
  fast=lerpf(fast,water[i],.31)
  wash=lerpf(wash,fast-slow,.42)
  if i>=0:water[i]=wash*(.45+.055*sin(TAU*i/water.size()))
 for i in 16:
  var hz:=_rng.randf_range(310.,880.)
  _note(water,_rng.randf_range(.06,2.84),_rng.randf_range(.034,.085),hz,hz*1.27,0.,.073)
 return _wav(water,true)
