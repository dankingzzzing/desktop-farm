extends SceneTree
## Real isolated saves and real ownership. A second process uses --cold to verify
## persisted results without relying on live nodes.
const Gallery = preload("res://scripts/forge_collection.gd")
var farm: Node
var forge: RefCounted
var checks := 0
var failures := 0

func _initialize() -> void:
 call_deferred("_run")

func ck(ok: bool, label: String) -> void:
 checks += 1
 if not ok:
  failures += 1
  push_error(label)

func _great() -> bool:
 var odds: Dictionary = forge.odds(forge.draft(farm))
 for s in range(1, 4000):
  forge.rng.seed = s
  var saved: int = forge.rng.state
  var roll: int = forge.rng.randi_range(1, 1000)
  forge.rng.state = saved
  if forge.choose_outcome(odds,roll) == "crit":
   return forge.strike_result(farm).get("last") == "crit"
 return false

func _cold() -> void:
 ck(farm.load_game(false), "cold read from disk")
 var rows: Array = forge.owned_weapons(farm)
 ck(rows.size() == 1 and rows[0].id == "carrot_rapier", "one real carrot sword after restart")
 var mounted := Gallery.slots(farm)
 ck(mounted.count("") == Gallery.SLOT_COUNT-1 and mounted[4] == rows[0].uid, "one corresponding wall reference after restart")
 ck(Gallery.item_at(farm,4) == rows[0], "wall data equals authoritative armory row")
 ck(Gallery.item_at(farm,0).is_empty(), "sold mount empty after restart")

func _run() -> void:
 var args := OS.get_cmdline_user_args()
 farm = root.get_node("Farm")
 if not farm.test_mode or not Array(args).any(func(s):return s.begins_with("--save-dir=")):
  quit(2)
  return
 forge = farm.smithy
 if "--cold" in args:
  _cold()
  print("gallery cold checks=%d failures=%d" % [checks,failures])
  quit(int(failures>0))
  return
 if not DirAccess.get_files_at(farm.save_dir).is_empty():
  quit(2)
  return
 farm.new_farm()
 farm.coins = 999
 farm.seeds = 10
 ck(not forge.state(farm).armory.has(Gallery.KEY) and Gallery.slots(farm).count("") == Gallery.SLOT_COUNT, "old inventory format: all empty, no fabricated items")
 ck(forge.begin(farm,"iron") and forge.complete_treatment(farm,"heat") and forge.complete_treatment(farm,"normalize"), "start real iron forging")
 for i in range(5): ck(_great(), "forge to +9 using stable real RNG")
 ck(forge.request_finish(farm) and forge.complete_treatment(farm,"heat") and forge.complete_treatment(farm,"quench") and forge.store_finished(farm), "finish and keep iron")
 var iron: String = forge.owned_weapons(farm)[0].uid
 ck(forge.begin(farm,"world_tree_blade") and _great() and forge.request_finish(farm) and forge.store_finished(farm), "real owned tree")
 var tree := ""
 for w in forge.owned_weapons(farm):
  if w.id=="world_tree_blade": tree=w.uid
 ck(not tree.is_empty() and tree != iron, "two distinct UIDs")
 var coins_before: int = farm.coins
 var stock_before: Array = forge.owned_weapons(farm)
 ck(not Gallery.place(farm,-1,iron) and not Gallery.place(farm,Gallery.SLOT_COUNT,tree) and not Gallery.place(farm,0,"forge-000000000999"), "bounds & foreign UID rejected")
 ck(Gallery.place(farm,0,iron) and Gallery.place(farm,1,tree),"mount real pieces")
 ck(Gallery.place(farm,1,iron) and Gallery.slots(farm)[0]=="" and Gallery.slots(farm).count(iron)==1 and Gallery.slots(farm).count(tree)==0, "moving/replacing an occupied mount never copies a piece")
 ck(Gallery.take_down(farm,1) and not Gallery.take_down(farm,1), "take down, reject empty")
 ck(farm.coins==coins_before and forge.owned_weapons(farm)==stock_before, "no manufacture, ownership, value or economic changes")
 ck(Gallery.place(farm,0,tree) and Gallery.place(farm,1,iron), "mount for integration cases")
 ck(farm.load_game(false) and Gallery.slots(farm)[0]==tree and Gallery.slots(farm)[1]==iron, "load persisted mounts")
 # Exercise real optimistic write refusal: externally touch just the isolated JSON
 # after last successful read, without changing the data it represents.
 farm.lots.add("carrot",2,{"stars":2})
 ck(farm.save_game(), "prepare rollback")
 var file:=FileAccess.open(farm.save_dir.path_join("farm.json"), FileAccess.READ_WRITE)
 if file == null:
  ck(false,"isolated save unavailable")
  quit(1)
  return
 file.seek_end()
 file.store_string(" ")
 file.close()
 ck(not Gallery.place(farm,3,iron) and Gallery.slots(farm)[1]==iron and Gallery.slots(farm)[3]=="", "failed save rolls back a move")
 ck(not Gallery.take_down(farm,0) and Gallery.slots(farm)[0]==tree,"failed save rolls back removal")
 ck(not forge.sell_owned_weapon(farm,tree) and Gallery.slots(farm)[0]==tree and farm.coins==coins_before, "failed sale restores coin and mount")
 var carrots: int = farm.inventory.get("carrot",0)
 ck(not forge.begin_branch(farm,"carrot_rapier",iron) and Gallery.slots(farm)[1]==iron and farm.inventory.get("carrot",0)==carrots and forge.draft(farm).is_empty(),"failed transmute restores mounted UID, material and draft")
 ck(farm.load_game(false) and forge.owned_weapons(farm).size()==2, "recover unchanged file and both real pieces")
 ck(forge.sell_owned_weapon(farm,tree) and Gallery.item_at(farm,0).is_empty() and forge.owned_weapons(farm).size()==1, "sale clears mount atomically")
 var proceeds: int=farm.coins
 ck(proceeds>coins_before and not forge.sell_owned_weapon(farm,tree) and farm.coins==proceeds, "no repeat sale")
 ck(forge.begin_branch(farm,"carrot_rapier",iron) and forge.draft(farm).uid==iron and Gallery.slots(farm).count("")==Gallery.SLOT_COUNT,"transmute detaches mount; draft exclusively holds UID")
 ck(not Gallery.place(farm,1,iron) and farm.inventory.get("carrot",0)==carrots-1, "unfinished UID may not be mounted; one material consumed")
 ck(forge.request_finish(farm) and forge.complete_treatment(farm,"heat") and forge.complete_treatment(farm,"quench") and forge.store_finished(farm),"keep converted piece")
 ck(Gallery.slots(farm).count("")==Gallery.SLOT_COUNT and Gallery.place(farm,4,iron),"no stale reappearance; explicitly remount converted UID")
 var view:=Gallery.item_at(farm,4)
 view.hits=0
 ck(Gallery.item_at(farm,4).hits==9, "display API does not leak mutable inventory records")
 var malformed:Dictionary=forge.state(farm).armory.duplicate(true)
 malformed[Gallery.KEY]=[iron,iron,"forge-000000000999",{},5,null,iron]
 Gallery.normalize(malformed)
 ck(malformed[Gallery.KEY]==[iron,"","","","",""],"bad, repeated, orphaned and overflow slots sanitized")
 var future:Dictionary={"version":2,"wall_mounts":"future"}
 Gallery.normalize(future)
 ck(future["wall_mounts"]=="future","future armory migration stays read-only")
 print("gallery transaction checks=%d failures=%d" % [checks,failures])
 quit(int(failures>0))
