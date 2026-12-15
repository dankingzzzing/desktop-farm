extends "res://combat/maps/checkpoint_layout.gd"

@export var terrace := false

func _ready() -> void:
	var edge_tint := Color("#80927e") if terrace else Color("#ac8c68")
	var lane_tint := Color("#718681") if terrace else Color("#877969")
	for i in PROFILE.size()-1:
		_strip(-24,-5,PROFILE[i],PROFILE[i+1],edge_tint)
		_strip(-5,5,PROFILE[i],PROFILE[i+1],lane_tint)
		_strip(5,24,PROFILE[i],PROFILE[i+1],edge_tint)
	for side in [-1.0,1.0]:
		_box(Vector3(side*24,1.4,-38),Vector3(0.5,5.6,92),STONE)
	_box(Vector3(0,1.2,8),Vector3(48,3,0.45),STONE)
	_box(Vector3(0,2.9,-84),Vector3(48,3,0.45),STONE)
	_build_parking()
	if terrace:
		for z in [-14,-26,-39,-53]:
			_prop(-8,z,Vector3(6,1.8,3.5),STONE)
			_prop(9,z+4,Vector3(4,2.4,4),WALL)
		for side in [-1,1]:
			_prop(side * 13,-71,Vector3(4,2.4,5),METAL)
	else:
		for i in 5:
			var side := -1.0 if i % 2 == 0 else 1.0
			_prop(side * 8,-12-i*10,Vector3(9,1.15,3.2),CARGO)
		for side in [-1,1]:
			_prop(side * 14,-72,Vector3(3,1.6,8),WALL)

	if terrace:
		_build_lunar_perimeter()
	else:
		_build_industrial_annex()

func _build_industrial_annex() -> void:
	for side in [-1.0, 1.0]:
		for z in [-16.0, -41.0, -62.0]:
			_through_platform(side * 20.0, z, 3.5, 4.0, 0.75, 3.0, METAL)
			_prop(side * 22.0, z - 2.0, Vector3(0.55, 3.4, 0.55), WALL)
			_box(Vector3(side * 21.0, ground_height(z) + 3.4, z), Vector3(3.8, 0.6, 5.4), METAL, false)

func _build_lunar_perimeter() -> void:
	_gateway(0.0, -60.0, 7.0, 3.6, STONE)
	_sign("月纹封印", Vector3(0, 0, -60.0), Color("#e4dbad"))
	_box(Vector3(0, ground_height(-67.0) + 0.025, -67.0), Vector3(1.2, 0.05, 9.0), TRIM, false)
	for side in [-1.0, 1.0]:
		for z in [-22.0, -47.0, -65.0, -76.0]:
			_prop(side * 20.0, z, Vector3(1.8, 0.4, 1.8), WALL)
			_prop(side * 20.0, z, Vector3(0.95, 3.5, 0.95), STONE)
			_box(Vector3(side * 20.0, ground_height(z) + 3.3, z), Vector3(1.3, 0.3, 1.3), TRIM, false)
