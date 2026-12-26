extends Node3D

# A cast is a short-lived disturbance on the REAL water material. This node
# only owns its clock and location: it has no mesh, decal, timer or RNG.
const LIFETIME := 1.05
const MAX_RADIUS := .52
const MAX_DRIFT := .15
const CONTACT := &"fishing_contact"
const DRIFT := &"fishing_drift"
const STRENGTH := &"fishing_strength"

var age := LIFETIME
var surface_radius := 0.
var _surface: ShaderMaterial
var _origin := Vector2.ZERO

func setup() -> void:
 name="CastContactWake"
 clear()

func bind_surface(material: ShaderMaterial) -> void:
 if _surface==material:return
 clear()
 _surface=material

func touch(at: Vector3,clearance: float,_gradient: Vector2,flow: Vector2=Vector2.ZERO,strength: float=1.) -> void:
 # clearance bounds the entire disturbance, including the advected portion;
 # slopes and heights come from the receiving mesh, never a second plane.
 var radius:=clampf(clearance*.68,0.,MAX_RADIUS)
 if not is_finite(strength) or strength<=0. or radius<.035 or not is_instance_valid(_surface) or not at.is_finite() or not is_finite(radius):
  clear()
  return
 if is_inside_tree():global_position=at
 else:position=at
 _origin=Vector2(at.x,at.z)
 surface_radius=radius
 age=0.
 _surface.set_shader_parameter(DRIFT,flow.limit_length(MAX_DRIFT) if flow.is_finite() else Vector2.ZERO)
 _surface.set_shader_parameter(STRENGTH,clampf(strength,0.,1.))
 _publish()
 show()

func step(seconds: float) -> void:
 if not visible or seconds<=0. or not is_finite(seconds):return
 age=minf(LIFETIME,age+seconds)
 if age>=LIFETIME:
  _clear_contact()
 else:
  _publish()

func _publish() -> void:
 _surface.set_shader_parameter(CONTACT,Vector4(_origin.x,_origin.y,age/LIFETIME,surface_radius))

var _trailing:=false

func trail(at: Vector2,velocity: Vector2,radius: float,strength: float) -> void:
 if not is_instance_valid(_surface) or radius<.08 or velocity.is_zero_approx():
  clear_trail()
  return
 _surface.set_shader_parameter("fish_trail",Vector4(at.x,at.y,radius,strength))
 _surface.set_shader_parameter("fish_heading",velocity.normalized())
 _trailing=true

func clear_trail() -> void:
 if _trailing and is_instance_valid(_surface):_surface.set_shader_parameter("fish_trail",Vector4.ZERO)
 _trailing=false

func clear() -> void:
 clear_trail()
 _clear_contact()

func _clear_contact() -> void:
 if surface_radius>0. and is_instance_valid(_surface):
  _surface.set_shader_parameter(CONTACT,Vector4.ZERO)
  _surface.set_shader_parameter(DRIFT,Vector2.ZERO)
  _surface.set_shader_parameter(STRENGTH,0.)
 age=LIFETIME
 surface_radius=0.
 hide()

func _exit_tree() -> void:
 clear()