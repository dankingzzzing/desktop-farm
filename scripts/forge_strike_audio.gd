extends Node
## Original Phase01 forge mix. Contact is dispatched only by actual confirmed impact.
## A fixed four-hit pool, one air voice, one short state voice. No gameplay RNG.
const BANK = {
 "steady":preload("res://assets/audio/forge/phase01/steady.tres"),
 "crit":preload("res://assets/audio/forge/phase01/crit.tres"),
 "chip":preload("res://assets/audio/forge/phase01/chip.tres"),
 "shatter":preload("res://assets/audio/forge/phase01/shatter.tres"),
 "steady_rush":preload("res://assets/audio/forge/phase01/steady_rush.tres"),
 "crit_rush":preload("res://assets/audio/forge/phase01/crit_rush.tres"),
 "chip_rush":preload("res://assets/audio/forge/phase01/chip_rush.tres"),
 "shatter_rush":preload("res://assets/audio/forge/phase01/shatter_rush.tres"),
 "on":preload("res://assets/audio/forge/phase01/frenzy_on.tres"),
 "off":preload("res://assets/audio/forge/phase01/frenzy_off.tres"),
 "air":preload("res://assets/audio/forge/phase01/swing_air.tres")
}
var _hits: Array[AudioStreamPlayer]=[]
var _air: AudioStreamPlayer
var _state: AudioStreamPlayer
var _rng:=RandomNumberGenerator.new()
var _slot: int=0
var _frenzy: bool=false
var _was_muted: bool=false
var last_hit: AudioStreamPlayer
func _make_voice(tag: String) -> AudioStreamPlayer:
 var voice:=AudioStreamPlayer.new()
 voice.name=tag
 voice.max_polyphony=1
 if AudioServer.get_bus_index(&"SFX")>=0:voice.bus=&"SFX"
 add_child(voice)
 return voice
func _ready() -> void:
 _rng.randomize()
 for i in 4:_hits.append(_make_voice("StrikeVoice%d"%i))
 _air=_make_voice("AirVoice")
 _state=_make_voice("StateVoice")
 last_hit=_hits[0]
 last_hit.stream=BANK["steady"]
 _was_muted=Farm.muted
func _process(_delta: float) -> void:
 if Farm.muted!=_was_muted:
  _was_muted=Farm.muted
  if _was_muted:_silence()
func _play(voice: AudioStreamPlayer,key: String,gain: float,rate: float=1.) -> void:
 voice.stop()
 voice.stream=BANK[key]
 voice.pitch_scale=rate*_rng.randf_range(.965,1.035)
 voice.volume_db=gain
 voice.play()
func swing(fast: bool) -> void:
 if Farm.muted:return
 _play(_air,"air",-17. if fast else -13.,1.5 if fast else 1.)
func strike(outcome: String,fast: bool) -> void:
 if Farm.muted or outcome not in ["steady","crit","chip","shatter"]:return
 if outcome=="shatter":
  _air.stop()
  for voice in _hits:voice.stop()
 last_hit=_hits[_slot]
 _slot=(_slot+1)%_hits.size()
 if outcome=="chip":
  # Hold is a low, damped intact metal impact. Do not replay obsolete crack sounds.
  _play(last_hit,"steady"+("_rush" if fast else ""),-10.2,.74)
 else:_play(last_hit,outcome+("_rush" if fast else ""),(-6. if fast else -5.2))
func state(active: bool) -> void:
 if active==_frenzy:return
 _frenzy=active
 if not Farm.muted:_play(_state,"on" if active else "off",-12. if active else -15.)
func _silence() -> void:
 _air.stop()
 _state.stop()
 for voice in _hits:voice.stop()
func reset() -> void:
 _silence()
 _frenzy=false
