extends Node

const Monster = preload("res://combat/melee_monster.gd")

@export_range(3, 10) var slots_per_ring: int = 6
@export var ring_spacing: float = 1.25
@export var attack_spacing: float = 0.30
@export_range(1, 8) var simultaneous_attacks := 1

var members: Array[Monster] = []
var _slots: Dictionary = {}
var _requests: Dictionary = {}
var _owners: Dictionary = {}
var _last_served: Dictionary = {}
var _clock := 0.0
var _next_attack := 0.0

func _physics_process(delta: float) -> void:
	_clock += delta

func add_member(monster: Monster) -> void:
	if members.has(monster):
		return
	members.append(monster)
	monster.coordinator = self
	monster.state_changed.connect(_on_member_state.bind(monster))
	monster.tree_exiting.connect(_remove_member.bind(monster))
	monster.agent.avoidance_enabled = true
	monster.agent.radius = monster.body_radius()
	monster.agent.neighbor_distance = 2.4
	monster.agent.max_neighbors = 8
	monster.agent.time_horizon_agents = 0.7
	_rebuild_slots()

func reset_group() -> void:
	_owners.clear()
	_requests.clear()
	_last_served.clear()
	_next_attack = _clock
	_rebuild_slots()

func _remove_member(monster: Monster) -> void:
	members.erase(monster)
	_requests.erase(monster)
	_last_served.erase(monster)
	_owners.erase(monster)
	_rebuild_slots()

func _rebuild_slots() -> void:
	var active := members.filter(func(actor): return actor.health > 0)
	active.sort_custom(func(a, b): return _last_served.get(a, -1.0) < _last_served.get(b, -1.0))
	_slots.clear()
	for index in active.size():
		_slots[active[index]] = index

func chase_destination(monster: Monster, target: Vector3) -> Vector3:
	var index: int = _slots.get(monster, 0)
	@warning_ignore("integer_division")
	var ring: int = index / slots_per_ring
	var radius := 1.13 + float(ring) * ring_spacing
	var angle := float(index % slots_per_ring) * TAU / float(slots_per_ring) + float(ring) * 0.31
	return target + Vector3(cos(angle), 0.0, sin(angle)) * radius

func claim_attack(monster: Monster) -> bool:
	if not _slots.has(monster) or _owners.has(monster):
		return false
	_requests[monster] = _clock
	if _owners.size() >= simultaneous_attacks or _clock < _next_attack:
		return false
	var priority: float = _last_served.get(monster, -1.0)
	for candidate in _requests:
		if candidate != monster and _clock - _requests[candidate] < 0.08 and _last_served.get(candidate, -1.0) < priority:
			return false
	_requests.erase(monster)
	_owners[monster] = true
	_last_served[monster] = _clock
	_next_attack = _clock + attack_spacing
	return true

func release_attack(monster: Monster) -> void:
	_requests.erase(monster)
	if _owners.erase(monster):
		_rebuild_slots()

func _on_member_state(state: StringName, monster: Monster) -> void:
	if state == &"defeated":
		_requests.erase(monster)
		_rebuild_slots()
