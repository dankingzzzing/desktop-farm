extends "res://combat/topdown_prototype/expedition_hub/test_expedition_service.gd"

const SAVE_KEY := "expedition_meals"
const DISHES := ["pumpkin_soup", "pan_fish", "strawberry_milk"]
const LIMIT := 3

var farm: Node

func available(index: int) -> int:
	return int(farm.inventory.get(DISHES[index], 0))

func begin(index: int, weapon_index: int, counts: PackedInt32Array) -> String:
	if not _active.is_empty() or counts.size() != DISHES.size() or not recover(farm):
		return ""
	var total := 0
	for slot in counts.size():
		if counts[slot] < 0 or counts[slot] > mini(2, available(slot)):
			return ""
		total += counts[slot]
	if total > LIMIT:
		return ""
	var id := super.begin(index, weapon_index, counts)
	if id.is_empty() or total == 0:
		return id
	var inventory: Dictionary = farm.inventory.duplicate(true)
	var lots: Dictionary = farm.inventory_lots.duplicate(true)
	var packed := {}
	for slot in counts.size():
		if counts[slot] == 0:
			continue
		var rows: Array = farm.lots.take(DISHES[slot], counts[slot], 1, "", false, true)
		if rows.is_empty():
			farm.inventory = inventory
			farm.inventory_lots = lots
			_active.clear()
			return ""
		packed[DISHES[slot]] = rows
	farm.progress_data[SAVE_KEY] = {"run_id": id, "lots": packed}
	if farm.save_game():
		farm.changed.emit()
		return id
	farm.progress_data.erase(SAVE_KEY)
	farm.inventory = inventory
	farm.inventory_lots = lots
	_active.clear()
	return ""

func consume(id: String, slot: int) -> bool:
	if _active.get("id") != id or slot < 0 or slot >= DISHES.size():
		return false
	var previous: Dictionary = farm.progress_data.get(SAVE_KEY, {})
	if previous.get("run_id") != id:
		return false
	var entry := previous.duplicate(true)
	var rows: Array = entry["lots"].get(DISHES[slot], [])
	if rows.is_empty():
		return false
	rows[0]["qty"] = int(rows[0]["qty"]) - 1
	if rows[0]["qty"] == 0:
		rows.pop_front()
	farm.progress_data[SAVE_KEY] = entry
	if not farm.save_game():
		farm.progress_data[SAVE_KEY] = previous
		return false
	return super.consume(id, slot)

func settle(id: String, facts: Dictionary) -> Dictionary:
	if _settled.has(id):
		return super.settle(id, facts)
	if _active.get("id") != id or id.is_empty():
		return {}
	var taken: PackedInt32Array = _active["reserved"].duplicate()
	var packed: Dictionary = farm.progress_data.get(SAVE_KEY, {}).get("lots", {})
	var left := PackedInt32Array([0, 0, 0])
	for slot in DISHES.size():
		for row: Dictionary in packed.get(DISHES[slot], []):
			left[slot] += int(row["qty"])
	var pending := not recover(farm)
	var result := super.settle(id, facts)
	result["supplies_packed"] = taken
	result["supplies_unused"] = left
	result["supplies_refund_pending"] = pending
	_settled[id] = result.duplicate(true)
	return result

# Called when the trip ends or on farm startup if the last process closed mid-trip.
static func recover(owner: Node) -> bool:
	if not owner.progress_data.has(SAVE_KEY):
		return true
	var entry: Variant = owner.progress_data[SAVE_KEY]
	if not entry is Dictionary or not entry.get("lots") is Dictionary:
		return false
	var inventory: Dictionary = owner.inventory.duplicate(true)
	var lots: Dictionary = owner.inventory_lots.duplicate(true)
	for key in DISHES:
		for row: Dictionary in entry["lots"].get(key, []):
			owner.lots.add(key, int(row["qty"]), row)
	owner.progress_data.erase(SAVE_KEY)
	if owner.save_game():
		owner.changed.emit()
		return true
	owner.progress_data[SAVE_KEY] = entry
	owner.inventory = inventory
	owner.inventory_lots = lots
	return false
