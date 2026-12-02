extends "res://combat/prototype_room.gd"

const Monster = preload("res://combat/melee_monster.gd")
const MonsterScene = preload("res://combat/melee_monster.tscn")
const Coordinator = preload("res://combat/group_coordinator.gd")

@export_range(1, 30) var monster_count := 5
@export_range(1, 8) var simultaneous_attacks := 1
@export var attack_spacing := 0.30

var spawned: Array[Monster] = []
var group: Coordinator

func _ready() -> void:
	player.position = Vector3(0, 0.03, 0)
	super._ready()
	group = Coordinator.new()
	group.attack_spacing = attack_spacing
	group.simultaneous_attacks = simultaneous_attacks
	add_child(group)
	spawned.append(monster as Monster)
	group.add_member(spawned[0])
	for z in [-3.8, -2.45, -1.1, 0.25, 1.60, 2.95, 4.3]:
		for x in [-4.9, -3.4, -1.9, -0.4, 1.1, 2.6, 4.15, 5.25]:
			if spawned.size() >= monster_count:
				return
			var point := Vector3(x, 0.03, z)
			if Vector2(x,z).length() < 1.55 or point.distance_to(monster.position) < 1.15 or point.distance_to(target.position) < 1.1:
				continue
			if x > 1.1 and x < 3.7 and z > 1.1 and z < 2.5:
				continue
			var actor := MonsterScene.instantiate() as Monster
			actor.position = point
			add_child(actor)
			actor.player = player
			spawned.append(actor)
			group.add_member(actor)

func reset_room() -> void:
	super.reset_room()
	for actor in spawned:
		if actor != monster:
			actor.reset_monster()
	group.reset_group()
