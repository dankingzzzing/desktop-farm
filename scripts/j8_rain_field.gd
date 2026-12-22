extends Node3D
## Three world-space particle bands. No screen overlay, weather RNG, soil or save state.
## Bands follow the active viewport camera, not the farm's default orbit camera.
var land:Node3D
var layers:Array[GeometryInstance3D]=[]
var _processes:Array[ParticleProcessMaterial]=[]
var _inks:Array[ShaderMaterial]=[]
var _direction:=Vector3.INF
var _last_focus:=Vector2.INF
var _last_floor:=0.
const WIDTHS:=[9.,24.,58.]
const DROPS:=[1450,2160,1700]
const LIVES:=[2.5,3.5,5.4]
const STREAKS:=[Vector2(.015,.24),Vector2(.026,.38),Vector2(.048,.56)]
const WINDOWS:=[Vector4(.62,1.85,12.,18.),Vector4(6.,14.,35.,49.),Vector4(22.,39.,81.,108.)]

func setup(world:Node3D,primary:GPUParticles3D)->void:
 name="CameraWeatherBands";land=world
 for i in 3:
  var emitter:GPUParticles3D=primary if i==0 else GPUParticles3D.new()
  var mat:ParticleProcessMaterial
  var ink:ShaderMaterial
  if i==0:
   mat=primary.process_material
   ink=primary.draw_pass_1.material
  else:
   emitter.name="MiddleRain" if i==1 else "DistanceRainCurtain"
   mat=primary.process_material.duplicate()
   mat.sub_emitter_mode=ParticleProcessMaterial.SUB_EMITTER_DISABLED
   emitter.process_material=mat
   ink=primary.draw_pass_1.material.duplicate()
   var quad:=QuadMesh.new();quad.material=ink;emitter.draw_pass_1=quad
   emitter.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
   emitter.emitting=false
   add_child(emitter)
  var width:float=WIDTHS[i]
  emitter.local_coords=false
  emitter.amount=DROPS[i];emitter.lifetime=LIVES[i]
  emitter.fixed_fps=60 if i==0 else 30
  mat.initial_velocity_min=12.;mat.initial_velocity_max=14.
  mat.emission_box_extents=Vector3(width,.65,width)
  emitter.draw_pass_1.size=STREAKS[i]
  ink.set_shader_parameter("eye_range",WINDOWS[i])
  ink.set_shader_parameter("tint",Color(.73,.82,.86,[.41,.42,.34][i]))
  # Bounds cover max horizontal wind across the entire life, including old
  # world-coordinate drops when an emitter advances several metres.
  var drift:=ceilf(14.*float(LIVES[i]))+6.
  emitter.visibility_aabb=AABB(Vector3(-width-drift,-drift-24.,-width-drift),Vector3(2*(width+drift),drift+31.,2*(width+drift)))
  layers.append(emitter);_processes.append(mat);_inks.append(ink)

func track(camera:Camera3D,direction:Vector3,raining:bool,speed:float)->void:
 if not is_instance_valid(camera):return
 if _direction!=direction:
  _direction=direction
  for i in 3:
   _processes[i].direction=direction
   _inks[i].set_shader_parameter("streak_direction",direction)
 var eye:=camera.global_position
 var focus:=Vector2(eye.x,eye.z)
 if not _last_focus.is_finite() or focus.distance_squared_to(_last_focus)>.8:
  _last_focus=focus
  _last_floor=land.walk_height_at(eye.x,eye.z)
 var forward:=-camera.global_basis.z
 var planar:=Vector2(forward.x,forward.z)
 if planar.length_squared()>.001:planar=planar.normalized()
 # An elevated camera sees ground well in front of itself. Mid/far emitters
 # span that sightline; near rain still surrounds the physical eye.
 var look_ahead:=clampf((eye.y-_last_floor)/maxf(.35,-forward.y),5.,29.)
 var wind:=Vector2(direction.x,direction.z)/maxf(.3,-direction.y)
 for i in 3:
  var emitter:GPUParticles3D=layers[i]
  emitter.speed_scale=speed
  if emitter.emitting!=raining:emitter.emitting=raining
  if not raining:continue
  var top:=maxf(_last_floor+[10.,14.,20.][i],eye.y+[5.,7.,10.][i])
  var reference:=lerpf(eye.y,_last_floor,[0.,.55,.85][i])
  var xy:Vector2=focus+planar*(look_ahead*[.14,.82,1.5][i])-wind*(top-reference)
  emitter.global_position=Vector3(xy.x,top,xy.y)
