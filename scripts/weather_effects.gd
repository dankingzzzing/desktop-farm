extends Node3D
const Layout=preload("res://scripts/ranch_layout.gd")
const Art=preload("res://scripts/art_direction.gd")

var world: Node3D
var residents: Node3D
var rain: GPUParticles3D
var splashes: GPUParticles3D
var impact_field: GPUParticlesCollisionHeightField3D
var drop_process: ParticleProcessMaterial
var drop_material: ShaderMaterial
var puddle_material: ShaderMaterial
var reflection: Node3D
var pond_reflection: Node3D
var ripple_view: SubViewport
var ripple_particles: GPUParticles2D
var foot_ripples: GPUParticles2D
var rain_audio: AudioStreamPlayer
var steps: Array[AudioStreamPlayer3D] = []
var wetness:=0.0
var weather_time:=0.0
var foot_emissions:=0
var patches: Array[Rect2] = []
var _noise_image: Image
var _feet: Dictionary = {}
var _collision_refresh:=0.0
var _last_rain:=false
var _sound_index:=0
var _rng:=RandomNumberGenerator.new()
# Session-only weather renderer; Farm.weather remains the sole simulation authority.
var rain_field:=preload("res://scripts/j8_rain_field.gd").new()
var _sent_surface:=Vector2(-1,-1)
var _miniature:=-1
var _puddle_meshes:Array[MeshInstance3D]=[]
var _outer_puddles:Array[MeshInstance3D]=[]
var _puddles_draw_state:=-1
const RAIN_RECEIVER:=1<<12
var roof_drips: Node3D
var water_impacts: Node3D

func setup(land: Node3D,animals: Node3D) -> void:
	world=land;residents=animals;name="WeatherEffects";_rng.seed=90017
	_rain_particles()
	add_child(rain_field);rain_field.setup(world,rain)
	roof_drips=load("res://scripts/roof_drips.gd").new();add_child(roof_drips);roof_drips.setup(world,splashes)
	_ripples()
	water_impacts=load("res://scripts/water_rain.gd").new();add_child(water_impacts);water_impacts.setup(world,splashes)
	reflection=load("res://scripts/puddle_reflections.gd").new()
	add_child(reflection);reflection.setup(world,residents)
	pond_reflection=load("res://scripts/puddle_reflections.gd").new()
	pond_reflection.render_layer=1<<8
	pond_reflection.capture_bounds=Rect2(-17.5,-14.0,11.0,26.0)
	pond_reflection.pond_actors_only=true
	pond_reflection.mirror=Transform3D(Basis.from_scale(Vector3(1,-1,1)),Vector3(0,Layout.POND_WATER_Y*2,0))
	add_child(pond_reflection);pond_reflection.setup(world,residents)
	pond_reflection.name="PondReflections";pond_reflection.viewport.size=Vector2i(512,288);pond_reflection._frame=2
	world.water_material.set_shader_parameter("surface_reflection",pond_reflection.viewport.get_texture())
	world.water_material.set_shader_parameter("has_scene_reflection",true)
	# water.gdshader fully blends to the analytic sky outside the pond-distance
	# texture. The creek and non-pond materials cannot show the mirror there.
	var pond_bounds:AABB=world.pond_surface.global_transform*world.pond_surface.get_aabb()
	var domain:Rect2=Layout.POND_FIELD_BOUNDS
	pond_reflection.add_receiver(AABB(Vector3(domain.position.x,pond_bounds.position.y,domain.position.y),
		Vector3(domain.size.x,pond_bounds.size.y,domain.size.y)))
	_puddles()
	_audio()
	world.rain=rain

func shutdown() -> void:
	RenderingServer.global_shader_parameter_set("farm_weather_compact",false)
	RenderingServer.global_shader_parameter_set("farm_surface_weather",Vector2.ZERO)
	if rain_audio:rain_audio.stop();rain_audio.stream=null
	for player in steps:player.stop();player.stream=null

func _fade_curve(points: Array) -> CurveTexture:
	var curve:=Curve.new()
	for point in points:curve.add_point(point)
	var texture:=CurveTexture.new();texture.curve=curve
	return texture

func _rain_particles() -> void:
	impact_field=GPUParticlesCollisionHeightField3D.new();impact_field.name="RainTerrainAndRoofCollision"
	# One static height map for the complete playable island and outskirts.
	impact_field.size=Vector3(132,26,118);impact_field.position=Vector3(-6,8,-10)
	impact_field.resolution=GPUParticlesCollisionHeightField3D.RESOLUTION_1024
	_mark_receivers()
	impact_field.heightfield_mask=RAIN_RECEIVER;impact_field.update_mode=GPUParticlesCollisionHeightField3D.UPDATE_MODE_WHEN_MOVED
	add_child(impact_field)
	splashes=GPUParticles3D.new();splashes.name="ImpactSubEmitter"
	splashes.amount=1600;splashes.lifetime=.32;splashes.emitting=false
	splashes.visibility_aabb=AABB(Vector3(-72,-6,-69),Vector3(132,30,118))
	splashes.transform_align=GPUParticles3D.TRANSFORM_ALIGN_Z_BILLBOARD
	var impact:=ParticleProcessMaterial.new();impact.direction=Vector3.UP;impact.spread=64
	impact.initial_velocity_min=.35;impact.initial_velocity_max=1.15;impact.gravity=Vector3(0,-5,0)
	impact.scale_min=.7;impact.scale_max=1.2
	impact.alpha_curve=_fade_curve([Vector2(0,.8),Vector2(.5,.5),Vector2(1,0)])
	splashes.process_material=impact
	var droplet:=QuadMesh.new();droplet.size=Vector2(.035,.055)
	var impact_material:=ShaderMaterial.new();impact_material.shader=load("res://shaders/rain_splash.gdshader");droplet.material=impact_material
	splashes.draw_pass_1=droplet;splashes.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(splashes)
	rain=GPUParticles3D.new();rain.name="DirectionalRaindrops";rain.amount=2600;rain.lifetime=1.65
	rain.position=Vector3(-3,12.2,-7);rain.visibility_aabb=AABB(Vector3(-28,-15,-26),Vector3(56,20,52))
	rain.emitting=false;rain.fixed_fps=60
	drop_process=ParticleProcessMaterial.new();drop_process.emission_shape=ParticleProcessMaterial.EMISSION_SHAPE_BOX
	drop_process.emission_box_extents=Vector3(23,.35,21.5);drop_process.spread=2.0
	drop_process.initial_velocity_min=12;drop_process.initial_velocity_max=14;drop_process.gravity=Vector3(0,-1.5,0)
	drop_process.collision_mode=ParticleProcessMaterial.COLLISION_HIDE_ON_CONTACT
	drop_process.sub_emitter_mode=ParticleProcessMaterial.SUB_EMITTER_AT_COLLISION
	drop_process.sub_emitter_amount_at_collision=3;drop_process.sub_emitter_keep_velocity=false
	rain.process_material=drop_process
	var quad:=QuadMesh.new();quad.size=Vector2(.019,.42)
	drop_material=ShaderMaterial.new();drop_material.shader=load("res://shaders/rain_drop.gdshader");quad.material=drop_material
	rain.draw_pass_1=quad;rain.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(rain)
	rain.sub_emitter=rain.get_path_to(splashes)

func _mark_receivers()->void:
	# Do not render camera-facing tree/crop cards or other VFX as a solid
	# top-down roof. Only real earth/water and architectural meshes catch rain.
	for n:MeshInstance3D in world.ground_root.find_children("*","MeshInstance3D",true,false):
		if n.material_override==world.ground_material:n.layers|=RAIN_RECEIVER
	world.background_land.layers|=RAIN_RECEIVER
	for name_ in ["WildsLake","PondSurface"]:
		var water:MeshInstance3D=world.find_child(name_,true,false)
		if water:water.layers|=RAIN_RECEIVER
	var buildings:Array=world.shelter_nodes.values()+world.pet_home_nodes.values()
	for name_ in ["Farmhouse","FarmWarehouse","Windmill"]:
		var part:=world.get_node_or_null(name_)
		if part:buildings.append(part)
	for building:Node3D in buildings:
		for n:MeshInstance3D in building.find_children("*","MeshInstance3D",true,false):
			if n.mesh:n.layers|=RAIN_RECEIVER

func refresh_collision()->void:
	# Godot 4.7.2 exposes WHEN_MOVED but not a manual heightfield-update
	# method. Alternate a submillimetre offset; absolute bounds never drift.
	impact_field.position.y=8.0005 if impact_field.position.y==8.0 else 8.0

func rain_layers()->Array[GeometryInstance3D]:
	return rain_field.layers

func _ripple_emitter(amount: int,manual: bool) -> GPUParticles2D:
	var emitter:=GPUParticles2D.new();emitter.amount=amount;emitter.lifetime=.95
	emitter.visibility_rect=Rect2(-40,-40,1104,1104);emitter.emitting=not manual
	var process:=ParticleProcessMaterial.new();process.particle_flag_disable_z=true;process.gravity=Vector3.ZERO
	process.emission_shape=ParticleProcessMaterial.EMISSION_SHAPE_BOX
	process.emission_box_extents=Vector3(512,512,0);process.scale_min=.40;process.scale_max=.68
	process.scale_curve=_fade_curve([Vector2(0,.15),Vector2(.18,.5),Vector2(1,1.6)])
	process.alpha_curve=_fade_curve([Vector2(0,0),Vector2(.12,.95),Vector2(1,0)])
	emitter.process_material=process
	var tex:=GradientTexture2D.new();tex.width=32;tex.height=32
	var gradient:=Gradient.new();gradient.colors=PackedColorArray([Color.WHITE,Color.WHITE]);tex.gradient=gradient
	emitter.texture=tex
	var mat:=ShaderMaterial.new();mat.shader=load("res://shaders/ripple_map.gdshader");emitter.material=mat
	ripple_view.add_child(emitter)
	emitter.position=Vector2(512,512) if not manual else Vector2.ZERO
	return emitter

func _ripples() -> void:
	ripple_view=SubViewport.new();ripple_view.name="WaterRippleNormalTexture";ripple_view.size=Vector2i(1024,1024)
	ripple_view.disable_3d=true;ripple_view.render_target_update_mode=SubViewport.UPDATE_DISABLED
	add_child(ripple_view)
	var neutral:=ColorRect.new();neutral.size=Vector2(1024,1024);neutral.color=Color(.5,.5,0,1);ripple_view.add_child(neutral)
	ripple_particles=_ripple_emitter(200,false);ripple_particles.name="RaindropRings"
	foot_ripples=_ripple_emitter(128,true);foot_ripples.name="AnimalFootstepRings"

func _puddles() -> void:
	_noise_image=Image.create(256,256,false,Image.FORMAT_R8)
	var noise:=FastNoiseLite.new();noise.seed=917;noise.frequency=.045;noise.fractal_octaves=3
	for z in 256:
		for x in 256:
			var value:=clampf(.5+noise.get_noise_2d(x,z)*.9,0,1)
			_noise_image.set_pixel(x,z,Color(value,value,value,1))
	puddle_material=ShaderMaterial.new();puddle_material.shader=load("res://shaders/puddle.gdshader")
	puddle_material.set_shader_parameter("puddle_noise",ImageTexture.create_from_image(_noise_image))
	puddle_material.set_shader_parameter("reflection_tex",reflection.viewport.get_texture())
	puddle_material.set_shader_parameter("ripple_tex",ripple_view.get_texture())
	patches.assign([Rect2(-1.15,1.6,1.3,2.8),Rect2(-1.18,5.6,1.36,3.5),Rect2(-1.15,-4.9,1.3,3.5),Rect2(-6.6,.42,3.6,.94),Rect2(2.0,.42,3.8,.94),Rect2(7.57,2.2,.76,4.8),Rect2(7.57,-5.3,.76,3.8),Rect2(-2.72,6.55,1.30,.41),Rect2(3.75,.38,2.25,.54),Rect2(2.17,5.16,1.45,.44),Rect2(-2.5,-6.65,2.6,1.05)])
	# Shallow dips beside the two new workshop entries and the freight approach.
	patches.append_array([Rect2(7.20,10.58,.66,1.50),Rect2(5.93,16.75,.65,1.25),Rect2(6.80,18.60,.68,1.34)])
	for i in patches.size():
		var r:=patches[i]
		var st:=SurfaceTool.new();st.begin(Mesh.PRIMITIVE_TRIANGLES)
		var nx:=ceili(r.size.x/.22);var nz:=ceili(r.size.y/.22)
		for iz in nz:
			for ix in nx:
				for d in [Vector2(0,0),Vector2(1,0),Vector2(1,1),Vector2(0,0),Vector2(1,1),Vector2(0,1)]:
					var uv:=Vector2((ix+d.x)/nx,(iz+d.y)/nz);var p:=r.position+uv*r.size
					st.set_uv(uv);st.set_normal(world.meadow_normal(p.x,p.y));st.add_vertex(world.ground_position(p)+Vector3(0,.017,0))
		var mesh:=MeshInstance3D.new();mesh.name="RainPuddle%d"%i;mesh.mesh=st.commit();mesh.material_override=puddle_material
		mesh.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF;add_child(mesh)
		_puddle_meshes.append(mesh)
		if i>=11:_outer_puddles.append(mesh)
		reflection.add_receiver(mesh.global_transform*mesh.get_aabb())
	_sync_puddle_draws()

func _sync_puddle_draws() -> void:
	# Shader ALPHA is multiplied by wetness exactly: dry patches previously
	# still submitted transparent geometry and sampled the screen for no pixels.
	var draw:bool=wetness>0.
	var state:int=int(draw)+2*int(world._miniature)
	if state==_puddles_draw_state:return
	_puddles_draw_state=state
	for mesh in _puddle_meshes:mesh.visible=draw
	if draw and world._miniature:
		for mesh in _outer_puddles:mesh.visible=false

func _audio() -> void:
	rain_audio=AudioStreamPlayer.new();rain_audio.name="RainAmbience";rain_audio.stream=load("res://assets/audio/rain_loop.wav")
	rain_audio.stream.loop_mode=AudioStreamWAV.LOOP_FORWARD;rain_audio.stream.loop_begin=0;rain_audio.stream.loop_end=rain_audio.stream.get_length()*rain_audio.stream.mix_rate
	rain_audio.volume_db=-80;add_child(rain_audio)
	for i in 4:
		var player:=AudioStreamPlayer3D.new();player.stream=load("res://assets/audio/wet_step.wav");player.volume_db=-16
		player.max_distance=34;player.unit_size=8;add_child(player);steps.append(player)

func is_puddle(point: Vector3) -> bool:
	if wetness<.2:return false
	var p:=Vector2(point.x,point.z)
	for r in patches:
		if not r.has_point(p):continue
		var uv: Vector2=(p-r.position)/r.size
		if maxf(absf(uv.x-.5),absf(uv.y-.5))>.46:continue
		var a:=_noise_image.get_pixel(posmod(int(p.x*.075*256),256),posmod(int(p.y*.075*256),256)).r
		var b:=_noise_image.get_pixel(posmod(int(p.x*.21*256),256),posmod(int(p.y*.21*256),256)).r
		return a*.72+b*.28>lerpf(.96,.39,wetness)
	return false

func emit_splash(point: Vector3) -> void:
	var uv: Vector2=(Vector2(point.x,point.z)-Vector2(-16.5,-13.2))/Vector2(33,26.4)*1024
	foot_ripples.emit_particle(Transform2D(0,uv),Vector2.ZERO,Color.WHITE,Color(0,0,0,1),GPUParticles2D.EMIT_FLAG_POSITION|GPUParticles2D.EMIT_FLAG_ROTATION_SCALE)
	for i in 5:
		splashes.emit_particle(Transform3D(Basis.IDENTITY,point+Vector3(0,.04,0)),Vector3(_rng.randf_range(-.3,.3),.7,_rng.randf_range(-.3,.3)),Color.WHITE,Color(0,0,0,1),GPUParticles3D.EMIT_FLAG_POSITION|GPUParticles3D.EMIT_FLAG_VELOCITY)
	foot_emissions+=1

func emit_footstep(point: Vector3) -> void:
	emit_splash(point)
	if not Farm.muted:
		var player:=steps[_sound_index%steps.size()];_sound_index+=1;player.global_position=point
		player.pitch_scale=_rng.randf_range(.85,1.15);player.play()

var _footstep_scan: float = 0.0

func tick(delta: float) -> void:
	var raining:=Farm.weather=="rain"
	rain.emitting=raining
	var speed_scale:=0.0 if Farm.paused else 1.0
	rain.speed_scale=speed_scale;splashes.speed_scale=speed_scale
	ripple_particles.speed_scale=speed_scale;foot_ripples.speed_scale=speed_scale
	# Start the loop on demand and let the fade finish before releasing its voice.
	if raining and not Farm.muted and not Farm.paused and not rain_audio.has_stream_playback():
		rain_audio.play()
	if rain_audio.stream_paused!=Farm.paused:rain_audio.stream_paused=Farm.paused
	for step in steps:
		step.stream_paused=Farm.paused
		if Farm.muted:step.stop()
	if not Farm.paused:
		weather_time+=delta
		wetness=move_toward(wetness,1.0 if raining else 0.0,delta*(.065 if raining else .018))
		if raining!=_last_rain:_collision_refresh=1.35;_last_rain=raining
		if _collision_refresh>0:
			_collision_refresh-=delta
			if _collision_refresh<=0:refresh_collision()
		_footstep_scan-=delta
		if _footstep_scan<=0.0:
			_footstep_scan=.12
			for animal in residents.get_children():
				var id: int=animal.animal_id
				var previous: Vector3=_feet.get(id,animal.position)
				if previous.distance_to(animal.position)>.27 and is_puddle(animal.position):emit_footstep(animal.position);_feet[id]=animal.position
				elif not is_puddle(animal.position):_feet[id]=animal.position
	var angle:=deg_to_rad(clampf(Farm.rain_direction,-55,55))
	var direction:=Vector3(sin(angle),-cos(angle),.06).normalized()
	var mini:int=int(world._miniature)
	if mini!=_miniature:
		_miniature=mini
		RenderingServer.global_shader_parameter_set("farm_weather_compact",bool(mini))
		refresh_collision()
	_sync_puddle_draws()
	rain_field.track(get_viewport().get_camera_3d(),direction,raining,speed_scale)
	var surface:=Vector2(wetness,1.0 if raining else 0.0)
	if surface!=_sent_surface:
		RenderingServer.global_shader_parameter_set("farm_surface_weather",surface)
		_sent_surface=surface
	var daylight:=Art.daylight(Farm.minute/60.0)
	roof_drips.tick(delta,daylight)
	water_impacts.tick(delta)
	world.ground_material.set_shader_parameter("wetness",wetness)
	world.grass_material.set_shader_parameter("wetness",wetness)
	if world.forest_grass_material:world.forest_grass_material.set_shader_parameter("wetness",wetness)
	puddle_material.set_shader_parameter("wetness",wetness)
	puddle_material.set_shader_parameter("weather_time",weather_time)
	puddle_material.set_shader_parameter("daylight",daylight)
	puddle_material.set_shader_parameter("sky_colour",Color("283b54").lerp(Color("8da6b4"),daylight).lerp(world.environment.fog_light_color,.60))
	ripple_particles.emitting=raining
	ripple_view.render_target_update_mode=SubViewport.UPDATE_ALWAYS if wetness>.05 and not Farm.paused else SubViewport.UPDATE_DISABLED
	reflection.tick(wetness,daylight)
	pond_reflection.tick(1.0,daylight)
	var volume:= -80.0 if Farm.muted or not raining else -18.0
	rain_audio.volume_db=-80.0 if Farm.muted else move_toward(rain_audio.volume_db,volume,delta*34)
	if rain_audio.has_stream_playback() and volume<=-80. and rain_audio.volume_db<=-80.:rain_audio.stop()
