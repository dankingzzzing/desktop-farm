extends Node
## Use the game's own original composition, call and brook timbres; no OS audio.
var music:=AudioStreamPlayer.new()
var brook:=AudioStreamPlayer.new()
var birds:=AudioStreamPlayer.new()
var wind:=AudioStreamPlayer.new()
var phrase:Array=[]
var next_call:=0
const CUES:=[.72,4.86,10.93,18.45]
func setup(existing:Node)->void:
 for voice in [music,brook,birds,wind]:add_child(voice);voice.volume_db=-80.
 music.stream=preload("res://assets/intro/prologue_score.wav")
 brook.stream=existing.brook.stream
 phrase=existing.birds.duplicate()
 # Soft original filtered-noise wind. A quiet seamless 2.2 second bed;
 # modulation comes from the shot mix instead of an engine-like LFO.
 var r:=RandomNumberGenerator.new();r.seed=71939
 var wave:=AudioStreamWAV.new();wave.mix_rate=16000
 wave.format=AudioStreamWAV.FORMAT_16_BITS
 var frames:=35200;var buf:=PackedByteArray();buf.resize(frames*2)
 var low:=0.;var slow:=0.;var first:=PackedFloat32Array()
 for i in frames:
  low=lerpf(low,r.randf_range(-1.,1.),.11);slow=lerpf(slow,low,.028)
  var value:=low-slow
  if i<512:first.append(value)
  if i>frames-513:value=lerpf(value,first[i-(frames-512)],float(i-(frames-512))/512.)
  buf.encode_s16(i*2,int(clampf(value*33000.,-32760.,32760.)))
 wave.data=buf;wave.loop_mode=AudioStreamWAV.LOOP_FORWARD;wave.loop_end=frames
 wind.stream=wave;music.play();wind.play();brook.play()

func seek(t:float,muted:bool)->void:
 if t>=22. or muted:
  for voice in [music,brook,birds,wind]:voice.volume_db=-80.
  while next_call<CUES.size() and t>=CUES[next_call]:next_call+=1
  return
 var envelope:=smoothstep(0.,1.5,t)*(1.-smoothstep(19.7,22.,t))
 music.volume_linear=envelope*db_to_linear(-1.5)
 brook.volume_linear=envelope*db_to_linear(-10.5)*(.18+.82*smoothstep(6.,8.7,t)*(1.-smoothstep(10.7,13.8,t)))
 wind.volume_linear=envelope*db_to_linear(-6.5)
 birds.volume_db=-12.5
 if next_call<CUES.size() and t>=CUES[next_call]:
  birds.stream=phrase[next_call%phrase.size()];birds.play();next_call+=1
func silence()->void:
 for voice in [music,brook,birds,wind]:voice.stop()
