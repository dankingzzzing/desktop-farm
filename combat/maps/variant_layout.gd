extends "res://combat/maps/checkpoint_layout.gd"

@export var terrace := false

func _ready() -> void:
	var edge_tint := Color("#80927e") if terrace else Color("#ac8c68")
	var lane_tint := Color("#718681") if terrace else Color("#877969")
	for i in PROFILE.size()-1:
		_strip(-18,-5,PROFILE[i],PROFILE[i+1],edge_tint)
		_strip(-5,5,PROFILE[i],PROFILE[i+1],lane_tint)
		_strip(5,18,PROFILE[i],PROFILE[i+1],edge_tint)
	for side in [-1.0,1.0]:
		_box(Vector3(side*18,1.4,-38),Vector3(0.5,5.6,92),STONE)
	_box(Vector3(0,1.2,8),Vector3(36,3,0.45),STONE)
	_box(Vector3(0,2.9,-84),Vector3(36,3,0.45),STONE)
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
