extends RefCounted

# Standalone integration ledger. It is never attached to the Farm autoload.
const Maps := ["res://combat/maps/checkpoint_expedition.tscn",
	"res://combat/maps/map02_test.tscn", "res://combat/maps/map03_test.tscn"]
const Rewards := [30, 45, 65]
const Profile = preload("res://combat/weapon_profile.gd")

var path := ""
var data := {"coins": 0, "unlocked": 1, "cleared": [], "stock": [5, 4, 4], "delivery": 3,
	"orders": {"story":false, "daily":false}, "active": {}, "completed": {}}

func weapons() -> Dictionary:
	return {"long": Profile.new(), "short": preload("res://combat/test_secondary_weapon.tres")}

func open(file: String) -> bool:
	path = file
	if not FileAccess.file_exists(path):
		return true
	var stream := FileAccess.open(path, FileAccess.READ)
	if not stream:
		return false
	var stored: Variant = stream.get_var(false)
	stream.close()
	if not stored is Dictionary or not data.keys().all(func(key): return stored.has(key)):
		return false
	data = stored
	if not data.active.is_empty():
		return settle(data.active.id, "interrupted") != {}
	return true

func _commit(next: Dictionary) -> bool:
	if not path.is_empty():
		var stage := path + ".pending"
		var stream := FileAccess.open(stage, FileAccess.WRITE)
		if not stream:
			return false
		stream.store_var(next, false)
		stream.flush()
		var code := stream.get_error()
		stream.close()
		if code != OK or DirAccess.rename_absolute(stage, path) != OK:
			return false
	data = next
	return true

func begin(map_index: int, order: String, gear: Array, slots: Array) -> String:
	if not data.active.is_empty() or map_index < 0 or map_index >= mini(Maps.size(), data.unlocked):
		return ""
	if order not in ["free", "story", "daily"] or (order != "free" and (data.orders[order] or data.delivery < 1)):
		return ""
	if order == "story" and map_index != 0:
		return ""
	var owned := weapons()
	if gear.is_empty() or gear.size() > 2 or not gear.all(func(key): return owned.has(key)):
		return ""
	if gear.size() == 2 and gear[0] == gear[1]:
		return ""
	if slots.size() != 3:
		return ""
	var next := data.duplicate(true)
	for i in 3:
		if not slots[i] is Dictionary:
			return ""
		var row: Dictionary = slots[i]
		var dish: int = row.get("dish", -1)
		var count: int = row.get("count", -1)
		if dish < 0 or dish >= 3 or count < 0 or count > 3 or row.get("stars", 0) != [1, 2, 3][dish] or next.stock[dish] < count:
			return ""
		next.stock[dish] -= count
	if order != "free":
		next.delivery -= 1
	var id := Crypto.new().generate_random_bytes(16).hex_encode()
	next.active = {"id":id,"map":map_index,"order":order,"gear":gear.duplicate(),"slots":slots.duplicate(true),
		"initial_counts": slots.map(func(row): return row.count)}
	return id if _commit(next) else ""

func consume(id: String, slot: int) -> bool:
	if data.active.get("id") != id or slot < 0 or slot > 2 or data.active.slots[slot].count <= 0:
		return false
	var next := data.duplicate(true)
	next.active.slots[slot].count -= 1
	return _commit(next)

func settle(id: String, outcome: String) -> Dictionary:
	if id.is_empty():
		return {}
	if data.completed.has(id):
		return data.completed[id].duplicate()
	if data.active.get("id") != id or outcome not in ["success","retreated","abandoned","defeated","load_failed","interrupted"]:
		return {}
	var next := data.duplicate(true)
	var run: Dictionary = next.active
	for row in run.slots:
		next.stock[row.dish] += row.count
	var map_reward := 0
	var order_reward := 0
	var first := false
	if outcome == "success":
		map_reward = Rewards[run.map]
		first = not next.cleared.has(run.map)
		if first:
			next.cleared.append(run.map)
			next.unlocked = maxi(next.unlocked, mini(Maps.size(), run.map + 2))
		if run.order != "free":
			order_reward = 20
			next.orders[run.order] = true
	elif outcome != "defeated" and run.order != "free":
		next.delivery += 1
	next.coins += map_reward + order_reward
	var summary := {"outcome":outcome,"map_reward":map_reward,"order_reward":order_reward,"first":first,
		"order":run.order,"delivery_lost":int(outcome == "defeated" and run.order != "free")}
	summary["returned_counts"] = [0, 0, 0]
	if run.has("initial_counts"):
		summary["consumed_counts"] = [0, 0, 0]
	for index in run.slots.size():
		var row: Dictionary = run.slots[index]
		summary.returned_counts[row.dish] += row.count
		if summary.has("consumed_counts"):
			summary.consumed_counts[row.dish] += run.initial_counts[index] - row.count
	next.active = {}
	next.completed[id] = summary
	return summary.duplicate() if _commit(next) else {}
