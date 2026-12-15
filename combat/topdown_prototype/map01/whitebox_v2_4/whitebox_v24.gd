extends "res://combat/topdown_prototype/map01/whitebox_v2_3/whitebox_v23.gd"

const IndustrialArt := preload("res://combat/topdown_prototype/map01/whitebox_v2_4/layout_v24.gd")

func build_map() -> void:
	super.build_map()
	var environment: Environment = site.camera.environment
	environment.ambient_light_color = Color("#eee3ca")
	environment.ambient_light_energy = .57
	environment.tonemap_exposure = 1.02
	environment.fog_density = .00045
	environment.adjustment_saturation = 1.06
	var sun := site.get_child(0) as DirectionalLight3D
	sun.light_color = Color("#fff0d4")
	sun.light_energy = 1.18
	sun.light_angular_distance = 1.55
	var art := IndustrialArt.new()
	site.add_child(art)
	art.decorate(site)
