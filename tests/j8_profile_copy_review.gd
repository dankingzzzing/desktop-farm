extends SceneTree
## Run in a new disposable directory holding a copy of a player profile, never on live data.
var checks:=0
var fails:=0
func ck(ok:bool,note:String)->void:
 checks+=1
 if not ok:fails+=1;push_error(note)
func _initialize()->void:call_deferred("read_copy")
func compare(expected:Variant,actual:Variant,path:String,miss:Array[String])->void:
 if miss.size()>7:return
 if expected is Dictionary and actual is Dictionary:
  for k:Variant in expected:
   if not actual.has(k):miss.append(path+"/"+str(k)+" (missing)");continue
   compare(expected[k],actual[k],path+"/"+str(k),miss)
 elif expected is Array and actual is Array:
  if expected.size()!=actual.size():miss.append(path+" (count differs)");return
  for i in expected.size():compare(expected[i],actual[i],path+"/"+str(i),miss)
 elif (expected is float or expected is int) and (actual is float or actual is int):
  if absf(float(expected)-float(actual))>.000001:miss.append(path+" (number differs)")
 elif expected!=actual:miss.append(path+" (value differs)")
# A pre-inventory smithy recorded discoveries, not owned item IDs. The team migration
# moves retired discoveries/escrow to read-only save archives. Compare both directions
# there, plus each still-live value. Do not silently ignore a renamed key or grant a sword.
func same_json(want:Variant,got:Variant,path:String,miss:Array[String])->void:
 if want!=got:miss.append(path+" (archived or reloaded JSON content differs)")

func compare_progress(f:Node,want:Dictionary,got:Dictionary,miss:Array[String])->void:
 var old:Dictionary=want.get("smithy",{})
 var guild:Dictionary=want.get("forge_guild",{})
 # Only relax the original storage PATH in this known, idle, pre-ownership schema.
 # Active escrows have separate restore/quote/unknown/duplicate cold-start tests.
 if old.has("armory") or not old.get("book") is Dictionary or old.book.is_empty() or old.get("draft")!={} or guild.get("lots")!=[] or not guild.get("history") is Array or guild.history.is_empty() or guild.get("contract")!={}:
  compare(want,got,"progress_data",miss)
  return
 var active:Dictionary=got.get("smithy",{})
 var arm:Dictionary=active.get("armory",{})
 var active_guild:Dictionary=got.get("forge_guild",{})
 for k in want:
  if k not in ["smithy","forge_guild"] and (not got.has(k) or want[k]!=got[k]):miss.append("non-forge progress changed: "+str(k))
 same_json(old,arm.get("pre_inventory_smithy"),"smithy/raw_legacy_discoveries",miss)
 same_json(guild,arm.get("pre_inventory_guild"),"smithy/raw_legacy_guild",miss)
 var escrow:Dictionary=got.get("retired_smithy_escrow_v1",{})
 var retained:Dictionary={}
 for k in guild:
  if k in ["lots","serial","history"]:retained[k]=guild[k]
  else:compare(guild[k],active_guild.get(k),"forge_guild/"+str(k),miss)
 same_json(retained,escrow.get("source"),"forge_guild/archived_escrow",miss)
 same_json([],escrow.get("resolutions"),"forge_guild/no_resettlement",miss)
 if escrow.get("credit")!=0 or escrow.get("unresolved_credit")!=0:miss.append("empty retired escrow generated money")
 if arm.get("version")!=1 or arm.get("items")!={} or arm.get("serial")!=1 or active.get("draft")!={}:miss.append("a discovery turned into an owned/draft item")
 var codex:Dictionary=active.get("book",{})
 for id in old.book:
  var entry:Dictionary=old.book[id]
  if f.smithy.is_formal_series(id) and entry.get("giant","")=="" and entry.has("hits"):
   var row:Dictionary=codex.get(id,{})
   for k in ["id","hits","value","giant"]:
    compare(entry.get(k),row.get(k),"smithy/live_codex/"+str(id)+"/"+k,miss)
   if row.get("form")!=f.smithy.form(entry) or row.get("mutation")!=0 or row.has("finish") or row.has("grade"):miss.append("live discovery has unexpected normalization: "+str(id))
   if active.get("discovered",{}).get(id)!=f.smithy.visual_milestone(entry):miss.append("owned discovery milestone lost: "+str(id))
  elif not f.smithy.is_formal_series(id) and id not in f.smithy.GUILD_STOCK:
   if codex.has(id) or active.get("discovered",{}).has(id):miss.append("retired family remapped to a new sword: "+str(id))

func read_copy()->void:
 var f=root.get_node("Farm")
 var args:=OS.get_cmdline_user_args()
 var slot:String=f.save_dir
 if not f.test_mode or not "--real-profile-copy" in args or not "--save-dir="+slot in args or not slot.is_absolute_path() or slot==OS.get_user_data_dir() or slot.get_file()!="save":
  quit(2);return
 var raw:=FileAccess.get_file_as_string(slot.get_base_dir().path_join("source-reference.json"))
 var from:Variant=JSON.parse_string(raw)
 if not from is Dictionary or from.is_empty() or not FileAccess.file_exists(slot.path_join("single-debug-slot")):
  quit(2);return
 ck(f.single_debug_slot,"the copy honors the original single debug slot marker")
 ck(f.load_game(false,false),"existing copy loads from the primary file (no recovery or offline awards)")
 var keys:=["coins","seeds","selected_crop","inventory","inventory_lots","animals","plots","discovered_animals","discovered_crops","lapidary","progress_data","irrigation","automation","compost","kitchen_data","recipe_book","cookware"]
 var first_progress:Variant=null
 for pass_no in 2:
  var live:Dictionary=JSON.parse_string(JSON.stringify(f.save_snapshot()))
  # All 47 original non-forge top-level fields, not merely the original checklist.
  # Only the writer timestamp, published schema and separately verified progress change.
  var non_forge:Array[String]=[]
  for top in from:
   if top not in ["saved_at","schema","progress_data"] and (not live.has(top) or from[top]!=live[top]):non_forge.append(str(top))
  ck(non_forge.is_empty() and live.get("schema")==f.SAVE_SCHEMA,"whole non-forge copy and current schema: "+str(non_forge))
  for k:String in keys:
   if not from.has(k):continue
   var miss:Array[String]=[]
   if k=="progress_data" and from[k] is Dictionary and live.get(k) is Dictionary:
    compare_progress(f,from[k],live[k],miss)
    if pass_no==0:first_progress=live[k].duplicate(true)
    else:same_json(first_progress,live[k],"progress_data/second_pass_idempotence",miss)
   else:compare(from[k],live.get(k),k,miss)
   ck(miss.is_empty(),"copied profile pass "+str(pass_no+1)+": "+str(miss))
  if pass_no==0:ck(f.save_game() and f.load_game(false,false),"copy may be saved and reloaded with farm economy/custody untouched")
 print("J89_COPY_CENSUS animals=",from.get("animals",[]).size()," plots=",from.get("plots",[]).size()," items=",from.get("inventory",{}).size()," schema=",from.get("schema")," scope=no_offline_credit")
 print("RESULT J89_PROFILE_COPY ",checks-fails,"/",checks)
 quit(int(fails>0))
