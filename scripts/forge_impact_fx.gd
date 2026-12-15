extends Node3D

const CLIPS := {
 "steady":preload("res://assets/audio/forge/strike.wav"),
 "crit":preload("res://assets/audio/forge/critical.wav"),
 "chip":preload("res://assets/audio/forge/chip.wav"),
 "shatter":preload("res://assets/audio/forge/shatter.wav"),
}
const PRISM := [Color("ffb54d"),Color("53e8cb"),Color("a56af5"),Color("ff68ad")]
const RINGS := [
 preload("res://assets/audio/forge/metal_ring_1.wav"),
 preload("res://assets/audio/forge/metal_ring_2.wav"),
]
var audio: AudioStreamPlayer
var _voices: Dictionary = {}
var _rings: Array[AudioStreamPlayer]=[]
var _fans: Array[Dictionary]=[]
var _index := -1
var shards: CPUParticles3D
var _lamp: OmniLight3D
var _decay: Tween

func _ready() -> void:
 for outcome in CLIPS:
  var voice:=AudioStreamPlayer.new()
  voice.name="Strike_"+outcome
  voice.stream=CLIPS[outcome]
  voice.volume_db=-13. if outcome in ["steady","crit"] else -8.
  voice.max_polyphony=3
  add_child(voice)
  _voices[outcome]=voice
 audio=_voices["steady"]
 for clip in RINGS:
  var ring:=AudioStreamPlayer.new()
  ring.name="AnvilRing"
  ring.stream=clip
  ring.max_polyphony=2
  add_child(ring)
  _rings.append(ring)
 for index in 3:
  var flash:=_emitter(38,.41,.032)
  flash.direction=Vector3(.22,.68,1.).normalized()
  flash.initial_velocity_min=1.35
  flash.initial_velocity_max=2.72
  var streak:=_emitter(22,.53,.043)
  streak.direction=Vector3(-.57,.65,1.).normalized()
  streak.spread=54.
  streak.initial_velocity_min=1.44
  streak.initial_velocity_max=3.08
  add_child(flash)
  add_child(streak)
  _fans.append({"flash":flash,"streak":streak})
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
 sparks.local_coords=false
 sparks.fixed_fps=30
 sparks.one_shot=true
 sparks.amount=amount
 sparks.explosiveness=1.
 sparks.emission_shape=CPUParticles3D.EMISSION_SHAPE_SPHERE
 sparks.emission_sphere_radius=.031
 sparks.lifetime=seconds
 sparks.lifetime_randomness=.30
 sparks.direction=Vector3.UP
 sparks.spread=78.
 sparks.gravity=Vector3(0,-5.3,0)
 sparks.initial_velocity_min=.93
 sparks.initial_velocity_max=2.00
 sparks.scale_amount_min=.52
 sparks.scale_amount_max=1.1
 # Shorten trails as they approach the first-person camera and the appraisal plaque.
 var taper:=Curve.new()
 taper.add_point(Vector2(0.,1.))
 taper.add_point(Vector2(.38,.66))
 taper.add_point(Vector2(1.,.06))
 sparks.scale_amount_curve=taper
 sparks.particle_flag_align_y=true
 sparks.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
 var fade:=Gradient.new()
 fade.offsets=PackedFloat32Array([0.,.25,.70,1.])
 fade.colors=PackedColorArray([Color(1.45,1.34,1.10),Color(1.,.86,.62,.92),Color(1.,.54,.23,.51),Color(1,.31,.07,0)])
 sparks.color_ramp=fade
 var spark:=CylinderMesh.new()
 spark.top_radius=width*.035
 spark.bottom_radius=width*.16
 spark.height=width*2.35
 spark.radial_segments=3
 spark.rings=0
 spark.material=_light_material()
 sparks.mesh=spark
 return sparks

func play(outcome: String,cap: int) -> void:
 if _decay and _decay.is_valid():_decay.kill()
 var critical:=outcome=="crit"
 var low:=cap>0 and cap<=30
 audio=_voices[outcome]
 _index=(_index+1)%_fans.size()
 if not Farm.muted:
  audio.play()
  if outcome!="shatter":
   var ring:=_rings[_index%_rings.size()]
   ring.pitch_scale=randf_range(.94,1.067)*(1.075 if critical else 1.)
   ring.volume_db=-4. if critical else (-11. if outcome=="chip" else -5.8)
   ring.play()
 var embers_color:=Color("ffe09e")
 if outcome=="chip":embers_color=Color("f1aa78")
 elif outcome=="shatter":embers_color=Color("c3cdd4")
 var fan: Dictionary=_fans[_index]
 var flash: CPUParticles3D=fan["flash"]
 var streak: CPUParticles3D=fan["streak"]
 flash.color=embers_color
 streak.color=Color("ffc357") if outcome!="shatter" else Color("c7d6de")
 streak.rotation.y=randf_range(-.46,.46)
 _shoot(flash,24 if low else 38)
 _shoot(streak,11 if low else 22)
 if critical:_shoot(shards,18 if low else 32)
 _lamp.show()
 _lamp.light_color=PRISM[1].lerp(PRISM[2],randf()) if critical else Color("ffc077")
 _lamp.light_energy=1.12 if critical else .78
 _decay=create_tween()
 _decay.tween_property(_lamp,"light_energy",0.,.31 if critical else .19).set_ease(Tween.EASE_OUT)
 _decay.tween_callback(_lamp.hide)

func _shoot(emitter: CPUParticles3D,count: int) -> void:
 if emitter.amount!=count:emitter.amount=count
 emitter.restart()
 emitter.emitting=true

func stop() -> void:
 if _decay and _decay.is_valid():_decay.kill()
 for fan in _fans:
  fan["flash"].restart()
  fan["flash"].emitting=false
  fan["streak"].restart()
  fan["streak"].emitting=false
 for ring in _rings:ring.stop()
 shards.restart()
 shards.emitting=false
 for voice in _voices.values():voice.stop()
 _lamp.hide()
