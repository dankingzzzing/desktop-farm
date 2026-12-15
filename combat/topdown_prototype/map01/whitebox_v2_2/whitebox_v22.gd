extends "res://combat/topdown_prototype/map01/whitebox_v2_1/whitebox_v21.gd"

const ArtCampus := preload("res://combat/topdown_prototype/map01/whitebox_v2_2/layout_v22.gd")

func build_map() -> void:
	spawn = Vector3(0,.04,32)
	site.build("industrial")
	site.follow_bounds = Rect2(-37,-38,74,73)
	site.camera.far = 220
	var world: Environment = site.camera.environment
	world.background_color = Color("#a7b6a8")
	world.ambient_light_color = Color("#cbdcdb")
	world.ambient_light_energy = .44
	world.tonemap_mode = Environment.TONE_MAPPER_ACES
	world.tonemap_exposure = .97
	world.fog_light_color = Color("#9db6a4")
	world.fog_density = .0011
	world.ssao_enabled = true
	world.ssao_radius = .24
	world.ssao_intensity = .72
	world.adjustment_enabled = true
	world.adjustment_saturation = .93
	var sun := site.get_child(0) as DirectionalLight3D
	sun.rotation_degrees = Vector3(-48,-142,0)
	sun.light_color = Color("#fff1cd")
	sun.light_energy = 1.18
	sun.light_angular_distance = .9
	sun.shadow_normal_bias = .32
	sun.directional_shadow_max_distance = 82.0
	sun.directional_shadow_blend_splits = true
	site.add_child(ArtCampus.new())

func _ready() -> void:
	super._ready()
	var halo := OmniLight3D.new()
	halo.light_color = Color("#a6dac4")
	halo.light_energy = .31
	halo.omni_range = 4.4
	halo.shadow_enabled = false
	halo.position = run.portal + Vector3.UP*1.05
	add_child(halo)
	var dust := GPUParticles3D.new()
	var drift := ParticleProcessMaterial.new()
	drift.direction = Vector3.UP
	drift.gravity = Vector3.ZERO
	drift.initial_velocity_min = .16
	drift.initial_velocity_max = .48
	drift.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_SPHERE
	drift.emission_sphere_radius = .73
	var sparkle := SphereMesh.new()
	sparkle.radius = .025
	sparkle.height = .05
	sparkle.radial_segments = 6
	sparkle.rings = 3
	var light := StandardMaterial3D.new()
	light.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	light.albedo_color = Color("#a6dac4")
	sparkle.material = light
	dust.position = run.portal+Vector3.UP*.73
	dust.amount = 12
	dust.lifetime = 2.2
	dust.process_material = drift
	dust.draw_pass_1 = sparkle
	dust.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(dust)
