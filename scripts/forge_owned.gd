extends RefCounted
## Persistent ownership for finished pieces. The smithy book is discovery, never inventory.
const Gallery := preload("res://scripts/forge_collection.gd")
const KEY := "armory"
const UID_LIMIT := 9007199254740000
const VERSION := 1

static func _whole(v: Variant, lo: int, hi: int) -> bool:
 if not (v is int or v is float):return false
 return is_finite(float(v)) and float(v)==floorf(float(v)) and float(v)>=lo and float(v)<=hi

static func _valid_uid(uid:String) -> bool:
 if not uid.begins_with("forge-") or not uid.substr(6).is_valid_int():return false
 var sequence:=int(uid.substr(6))
 return sequence>0 and sequence<UID_LIMIT and uid=="forge-%012d"%sequence

static func _valid_piece(farm: Node, uid: String, raw: Variant) -> bool:
 if not _valid_uid(uid) or not (raw is Dictionary):return false
 if raw.get("uid")!=uid or not (raw.get("id") is String) or not farm.smithy.is_formal_series(raw.id):return false
 var cap:int=farm.smithy.COIN_LIMIT if raw.id=="iron" else farm.smithy.SWORD_EVOLUTION_MAX
 if not _whole(raw.get("hits"),0,cap) or not _whole(raw.get("form"),0,10) or int(raw.form)!=farm.smithy.form(raw):return false
 if raw.get("last","")=="shatter" or int(raw.get("strain",0))>=100:return false
 if raw.has("phase") and raw.phase!="finished":return false
 if not (raw.get("giant")==""):return false

 return true

static func setup(farm: Node, previous: Variant) -> void:
 var state: Dictionary=farm.smithy.state(farm)
 var source: Dictionary=previous if previous is Dictionary else {}
 var incoming: Variant=source.get(KEY,{})
 if incoming is Dictionary and _whole(incoming.get("version",0),2,UID_LIMIT):
  # Refuse to downgrade a newer nested inventory format.
  state[KEY]=incoming.duplicate(true)
  return
 var arm: Dictionary=incoming.duplicate(true) if incoming is Dictionary else {}
 var rest: Dictionary=arm.get("unresolved",{}).duplicate(true) if arm.get("unresolved") is Dictionary else {}
 if arm.has("unresolved") and not arm.unresolved is Dictionary:rest["unresolved_original"]=arm.unresolved
 if incoming!=null and not incoming is Dictionary:rest["original_armory"]=incoming
 if not arm.has("version") and not source.is_empty() and not arm.has("pre_inventory_smithy"):
  # Only the pre-upgrade smithy snapshot: never infer possession from sales, codex or legacy aliases.
  var heritage:=source.duplicate(true)
  heritage.erase(KEY)
  if not heritage.is_empty() and heritage!={"draft":{},"book":{}}:arm["pre_inventory_smithy"]=heritage
 var raw_items: Variant=arm.get("items",{})
 var items: Dictionary={}
 var pending: Dictionary=rest.get("items",{}).duplicate(true) if rest.get("items") is Dictionary else {}
 var serial:=int(arm.get("serial",1)) if _whole(arm.get("serial",1),1,UID_LIMIT) else 1
 if raw_items is Dictionary:
  for key in raw_items:
   var row: Variant=raw_items[key]
   var uid:=str(key)
   if _valid_piece(farm,uid,row):
    var canonical:Dictionary=row.duplicate(true)
    for old_key in ["grade","sharp","body","tone","strain","heat","soaks","quenches","finish","quench_checked","meal","meal_left"]:
     canonical.erase(old_key)
    canonical["phase"]="finished"
    canonical["strikes"]=int(row.strikes) if _whole(row.get("strikes"),0,UID_LIMIT) else int(row.hits)
    canonical["value"]=farm.smithy.price(canonical)
    items[uid]=canonical
    serial=maxi(serial,mini(UID_LIMIT,int(uid.substr(6))+1))
   else:pending[uid]=row
 else:rest["items_original"]=raw_items
 if not pending.is_empty():rest["items"]=pending
 # Canonical stock only understands these fields; keep any extras inert instead of applying them.
 var recognized:=[Gallery.KEY,"version","items","serial","unresolved","pre_inventory_smithy","pre_inventory_guild","unparsed_pre_inventory_smithy"]
 var extras: Dictionary=rest.get("armory_extra_fields",{}).duplicate(true) if rest.get("armory_extra_fields") is Dictionary else {}
 for key in arm.keys():
  if key in recognized:continue
  if not extras.has(key):extras[key]=arm[key]
  arm.erase(key)
 if not extras.is_empty():rest["armory_extra_fields"]=extras
 arm.merge({"version":VERSION,"items":items,"serial":serial},true)
 if not rest.is_empty():arm["unresolved"]=rest
 Gallery.normalize(arm)
 state[KEY]=arm

static func _state(farm: Node) -> Dictionary:
 return farm.smithy.state(farm).get(KEY,{})

static func owned_weapons(farm: Node) -> Array:
 var a: Dictionary=_state(farm)
 if a.get("version")!=VERSION:return []
 return a.items.values().duplicate(true)

static func can_convert(farm: Node,uid: String) -> bool:
 var a:=_state(farm)
 if a.get("version")!=VERSION or not a.items.has(uid):return false
 var piece:Variant=a.items[uid]
 return _valid_piece(farm,uid,piece) and piece.id=="iron" and int(piece.hits)==farm.smithy.IRON_MAX

static func eligible_bases(farm: Node) -> Array:
 var result:Array=[]
 var a:=_state(farm)
 if a.get("version")!=VERSION:return result
 for uid in a.items:
  if can_convert(farm,uid):result.append(a.items[uid].duplicate(true))
 return result

static func _reserved(a:Dictionary, uid:String) -> bool:
 return a.get("version")==VERSION and _valid_uid(uid) and int(uid.substr(6))<int(a.serial) and not a.items.has(uid)

static func can_settle_reserved(farm:Node,uid:String) -> bool:
 return _reserved(_state(farm),uid)

static func check_in_flight(farm:Node,source:Dictionary) -> void:
 var a:=_state(farm)
 var state:Dictionary=farm.smithy.state(farm)
 var d:Dictionary=state.draft
 if d.uid is String and farm.smithy.is_branch(str(d.id)) and int(d.hits)>=farm.smithy.IRON_MAX and _reserved(a,d.uid):return
 # No second copy or replacement UID from an ambiguous old/corrupt save.
 if a.get("version")==VERSION:
  var archived:Dictionary=a.get("unresolved",{})
  archived["in_flight_uid_conflict"]=source.duplicate(true)
  a["unresolved"]=archived
  state.draft={}

static func keep(farm: Node,job: Dictionary) -> bool:
 var forge: RefCounted=farm.smithy
 var state: Dictionary=forge.state(farm)
 if job.is_empty() or not is_same(state.draft,job) or not forge.finished(job) or not forge.is_formal_series(forge.family(job)):return false
 var a:=_state(farm)
 if a.get("version")!=VERSION:return false
 var sequence: int=a.serial
 var carried:=job.has("uid")
 if not carried and sequence>=UID_LIMIT:return false
 var uid:=str(job.uid) if carried else "forge-%012d"%sequence
 if a.items.has(uid) or (carried and not _reserved(a,uid)):return false
 var old:=state.duplicate(true)
 var guild:RefCounted=forge.guild
 var guild_state:Dictionary=guild.data(farm)
 var old_xp:int=guild_state.experience
 var item:=job.duplicate(true)
 var app: Dictionary=forge.appraisal(job)
 item.merge({"uid":uid,"form":forge.form(job),"value":app.value,"family":app.family,"kind":app.kind},true)
 if not _valid_piece(farm,uid,item):return false
 forge.record_completion(farm,job)
 a.items[uid]=item
 if not carried:a.serial=sequence+1
 state.draft={}
 guild_state.experience=mini(999999,old_xp+guild.experience_for(app))
 if not farm.save_game():
  guild_state.experience=old_xp
  farm.progress_data[forge.SAVE_KEY]=old
  return false
 farm.changed.emit()
 return true

static func sell_owned_weapon(farm: Node,uid: String) -> bool:
 return _transfer(farm,uid,"sell","")

static func deliver_owned_weapon(farm: Node,uid: String,expected_contract_id: String="") -> bool:
 return _transfer(farm,uid,"contract",expected_contract_id)

static func _transfer(farm: Node,uid:String,mode:String,expected_contract_id:String) -> bool:
 var forge: RefCounted=farm.smithy
 var state:Dictionary=forge.state(farm)
 var a:=_state(farm)
 if a.get("version")!=VERSION or not a.items.has(uid):return false
 var piece:Dictionary=a.items[uid]
 if not _valid_piece(farm,uid,piece):return false
 var guild:RefCounted=forge.guild
 var app:Dictionary=forge.appraisal(piece)
 if mode=="contract":
  var current:Dictionary=guild.active(farm)
  if current.is_empty() or (not expected_contract_id.is_empty() and current.get("contract_id","")!=expected_contract_id):return false
  if not guild.eligible(farm,app):return false
 var old_guild:Dictionary=guild.data(farm).duplicate(true)
 var old:=state.duplicate(true)
 var transfer:Dictionary=guild.receive(farm,app,mode)
 if transfer.is_empty():return false
 var coins:int=farm.coins
 var amount:=int(transfer.coins)
 if amount<0 or coins>forge.COIN_LIMIT-amount:
  farm.progress_data[guild.SAVE_KEY]=old_guild
  return false
 Gallery.detach(a,uid)
 a.items.erase(uid)
 farm.coins=coins+amount
 if not farm.save_game():
  farm.coins=coins
  farm.progress_data[guild.SAVE_KEY]=old_guild
  farm.progress_data[forge.SAVE_KEY]=old
  return false
 farm.changed.emit()
 return true

static func restore_legacy_escrow(farm:Node,source:Variant,old_draft:Variant) -> void:
 const LegacyEscrow:=preload("res://scripts/forge_legacy_escrow.gd")
 LegacyEscrow.restore(farm,source)
 LegacyEscrow.retire_obsolete_draft(farm,old_draft)
