extends RefCounted
## One-time import of pre-rework escrow; no time, fees, pricing, RNG or auction runtime.
## Migration is in memory as a part of ordinary load; the next atomic farm save persists
## the archive, restored items and coins together (or none on failure).
const ARCHIVE_KEY := "retired_smithy_escrow_v1"
const MAX_EXACT := 9007199254740991

static func _int_value(value:Variant,lo:int,hi:int) -> int:
 if not (value is int or value is float):return -1
 if not is_finite(float(value)) or floorf(float(value))!=float(value) or float(value)<lo or float(value)>hi:return -1
 return int(value)

static func restore(farm:Node,source:Variant) -> void:
 if not source is Dictionary or farm.progress_data.has(ARCHIVE_KEY):return
 var rows:Variant=source.get("lots",[])
 var history:Variant=source.get("history",[])
 if rows is Array and rows.is_empty() and history is Array and history.is_empty():return
 var archive:Dictionary={"version":1,"source":{},"resolutions":[],"credit":0,"unresolved_credit":0}
 for key in ["lots","history","serial"]:
  if source.has(key):archive.source[key]=source[key]
 farm.progress_data[ARCHIVE_KEY]=archive
 if not rows is Array:return
 var forge:RefCounted=farm.smithy
 var arm:Dictionary=forge.state(farm).get("armory",{})
 var history_ids:Dictionary={}
 if history is Array:
  for record in history:
   if record is Dictionary:
    var number:=_int_value(record.get("number"),1,MAX_EXACT)
    if number>=0:history_ids[number]=true
 var seen:Dictionary={}
 var conflicts:Dictionary={}
 var used_uids:Dictionary={}
 var repeated_uids:Dictionary={}
 var largest_reserved:=0
 for row in rows:
  if not row is Dictionary:continue
  var number:=_int_value(row.get("number"),1,MAX_EXACT)
  if number<1:continue
  if seen.has(number) and row!=seen[number]:conflicts[number]=true
  seen[number]=row
  var uid:String=str(row.get("uid",""))
  if forge.Armory._valid_uid(uid):
   if used_uids.has(uid) and used_uids[uid]!=number:repeated_uids[uid]=true
   used_uids[uid]=number
   largest_reserved=maxi(largest_reserved,int(uid.substr(6)))
 var processed:Dictionary={}
 for index in rows.size():
  var row:Variant=rows[index]
  var result:Dictionary={"index":index,"action":"unresolved"}
  archive.resolutions.append(result)
  if not row is Dictionary:
   result.reason="malformed_row"
   continue
  var number:=_int_value(row.get("number"),1,MAX_EXACT)
  result["number"]=number
  if number<1 or conflicts.has(number):
   result.reason="ambiguous_lot_number"
   continue
  if processed.has(number):
   result.action="duplicate_lot"
   continue
  processed[number]=true
  if row.get("status","") not in ["listed","unsold"] or history_ids.has(number):
   result.action="history_only"
   continue
  var old_uid:String=str(row.get("uid",""))
  if (row.has("uid") and not forge.Armory._valid_uid(old_uid)) or repeated_uids.has(old_uid):
   result.reason="ambiguous_uid"
   continue
  if arm.get("version")!=forge.Armory.VERSION:
   result.reason="unknown_armory_version"
   continue
  if not old_uid.is_empty() and (arm.items.has(old_uid) or forge.draft(farm).get("uid","")==old_uid):
   result.action="uid_already_owned_or_in_use"
   continue
  var item:=_identify(forge,row)
  if not item.is_empty():
   var uid:=old_uid
   if uid.is_empty():
    var serial:=maxi(int(arm.serial),largest_reserved+1)
    if serial>=forge.Armory.UID_LIMIT:
     result.reason="uid_range_exhausted"
     continue
    uid="forge-%012d"%serial
   if arm.items.has(uid):
    result.reason="uid_collision"
    continue
   item.uid=uid
   if not forge.Armory._valid_piece(farm,uid,item):
    result.reason="invalid_recovered_piece"
    continue
   arm.items[uid]=item
   arm.serial=maxi(int(arm.serial),int(uid.substr(6))+1)
   result.merge({"action":"restored_to_armory","uid":uid,"id":item.id,"hits":item.hits},true)
   continue
  # Old buyback (sell_unsold) used exactly the stored lot value. This is a
  # retirement credit, not a new sale: no extra fee/XP/demand update or bid.
  var quote:=_int_value(row.get("value"),1,forge.guild.MAX_ESTIMATE)
  if quote<1 or row.get("kind","") not in ["sword","spear","shield","hammer"]:
   result.reason="missing_reliable_value"
   continue
  var paid:=mini(quote,maxi(0,MAX_EXACT-int(farm.coins)))
  farm.coins+=paid
  archive.credit=int(archive.credit)+paid
  archive.unresolved_credit=int(archive.unresolved_credit)+(quote-paid)
  result.merge({"action":"retired_value_credit","coins":paid,"unpaid":quote-paid,"reason":"no_verifiable_form"},true)

static func _identify(forge:RefCounted,row:Dictionary) -> Dictionary:
 var family:String=str(row.get("family",row.get("id","")))
 if row.get("kind","")!="sword" or not forge.is_formal_series(family) or row.get("id",family)!=family:return {}
 var min_level:int=forge.IRON_MAX if forge.is_branch(family) else 0
 var cap:int=forge.IRON_MAX if family=="iron" else forge.SWORD_EVOLUTION_MAX
 var hits:=-1
 var label:=str(row.get("name",""))
 if row.has("hits"):
  hits=_int_value(row.hits,min_level,cap)
 else:
  # Old lots have no separate level. Require a complete canonical label;
  # a stage name alone is not evidence of the weapon's actual strength.
  var parts:=label.rsplit(" +",true,1)
  if parts.size()!=2 or not parts[1].is_valid_int():return {}
  hits=_int_value(int(parts[1]),min_level,cap)
 if hits<min_level:return {}
 var job:Dictionary=forge._new_job(family)
 job.merge({"hits":hits,"strikes":maxi(0,_int_value(row.get("strikes"),0,MAX_EXACT)),"phase":"finished","begun":0},true)
 if not row.has("hits") and forge.title(job)!=label:return {}
 job.merge({"id":family,"family":family,"kind":"sword","form":forge.form(job),"value":forge.price(job)},true)
 return job

## Only the retired spear/shield/hammer compatibility drafts can enter here. They
## cannot be banked as a present-day sword. Preserve raw provenance and release the
## anvil without minting a weapon, XP or codex state. Existing sale/scrap values only.
static func retire_obsolete_draft(farm:Node,raw:Variant) -> void:
 if not raw is Dictionary:return
 var forge:RefCounted=farm.smithy
 var job:Dictionary=forge.draft(farm)
 if raw.get("id","") not in forge.GUILD_STOCK:return
 var key:="retired_smithy_draft_v1"
 if farm.progress_data.has(key):
  if job.get("id","") in forge.GUILD_STOCK:forge.state(farm).draft={}
  return
 var credit:=0
 var reason:="unresolved"
 if raw.get("last")=="shatter" or int(raw.get("strain",0))>=100:
  reason="destroyed"
 elif raw.has("uid"):
  # A reserved branch UID cannot legally belong to a retired design.
  reason="ambiguous_uid"
 elif job.get("id","") in forge.GUILD_STOCK:
  if forge.finished(job):
   credit=forge.guild.buyer_quote(farm,forge.appraisal(job))
   reason="historic_sale_value"
  else:
   credit=4
   reason="historic_scrap_value"
 var paid:=mini(credit,maxi(0,MAX_EXACT-int(farm.coins)))
 farm.progress_data[key]={"source":raw.duplicate(true),"reason":reason,"coins":paid,"unpaid":credit-paid}
 farm.coins+=paid
 if job.get("id","") in forge.GUILD_STOCK:forge.state(farm).draft={}
