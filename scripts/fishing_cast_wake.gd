extends Node3D

# All perturbations live on the water itself. A new contact carries at most one
# existing wave forward; no particles, timers, gameplay RNG or scene nodes.
const LIFETIME := 1.05
const MAX_RADIUS := .52
const MAX_DRIFT := .15
const WAKE_COAST := .38
const CONTACT := &"fishing_contact"
const DRIFT := &"fishing_drift"
const STRENGTH := &"fishing_strength"
const AXIS := &"fishing_axis"
const TAIL := &"fishing_tail"
const TAIL_FRAME := &"fishing_tail_frame"
const TAIL_STRENGTH := &"fishing_tail_strength"

var age := LIFETIME
var surface_radius := 0.
var _surface: ShaderMaterial
var _origin := Vector2.ZERO
var _flow := Vector2.ZERO
var _axis := Vector2.ZERO
var _strength := 0.
var _tail_age := LIFETIME
var _tail := Vector4.ZERO
var _trailing := false
var _trail_head := Vector4.ZERO
var _trail_axis := Vector2.ZERO
var _coast_age := WAKE_COAST
var _coast := Vector4.ZERO
var _skimming := false

func setup() -> void:
 name="CastContactWake"
 clear()

func bind_surface(material: ShaderMaterial) -> void:
 if _surface==material:return
 clear()
 _surface=material

func touch(at: Vector3,clearance: float,heading: Vector2,flow: Vector2=Vector2.ZERO,strength: float=1.) -> void:
 var radius:=clampf(clearance*.68,0.,MAX_RADIUS)
 if not is_finite(clearance) or not is_finite(strength) or strength<=0. or radius<.035 or not is_instance_valid(_surface) or not at.is_finite():
  clear()
  return
 if surface_radius>0. and age>=.035 and age<LIFETIME:
  # Snapshot the old packet at its OWN hit and age; do not reset it when the
  # fish breaks the surface nearby. Fixed cost even under repeated tugs.
  _tail_age=age
  _tail=Vector4(_origin.x,_origin.y,_tail_age/LIFETIME,surface_radius)
  _surface.set_shader_parameter(TAIL,_tail)
  _surface.set_shader_parameter(TAIL_FRAME,Vector4(_axis.x,_axis.y,_flow.x,_flow.y))
  _surface.set_shader_parameter(TAIL_STRENGTH,_strength)
 if is_inside_tree():global_position=at
 else:position=at
 _origin=Vector2(at.x,at.z)
 surface_radius=radius
 age=0.
 _flow=flow.limit_length(MAX_DRIFT) if flow.is_finite() else Vector2.ZERO
 _axis=heading.normalized() if heading.is_finite() and heading.length_squared()>.000001 else Vector2.ZERO
 _strength=clampf(strength,0.,1.)
 _surface.set_shader_parameter(DRIFT,_flow)
 _surface.set_shader_parameter(AXIS,_axis)
 _surface.set_shader_parameter(STRENGTH,_strength)
 _publish()
 show()

func step(seconds: float) -> void:
 if seconds<=0. or not is_finite(seconds) or not is_instance_valid(_surface):return
 if _tail_age<LIFETIME:
  _tail_age=minf(LIFETIME,_tail_age+seconds)
  if _tail_age>=LIFETIME:_clear_tail()
  else:
   _tail.z=_tail_age/LIFETIME
   _surface.set_shader_parameter(TAIL,_tail)
 if _coast_age<WAKE_COAST:
  _coast_age=minf(WAKE_COAST,_coast_age+seconds)
  if _coast_age>=WAKE_COAST:_clear_coast()
  else:
   var waning:=_coast
   waning.w*=1.-smoothstep(0.,1.,_coast_age/WAKE_COAST)
   _surface.set_shader_parameter(&"fish_wash",waning)
 if surface_radius<=0.:return
 age=minf(LIFETIME,age+seconds)
 if age>=LIFETIME:_clear_contact()
 else:_publish()

func _publish() -> void:
 _surface.set_shader_parameter(CONTACT,Vector4(_origin.x,_origin.y,age/LIFETIME,surface_radius))

# Fish-wake head follows an animal in the topmost layer only. Leave a single
# short, decaying piece of the old track on a dive; it must not follow the fish.
func trail(at: Vector2,velocity: Vector2,radius: float,strength: float) -> void:
 if not is_instance_valid(_surface) or not at.is_finite() or not velocity.is_finite() or not is_finite(radius) or not is_finite(strength) or radius<.08 or strength<=0. or velocity.is_zero_approx():
  release_trail()
  return
 _trail_head=Vector4(at.x,at.y,minf(radius,.86),clampf(strength,0.,1.))
 _trail_axis=velocity.normalized()
 _surface.set_shader_parameter(&"fish_trail",_trail_head)
 _surface.set_shader_parameter(&"fish_heading",_trail_axis)
 _trailing=true

func release_trail() -> void:
 if not _trailing:return
 if is_instance_valid(_surface):
  _coast=_trail_head
  _coast_age=0.
  _surface.set_shader_parameter(&"fish_wash",_coast)
  _surface.set_shader_parameter(&"fish_wash_axis",_trail_axis)
  _surface.set_shader_parameter(&"fish_trail",Vector4.ZERO)
  _surface.set_shader_parameter(&"fish_heading",Vector2.ZERO)
 _trailing=false

func _clear_coast() -> void:
 if _coast.z>0. and is_instance_valid(_surface):
  _surface.set_shader_parameter(&"fish_wash",Vector4.ZERO)
  _surface.set_shader_parameter(&"fish_wash_axis",Vector2.ZERO)
 _coast_age=WAKE_COAST
 _coast=Vector4.ZERO

func clear_trail() -> void:
 if _trailing and is_instance_valid(_surface):
  _surface.set_shader_parameter(&"fish_trail",Vector4.ZERO)
  _surface.set_shader_parameter(&"fish_heading",Vector2.ZERO)
 _trailing=false
 _clear_coast()

# Subtle centimetre-scale bow at a moving surface float. No timer/pulses
# when waiting, and no ring under an airborne float or submerged sinker.
func skim(at: Vector2,velocity: Vector2,wet_radius: float,in_contact: bool) -> void:
 var speed:=velocity.length()
 if not in_contact or not is_instance_valid(_surface) or not at.is_finite() or not velocity.is_finite() or not is_finite(wet_radius) or wet_radius<.035 or speed<=.042:
  clear_skim()
  return
 var radius:=minf(.09,wet_radius)
 _surface.set_shader_parameter(&"float_skim",Vector4(at.x,at.y,radius,smoothstep(.042,.30,speed)))
 _surface.set_shader_parameter(&"skim_axis",velocity/speed)
 _skimming=true

func clear_skim() -> void:
 if _skimming and is_instance_valid(_surface):
  _surface.set_shader_parameter(&"float_skim",Vector4.ZERO)
  _surface.set_shader_parameter(&"skim_axis",Vector2.ZERO)
 _skimming=false

func clear() -> void:
 clear_skim()
 clear_trail()
 _clear_tail()
 _clear_contact()

func _clear_tail() -> void:
 if _tail.w>0. and is_instance_valid(_surface):
  _surface.set_shader_parameter(TAIL,Vector4.ZERO)
  _surface.set_shader_parameter(TAIL_FRAME,Vector4.ZERO)
  _surface.set_shader_parameter(TAIL_STRENGTH,0.)
 _tail_age=LIFETIME
 _tail=Vector4.ZERO

func _clear_contact() -> void:
 if surface_radius>0. and is_instance_valid(_surface):
  _surface.set_shader_parameter(CONTACT,Vector4.ZERO)
  _surface.set_shader_parameter(AXIS,Vector2.ZERO)
  _surface.set_shader_parameter(DRIFT,Vector2.ZERO)
  _surface.set_shader_parameter(STRENGTH,0.)
 age=LIFETIME
 surface_radius=0.
 hide()

func _exit_tree() -> void:
 clear()
