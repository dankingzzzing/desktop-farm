extends RefCounted

const Recipes := [
	{"name": "暖汤", "heal": 2, "key": "", "strength": 0.0, "duration": 0.0},
	{"name": "炖菜", "heal": 0, "key": "attack", "strength": 0.50, "duration": 12.0},
	{"name": "果饮", "heal": 0, "key": "speed", "strength": 0.20, "duration": 10.0},
]

var authorize: Callable
var recipe_ids := PackedInt32Array([0, 1, 2])
var quantities := PackedInt32Array()
var slot := -1
var stars := Vector3i.ONE
var remaining := 0.0
var buffs: Dictionary = {}

func reset(counts: PackedInt32Array, quality: Vector3i = Vector3i.ONE) -> void:
	quantities = counts.duplicate()
	stars = quality.clamp(Vector3i.ONE, Vector3i(5, 5, 5))
	slot = -1
	remaining = 0
	buffs.clear()

func start(index: int) -> bool:
	if slot >= 0 or index < 0 or index >= quantities.size() or quantities[index] <= 0:
		return false
	slot = index
	remaining = 1.5
	return true

func add_buff(key: String, strength: float, duration: float) -> void:
	if not buffs.has(key) or strength >= buffs[key].strength:
		buffs[key] = {"strength": strength, "left": duration}

func tick(delta: float, actor: Node) -> void:
	for key in buffs.keys():
		buffs[key].left -= delta
		if buffs[key].left <= 0:
			buffs.erase(key)
	actor.supply_attack = 1.0 + float(buffs.get("attack", {}).get("strength", 0.0))
	actor.supply_speed = 1.0 + float(buffs.get("speed", {}).get("strength", 0.0))
	if slot < 0:
		return
	remaining -= delta
	if remaining > 0:
		return
	if authorize.is_valid() and not authorize.call(slot):
		slot = -1
		actor.consuming_supply = false
		return
	var dish: Dictionary = Recipes[recipe_ids[slot]]
	var quality_multiplier := 1.0 + 0.25 * (stars[slot] - 1)
	quantities[slot] -= 1
	slot = -1
	actor.consuming_supply = false
	if dish.heal > 0:
		actor.recover_health(roundi(dish.heal * quality_multiplier))
	if not dish.key.is_empty():
		add_buff(dish.key, dish.strength * quality_multiplier, dish.duration)


func total() -> int:
	var count := 0
	for quantity in quantities:
		count += quantity
	return count
