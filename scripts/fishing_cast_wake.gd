extends MeshInstance3D

# One world-space contact for a real cast landing. No Timer/TIME/wall clock,
# RNG, collision or game signals: unfocused/paused frames cannot age this effect.
const LIFETIME := 1.05
const MAX_RADIUS := .52
var age := LIFETIME
var surface_radius := 0.
var _ink := ShaderMaterial.new()

func setup() -> void:
 name="CastContactWake"
 var sheet:=PlaneMesh.new()
 sheet.size=Vector2(2.,2.)
 mesh=sheet
 _ink.shader=preload("res://scripts/fishing_cast_wake.gdshader")
 material_override=_ink
 cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
 clear()

func touch(at: Vector3,clearance: float,gradient: Vector2) -> void:
 # The footprint stays inside the wet patch; its plane follows creek descent.
 surface_radius=clampf(clearance*.68,0.,MAX_RADIUS)
 if surface_radius<.035:
  clear()
  return
 var dx:=Vector3(1.,gradient.x,0.)*surface_radius
 var dz:=Vector3(0.,gradient.y,1.)*surface_radius
 transform=Transform3D(Basis(dx,dz.cross(dx).normalized(),dz),at)
 age=0.
 _ink.set_shader_parameter("life",0.)
 show()

func step(seconds: float) -> void:
 if not visible:return
 age=minf(LIFETIME,age+maxf(seconds,0.))
 if age>=LIFETIME:
  clear()
  return
 _ink.set_shader_parameter("life",age/LIFETIME)

func clear() -> void:
 age=LIFETIME
 hide()
