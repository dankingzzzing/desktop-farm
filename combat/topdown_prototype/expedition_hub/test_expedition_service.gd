extends RefCounted

const Weapon := preload("res://combat/weapon_profile.gd")
const RecoverySword := preload("res://combat/test_secondary_weapon.tres")
const Supplies := preload("res://combat/maps/expedition_supplies.gd")

# Replace this isolated provider at the host boundary when formal inventory is wired.
var unlocked := PackedInt32Array([0,1,2])
var _serial := 0
var _active: Dictionary = {}
var _settled: Dictionary = {}

func mission_for(index: int) -> Dictionary:
	return {"id":"survey-map%02d" % (index+1),"label":"勘察并从传送门撤离","map_index":index}

func can_depart(index: int) -> bool:
	return index in unlocked

func equipment() -> Array[Weapon]:
	return [Weapon.new(), RecoverySword]

func begin(index: int, weapon_index: int, counts: PackedInt32Array) -> String:
	var options := equipment()
	if not _active.is_empty() or not can_depart(index) or weapon_index<0 or weapon_index>=options.size() or counts.size()!=Supplies.Recipes.size():
		return ""
	for count in counts:
		if count<0 or count>2:
			return ""
	_serial += 1
	var id := "qa-%06d" % _serial
	_active = {"id":id,"mission":mission_for(index),"weapon":options[weapon_index].weapon_name,"profile":options[weapon_index].duplicate(),
		"reserved":counts.duplicate(),"consumed":PackedInt32Array([0,0,0])}
	return id

func departure_loadout(id: String) -> Dictionary:
	if _active.get("id","")!=id or id.is_empty():
		return {}
	return {"profile":_active["profile"].duplicate(),"counts":_active["reserved"].duplicate()}

func consume(id: String, slot: int) -> bool:
	if _active.get("id","")!=id or slot<0 or slot>=Supplies.Recipes.size():
		return false
	var consumed: PackedInt32Array = _active["consumed"]
	var reserved: PackedInt32Array = _active["reserved"]
	if consumed[slot]>=reserved[slot]:
		return false
	consumed[slot] += 1
	_active["consumed"] = consumed
	return true

func settle(id: String, facts: Dictionary) -> Dictionary:
	if _settled.has(id):
		return _settled[id].duplicate(true)
	if _active.get("id","")!=id or id.is_empty():
		return {}
	var mission: Dictionary = _active["mission"]
	var result := {
		"run_id":id,"map_index":mission["map_index"],"mission_id":mission["id"],"mission_title":mission["label"],
		"outcome":facts["outcome"],"elapsed_seconds":facts.get("elapsed_seconds",0.0),
		"kills":facts.get("kills",0),"damage_taken":facts.get("damage_taken",0),
		"equipment":_active["weapon"],"supplies_consumed":_active["consumed"].duplicate(),
		"rewards":{"status":"pending_balance","items":[]},
	}
	_active = {}
	_settled[id] = result.duplicate(true)
	return result

