extends Node

const Monster = preload("res://combat/melee_monster.gd")

@export_range(3, 10) var slots_per_ring: int = 6
@export var ring_spacing: float = 1.25
@export var attack_spacing: float = 0.30

var members: Array[Monster] = []
var _slots: Dictionary = {}
var _clock := 0.0
var _owner: Monster
var _next_attack := 0.0

func _physics_process(delta: float) -> void:
	_clock += delta

func add_member(monster: Monster) -> void:
	members.append(monster)
	monster.coordinator = self
	monster.state_changed.connect(_on_member_state)
	monster.agent.avoidance_enabled = true
	monster.agent.radius = 0.45
	monster.agent.neighbor_distance = 1.9
	monster.agent.max_neighbors = 6
	monster.agent.time_horizon_agents = 0.6
	_rebuild_slots()

func reset_group() -> void:
	_owner = null
	_next_attack = _clock
	_rebuild_slots()

func _rebuild_slots() -> void:
	_slots.clear()
	var index := 0
	for monster in members:
		if is_instance_valid(monster) and monster.health > 0:
			_slots[monster] = index
			index += 1

func chase_destination(monster: Monster, target: Vector3) -> Vector3:
	var index: int = _slots.get(monster, 0)
	@warning_ignore("integer_division")
	var ring: int = index / slots_per_ring
	var radius := 1.13 + float(ring) * ring_spacing
	var angle := float(index % slots_per_ring) * TAU / float(slots_per_ring) + float(ring) * 0.31
	return target + Vector3(cos(angle), 0.0, sin(angle)) * radius

func claim_attack(monster: Monster) -> bool:
	if is_instance_valid(_owner) or _clock < _next_attack:
		return false
	_owner = monster
	return true

func release_attack(monster: Monster) -> void:
	if _owner == monster:
		_owner = null
		_next_attack = _clock + attack_spacing


func _on_member_state(state: StringName) -> void:
	if state == &"defeated":
		_rebuild_slots()
