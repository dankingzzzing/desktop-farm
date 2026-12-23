extends Node3D

const SurfaceResponse := preload("res://scripts/forge_contact_response.gd")
var _surface := SurfaceResponse.new()

const StrikeSound=preload("res://scripts/forge_strike_audio.gd")
const PRISM := [Color("ffb54d"),Color("53e8cb"),Color("a56af5"),Color("ff68ad")]
var _crit_tail:Mesh
var _stock_tail:Mesh
var _stock_ramp:Gradient
var _gold_ramp:Gradient
var _ember_ramp:Gradient
var _cool_ramp:Gradient
var _glints: CPUParticles3D
var _sound: Node
var audio: AudioStreamPlayer
var _fans: Array[Dictionary]=[]
var _index := -1
var _rush_visible:=false
var _last_hit_fast:=false
var shards: CPUParticles3D
var _lamp: OmniLight3D
var _decay: Tween

func swing(fast: bool) -> void:
 _sound.swing(fast)

func frenzy_audio(active: bool) -> void:
 _sound.state(active)

func _ready() -> void:
 _sound=StrikeSound.new()
 _sound.name="ForgeStrikeSound"
 add_child(_sound)
 audio=_sound.last_hit
 for index in 3:
  var flash:=_emitter(9,.30,.037)
  flash.direction=Vector3(.22,.68,1.).normalized()
  flash.initial_velocity_min=1.35
  flash.initial_velocity_max=2.72
  var streak:=_emitter(4,.38,.042)
  streak.direction=Vector3(-.57,.65,1.).normalized()
  streak.spread=54.
  streak.initial_velocity_min=1.44
  streak.initial_velocity_max=3.08
  add_child(flash)
  add_child(streak)
  _fans.append({"flash":flash,"streak":streak})
 _stock_ramp=(_fans[0].flash as CPUParticles3D).color_ramp
 _stock_tail=(_fans[0].streak as CPUParticles3D).mesh
 _gold_ramp=_spectrum(PackedColorArray([Color(1.50,1.39,1.14),Color(1.24,1.04,.62,.99),Color(1.09,.52,.16,.82),Color(.80,.23,.07,0.)]))
 _ember_ramp=_spectrum(PackedColorArray([Color(.56,.32,.19),Color(.41,.20,.13,.98),Color(.19,.14,.13,.74),Color(.09,.09,.10,0.)]))
 _cool_ramp=_spectrum(PackedColorArray([Color(1.34,1.34,1.26),Color(.95,1.,1.,.94),Color(.73,.82,.95,.58),Color(.62,.66,.95,0.)]))
 _crit_tail=_spark_streak(.017,.152)
 shards=_emitter(6,.21,.036)
 var hues:=Gradient.new()
 hues.offsets=PackedFloat32Array([0.,.33,.68,1.])
 hues.colors=PackedColorArray(PRISM)
 shards.color_initial_ramp=hues
 shards.initial_velocity_min=1.2
 shards.initial_velocity_max=3.2
 shards.spread=74.
 shards.gravity=Vector3(0,-4.7,0)
 shards.color_ramp=_cool_ramp
 add_child(shards)
 _glints=_emitter(3,.24,.026)
 _glints.particle_flag_align_y=false
 _glints.direction=Vector3.UP
 _glints.initial_velocity_min=.62
 _glints.initial_velocity_max=1.16
 _glints.gravity=Vector3(0,-6.0,0)
 _glints.spread=38.
 _glints.color_ramp=_gold_ramp
 _glints.mesh=_spark_streak(.017,.044)
 add_child(_glints)
 _lamp=OmniLight3D.new()
 _lamp.omni_range=1.82
 _lamp.position.y=.24
 _lamp.hide()
 add_child(_lamp)
 _surface.name="MetalSurfaceResponse"
 add_child(_surface)

# Private, reused geometry/gradients. Never advance the business RNG.
func _spectrum(colors:PackedColorArray)->Gradient:
 var ramp:=Gradient.new()
 ramp.offsets=PackedFloat32Array([0.,.17,.65,1.])
 ramp.colors=colors
 return ramp

func _spark_streak(width:float,long:float)->CylinderMesh:
 var mesh:=CylinderMesh.new()
 mesh.top_radius=.001
 mesh.bottom_radius=width*.55
 mesh.height=long
 mesh.radial_segments=3
 mesh.rings=0
 mesh.material=_light_material()
 return mesh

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
 sparks.fixed_fps=60
 sparks.one_shot=true
 sparks.amount=amount
 sparks.explosiveness=1.
 sparks.emission_shape=CPUParticles3D.EMISSION_SHAPE_SPHERE
 sparks.emission_sphere_radius=.014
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

func play(outcome: String,cap: int,fast: bool=false) -> void:
 if _decay and _decay.is_valid():_decay.kill()
 var critical:=outcome=="crit"
 var low:=cap>0 and cap<=30
 _index=(_index+1)%_fans.size()
 var broken:=outcome=="shatter"
 var held:=outcome=="chip"
 _sound.strike(outcome,fast)
 audio=_sound.last_hit
 var fan: Dictionary=_fans[_index]
 fan["rush"]=fast
 _last_hit_fast=fast
 var flash: CPUParticles3D=fan.flash
 var streak: CPUParticles3D=fan.streak
 # Both fans lie along the real struck surface and open away from the hammer's
 # approach; harmless variation is cosmetic and cannot advance the forge RNG.
 var side:=1. if position.x>=0. else -1.
 flash.direction=global_basis.inverse()*_surface.spray_direction(side,false)
 streak.direction=global_basis.inverse()*_surface.spray_direction(side,true)
 # Different silhouettes, not more particles. Ordinary hits retain the approved fan.
 var colored:=fast and not held and not broken
 flash.spread=16. if critical else (41. if broken else 31.)
 streak.spread=9. if critical else (22. if colored else 36.)
 flash.lifetime=.10 if held else (.235 if colored else (.125 if broken else .30))
 streak.lifetime=.095 if held else (.26 if critical else (.195 if colored else (.151 if broken else .38)))
 flash.initial_velocity_min=.62 if held else (1.46 if critical else 1.05)
 flash.initial_velocity_max=2.78 if critical else (1.07 if held else 2.28)
 streak.initial_velocity_min=.48 if held else (2.85 if critical else 1.05)
 streak.initial_velocity_max=3.86 if critical else (.93 if held else 2.10)
 streak.mesh=_crit_tail if critical else _stock_tail
 var spectrum:=_gold_ramp if critical else (_ember_ramp if held else (_cool_ramp if colored else _stock_ramp))
 flash.color_ramp=spectrum
 streak.color_ramp=spectrum
 flash.color=Color("fff2b2") if critical else Color("ffba63")
 streak.color=Color("ffda75") if critical else Color("ef8d48")
 if held or broken:
  flash.color=Color("eaa779") if broken else Color("c5a19a")
  streak.color=Color("b4b4ad") if broken else Color("b58376")
 if colored:
  if not critical:
   flash.color=Color("fff1cb")
   streak.color=Color("b6e5ed")
  shards.direction=global_basis.inverse()*_surface.spray_direction(-side,false)
  shards.spread=25. if critical else 39.
 _surface.impact(global_position,outcome,fast,low)
 # 13 normal, 24 crit with three long streaks plus a few close cinders (no starburst).
 var count:=17 if critical else (2 if held else (4 if broken else 9))
 if (low or fast) and not held:count=maxi(3,roundi(count*.64))
 _shoot(flash,count)
 if not held:_shoot(streak,(3 if low or fast else 4) if critical else maxi(2,roundi(count*.42)))
 if colored:_shoot(shards,4 if low else (4 if critical else 5))
 if critical:_shoot(_glints,2 if low or fast else 3)
 _lamp.show()
 _lamp.position.y=.085 if critical else .18
 _lamp.omni_range=.43 if critical else (.30 if held else .45)
 _lamp.light_color=Color("bba58a") if held else (Color("e1bd8b") if broken else (Color("fff3c9") if critical else Color("ffb856")))
 if colored and not critical:_lamp.light_color=Color("ffe6be")
 _lamp.light_energy=2.25 if critical else (.16 if held else (1. if broken else .91))
 _decay=create_tween()
 _decay.tween_property(_lamp,"light_energy",0.,.076 if critical else .102).set_ease(Tween.EASE_OUT)
 _decay.tween_callback(_lamp.hide)

func set_contact_frame(world_normal:Vector3,world_swing:Vector3,world_tangent:Vector3=Vector3.RIGHT)->void:
 _surface.set_frame(world_normal,world_swing,world_tangent)

func set_frenzy_visible(on:bool)->void:
 if on==_rush_visible:return
 _rush_visible=on
 _surface.set_frenzy(on,global_position)
 if not on:
  # Even a one-shot node whose emitter is finished may still have live pixels.
  # Purge only rush-tagged banks, never a recent non-rush glint or normal hit.
  _clear_burst(shards)
  for bank:Dictionary in _fans:
   if bank.get("rush",false):
    _clear_burst(bank.flash)
    _clear_burst(bank.streak)
    bank["rush"]=false
  if _last_hit_fast:
   if _decay and _decay.is_valid():_decay.kill()
   _lamp.light_energy=0.
   _lamp.hide()
   _clear_burst(_glints)

func _clear_burst(emitter:CPUParticles3D)->void:
 emitter.hide()
 emitter.restart()
 emitter.emitting=false

func _shoot(emitter: CPUParticles3D,count: int) -> void:
 emitter.show()
 if emitter.amount!=count:emitter.amount=count
 emitter.restart()
 emitter.emitting=true

func stop() -> void:
 _rush_visible=false
 _last_hit_fast=false
 _surface.clear()
 if _decay and _decay.is_valid():_decay.kill()
 for fan in _fans:
  fan["flash"].restart()
  fan["flash"].emitting=false
  fan["streak"].restart()
  fan["streak"].emitting=false
 for emitter in [_glints]:
  emitter.restart()
  emitter.emitting=false
 _sound.reset()
 shards.restart()
 shards.emitting=false
 _lamp.hide()
