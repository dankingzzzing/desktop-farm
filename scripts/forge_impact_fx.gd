extends Node3D

const CLIPS := {
 "steady":preload("res://assets/audio/forge/strike.wav"),
 "crit":preload("res://assets/audio/forge/critical.wav"),
 "chip":preload("res://assets/audio/forge/chip.wav"),
 "shatter":preload("res://assets/audio/forge/shatter.wav"),
}
const PRISM := [Color("ffb54d"),Color("53e8cb"),Color("a56af5"),Color("ff68ad")]
var audio: AudioStreamPlayer
var _voices: Dictionary = {}
var embers: CPUParticles3D
var shards: CPUParticles3D
var _lamp: OmniLight3D
var _decay: Tween

func _ready() -> void:
 for outcome in CLIPS:
  var voice:=AudioStreamPlayer.new()
  voice.name="Strike_"+outcome
  voice.stream=CLIPS[outcome]
  voice.volume_db=-8.
  voice.max_polyphony=3
  add_child(voice)
  _voices[outcome]=voice
 audio=_voices["steady"]
 embers=_emitter(16,.31,.032)
 add_child(embers)
 shards=_emitter(42,.54,.048)
 var hues:=Gradient.new()
 hues.offsets=PackedFloat32Array([0.,.33,.68,1.])
 hues.colors=PackedColorArray(PRISM)
 shards.color_initial_ramp=hues
 shards.initial_velocity_min=1.2
 shards.initial_velocity_max=3.2
 shards.spread=74.
 shards.gravity=Vector3(0,-4.3,0)
 add_child(shards)
 _lamp=OmniLight3D.new()
 _lamp.omni_range=1.82
 _lamp.position.y=.24
 _lamp.hide()
 add_child(_lamp)

func _light_material() -> StandardMaterial3D:
 var material:=StandardMaterial3D.new()
 material.shading_mode=BaseMaterial3D.SHADING_MODE_UNSHADED
 material.transparency=BaseMaterial3D.TRANSPARENCY_ALPHA
 material.vertex_color_use_as_albedo=true
 return material

func _emitter(amount: int,seconds: float,width: float) -> CPUParticles3D:
 var sparks:=CPUParticles3D.new()
 sparks.emitting=false
 sparks.one_shot=true
 sparks.amount=amount
 sparks.explosiveness=1.
 sparks.lifetime=seconds
 sparks.lifetime_randomness=.30
 sparks.direction=Vector3.UP
 sparks.spread=66.
 sparks.gravity=Vector3(0,-6.1,0)
 sparks.initial_velocity_min=.93
 sparks.initial_velocity_max=2.00
 sparks.scale_amount_min=.52
 sparks.scale_amount_max=1.35
 sparks.particle_flag_align_y=true
 sparks.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
 var fade:=Gradient.new()
 fade.offsets=PackedFloat32Array([0.,.40,1.])
 fade.colors=PackedColorArray([Color.WHITE,Color(1,1,1,.87),Color(1,1,1,0)])
 sparks.color_ramp=fade
 var spark:=CylinderMesh.new()
 spark.top_radius=width*.035
 spark.bottom_radius=width*.29
 spark.height=width*2.35
 spark.radial_segments=3
 spark.rings=0
 spark.material=_light_material()
 sparks.mesh=spark
 return sparks

func play(outcome: String,cap: int) -> void:
 if _decay and _decay.is_valid():_decay.kill()
 var critical:=outcome=="crit"
 var low:=cap<=30
 audio=_voices[outcome]
 if not Farm.muted:audio.play()
 var embers_color:=Color("ffe09e")
 if outcome=="chip":embers_color=Color("f1aa78")
 elif outcome=="shatter":embers_color=Color("c3cdd4")
 embers.color=embers_color
 var spark_count:=10 if low else 16
 if embers.amount!=spark_count:embers.amount=spark_count
 embers.restart()
 embers.emitting=true
 if not critical:
  _lamp.hide()
  return
 var scatter_count:=18 if low else 32
 if shards.amount!=scatter_count:shards.amount=scatter_count
 shards.restart()
 shards.emitting=true
 _lamp.show()
 _lamp.light_color=PRISM[1].lerp(PRISM[2],randf())
 _lamp.light_energy=.78
 _decay=create_tween()
 _decay.tween_property(_lamp,"light_energy",0.,.33).set_ease(Tween.EASE_OUT)
 _decay.tween_callback(_lamp.hide)

func stop() -> void:
 if _decay and _decay.is_valid():_decay.kill()
 embers.emitting=false
 shards.emitting=false
 for voice in _voices.values():voice.stop()
 _lamp.hide()
