extends Node3D

# A dedicated world-space normal field follows the entire sloped watercourse.
# Each manually emitted impact also emits a small splash at that surface height.
const Layout=preload("res://scripts/ranch_layout.gd")
const Stream=preload("res://scripts/valley_stream.gd")
const BOUNDS:=Rect2(-25,-28,18,36)
var world: Node3D
var splashes: GPUParticles3D
var viewport: SubViewport
var rings: GPUParticles2D
var _rng:=RandomNumberGenerator.new()
var _accumulator:=0.0
var _dry_time:=1.5
var pond_impacts:=0
var stream_impacts:=0
var last_impacts: Array[Vector4]=[]

func setup(land: Node3D,droplets: GPUParticles3D) -> void:
 world=land;splashes=droplets;name="PondAndStreamRainImpacts";_rng.seed=79021
 viewport=SubViewport.new();viewport.name="WaterImpactNormals";viewport.size=Vector2i(1024,2048)
 viewport.disable_3d=true;viewport.render_target_update_mode=SubViewport.UPDATE_ALWAYS;add_child(viewport)
 var neutral:=ColorRect.new();neutral.size=Vector2(viewport.size);neutral.color=Color(.5,.5,0,1);viewport.add_child(neutral)
 rings=GPUParticles2D.new();rings.name="ExpandingSurfaceRings";rings.amount=128;rings.lifetime=1.05
 rings.randomness=.24;rings.emitting=false;rings.visibility_rect=Rect2(-64,-64,1152,2176)
 var process:=ParticleProcessMaterial.new();process.particle_flag_disable_z=true;process.gravity=Vector3.ZERO
 process.scale_min=.55;process.scale_max=1.08
 var growth:=Curve.new();growth.add_point(Vector2(0,.12));growth.add_point(Vector2(.2,.46));growth.add_point(Vector2(1,1.55))
 var scale_texture:=CurveTexture.new();scale_texture.curve=growth;process.scale_curve=scale_texture
 var fade:=Curve.new();fade.add_point(Vector2(0,.3));fade.add_point(Vector2(.1,1));fade.add_point(Vector2(1,0))
 var alpha:=CurveTexture.new();alpha.curve=fade;process.alpha_curve=alpha;rings.process_material=process
 var texture:=GradientTexture2D.new();texture.width=36;texture.height=36
 var gradient:=Gradient.new();gradient.colors=PackedColorArray([Color.WHITE,Color.WHITE]);texture.gradient=gradient;rings.texture=texture
 var material:=ShaderMaterial.new();material.shader=load("res://shaders/ripple_map.gdshader");rings.material=material;viewport.add_child(rings)
 world.water_material.set_shader_parameter("rain_ripple_tex",viewport.get_texture())
 world.water_material.set_shader_parameter("rain_ripple_bounds",Vector4(BOUNDS.position.x,BOUNDS.position.y,BOUNDS.size.x,BOUNDS.size.y))
 world.water_material.set_shader_parameter("has_rain_field",true)

func _impact() -> void:
 var p:=Vector2.ZERO;var y:=Layout.POND_WATER_Y;var stream:=_rng.randf()<.49
 if stream:
  var rows: Array=Stream.data()["samples"]
  var index:=_rng.randi_range(3,rows.size()-17);var a: Dictionary=rows[index];var b: Dictionary=rows[index+1]
  var direction:=Vector2(b["x"]-a["x"],b["z"]-a["z"]).normalized()
  p=Vector2(a["x"],a["z"])+Vector2(direction.y,-direction.x)*_rng.randf_range(-.65,.65)*a["width"]
  y=Stream.sample(p).y;stream_impacts+=1
 else:
  for i in 40:
   p=Layout.POND_CENTRE+Vector2(_rng.randf_range(-3.2,3.2),_rng.randf_range(-3.3,3.3))
   if Layout.pond_distance(p)<-.25:break
  pond_impacts+=1
 if not world.background_land.visible and (p.x< -16.5 or p.y< -13.2):return
 var pixel: Vector2=(p-BOUNDS.position)/BOUNDS.size*Vector2(viewport.size)
 rings.emit_particle(Transform2D(0,pixel),Vector2.ZERO,Color.WHITE,Color(0,0,0,1),GPUParticles2D.EMIT_FLAG_POSITION|GPUParticles2D.EMIT_FLAG_ROTATION_SCALE)
 var impact:=Vector3(p.x,y+.022,p.y)
 for j in 2:
  splashes.emit_particle(Transform3D(Basis.IDENTITY,impact),Vector3(_rng.randf_range(-.16,.16),_rng.randf_range(.38,.76),_rng.randf_range(-.16,.16)),Color.WHITE,Color(0,0,0,1),GPUParticles3D.EMIT_FLAG_POSITION|GPUParticles3D.EMIT_FLAG_VELOCITY)
 last_impacts.append(Vector4(p.x,y,p.y,1.0 if stream else 0.0))
 if last_impacts.size()>128:last_impacts.pop_front()

func tick(delta: float) -> void:
 rings.speed_scale=0.0 if Farm.paused else 1.0
 if not Farm.paused:_dry_time=0.0 if Farm.weather=="rain" else _dry_time+delta
 viewport.render_target_update_mode=SubViewport.UPDATE_DISABLED if Farm.paused or _dry_time>1.4 else SubViewport.UPDATE_ALWAYS
 if Farm.paused:return
 if Farm.weather=="rain":
  _accumulator+=delta*84.0
  while _accumulator>=1.0:
   _impact();_accumulator-=1.0
 else:_accumulator=0.0
