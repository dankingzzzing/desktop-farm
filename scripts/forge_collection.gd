extends RefCounted
## A mount stores a reference to a finished, owned sword. It is never another item.
const SLOT_COUNT := 6
const KEY := "wall_mounts"

static func _arm(farm: Node) -> Dictionary:
 return farm.smithy.state(farm).get("armory", {})

static func _clean(arm: Dictionary) -> Array[String]:
 var result: Array[String] = []
 result.resize(SLOT_COUNT)
 result.fill("")
 if arm.get("version") != 1 or not arm.get("items") is Dictionary: return result
 var saved: Variant = arm.get(KEY)
 if not saved is Array: return result
 for i in mini(SLOT_COUNT, saved.size()):
  var uid: Variant = saved[i]
  if uid is String and not uid.is_empty() and not result.has(uid) and arm.items.has(uid):
   var piece: Variant = arm.items[uid]
   if piece is Dictionary and piece.get("uid") == uid:
    result[i] = uid
 return result

static func _store(arm: Dictionary, mounted: Array[String]) -> void:
 if mounted.all(func(uid: String) -> bool: return uid.is_empty()):
  arm.erase(KEY)
 else:
  arm[KEY] = mounted

static func normalize(arm: Dictionary) -> void:
 if arm.has(KEY) and arm.get("version") == 1: _store(arm, _clean(arm))

static func slots(farm: Node) -> Array[String]:
 return _clean(_arm(farm))

static func item_at(farm: Node, slot: int) -> Dictionary:
 if slot < 0 or slot >= SLOT_COUNT: return {}
 var arm := _arm(farm)
 var uid := _clean(arm)[slot]
 if uid.is_empty(): return {}
 return arm.items[uid].duplicate(true)

static func _commit(farm: Node, arm: Dictionary, mounted: Array[String]) -> bool:
 var before: Variant = arm.get(KEY)
 _store(arm, mounted)
 if not farm.save_game():
  restore(arm, before)
  return false
 farm.changed.emit()
 return true

static func place(farm: Node, slot: int, uid: String) -> bool:
 if slot < 0 or slot >= SLOT_COUNT or uid.is_empty(): return false
 var arm := _arm(farm)
 if arm.get("version") != 1 or not arm.get("items") is Dictionary: return false
 var piece: Variant = arm.items.get(uid)
 if not piece is Dictionary or piece.get("uid") != uid or piece.get("phase") != "finished": return false
 var mounted := _clean(arm)
 if mounted[slot] == uid: return true
 var previous_slot := mounted.find(uid)
 if previous_slot >= 0: mounted[previous_slot] = ""
 mounted[slot] = uid
 return _commit(farm, arm, mounted)

static func take_down(farm: Node, slot: int) -> bool:
 if slot < 0 or slot >= SLOT_COUNT: return false
 var arm := _arm(farm)
 var mounted := _clean(arm)
 if mounted[slot].is_empty(): return false
 mounted[slot] = ""
 return _commit(farm, arm, mounted)

## Called BEFORE removing the real item, inside the caller's existing save transaction.
static func detach(arm: Dictionary, uid: String) -> void:
 if not arm.has(KEY): return
 var mounted := _clean(arm)
 var index := mounted.find(uid)
 if index != -1:
  mounted[index] = ""
  _store(arm, mounted)

## _store replaces its Array instead of mutating it; old reference suffices for rollback.
static func restore(arm: Dictionary, previous: Variant) -> void:
 if previous == null: arm.erase(KEY)
 else: arm[KEY] = previous
