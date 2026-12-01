extends Node3D

const CLIPS := {
 "steady":preload("res://assets/audio/forge/strike.wav"),
 "crit":preload("res://assets/audio/forge/critical.wav"),
 "chip":preload("res://assets/audio/forge/chip.wav"),
 "shatter":preload("res://assets/audio/forge/shatter.wav"),
}
const PRISM := [Color("ffb54d"),Color("53e8cb"),Color("a56af5"),Color("ff68ad")]
var audio: AudioStreamPlayer
var embers: CPUParticles3D
var shards: CPUParticles3D
var rings: Array[MeshInstance3D]=[]
var _lamp: OmniLight3D
var _decay: Tween

func _ready() -> void:
 audio=AudioStreamPlayer.new()
 audio.name="AnvilSound"
 audio.volume_db=-7.5
 add_child(audio)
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
 for i in 3:
  var outline:=TorusMesh.new()
  outline.inner_radius=.108
  outline.outer_radius=.128
  outline.rings=28
  outline.ring_segments=5
  var wave:=MeshInstance3D.new()
  wave.mesh=outline
  wave.material_override=_light_material()
  wave.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
  wave.position.y=-.045+float(i)*.014
  wave.hide()
  add_child(wave)
  rings.append(wave)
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
 _hide_rings()
 var critical:=outcome=="crit"
 var low:=cap<=30
 audio.stream=CLIPS[outcome]
 audio.pitch_scale=randf_range(.95,1.05) if outcome=="steady" else 1.
 if not Farm.muted:audio.play()
 var embers_color:=Color("ffe09e")
 if outcome=="chip":embers_color=Color("f1aa78")
 elif outcome=="shatter":embers_color=Color("c3cdd4")
 embers.color=embers_color
 embers.amount=10 if low else 16
 embers.restart()
 embers.emitting=true
 if not critical:return
 shards.amount=24 if low else 42
 shards.restart()
 shards.emitting=true
 _lamp.show()
 for ring in rings:ring.show()
 _decay=create_tween()
 _decay.tween_method(_prism_frame,0.,1.,.54)
 _decay.tween_callback(_hide_rings)

func _prism_frame(t: float) -> void:
 for i in rings.size():
  var part:=clampf(t*1.31-i*.12,0.,1.)
  var wave:=rings[i]
  wave.scale=Vector3(1.+part*(5.4-i*.67),1.,1.+part*(5.4-i*.67))
  var art: StandardMaterial3D=wave.material_override
  var tone: Color=PRISM[(i+1)%PRISM.size()].lerp(PRISM[i],part)
  tone.a=(1.-part)*.82
  art.albedo_color=tone
 _lamp.light_color=PRISM[1].lerp(PRISM[2],t)
 _lamp.light_energy=.92*(1.-t)*(1.-t)

func _hide_rings() -> void:
 for ring in rings:ring.hide()
 _lamp.hide()

func stop() -> void:
 if _decay and _decay.is_valid():_decay.kill()
 embers.emitting=false
 shards.emitting=false
 audio.stop()
 _hide_rings()
